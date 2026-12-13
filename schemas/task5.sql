-- 5.1
SELECT
    Code AS [Course Code],
    Title AS [Course Title],
    CreditHours AS [Credits]
FROM academic.Courses
ORDER BY CreditHours DESC, Title ASC;
GO

-- 5.2
SELECT TOP (5) *
FROM [identity].[StudentProfiles]
ORDER BY NEWID();
GO

-- 5.3
SELECT Id, Email
FROM [identity].[Users]
WHERE Email IS NOT NULL
  AND (
      LEN(REPLACE(Email, NCHAR(160), N' ')) <> LEN(LTRIM(RTRIM(REPLACE(Email, NCHAR(160), N' '))))
      OR LEFT(Email, 1) IN (N' ', NCHAR(9), NCHAR(10), NCHAR(13), NCHAR(160))
      OR RIGHT(Email, 1) IN (N' ', NCHAR(9), NCHAR(10), NCHAR(13), NCHAR(160))
  );
GO

-- 5.4
SELECT Id, Email
FROM [identity].[Users]
WHERE Email IS NOT NULL
  AND Email COLLATE Latin1_General_CS_AS <> LOWER(Email) COLLATE Latin1_General_CS_AS;
GO

-- 5.5
SELECT Id, Email
FROM [identity].[Users]
WHERE Email IS NULL
   OR CHARINDEX(N'@', Email) <= 1
   OR CHARINDEX(N'.', Email, CHARINDEX(N'@', Email) + 1) = 0;
GO

-- 5.6
SELECT DISTINCT
    LOWER(SUBSTRING(Email, CHARINDEX(N'@', Email) + 1, LEN(Email))) AS EmailProvider
FROM [identity].[Users]
WHERE Email IS NOT NULL
  AND CHARINDEX(N'@', Email) > 0
ORDER BY EmailProvider ASC;
GO

-- 5.7
SELECT *
FROM [identity].[Users]
ORDER BY
    CASE WHEN LastLoginAtUtc IS NULL THEN 1 ELSE 0 END ASC,
    LastLoginAtUtc DESC;
GO

-- 5.8
SELECT *
FROM finance.Payments
WHERE PaidAtUtc >= '2026-10-01T00:00:00'
  AND PaidAtUtc <  '2026-11-01T00:00:00'
ORDER BY PaidAtUtc ASC;
GO

-- 5.9
SELECT
    Id,
    InvoiceId,
    Amount,
    (PaidAtUtc AT TIME ZONE 'UTC' AT TIME ZONE 'Egypt Standard Time') AS PaidAtCairoTime
FROM finance.Payments
WHERE DATEPART(HOUR, PaidAtUtc AT TIME ZONE 'UTC' AT TIME ZONE 'Egypt Standard Time') >= 0
  AND DATEPART(HOUR, PaidAtUtc AT TIME ZONE 'UTC' AT TIME ZONE 'Egypt Standard Time') < 5
ORDER BY PaidAtCairoTime DESC;
GO

-- 5.10
SELECT *
FROM academic.AttendanceSessions
WHERE ((DATEPART(WEEKDAY, SessionDate) + @@DATEFIRST - 1) % 7) = 5
ORDER BY SessionDate DESC;
GO

-- 5.11
SELECT *
FROM [identity].[Users]
WHERE PhoneNumber IS NOT NULL
  AND (
      (LEN(PhoneNumber) = 11 AND LEFT(PhoneNumber, 3) IN (N'010', N'011', N'012', N'015') AND PhoneNumber NOT LIKE N'%[^0-9]%')
      OR (LEN(PhoneNumber) = 12 AND LEFT(PhoneNumber, 4) IN (N'2010', N'2011', N'2012', N'2015') AND PhoneNumber NOT LIKE N'%[^0-9]%')
      OR (LEN(PhoneNumber) = 13 AND LEFT(PhoneNumber, 5) IN (N'+2010', N'+2011', N'+2012', N'+2015') AND SUBSTRING(PhoneNumber, 2, 12) NOT LIKE N'%[^0-9]%')
  );
GO

-- 5.12
SELECT
    PhoneNumber AS OriginalPhone,
    CASE
        WHEN PhoneNumber IS NULL THEN NULL
        WHEN LEN(PhoneNumber) <= 5 THEN PhoneNumber
        ELSE LEFT(PhoneNumber, 3)
             + REPLICATE(N'*', LEN(PhoneNumber) - 5)
             + RIGHT(PhoneNumber, 2)
    END AS MaskedPhone
FROM [identity].[Users];
GO

-- 5.13
SELECT
    InvoiceNumber,
    CAST(
        RIGHT(
            InvoiceNumber,
            CHARINDEX(N'-', REVERSE(InvoiceNumber)) - 1
        ) AS BIGINT
    ) AS RunningNumber
FROM finance.Invoices
WHERE InvoiceNumber LIKE N'%-%'
ORDER BY RunningNumber ASC;
GO

-- 5.14
SELECT
    Id,
    Title,
    CASE
        WHEN DurationMinutes IS NULL THEN N'Not set'
        ELSE CAST(DurationMinutes / 60 AS NVARCHAR(10)) + N' h '
           + CAST(DurationMinutes % 60 AS NVARCHAR(10)) + N' min'
    END AS LessonLength
FROM content.Lessons;
GO

-- 5.15
SELECT *
FROM communications.Announcements
WHERE Body LIKE N'%[0-9]\%\%%' ESCAPE N'\'
   OR Title LIKE N'%[0-9]\%\%%' ESCAPE N'\';
GO

-- 5.16
SELECT TOP (5) WITH TIES *
FROM finance.Invoices
ORDER BY TotalAmount DESC;
GO

-- 5.17
SELECT TOP (10) PERCENT *
FROM finance.Payments
ORDER BY Amount DESC;
GO

-- 5.18
SELECT *
FROM delivery.Sections
WHERE Location IS NULL
   OR Location <> N'Hall A';
GO

-- 5.19
SELECT
    InvoiceNumber,
    TotalAmount,
    PaidAmount,
    (TotalAmount - PaidAmount) AS AmountOwed,
    CASE
        WHEN PaidAmount <= 0 THEN N'Not Paid'
        ELSE N'Partially Paid'
    END AS PaymentState,
    CASE
        WHEN DueAtUtc < SYSUTCDATETIME() THEN N'Overdue'
        ELSE N'Not Overdue'
    END AS OverdueStatus,
    CAST(
        CASE
            WHEN TotalAmount = 0 THEN 0.0
            ELSE (CAST(PaidAmount AS DECIMAL(18, 4)) / CAST(TotalAmount AS DECIMAL(18, 4))) * 100.0
        END AS DECIMAL(5, 1)
    ) AS PercentPaid
FROM finance.Invoices
WHERE PaidAmount < TotalAmount
ORDER BY AmountOwed DESC;
GO

-- 5.20
SELECT *
FROM [identity].[Users]
ORDER BY CreatedAtUtc DESC, Id DESC
OFFSET 40 ROWS FETCH NEXT 20 ROWS ONLY;
GO

-- 5.21
DECLARE @LastSeenId BIGINT = 100000;

SELECT TOP (50) *
FROM operations.AuditLogs
WHERE Id > @LastSeenId
ORDER BY Id ASC;
GO

-- 5.22
-- Colleague's query (TOP (10) without ORDER BY) is incorrect because row order is not guaranteed.
-- Correct query:
SELECT TOP (10) *
FROM finance.Payments
ORDER BY PaidAtUtc DESC, Id DESC;
GO

-- 5.23
SELECT DISTINCT TOP (10)
    UPPER(LTRIM(RTRIM(Title))) AS UpperTitle,
    LEN(UPPER(LTRIM(RTRIM(Title)))) AS TitleLength,
    CASE
        WHEN DurationMinutes IS NULL THEN N'Not set'
        WHEN DurationMinutes <= 15 THEN N'Quick'
        WHEN DurationMinutes <= 45 THEN N'Standard'
        ELSE N'Long'
    END AS DurationCategory
FROM content.Lessons
WHERE IsPublished = 1
  AND LEN(UPPER(LTRIM(RTRIM(Title)))) > 40
ORDER BY TitleLength DESC, UpperTitle ASC;
GO

-- 5.24
SELECT TOP (12)
    FORMAT(DueAtUtc, 'yyyy-MM') AS DueMonth,
    CurrencyCode,
    CASE
        WHEN PaidAmount <= 0 THEN N'Not Paid'
        ELSE N'Partially Paid'
    END AS PaymentState,
    COUNT(*) AS InvoiceCount,
    SUM(TotalAmount - PaidAmount) AS TotalOwed
FROM finance.Invoices
WHERE DueAtUtc < SYSUTCDATETIME()
  AND PaidAmount < TotalAmount
GROUP BY
    FORMAT(DueAtUtc, 'yyyy-MM'),
    CurrencyCode,
    CASE
        WHEN PaidAmount <= 0 THEN N'Not Paid'
        ELSE N'Partially Paid'
    END
ORDER BY
    DueMonth DESC,
    CurrencyCode ASC,
    PaymentState ASC;
GO


