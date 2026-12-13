-- 1.1 & 1.2 & 1.3
IF OBJECT_ID('tempdb..#LateInvoicesWorkList') IS NOT NULL
    DROP TABLE #LateInvoicesWorkList;

SELECT
    i.Id AS InvoiceId,
    i.InvoiceNumber,
    i.StudentId,
    i.TotalAmount,
    i.PaidAmount,
    (i.TotalAmount - i.PaidAmount) AS RemainingAmount,
    DATEDIFF(DAY, CAST(i.DueAtUtc AS DATE), CAST(SYSUTCDATETIME() AS DATE)) AS DaysLate,
    CASE
        WHEN DATEDIFF(DAY, CAST(i.DueAtUtc AS DATE), CAST(SYSUTCDATETIME() AS DATE)) > 60
             OR (i.TotalAmount - i.PaidAmount) > 10000
            THEN N'Urgent'
        WHEN DATEDIFF(DAY, CAST(i.DueAtUtc AS DATE), CAST(SYSUTCDATETIME() AS DATE)) > 30
            THEN N'Medium'
        ELSE N'Low'
    END AS PriorityLevel
INTO #LateInvoicesWorkList
FROM finance.Invoices AS i
WHERE i.DueAtUtc < SYSUTCDATETIME()
  AND i.PaidAmount < i.TotalAmount;

-- 1.3
SELECT
    InvoiceNumber,
    StudentId,
    TotalAmount,
    PaidAmount,
    RemainingAmount,
    DaysLate,
    PriorityLevel
FROM #LateInvoicesWorkList
ORDER BY
    CASE PriorityLevel
        WHEN N'Urgent' THEN 1
        WHEN N'Medium' THEN 2
        ELSE 3
    END ASC,
    RemainingAmount DESC;



