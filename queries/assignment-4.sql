

----Task-1-------------------------------

SELECT TOP (6)
    C.Code AS Code,
    UPPER(C.Title) AS Course,
    D.Name AS Department,
    CONCAT(C.CreditHours, ' credit hours') AS [CreditHours],
    CONCAT(CONVERT(VARCHAR(30),
    CAST(C.Price AS DECIMAL(12,2))), ' EGP') AS Price
FROM [academic].[Courses] AS C
INNER JOIN [academic].[Departments] AS D
ON C.DepartmentId=d.Id
WHERE c.IsActive = 1
ORDER BY c.Price DESC ,C.Code ASC

--------------------Task-2--------------------

SELECT D.Code AS [DeptCode],
       D.Name AS Department,
       C.Code AS [CourseCode],
       ISNULL(c.Title, 'No Courses Available') AS Course
FROM [academic].[Departments] AS D
LEFT JOIN [academic].[Courses] AS C
ON D.Id=C.DepartmentId
 ORDER BY Department ASC ,Course ASC

--------------------Task-3--------------------
SELECT s.StudentNumber as [StudentNO],
       CONCAT(u.FirstName,' ',u.LastName) AS [FullName],
       u.Email ,
       ISNULL(u.PhoneNumber, 'Not Provided') AS Phone,
       CAST(s.[AdmissionDate] as date) AS Admitted,
       DATEDIFF(DAY,s.[AdmissionDate],SYSUTCDATETIME()) AS[ DaysSinceAdmission],
       S.CurrentGpa AS GPA

FROM [identity].[StudentProfiles] AS S 
INNER JOIN [identity].[Users] AS U
ON S.userId=U.Id
ORDER BY
    s.AdmissionDate DESC,
    s.StudentNumber ASC;

--------------------Task-4--------------------

SELECT C.Code Code ,
       c.Title AS Course,
       C.CreditHours  as [CreditHours] ,
       CAST(C.Price AS DECIMAL(12,2)) AS Price
FROM [academic].[Courses] AS C
WHERE C.IsActive = 1
AND NOT Exists
        (
        SELECT 1
        FROM [content].[CourseModules] AS CM
        WHERE CM.[CourseId]=C.Id
        ) 
ORDER BY
    C.CreditHours DESC,
    C.Title ASC;

--------------------Task-5--------------------
SELECT S.StudentNumber AS [StudentNo],
        I.InvoiceNumber AS Invoice ,
        I.TotalAmount AS Total ,
        I.PaidAmount AS Paid ,
        I.TotalAmount- I.PaidAmount AS Remaining ,
        I.DueAtUtc AS DueUTC ,
        DATEDIFF(DAY,SYSUTCDATETIME(),I.[DueAtUtc]) AS [DaysUntilDue]
        FROM [finance].[Invoices] AS I
INNER JOIN [identity].[StudentProfiles] AS S
ON I.StudentId =S.Id
WHERE i.PaidAmount < i.TotalAmount
ORDER BY
    Remaining DESC,
    i.InvoiceNumber ASC;

--------------------Task-6--------------------
SELECT  
    i.InvoiceNumber AS Invoice,
    CAST(i.TotalAmount AS DECIMAL(12,2)) AS [InvoiceTotal],
    CAST(
        ISNULL(p.Amount, 0)
        AS DECIMAL(12,2)
    ) AS Payment,
    p.PaidAtUtc AS [Paid At UTC],
    CASE
        WHEN p.Id IS NULL
            THEN 'No Qualifying Payment'
        ELSE 'Payment Recorded'
    END AS Status
FROM [finance].[Invoices] AS I
LEFT JOIN [finance].[Payments]  AS P
ON I.Id=P.InvoiceId 
AND P.Amount>=500
ORDER BY
    i.InvoiceNumber ASC,
    p.PaidAtUtc DESC;
--------------------Task-7--------------------
SELECT C.Title AS Course,
       CONCAT(C.Code,'-',S.SectionCode) as Section ,
       t.Name as Term ,
       s.Capacity as Seats,
       DATEDIFF(DAY, t.StartDate, t.EndDate) AS [TermLength(Days)]

FROM [academic].[Courses] AS C
INNER JOIN [delivery].[Sections] AS S
        ON C.Id=S.CourseId 
inner join [delivery].[AcademicTerms] as t
        ON s.TermId=t.Id

WHERE C.IsActive=1

ORDER BY
    t.StartDate DESC,
    Section ASC;

--------------------Task-8--------------------
SELECT S.StudentNumber AS StudentNo,
       CONCAT(u.[FirstName],' ',u.[LastName]) as FullName,
       SEC.SectionCode as section ,
       e.EnrolledAtUtc as [Enrolled At (UTC)],
       CAST(e.FinalScore AS DECIMAL(10,2)) AS FinalScore,
       COALESCE(e.FinalGrade, 'Pending') AS Grade  
FROM [delivery].[Enrollments] AS e
    INNER JOIN [identity].[StudentProfiles] AS S
    ON E.StudentId=S.Id 

    INNER JOIN [identity].[Users] AS u
    ON S.UserId=U.Id 

    INNER JOIN [delivery].[Sections] AS SEC
    ON SEC.Id=E.SectionId
    ORDER BY
        e.FinalScore DESC,
        s.StudentNumber ASC;

--------------------Task-9--------------------
SELECT
    c.Title AS Course,
    cm.Title AS Module,
    l.Title AS Lesson,
    ISNULL(l.EstimatedMinutes, 0) AS Minutes,
    CASE
        WHEN cm.Id IS NULL THEN 'Module Missing'
        WHEN l.Id IS NULL THEN 'Lesson Missing'
        WHEN l.IsPublished = 0 THEN 'Draft'
        ELSE 'Ready'
    END AS Status
FROM [academic].[Courses] AS c
LEFT JOIN [content].[CourseModules] as cm
    ON c.Id =cm.CourseId
LEFT JOIN [content].[Lessons] AS l
    ON l.ModuleId=cm.Id

ORDER BY
    c.Title ASC,
    cm.SortOrder ASC,
    l.SortOrder ASC;

--------------------Task-10--------------------

SELECT I.EmployeeNumber AS EmployeeNo,
       CONCAT(U.FirstName,' ',U.LastName) AS Instructor,
       I.AcademicTitle AS Title,
       c.Title as Course,
       S.SectionCode AS Section,
       DATEDIFF(MONTH ,I.HireDate,SYSUTCDATETIME()) AS MonthsofService,
      CASE
        WHEN SI.IsPrimary = 1 THEN 'Lead Instructor'
        ELSE 'Supporting Instructor'
    END AS Responsibility

FROM [identity].[InstructorProfiles] I
INNER JOIN [identity].[Users] AS U
ON I.UserId =U.Id
INNER JOIN [delivery].[SectionInstructors] AS SI
ON I.Id=SI.InstructorId 
INNER JOIN [delivery].[Sections] AS S
ON S.Id=SI.SectionId 
INNER JOIN [academic].[Courses] AS C
ON S.CourseId=C.Id
ORDER BY
    i.HireDate ASC,
    Instructor ASC;
--------------------Task-11--------------------
SELECT S.StudentNumber AS [StudentNo],
       CONCAT(U.FirstName,' ',U.LastName) as [FullName],
       C.Code AS Code,
       C.Title AS Course ,
       Sec.SectionCode as Section ,
       c.PassingScore as [PassMark],
       e.FinalScore as [Score],
       e.FinalScore-c.PassingScore as [Difference],
       CASE
            WHEN e.FinalScore IS NULL THEN 'Pending'
            WHEN e.FinalScore >= c.PassingScore THEN 'Passed'
            ELSE 'Failed'
            END AS Result
        
FROM [delivery].[Enrollments] AS e 
INNER JOIN [identity].[StudentProfiles] AS S
        ON E.StudentId =S.Id 
INNER JOIN [identity].[Users] AS U
        ON U.Id=S.UserId
INNER JOIN [delivery].[Sections] AS sec
        ON e.SectionId= sec.Id
INNER JOIN academic.Courses as c
        ON C.Id=SEC.CourseId 

ORDER BY 
    c.Title ASC,
    e.FinalScore DESC;

--------------------Task-12--------------------
SELECT C.Title AS [Course],
       S.SectionCode AS [Section],
       s.Capacity AS [Capacity],
       count(E.Id) AS [SeatsTaken],
       s.Capacity-count(E.Id) AS [SeatsLeft],
        CAST(
                COUNT(e.Id) * 100.0 /
                NULLIF(s.Capacity, 0)
                AS DECIMAL(10,2)
             )  AS occupancy

FROM [academic].[Courses] AS C
INNER JOIN [delivery].[Sections] AS S
        ON C.Id=S.CourseId
INNER JOIN [delivery].[Enrollments] AS E
        ON E.SectionId=S.Id
INNER JOIN [ref].[EnrollmentStatuses] AS ES
        ON E.EnrollmentStatusId=ES.Id

WHERE C.IsActive=1 AND ES.CountsTowardCapacity=1
group by c.id,C.Title,s.Id,S.SectionCode,s.Capacity

HAVING COUNT(e.Id) >= 20
ORDER BY
    Occupancy DESC,
    S.SectionCode ASC;

--------------------Task-13--------------------

SELECT C.Code ,
       C.Title AS Course,
       COUNT(E.FinalScore) AS Graded,
       CAST(MAX(E.FinalScore) AS DECIMAL(10,2)) AS Highest,
       CAST(MIN(e.FinalScore) AS DECIMAL(10,2)) AS Lowest,
       CAST(AVG(e.FinalScore) AS DECIMAL(10,2)) AS Average,
       
       SUM(
           CASE
           WHEN E.FinalScore >=C.PassingScore THEN 1
           ELSE 0
           END
           )AS Passed,

       SUM(
           CASE
           WHEN E.FinalScore <C.PassingScore THEN 1
           ELSE 0
           END
           )AS Failed
FROM academic.Courses AS C
INNER JOIN delivery.Sections AS S
        ON C.Id=S.CourseId
INNER JOIN delivery.Enrollments AS E
        ON S.Id=E.SectionId

WHERE C.IsActive=1 AND e.FinalScore IS NOT NULL

group by c.Id, C.Code ,C.Title,C.PassingScore

HAVING
    COUNT(e.FinalScore) >= 10
    AND AVG(e.FinalScore) >= 85   
ORDER BY
    Average DESC,
    C.Code ASC;
--------------------Task-14--------------------
SELECT YEAR(E.EnrolledAtUtc) AS [YEAR],
       MONTH(E.EnrolledAtUtc) AS[Month#],
       DATENAME(MONTH,E.EnrolledAtUtc) AS [Month],
       COUNT(*) AS Enrollments,
       COUNT(DISTINCT(E.[StudentId])) AS Students,
       COUNT(DISTINCT(s.CourseId)) AS Courses 

        
FROM delivery.Enrollments  AS E
INNER JOIN delivery.Sections AS S
        ON E.SectionId=S.Id

WHERE E.EnrolledAtUtc>= DATEFROMPARTS(YEAR(SYSUTCDATETIME()),1,1) 
      AND E.EnrolledAtUtc<DATEFROMPARTS(YEAR(SYSUTCDATETIME())+1,1,1)
group by
       YEAR(E.EnrolledAtUtc),
       MONTH(E.EnrolledAtUtc),
       DATENAME(MONTH,E.EnrolledAtUtc)

HAVING COUNT(*) >= 20

ORDER BY
    [Year] ASC,
    [Month#] ASC;
--------------------Task-15--------------------
SELECT
    C.Code AS Code,
    C.Title AS Course,
    CONCAT(
        CAST(C.Price AS DECIMAL(12,2)),
        ' EGP'
    ) AS Price
FROM [academic].[Courses] AS C
WHERE C.IsActive = 1 AND Price >(
            SELECT AVG(Price)
            FROM [academic].[Courses] AS C2
            WHERE C2.IsActive = 1

            )

ORDER BY
    C.Price DESC,
    C.Code ASC;

--------------------Task-16--------------------

  SELECT
    C1.Code AS Code,
    C1.Title AS Course,
    C1.CreditHours AS CreditHours,
    CAST(C1.Price AS DECIMAL(12,2)) AS Price
   FROM [academic].[Courses] AS C1
   WHERE C1.IsActive=1 
   AND C1.[CreditHours] IN(
              SELECT DISTINCT TOP (2) [CreditHours]
              FROM [academic].[Courses] AS C2
              WHERE C2.IsActive=1
              ORDER BY
              C2.CreditHours DESC)
  ORDER BY
    C1.CreditHours DESC,
    C1.Price DESC,
    C1.Code ASC;

--------------------Task-17--------------------
SELECT
    C.Code AS Code,
    C.Title AS Course,
    C.CreditHours AS [CreditHours],
    CAST(C.Price AS DECIMAL(12,2)) AS Price
FROM academic.Courses AS C
WHERE C.IsActive=1
AND Price=(
        SELECT MAX( C2.Price)
        FROM academic.Courses AS C2
        WHERE C2.IsActive=1
        AND C2.Price<(
                    SELECT MAX(C3.Price)
                    FROM academic.Courses AS C3 
                    WHERE C3.IsActive=1
        
                     )
)
ORDER BY
    C.CreditHours DESC,
    C.Title ASC,
    C.Code ASC;

--------------------Task-18--------------------

-- Task 18 - Each Department's Flagship

SELECT
    d.Name AS Department,
    c.Code AS Code,
    c.Title AS Course,
    CAST(c.Price AS DECIMAL(12,2)) AS Price
FROM academic.Courses AS c
INNER JOIN academic.Departments AS d
    ON c.DepartmentId = d.Id
WHERE c.IsActive = 1
  AND c.Price =
  (
      SELECT MAX(c2.Price)
      FROM academic.Courses AS c2
      WHERE c2.DepartmentId = c.DepartmentId
        AND c2.IsActive = 1
  )
ORDER BY
    d.Name ASC,
    c.Title ASC,
    c.Code ASC;

    
    --   SELECT C.Code ,P.DepartmentId,P.MaxPrice
    ----     FROM academic.Courses AS C
    --     INNER JOIN(
    --     SELECT MAX(C2.Price) AS MaxPrice ,C2.DepartmentId
    --                    FROM academic.Courses AS C2
    --                    where  c2.IsActive = 1
    --                    GROUP BY C2.DepartmentId  ) AS P
    --    ON C.DepartmentId =P.DepartmentId
    --    WHERE C.Price=P.MaxPrice AND c.IsActive = 1
    --ORDER BY
    --c.Title ASC,
    --c.Code ASC;

--------------------Task-19--------------------
SELECT
    d.Name AS Department,
    COUNT(*) AS GradedCourses,
    CAST(AVG(co.CourseAverage) AS DECIMAL(10,2))
        AS DepartmentAverage

FROM academic.Departments AS d

INNER JOIN
(
    SELECT
        c.Id AS CourseId,
        c.DepartmentId,
        AVG(e.FinalScore) AS CourseAverage

    FROM delivery.Enrollments AS e

    INNER JOIN delivery.Sections AS s
        ON e.SectionId = s.Id

    INNER JOIN academic.Courses AS c
        ON c.Id = s.CourseId

    WHERE e.FinalScore IS NOT NULL

    GROUP BY
        c.Id,
        c.DepartmentId

) AS co
    ON d.Id = co.DepartmentId

GROUP BY
    d.Id,
    d.Name

ORDER BY
    DepartmentAverage DESC,
    d.Name ASC;

--------------------Task-20--------------------

 ----QUERY A-----
 SET STATISTICS IO ON;
 SET STATISTICS TIME ON;

SELECT DISTINCT
    s.Id,
    s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;

SET STATISTICS IO OFF
SET STATISTICS TIME OFF

----DUERY B------

 SET STATISTICS IO ON;
 SET STATISTICS TIME ON;
SELECT
    s.Id,
    s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS
(
SELECT 1
FROM delivery.Enrollments AS e
WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;

SET STATISTICS IO OFF
SET STATISTICS TIME OFF

---------
SELECT DISTINCT s.Id, s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
    ON e.StudentId = s.Id

EXCEPT

SELECT s.Id, s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS
(
    SELECT 1
    FROM delivery.Enrollments AS e
    WHERE e.StudentId = s.Id
);


--------------

-- Rows in A but not in B



SELECT s.Id, s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS
(
    SELECT 1
    FROM delivery.Enrollments AS e
    WHERE e.StudentId = s.Id
)
EXCEPT

SELECT DISTINCT s.Id, s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
    ON e.StudentId = s.Id