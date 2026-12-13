-- 4. 
DECLARE @Summer2027TermId INT = (
    SELECT TOP (1) Id
    FROM delivery.AcademicTerms
    WHERE TermCode = 'SUM-2027' OR Name = N'Summer 2027'
    ORDER BY Id DESC
);

DECLARE @SourceTermId INT = (
    SELECT TOP (1) Id
    FROM delivery.AcademicTerms
    WHERE Id <> @Summer2027TermId
    ORDER BY StartDate DESC, Id DESC
);

DECLARE @NowUtcc DATETIME2(0) = CAST(SYSUTCDATETIME() AS DATETIME2(0));

INSERT INTO delivery.Sections (
    CourseId,
    TermId,
    SectionCode,
    Capacity,
    Location,
    CreatedAtUtc,
    DeliveryMode,
    Status
)
SELECT
    s.CourseId,
    @Summer2027TermId,
    s.SectionCode,
    s.Capacity,
    s.Location,
    @NowUtcc,
    s.DeliveryMode,
    s.Status
FROM delivery.Sections AS s
WHERE s.TermId = @SourceTermId;

-- Show the newly created Summer 2027 sections
SELECT *
FROM delivery.Sections
WHERE TermId = @Summer2027TermId
ORDER BY Id DESC;
