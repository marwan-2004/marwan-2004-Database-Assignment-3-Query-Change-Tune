-- 3.1 
CREATE SEQUENCE finance.InvoiceNumberSeq
    AS BIGINT
    START WITH 1
    INCREMENT BY 1
    MINVALUE 1
    NO CYCLE
    CACHE 50;


-- 3.2 
DECLARE @NextSeq BIGINT = NEXT VALUE FOR finance.InvoiceNumberSeq;

DECLARE @FormattedInvoiceNumber VARCHAR(30) =
    'LAB-INV-' + CAST(YEAR(SYSUTCDATETIME()) AS VARCHAR(4)) + '-' +
    RIGHT('000000' + CAST(@NextSeq AS VARCHAR(20)), 6);

DECLARE @ExistingStudentId BIGINT = (
    SELECT TOP (1) Id
    FROM [identity].[StudentProfiles]
    ORDER BY Id
);

DECLARE @ExistingTermId INT = (
    SELECT TOP (1) Id
    FROM delivery.AcademicTerms
    ORDER BY Id DESC
);

DECLARE @DefaultStatus TINYINT = (
    SELECT TOP (1) Status
    FROM finance.Invoices
    ORDER BY Id
);

DECLARE @NowUtc DATETIME2(0) = CAST(SYSUTCDATETIME() AS DATETIME2(0));

INSERT INTO finance.Invoices (
    InvoiceNumber,
    StudentId,
    TermId,
    CurrencyCode,
    IssuedAtUtc,
    DueAtUtc,
    TotalAmount,
    PaidAmount,
    CreatedAtUtc,
    Status
)
VALUES (
    @FormattedInvoiceNumber,
    @ExistingStudentId,
    @ExistingTermId,
    'EGP',
    @NowUtc,
    DATEADD(DAY, 30, @NowUtc),
    CAST(4500.00 AS DECIMAL(12,2)),
    CAST(0.00 AS DECIMAL(12,2)),
    @NowUtc,
    ISNULL(@DefaultStatus, 1)
);
-- 3.3 
BEGIN TRANSACTION;
    DECLARE @RolledBackSeq BIGINT = NEXT VALUE FOR finance.InvoiceNumberSeq;
    SELECT @RolledBackSeq AS ConsumedNumberInsideTransaction;
ROLLBACK TRANSACTION;


SELECT NEXT VALUE FOR finance.InvoiceNumberSeq AS NextNumberAfterRollback;

