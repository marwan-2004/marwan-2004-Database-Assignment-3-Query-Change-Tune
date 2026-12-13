USE LmsTrainingLab;
GO

CREATE INDEX IX_Users_Email
    ON [identity].[Users] (Email)
    INCLUDE (FirstName, LastName);

CREATE INDEX IX_Users_LastName
    ON [identity].[Users] (LastName)
    INCLUDE (FirstName, Email);

CREATE INDEX IX_Users_CreatedAtUtc
    ON [identity].[Users] (CreatedAtUtc)
    INCLUDE (Email);

CREATE INDEX IX_Payments_PaidAtUtc
    ON finance.Payments (PaidAtUtc)
    INCLUDE (InvoiceId, Amount);

CREATE INDEX IX_Invoices_Number
    ON finance.Invoices (InvoiceNumber);
GO

-- ==========================================
-- 7.1 Users who registered in March 2026
-- ==========================================
-- Slow:
SELECT Id, Email
FROM [identity].[Users]
WHERE YEAR(CreatedAtUtc) = 2026
  AND MONTH(CreatedAtUtc) = 3;

-- Fast:
SELECT Id, Email
FROM [identity].[Users]
WHERE CreatedAtUtc >= '2026-03-01T00:00:00'
  AND CreatedAtUtc <  '2026-04-01T00:00:00';
GO

-- ==========================================
-- 7.2 Payments of the last 30 days
-- ==========================================
-- Slow:
SELECT Id, InvoiceId, Amount
FROM finance.Payments
WHERE DATEDIFF(DAY, PaidAtUtc, SYSUTCDATETIME()) <= 30;

-- Fast:
SELECT Id, InvoiceId, Amount
FROM finance.Payments
WHERE PaidAtUtc >= DATEADD(DAY, -30, SYSUTCDATETIME());
GO

-- ==========================================
-- 7.3 Last names starting with "Abd"
-- ==========================================
-- Slow:
SELECT Id, FirstName, LastName
FROM identity.Users
WHERE LEFT(LastName, 3) = N'Abd';

-- Fast:
SELECT Id, FirstName, LastName
FROM identity.Users
WHERE LastName LIKE N'Abd%';
GO

-- ==========================================
-- 7.4 Audit logs filter on Id + 1
-- ==========================================
-- Slow:
SELECT *
FROM operations.AuditLogs
WHERE Id + 1 = 50001;

-- Fast:
SELECT *
FROM operations.AuditLogs
WHERE Id = 50000;
GO

-- ==========================================
-- 7.5 Invoice lookup with NVARCHAR literal vs VARCHAR column
-- ==========================================
-- Slow:
SELECT Id, TotalAmount, PaidAmount
FROM finance.Invoices
WHERE InvoiceNumber = N'LAB-INV-2026-000001';

-- Fast:
SELECT Id, TotalAmount, PaidAmount
FROM finance.Invoices
WHERE InvoiceNumber = 'LAB-INV-2026-000001';
GO

-- ==========================================
-- 7.6 Login screen email lookup
-- ==========================================
-- Slow:
DECLARE @EmailSlow NVARCHAR(320) = N'student@example.com';
SELECT Id, FirstName, LastName
FROM identity.Users
WHERE UPPER(Email) = UPPER(@EmailSlow);

-- Fast (when DB/column collation is case-insensitive):
DECLARE @EmailFast NVARCHAR(320) = N'student@example.com';
SELECT Id, FirstName, LastName
FROM identity.Users
WHERE Email = @EmailFast;
GO

-- ==========================================
-- 7.7 Search screen with optional NULL @LastName
-- ==========================================
-- Slow:
DECLARE @LastNameSlow NVARCHAR(100) = N'Hassan';
SELECT Id, FirstName, Email
FROM identity.Users
WHERE (@LastNameSlow IS NULL
    OR LastName = @LastNameSlow);

-- Fast:
DECLARE @LastNameFast NVARCHAR(100) = N'Hassan';
IF @LastNameFast IS NULL
BEGIN
    SELECT Id, FirstName, Email
    FROM identity.Users;
END
ELSE
BEGIN
    SELECT Id, FirstName, Email
    FROM identity.Users
    WHERE LastName = @LastNameFast;
END
GO

-- ==========================================
-- 7.8 Extra WHERE example on LMS tables (DueAtUtc wrapped in DATEADD)
-- ==========================================
-- Slow:
SELECT Id, InvoiceNumber, DueAtUtc
FROM finance.Invoices
WHERE DATEADD(DAY, 30, DueAtUtc) < SYSUTCDATETIME();

-- Fast:
SELECT Id, InvoiceNumber, DueAtUtc
FROM finance.Invoices
WHERE DueAtUtc < DATEADD(DAY, -30, SYSUTCDATETIME());
GO

SET STATISTICS IO, TIME OFF;
GO
-- ============================================================================
-- TASK 8: When the Estimate Is Wrong (Sort Spill to tempdb + Fix)
-- ============================================================================
IF OBJECT_ID('dbo.SortSpillDemo', 'U') IS NOT NULL
    DROP TABLE dbo.SortSpillDemo;
GO

CREATE TABLE dbo.SortSpillDemo (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    BucketKey INT NOT NULL,
    SortPayload NVARCHAR(400) NOT NULL,
    Filler NVARCHAR(400) NOT NULL
);
GO

WITH Tally AS (
    SELECT TOP (250000)
        ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_columns a
    CROSS JOIN sys.all_columns b
)
INSERT INTO dbo.SortSpillDemo (BucketKey, SortPayload, Filler)
SELECT
    n % 100,
    REPLICATE(CAST((n % 97) AS NVARCHAR(10)) + N'_', 60),
    REPLICATE(N'X', 180)
FROM Tally;
GO

-- Trigger Sort spill via underestimated cardinality from local variable
DECLARE @MinBucket INT = 0;

SELECT Id, BucketKey, SortPayload, Filler
FROM dbo.SortSpillDemo
WHERE BucketKey > @MinBucket
ORDER BY SortPayload ASC;
GO

-- Fix spill by letting optimizer compile with actual predicate / OPTION (RECOMPILE)
DECLARE @MinBucketFix INT = 0;

SELECT Id, BucketKey, SortPayload, Filler
FROM dbo.SortSpillDemo
WHERE BucketKey > @MinBucketFix
ORDER BY SortPayload ASC
OPTION (RECOMPILE);
GO

-- ============================================================================
-- TASK 9: One of Each (DISTINCT on unindexed column vs unique column)
-- ============================================================================
-- Unindexed column (typically Hash Match Aggregate; Stream Aggregate requires ordered input)
SELECT DISTINCT BucketKey
FROM dbo.SortSpillDemo;

-- Unique column (PK Id is already unique)
SELECT DISTINCT Id
FROM dbo.SortSpillDemo;
GO


-- ============================================================================
-- TASK 11: End of Semester Changes (No JOIN)
-- ============================================================================
-- 11.1
DECLARE @DsaiDeptId11 INT = (
    SELECT TOP (1) Id
    FROM academic.Departments
    WHERE Code = N'DSAI'
    ORDER BY Id DESC
);

UPDATE academic.Courses
SET PassMark = 65
WHERE DepartmentId = @DsaiDeptId11;
GO

-- 11.2
UPDATE delivery.Enrollments
SET LetterGrade = CASE
    WHEN FinalScore >= 90 THEN N'A'
    WHEN FinalScore >= 80 THEN N'B'
    WHEN FinalScore >= 70 THEN N'C'
    WHEN FinalScore >= 60 THEN N'D'
    ELSE N'F'
END
WHERE FinalScore IS NOT NULL;
GO

-- 11.3
DELETE FROM identity.Roles
WHERE Name = N'Teaching Assistant';
GO

-- 11.4
IF OBJECT_ID('finance.PaymentsStaging', 'U') IS NOT NULL
    DROP TABLE finance.PaymentsStaging;
GO

CREATE TABLE finance.PaymentsStaging (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    InvoiceId BIGINT NOT NULL,
    Amount DECIMAL(12,2) NOT NULL,
    PaidAtUtc DATETIME2(0) NOT NULL
);

INSERT INTO finance.PaymentsStaging (InvoiceId, Amount, PaidAtUtc)
VALUES
    (1, 1000.00, SYSUTCDATETIME()),
    (2, 1500.00, SYSUTCDATETIME()),
    (3, 2000.00, SYSUTCDATETIME());

TRUNCATE TABLE finance.PaymentsStaging;
GO

-- 11.5 (Clean up practice tables safely)
IF OBJECT_ID('finance.PaymentsStaging', 'U') IS NOT NULL
    DROP TABLE finance.PaymentsStaging;

IF OBJECT_ID('dbo.SortSpillDemo', 'U') IS NOT NULL
    DROP TABLE dbo.SortSpillDemo;
GO

-- ============================================================================
-- TASK 12: The Auditors Are Coming (Single-statement audit & archive via OUTPUT)
-- ============================================================================
-- 12.1
IF OBJECT_ID('academic.PassMarkAudit', 'U') IS NULL
BEGIN
    CREATE TABLE academic.PassMarkAudit (
        AuditId INT IDENTITY(1,1) PRIMARY KEY,
        CourseId INT NOT NULL,
        CourseCode NVARCHAR(50) NOT NULL,
        OldPassMark INT NOT NULL,
        NewPassMark INT NOT NULL,
        ChangedAtUtc DATETIME2(0) NOT NULL,
        ChangedBy NVARCHAR(128) NOT NULL
    );
END;
GO

DECLARE @DsaiDeptId12 INT = (
    SELECT TOP (1) Id
    FROM academic.Departments
    WHERE Code = N'DSAI'
    ORDER BY Id DESC
);
DECLARE @NewMark12 INT = 70;
DECLARE @ChangedBy12 NVARCHAR(128) = SUSER_SNAME();

UPDATE academic.Courses
SET PassMark = @NewMark12
OUTPUT
    inserted.Id,
    inserted.Code,
    deleted.PassMark,
    inserted.PassMark,
    SYSUTCDATETIME(),
    @ChangedBy12
INTO academic.PassMarkAudit (CourseId, CourseCode, OldPassMark, NewPassMark, ChangedAtUtc, ChangedBy)
WHERE DepartmentId = @DsaiDeptId12;
GO

-- 12.2
IF OBJECT_ID('communications.AnnouncementsArchive', 'U') IS NULL
BEGIN
    CREATE TABLE communications.AnnouncementsArchive (
        Id INT NOT NULL,
        Title NVARCHAR(255) NULL,
        Body NVARCHAR(MAX) NULL,
        ExpiredAtUtc DATETIME2(0) NULL,
        ArchivedAtUtc DATETIME2(0) NOT NULL
    );
END;
GO

DELETE FROM communications.Announcements
OUTPUT
    deleted.Id,
    deleted.Title,
    deleted.Body,
    deleted.ExpiresAtUtc,
    SYSUTCDATETIME()
INTO communications.AnnouncementsArchive (Id, Title, Body, ExpiredAtUtc, ArchivedAtUtc)
WHERE ExpiresAtUtc < DATEADD(MONTH, -6, SYSUTCDATETIME());
GO

-- ============================================================================
-- TASK 13: The Nightly Website Sync (Single MERGE statement + test cycle)
-- ============================================================================
IF OBJECT_ID('website.CourseCatalog', 'U') IS NULL
BEGIN
    CREATE TABLE website.CourseCatalog (
        CourseId INT PRIMARY KEY,
        Code NVARCHAR(50) NOT NULL,
        Title NVARCHAR(200) NOT NULL,
        CreditHours INT NOT NULL,
        IsVisibleOnWebsite BIT NOT NULL
    );
END;
GO

-- Run 1 (Initial sync)
MERGE website.CourseCatalog AS target
USING (
    SELECT
        Id AS CourseId,
        Code,
        Title,
        CreditHours,
        IsActive
    FROM academic.Courses
) AS source
    ON target.CourseId = source.CourseId
WHEN MATCHED AND source.IsActive = 1 AND (
        target.Code <> source.Code
     OR target.Title <> source.Title
     OR target.CreditHours <> source.CreditHours
     OR target.IsVisibleOnWebsite <> 1
    )
THEN UPDATE SET
    target.Code = source.Code,
    target.Title = source.Title,
    target.CreditHours = source.CreditHours,
    target.IsVisibleOnWebsite = 1
WHEN MATCHED AND source.IsActive = 0 AND target.IsVisibleOnWebsite <> 0
THEN UPDATE SET
    target.IsVisibleOnWebsite = 0
WHEN NOT MATCHED BY TARGET AND source.IsActive = 1
THEN INSERT (CourseId, Code, Title, CreditHours, IsVisibleOnWebsite)
     VALUES (source.CourseId, source.Code, source.Title, source.CreditHours, 1)
OUTPUT
    $action AS SyncAction,
    inserted.CourseId,
    inserted.Code,
    inserted.Title,
    inserted.CreditHours,
    inserted.IsVisibleOnWebsite;
GO

-- Test step: rename one course & deactivate another, then run MERGE (Run 2) and once more (Run 3)
UPDATE academic.Courses SET Title = N'Introduction to Data Analysis (Revised)' WHERE Code = N'DSAI-101';
UPDATE academic.Courses SET IsActive = 0 WHERE Code = N'DSAI-101';

MERGE website.CourseCatalog AS target
USING (
    SELECT
        Id AS CourseId,
        Code,
        Title,
        CreditHours,
        IsActive
    FROM academic.Courses
) AS source
    ON target.CourseId = source.CourseId
WHEN MATCHED AND source.IsActive = 1 AND (
        target.Code <> source.Code
     OR target.Title <> source.Title
     OR target.CreditHours <> source.CreditHours
     OR target.IsVisibleOnWebsite <> 1
    )
THEN UPDATE SET
    target.Code = source.Code,
    target.Title = source.Title,
    target.CreditHours = source.CreditHours,
    target.IsVisibleOnWebsite = 1
WHEN MATCHED AND source.IsActive = 0 AND target.IsVisibleOnWebsite <> 0
THEN UPDATE SET
    target.IsVisibleOnWebsite = 0
WHEN NOT MATCHED BY TARGET AND source.IsActive = 1
THEN INSERT (CourseId, Code, Title, CreditHours, IsVisibleOnWebsite)
     VALUES (source.CourseId, source.Code, source.Title, source.CreditHours, 1)
OUTPUT
    $action AS SyncAction,
    inserted.CourseId,
    inserted.Code,
    inserted.Title,
    inserted.CreditHours,
    inserted.IsVisibleOnWebsite;
GO