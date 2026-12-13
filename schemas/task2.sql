--2.1

insert into academic.Departments (name,code)
values(N'Data Science & Artificial Intelligence', N'DSAI');

-- 2.2 
INSERT INTO academic.Courses (code, Title, CreditHours, PassingScore,departmentid)
VALUES (N'DSAI-101', N'Introduction to Data Analysis', 3, 60, 1056 );
SELECT Id FROM academic.Departments WHERE Code = N'DSAI'

-- 2.3 
INSERT INTO delivery.AcademicTerms(Name, TermCode, StartDate, EndDate, RegistrationStartDate, RegistrationEndDate,AcademicYear,status)
VALUES (N'Summer 2027', N'SUM-2027', '2027-06-15', '2027-08-31', '2027-05-01', '2027-06-10',2027,1);

-- 2.4 
INSERT INTo communication.Announcements(Title, Body, PublishedAtUtc,CreatedByUserId,CreatedAtUtc,UpdatedAtUtc)
VALUES (
    N'Summer 2027 Registration',
    N'Summer 2027 registration opens on 1 May.',
    SYSUTCDATETIME(),
	1,
	'2027-05-15',
	'2027-06-15'

    
);

-- 2.5 
INSERT INTO [identity].[Roles] (Name,code,IsSystem,IsDeleted)
VALUES (N'Teaching Assistant',
'DSAI-101',
1,0)

;
