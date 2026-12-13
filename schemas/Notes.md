# Database Assignment 3: Query, Change & Tune Data (`LmsTrainingLab`)

**Track:** Backend .NET (.NET Diploma Cycle 1 — Simulation Academy)  
**Database:** `LmsTrainingLab` (SQL Server / T-SQL)  

---

## Ground Rules & Constraints Followed
* **Zero `JOIN`s** used in any solution query (Task 6 analyzes the existing query provided in the prompt).
* **Single table per query & zero subqueries** across all 24 reports in **Task 5**.
* **Safe DML & auditing** using session-scoped temp tables (`#`), `SEQUENCE`, `OUTPUT` clauses, and idempotent `MERGE` synchronization.

---

## Task 1 — The Finance Meeting
* **Goal:** Produce a session-only working list of overdue, partially paid or unpaid invoices without modifying `finance.Invoices`.
* **Implementation (`1.1`–`1.3`):**
  * Selects overdue invoices (`DueAtUtc < SYSUTCDATETIME()`) with a remaining balance (`PaidAmount < TotalAmount`) into a local temporary table (`#LateInvoicesWorkList`).
  * Computes `RemainingAmount = TotalAmount - PaidAmount` and `DaysLate = DATEDIFF(DAY, CAST(DueAtUtc AS DATE), CAST(SYSUTCDATETIME() AS DATE))`.
  * Assigns priority via `CASE`:
    * **`Urgent`**: `DaysLate > 60` (more than two months late) OR `RemainingAmount > 10000`.
    * **`Medium`**: `DaysLate > 30` (more than a month late).
    * **`Low`**: All other overdue unpaid/partially paid invoices.
  * Orders results with `Urgent` first (`CASE PriorityLevel WHEN 'Urgent' THEN 1 WHEN 'Medium' THEN 2 ELSE 3 END`), then `RemainingAmount DESC`.

---

## Task 2 — A New Department
* **2.1 Department:** Inserted `Data Science & Artificial Intelligence` (`Code = 'DSAI'`) into `academic.Departments`.
* **2.2 Course:** Retrieved the generated `DepartmentId` for `DSAI` and inserted `Introduction to Data Analysis` (`DSAI-101`, `3` credit hours, pass mark `60`) into `academic.Courses`.
* **2.3 Summer 2027 Term:** Inserted `Summer 2027` (`AcademicYear = 2027`, classes `2027-06-15` to `2027-08-31`, registration `2027-05-01` to `2027-06-10`) into `delivery.AcademicTerms`.
* **2.4 Announcement:** Published an announcement in `communications.Announcements` notifying students that Summer 2027 registration opens on `1 May` (using the table's `TINYINT` target audience code).
* **2.5 Role:** Inserted `Teaching Assistant` into `identity.Roles`.

---

## Task 3 — Invoice Numbers
* **3.1 Sequence (`finance.InvoiceNumberSeq`):** Created a database-level `SEQUENCE` (`AS BIGINT START WITH 1 INCREMENT BY 1 NO CYCLE`) independent of any single table so concurrent applications safely receive monotonically increasing numbers.
* **3.2 Invoice Creation:** Formatted `NEXT VALUE FOR finance.InvoiceNumberSeq` as `LAB-INV-YYYY-000001` and inserted an unpaid `4,500.00 EGP` invoice due in 30 days into `finance.Invoices`.
* **3.3 Rolled-Back Transaction Behavior:**
  * Requesting `NEXT VALUE FOR finance.InvoiceNumberSeq` inside `BEGIN TRANSACTION` and then executing `ROLLBACK TRANSACTION` **does not roll back the sequence value**.
  * SQL Server advances sequences outside transaction rollback scope to prevent blocking and duplicate numbers under concurrency, leaving an intentional gap when a transaction is cancelled.

---

## Task 4 — Next Summer's Timetable
* Identified the target `Summer 2027` term ID and the most recent prior term ID (`ORDER BY StartDate DESC, Id DESC`) from `delivery.AcademicTerms`.
* Copied all sections from the most recent term into `Summer 2027` in a single set-based `INSERT INTO delivery.Sections ... SELECT ... FROM delivery.Sections` statement without `JOIN`s, then queried `delivery.Sections` for `@Summer2027TermId` to verify the newly created sections.

---

## Task 5 — Management Reports (Single Table, No `JOIN`, No Subqueries)
| Task | Summary & Key Technique |
| :--- | :--- |
| **5.1** | Course catalog from `academic.Courses` with readable column aliases (`[Course Code]`, `[Course Title]`, `[Credits]`), sorted by `CreditHours DESC, Title ASC`. |
| **5.2** | 5 random student rows from `identity.StudentProfiles` using `SELECT TOP (5) * ... ORDER BY NEWID()`. |
| **5.3** | Detects leading/trailing whitespace including standard spaces, tabs/newlines, and non-breaking spaces (`NCHAR(160)`), which standard `TRIM()` alone can miss. |
| **5.4** | Finds uppercase violations in `identity.Users.Email` using case-sensitive collation (`COLLATE Latin1_General_CS_AS <> LOWER(Email)`). |
| **5.5** | Flags invalid emails where `Email IS NULL`, `CHARINDEX('@', Email) <= 1`, or `CHARINDEX('.', Email, CHARINDEX('@', Email) + 1) = 0`. |
| **5.6** | Lists distinct normalized email domains (`LOWER(SUBSTRING(Email, CHARINDEX('@', Email) + 1, LEN(Email)))`) alphabetically. |
| **5.7** | Orders users by `LastLoginAtUtc DESC` while pushing `NULL`s to the bottom via `CASE WHEN LastLoginAtUtc IS NULL THEN 1 ELSE 0 END ASC`. |
| **5.8** | Uses half-open UTC range `PaidAtUtc >= '2026-10-01T00:00:00' AND PaidAtUtc < '2026-11-01T00:00:00'` so late payments on Oct 31 are included. |
| **5.9** | Converts UTC timestamps via `AT TIME ZONE 'UTC' AT TIME ZONE 'Egypt Standard Time'` and filters `DATEPART(HOUR, ...)` between `0` and `4` (`00:00`–`04:59`). |
| **5.10** | Filters Friday sessions reliably regardless of `@@DATEFIRST` using `((DATEPART(WEEKDAY, SessionDate) + @@DATEFIRST - 1) % 7) = 5`. |
| **5.11** | Filters Egyptian mobile prefixes (`010`, `011`, `012`, `015` / `+201...` / `201...`) with numeric digit validation. |
| **5.12** | Masks phone numbers using `LEFT(PhoneNumber, 3) + REPLICATE('*', LEN(PhoneNumber) - 5) + RIGHT(PhoneNumber, 2)`. |
| **5.13** | Extracts the trailing numeric sequence after the final `-` using `REVERSE()` + `CHARINDEX('-', ...)` and casts to `BIGINT` for true numeric sorting. |
| **5.14** | Formats minutes into `X h Y min` via integer division (`/ 60`) and modulo (`% 60`), returning `'Not set'` when `NULL`. |
| **5.15** | Finds announcements mentioning percentages using `LIKE '%[0-9]\%\%%' ESCAPE '\'`. |
| **5.16** | Uses `SELECT TOP (5) WITH TIES` ordered by `TotalAmount DESC` so ties at the 5th amount are included. |
| **5.17** | Uses `SELECT TOP (10) PERCENT * FROM finance.Payments ORDER BY Amount DESC`. |
| **5.18** | Returns sections outside `Hall A` including `NULL` locations: `WHERE Location IS NULL OR Location <> N'Hall A'`. |
| **5.19** | Reports `Not Paid` vs. `Partially Paid`, `Overdue` vs. `Not Overdue`, and `PercentPaid` rounded to 1 decimal place (`DECIMAL(5,1)`), guarding `TotalAmount = 0`. |
| **5.20** | Page 3 (20 rows/page, newest first): `ORDER BY CreatedAtUtc DESC, Id DESC OFFSET 40 ROWS FETCH NEXT 20 ROWS ONLY`. |
| **5.21** | Keyset pagination on `operations.AuditLogs`: `WHERE Id > @LastSeenId ORDER BY Id ASC` (`TOP (50)`) for constant seek performance even at deep pages. |
| **5.22** | **No, the colleague's query is wrong.** `TOP (10)` without `ORDER BY` has no guaranteed order. Fixed with `ORDER BY PaidAtUtc DESC, Id DESC`. |
| **5.23** | Deduplicates trimmed uppercase published lesson titles longer than 40 chars, classifies duration (`Quick`, `Standard`, `Long`, `Not set`), and returns the top 10 longest. |
| **5.24** | Groups overdue unpaid/partially-paid invoices by `FORMAT(DueAtUtc, 'yyyy-MM')`, `CurrencyCode`, and `PaymentState`, returning the 12 newest rows. |

---

## Task 6 — Reading the Execution Plan

### 1. Pre-Run Prediction
Before executing the collections query, expected operators were:
* **Clustered Index Scan** on `finance.Invoices` (due to non-SARGable `PaidAmount < TotalAmount` and runtime `SYSUTCDATETIME()` comparison).
* **Clustered Index Seek** (or **Nested Loops / Hash Match**) against `identity.StudentProfiles`.
* **Compute Scalar** for `Remaining` and `Urgency`, followed by **Sort** (`Remaining DESC`) and **Top (15)**.

### 2. Measured `STATISTICS IO` & `STATISTICS TIME`
* **Parse & Compile Time:** `CPU time = 62 ms`, `elapsed time = 1823 ms`.
* **Execution Time:** `CPU time = 14234 ms`, `elapsed time = 547533 ms` (~9 min 7 sec wall-clock time due to heavy physical/read-ahead disk I/O and parallel worker waits).
* **`StudentProfiles`:** `Scan count 9`, `logical reads 2343`, `physical reads 2157`, `page server reads 0`, `read-ahead reads 22xx`.
* **`Invoices`:** `Scan count 9`, `logical reads 10905`, `physical reads 6615`, `page server reads 0`, `read-ahead reads 10471`.
* **`Worktable`:** `Scan count 0`, `logical reads 0`, `physical reads 0`.

### 3. Actual Operators (Right-to-Left Flow) & Why SQL Server Chose Them
1. **Clustered Index Scan (`finance.Invoices`):** Reads all invoice pages because no covering nonclustered index exists for `(PaidAmount, DueAtUtc)` (SQL Server also flagged a Missing Index recommendation with Impact `63.5826`).
2. **Compute Scalar (`403,831` actual rows vs. `205,797` estimated — `196%`):** Computes `Remaining = TotalAmount - PaidAmount` prior to the join so it can feed the sort key directly.
3. **Index Scan (`[StudentProfiles].[UQ_Student...]`, `307,698` actual vs. `419,597` estimated — `73%`, Cost `17%`):** Scans the unique nonclustered index on `StudentProfiles` rather than performing hundreds of thousands of random key lookups.
4. **Adaptive Join (`Inner Join`, `403,831` actual vs. `205,797` estimated — `196%`):** Batch-mode operator that dynamically chooses between Hash Join and Nested Loops at runtime after reading the build input.
5. **Sort (`Top N Sort`, `15` of `15` rows, Cost `2%`, `0.033s`):** Uses a Top-N in-memory heap sort to track only the top 15 `Remaining DESC` rows instead of sorting all `403,831` rows.
6. **Parallelism (`Gather Streams`, `15` rows):** Merges parallel worker streams back into a serial stream.
7. **Top (`15` rows):** Enforces the `TOP (15)` row cap.
8. **Compute Scalar (Cost `0%`):** Evaluates the `Urgency` `CASE` expression on only the final 15 rows rather than all `403,831` rows.
9. **SELECT:** Returns the final 15 rows to the client.

### 4. Key Operator Properties Inspected (`F4`)
* **Cardinality & Row Estimates:** `Estimated Number of Rows`, `Actual Number of Rows`, `Estimated Row Size`, `Actual Execution Mode` (`Batch` vs. `Row`), and `Actual Number of Batches`.
* **Cost & I/O:** `Estimated Operator Cost`, `Estimated Subtree Cost`, `Estimated I/O Cost`, `Estimated CPU Cost`.
* **Predicates & Keys:** `Predicate` (residual filter on `Invoices`), `Hash Keys Build` / `Hash Keys Probe` / `Outer References` (on `Adaptive Join`), `Order By` (`Remaining DESC` on `Top N Sort`), `Output List`, and `Warnings`.

### 5. Where the Initial Guess Was Wrong
* Instead of a plain `Hash Match` or `Nested Loops` paired with a `Clustered Index Seek` on `StudentProfiles`, SQL Server chose a **batch-mode `Adaptive Join`** fed by a **nonclustered `Index Scan`** on `StudentProfiles`.
* Cardinality estimates differed noticeably from actuals (`403,831` vs. `205,797` on `Invoices`, and `307,698` vs. `419,597` on `StudentProfiles`).
* Instead of a full `Sort`, SQL Server used a **`Top N Sort`**, and the bulk of elapsed time (`547,533 ms`) came from cold physical/read-ahead disk reads across parallel scans rather than the sort itself.

---

## Task 7 — Make It Faster (SARGability & Plan Optimization)
After creating the five production indexes (`IX_Users_Email`, `IX_Users_LastName`, `IX_Users_CreatedAtUtc`, `IX_Payments_PaidAtUtc`, `IX_Invoices_Number`):

| # | Problem in Original Query | Faster Rewrite | Why It Improves Plan & Logical Reads |
| :--- | :--- | :--- | :--- |
| **7.1** | `YEAR(CreatedAtUtc) = 2026 AND MONTH(CreatedAtUtc) = 3` wraps the column in functions. | `CreatedAtUtc >= '2026-03-01T00:00:00' AND CreatedAtUtc < '2026-04-01T00:00:00'` | Converts an Index/Clustered Scan into a direct **Index Seek** on `IX_Users_CreatedAtUtc`. |
| **7.2** | `DATEDIFF(DAY, PaidAtUtc, SYSUTCDATETIME()) <= 30` prevents index seek on `PaidAtUtc`. | `PaidAtUtc >= DATEADD(DAY, -30, SYSUTCDATETIME())` | Isolates `PaidAtUtc` on one side, enabling an **Index Seek** on covering index `IX_Payments_PaidAtUtc`. |
| **7.3** | `LEFT(LastName, 3) = N'Abd'` applies a string function to `LastName`. | `LastName LIKE N'Abd%'` | Prefix `LIKE` without a leading wildcard performs a range **Index Seek** on `IX_Users_LastName`. |
| **7.4** | `Id + 1 = 50001` performs arithmetic on the PK column. | `Id = 50000` | Enables a direct **Clustered Index Seek** on `operations.AuditLogs(Id)`. |
| **7.5** | `InvoiceNumber = N'LAB-INV-2026-000001'` compares `VARCHAR(30)` against `NVARCHAR`, causing `CONVERT_IMPLICIT` and a plan warning. | `InvoiceNumber = 'LAB-INV-2026-000001'` | Eliminates `CONVERT_IMPLICIT` warning and enables a clean **Index Seek** on `IX_Invoices_Number`. |
| **7.6** | `UPPER(Email) = UPPER(@Email)` blocks seeking `IX_Users_Email`. | `Email = @Email` | Relying on the database's case-insensitive (`CI`) collation allows a direct **Index Seek** on `IX_Users_Email`. |
| **7.7** | `WHERE (@LastName IS NULL OR LastName = @LastName)` forces one catch-all plan (scan). | Branch with `IF @LastName IS NULL ... ELSE ...` (or `OPTION (RECOMPILE)`) | Compiles an optimal **Index Seek** on `IX_Users_LastName` when `@LastName` is provided. |
| **7.8** | `WHERE DATEADD(DAY, 30, DueAtUtc) < SYSUTCDATETIME()` wraps `DueAtUtc` in `DATEADD`. | `WHERE DueAtUtc < DATEADD(DAY, -30, SYSUTCDATETIME())` | Moves date math to the constant side so `DueAtUtc` remains SARGable. |

---

## Task 8 — When the Estimate Is Wrong (`Sort` Spill to `tempdb`)
* **What Happened:** On `dbo.SortSpillDemo` (`250,000` wide rows), filtering with a local variable (`WHERE BucketKey > @MinBucket`) prevented compile-time value sniffing. SQL Server underestimated the row count and granted minimal sort memory, forcing the `Sort` operator to spill intermediate runs to `tempdb` (indicated by the yellow warning badge on `Sort`).
* **What Spill Level Means:** `Spill Level` records how many merge/write passes to `tempdb` worktables were required when sort data exceeded allocated RAM. Higher spill levels mean multiple passes over `tempdb` disk/buffer pages.
* **Why It Is Slow:** Instead of sorting in memory (`RAM`), SQL Server must write sort runs out to `tempdb` worktables and read/merge them back, introducing extra I/O, CPU, and `tempdb` latch/allocation overhead.
* **The Fix:** Recompiling with the actual runtime value (`OPTION (RECOMPILE)` or a literal predicate) lets SQL Server see the true row count (`~247,500` rows), grant adequate sort memory up front, and eliminate the `tempdb` spill warning completely.

---

## Task 9 — One of Each (`DISTINCT` Operator Comparison)
* **Unindexed Column (`SELECT DISTINCT BucketKey FROM dbo.SortSpillDemo`):**
  * SQL Server used **`Hash Match (Aggregate)`**. Because `BucketKey` is neither sorted nor indexed, SQL Server builds an in-memory hash table of seen values and discards duplicates as rows stream through.
* **The Cheaper Operator (`Stream Aggregate`):**
  * **`Stream Aggregate`** removes duplicates with minimal memory by comparing each incoming row only against the immediately preceding row.
  * **Requirement:** The input stream **must already be ordered** on the `DISTINCT` column(s) (e.g., via an index on that column or an explicit `Sort` operator).
* **Already-Unique Column (`SELECT DISTINCT Id FROM dbo.SortSpillDemo`):**
  * Because `Id` is the `PRIMARY KEY` (guaranteed unique by metadata/index constraints), the optimizer recognizes uniqueness and skips duplicate removal altogether, performing a simple **`Clustered Index Scan`**.

---

## Task 10 — The CTO's Question: Numbers vs. `GUID`s for IDs
| Criterion | Sequential Numbers (`INT` / `BIGINT` + `IDENTITY` / `SEQUENCE`) | `GUID` (`UNIQUEIDENTIFIER` via `NEWID()` / `NEWSEQUENTIALID()`) |
| :--- | :--- | :--- |
| **Storage & Index Width** | Compact (`4` bytes for `INT`, `8` bytes for `BIGINT`). Smaller B-tree keys mean more rows per 8 KB page and smaller nonclustered indexes. | Wide (`16` bytes — 2x–4x larger), increasing memory, disk, and index footprint across every foreign key. |
| **Insert & Index Fragmentation** | Strictly sequential inserts append to the end of the clustered index, keeping page splits minimal. | Random `NEWID()` inserts scatter across B-tree leaf pages, causing heavy page splits and fragmentation (`NEWSEQUENTIALID()` mitigates this on a single server). |
| **Distributed / Offline Generation** | Requires coordination with the database (or pre-allocated sequence ranges) to avoid collisions across services/offline clients. | Globally unique without central coordination—ideal for offline clients, microservices, and multi-region merging. |
| **Security & Predictability** | Sequential IDs can expose record counts or invite enumeration if exposed directly in public URLs/APIs. | Non-guessable (`NEWID()`), hiding business volume and preventing ID enumeration. |
| **Recommendation** | Default choice for internal primary keys and high-throughput relational tables (`BIGINT`). | Use when IDs must be generated outside the database or merged across distributed nodes (or as a secondary public identifier alongside an internal `BIGINT` PK). |

---

## Task 11 — End of Semester Changes
* **11.1:** Updated `PassMark = 65` on `academic.Courses` for all `DSAI` courses (matching `DepartmentId` without a `JOIN`).
* **11.2:** Assigned `LetterGrade` (`A` $\ge 90$, `B` $\ge 80$, `C` $\ge 70$, `D` $\ge 60$, `F` $< 60$) on completed `delivery.Enrollments` rows where `FinalScore IS NOT NULL`.
* **11.3:** Deleted the `Teaching Assistant` role from `identity.Roles`.
* **11.4:** Created `finance.PaymentsStaging`, inserted 3 payment rows, and cleared it using `TRUNCATE TABLE finance.PaymentsStaging` (minimal logging, deallocates pages immediately, resets identity).
* **11.5:** Safely dropped temporary/practice tables (`finance.PaymentsStaging`, `dbo.SortSpillDemo`) using `IF OBJECT_ID(..., 'U') IS NOT NULL DROP TABLE ...`.

---

## Task 12 — The Auditors Are Coming
* **12.1 Pass-Mark Audit (`OUTPUT` Clause):** Updated `academic.Courses` pass marks for `DSAI` and captured `inserted.Id`, `inserted.Code`, `deleted.PassMark`, `inserted.PassMark`, `SYSUTCDATETIME()`, and `SUSER_SNAME()` into `academic.PassMarkAudit` in a single atomic statement.
* **12.2 Announcement Archiving (`DELETE ... OUTPUT`):** Deleted announcements from `communications.Announcements` that expired more than 6 months ago (`ExpiresAtUtc < DATEADD(MONTH, -6, SYSUTCDATETIME())`) and inserted their `deleted.*` columns directly into `communications.AnnouncementsArchive` in the same statement.

---

## Task 13 — The Nightly Website Sync
* Implemented a single idempotent `MERGE website.CourseCatalog AS target USING academic.Courses AS source` statement with an `OUTPUT $action` clause:
  1. **`WHEN MATCHED AND source.IsActive = 1` (and `Code`, `Title`, `CreditHours`, or visibility changed):** Updates the website catalog row and sets `IsVisibleOnWebsite = 1`.
  2. **`WHEN MATCHED AND source.IsActive = 0`:** Sets `IsVisibleOnWebsite = 0` without deleting the historical catalog row.
  3. **`WHEN NOT MATCHED BY TARGET AND source.IsActive = 1`:** Inserts new active courses with `IsVisibleOnWebsite = 1`.
* **Verification Runs:**
  * **Run 1:** Inserts active courses into `website.CourseCatalog`.
  * **Run 2 (after renaming one course and deactivating another):** Outputs two `UPDATE` actions reflecting the title change and `IsVisibleOnWebsite = 0`.
  * **Run 3 (no further changes):** Outputs **0 rows**, proving idempotency.

---

## Submission Checklist
* [ ] `.sql` script files organized by task (`task_01_04.sql`, `task_05_reports.sql`, `task_06_09_plans_tuning.sql`, `task_10_13_dml_audit_sync.sql`)
* [ ] Screenshots for **Tasks 6, 7, 8, and 9** (Execution Plans, `STATISTICS IO/TIME`, and `Sort` spill warning before/after)
* [ ] `README.md` / `NOTES.md` committed on your assigned branch and opened as a Pull Request into `main`