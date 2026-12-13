/*
    DVLD Management System
    Script: 03_Views.sql
    Target: Microsoft SQL Server 2022 Express

    Purpose:
      Create or update the six read-only views approved in
      docs/03-database-architecture.md (Section 10).

    Prerequisites:
      - Database [DVLD] exists and is the intended development database.
      - 01_CreateTables.sql has completed successfully.
      - 02_Indexes.sql has completed successfully.

    Notes:
      - Views centralize reusable SELECT logic; they do not store result rows.
      - No SELECT * is used.
      - No ORDER BY is placed inside a view. Consumers decide the ordering.
      - Authorization remains the responsibility of BLL and SQL Server permissions.
*/

USE [DVLD];
GO

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

/* ================================================================
   1. Application list
   Includes all payments belonging to an application, including
   TestFee payments linked indirectly through TestAppointments.
   ================================================================ */
CREATE OR ALTER VIEW dbo.vw_ApplicationList
AS
    SELECT
        a.ApplicationID,
        a.ApplicationDateUtc,
        a.ApplicationTypeID,
        atp.ApplicationTypeTitle,
        a.ApplicationStatus,
        a.LastStatusDateUtc,
        a.ApplicantPersonID,
        p.NationalNo,
        CONCAT_WS(N' ', p.FirstName, p.SecondName, NULLIF(p.ThirdName, N''), p.LastName) AS ApplicantFullName,
        COALESCE(pt.TotalPaidAmount, CONVERT(DECIMAL(38, 2), 0)) AS TotalPaidAmount,
        COALESCE(pt.PaymentCount, CONVERT(BIGINT, 0)) AS PaymentCount
    FROM dbo.Applications AS a
    INNER JOIN dbo.Persons AS p
        ON p.PersonID = a.ApplicantPersonID
    INNER JOIN dbo.ApplicationTypes AS atp
        ON atp.ApplicationTypeID = a.ApplicationTypeID
    LEFT JOIN
    (
        SELECT
            COALESCE(pay.ApplicationID, ta.ApplicationID) AS ApplicationID,
            SUM(pay.Amount) AS TotalPaidAmount,
            COUNT_BIG(*) AS PaymentCount
        FROM dbo.Payments AS pay
        LEFT JOIN dbo.TestAppointments AS ta
            ON ta.TestAppointmentID = pay.TestAppointmentID
        GROUP BY COALESCE(pay.ApplicationID, ta.ApplicationID)
    ) AS pt
        ON pt.ApplicationID = a.ApplicationID;
GO

/* ================================================================
   2. Test appointment details
   One row per appointment; test outcome columns remain NULL until
   a result is recorded. Retake source is exposed when applicable.
   ================================================================ */
CREATE OR ALTER VIEW dbo.vw_TestAppointmentDetails
AS
    SELECT
        ta.TestAppointmentID,
        ta.ApplicationID,
        ta.TestTypeID,
        tt.TestTypeTitle,
        ta.AppointmentDateUtc,
        ta.IsLocked,
        ta.RetakeTestApplicationID,
        rta.PreviousTestID,
        a.ApplicantPersonID,
        p.NationalNo,
        CONCAT_WS(N' ', p.FirstName, p.SecondName, NULLIF(p.ThirdName, N''), p.LastName) AS ApplicantFullName,
        t.TestID,
        t.TestResult,
        t.Score,
        t.Notes AS TestNotes,
        t.TestedAtUtc
    FROM dbo.TestAppointments AS ta
    INNER JOIN dbo.Applications AS a
        ON a.ApplicationID = ta.ApplicationID
    INNER JOIN dbo.Persons AS p
        ON p.PersonID = a.ApplicantPersonID
    INNER JOIN dbo.TestTypes AS tt
        ON tt.TestTypeID = ta.TestTypeID
    LEFT JOIN dbo.RetakeTestApplications AS rta
        ON rta.ApplicationID = ta.RetakeTestApplicationID
    LEFT JOIN dbo.Tests AS t
        ON t.TestAppointmentID = ta.TestAppointmentID;
GO

/* ================================================================
   3. Driver license history
   Lists the current and historical local licenses for each driver.
   ================================================================ */
CREATE OR ALTER VIEW dbo.vw_DriverLicenseHistory
AS
    SELECT
        d.DriverID,
        p.PersonID,
        p.NationalNo,
        CONCAT_WS(N' ', p.FirstName, p.SecondName, NULLIF(p.ThirdName, N''), p.LastName) AS DriverFullName,
        l.LicenseID,
        l.LicenseNumber,
        l.ApplicationID,
        l.LicenseClassID,
        lc.ClassName AS LicenseClassName,
        l.IssueDate,
        l.ExpirationDate,
        l.IsActive,
        l.CreatedAtUtc
    FROM dbo.Drivers AS d
    INNER JOIN dbo.Persons AS p
        ON p.PersonID = d.PersonID
    INNER JOIN dbo.Licenses AS l
        ON l.DriverID = d.DriverID
    INNER JOIN dbo.LicenseClasses AS lc
        ON lc.LicenseClassID = l.LicenseClassID;
GO

/* ================================================================
   4. Active detentions
   Only detention records that have not been released are returned.
   ================================================================ */
CREATE OR ALTER VIEW dbo.vw_ActiveDetentions
AS
    SELECT
        dl.DetainID,
        dl.LicenseID,
        l.LicenseNumber,
        l.LicenseClassID,
        lc.ClassName AS LicenseClassName,
        d.DriverID,
        p.PersonID,
        p.NationalNo,
        CONCAT_WS(N' ', p.FirstName, p.SecondName, NULLIF(p.ThirdName, N''), p.LastName) AS DriverFullName,
        dl.DetainDate,
        dl.FineFees,
        dl.DetainReason,
        dl.CreatedByUserID
    FROM dbo.DetainedLicenses AS dl
    INNER JOIN dbo.Licenses AS l
        ON l.LicenseID = dl.LicenseID
    INNER JOIN dbo.LicenseClasses AS lc
        ON lc.LicenseClassID = l.LicenseClassID
    INNER JOIN dbo.Drivers AS d
        ON d.DriverID = l.DriverID
    INNER JOIN dbo.Persons AS p
        ON p.PersonID = d.PersonID
    WHERE dl.IsReleased = 0;
GO

/* ================================================================
   5. International license details
   Shows the international license and the local license used to
   qualify for its issuance.
   ================================================================ */
CREATE OR ALTER VIEW dbo.vw_InternationalLicenseDetails
AS
    SELECT
        il.InternationalLicenseID,
        il.InternationalLicenseNumber,
        il.ApplicationID,
        il.DriverID,
        p.PersonID,
        p.NationalNo,
        CONCAT_WS(N' ', p.FirstName, p.SecondName, NULLIF(p.ThirdName, N''), p.LastName) AS DriverFullName,
        il.IssuedUsingLocalLicenseID,
        localLicense.LicenseNumber AS SourceLocalLicenseNumber,
        localLicense.LicenseClassID AS SourceLicenseClassID,
        sourceClass.ClassName AS SourceLicenseClassName,
        il.IssueDate,
        il.ExpirationDate,
        il.IsActive,
        il.CreatedAtUtc
    FROM dbo.InternationalLicenses AS il
    INNER JOIN dbo.Drivers AS d
        ON d.DriverID = il.DriverID
    INNER JOIN dbo.Persons AS p
        ON p.PersonID = d.PersonID
    INNER JOIN dbo.Licenses AS localLicense
        ON localLicense.LicenseID = il.IssuedUsingLocalLicenseID
    INNER JOIN dbo.LicenseClasses AS sourceClass
        ON sourceClass.LicenseClassID = localLicense.LicenseClassID;
GO

/* ================================================================
   6. Payment history
   Resolves the related application for TestFee payments through
   TestAppointments, and exposes the receiving employee and applicant.
   ================================================================ */
CREATE OR ALTER VIEW dbo.vw_PaymentHistory
AS
    SELECT
        pay.PaymentID,
        COALESCE(pay.ApplicationID, ta.ApplicationID) AS RelatedApplicationID,
        pay.TestAppointmentID,
        pay.PaymentType,
        pay.Amount,
        pay.PaidAtUtc,
        pay.PaymentReference,
        pay.ReceivedByUserID,
        receiverPerson.PersonID AS ReceiverPersonID,
        CONCAT_WS(N' ', receiverPerson.FirstName, receiverPerson.SecondName,
                  NULLIF(receiverPerson.ThirdName, N''), receiverPerson.LastName) AS ReceivedByFullName,
        app.ApplicantPersonID,
        applicant.NationalNo AS ApplicantNationalNo,
        CONCAT_WS(N' ', applicant.FirstName, applicant.SecondName,
                  NULLIF(applicant.ThirdName, N''), applicant.LastName) AS ApplicantFullName
    FROM dbo.Payments AS pay
    LEFT JOIN dbo.TestAppointments AS ta
        ON ta.TestAppointmentID = pay.TestAppointmentID
    INNER JOIN dbo.Applications AS app
        ON app.ApplicationID = COALESCE(pay.ApplicationID, ta.ApplicationID)
    INNER JOIN dbo.Persons AS applicant
        ON applicant.PersonID = app.ApplicantPersonID
    INNER JOIN dbo.Users AS receiver
        ON receiver.UserID = pay.ReceivedByUserID
    INNER JOIN dbo.Persons AS receiverPerson
        ON receiverPerson.PersonID = receiver.PersonID;
GO

/* ================================================================
   Post-deployment verification
   Confirms that all six expected views exist in the current database.
   ================================================================ */
SELECT
    v.name AS ViewName,
    SCHEMA_NAME(v.schema_id) AS SchemaName
FROM sys.views AS v
WHERE v.name IN
(
    N'vw_ApplicationList',
    N'vw_TestAppointmentDetails',
    N'vw_DriverLicenseHistory',
    N'vw_ActiveDetentions',
    N'vw_InternationalLicenseDetails',
    N'vw_PaymentHistory'
)
ORDER BY v.name;
GO
