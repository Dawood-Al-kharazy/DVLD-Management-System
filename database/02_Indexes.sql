/*=============================================================================
  Project : DVLD Management System
  File    : 02_Indexes.sql
  Target  : Microsoft SQL Server 2022 (Express supported)

  PURPOSE
  -------
  Creates the additional nonclustered and filtered indexes defined in
  docs/03-database-architecture.md.

  PREREQUISITE
  ------------
  Run 01_CreateTables.sql successfully against the [DVLD] database first.

  IMPORTANT
  ---------
  - PRIMARY KEY constraints already created the table's clustered indexes.
  - UNIQUE constraints already created unique indexes for their columns.
    Therefore, this script deliberately does NOT recreate the unique indexes
    for Persons.NationalNo, Users.UserName, or other existing PK/UNIQUE keys.
  - These indexes support identified searches, lists, joins, and uniqueness
    rules. They must still be evaluated with representative data and actual
    execution plans before production use.
  - This is an initial-build script, not a migration or rerun script.
=============================================================================*/

USE [DVLD];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

-- Guard 1: prevent running against the wrong database.
IF DB_NAME() <> N'DVLD'
BEGIN
    THROW 52000, 'Wrong database context. Run this script in the DVLD database.', 1;
END;

-- Guard 2: ensure the prerequisite table-creation script has completed.
IF OBJECT_ID(N'dbo.Applications', N'U') IS NULL
   OR OBJECT_ID(N'dbo.TestAppointments', N'U') IS NULL
   OR OBJECT_ID(N'dbo.Licenses', N'U') IS NULL
   OR OBJECT_ID(N'dbo.Payments', N'U') IS NULL
   OR OBJECT_ID(N'dbo.AuditLogs', N'U') IS NULL
BEGIN
    THROW 52001, 'Required DVLD tables are missing. Run 01_CreateTables.sql first.', 1;
END;

-- Guard 3: this script is intended to be executed once on the initial schema.
IF EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE name IN
    (
        N'IX_Applications_Applicant_Date',
        N'IX_Applications_Status_Date',
        N'IX_LicenseServiceApplications_TargetLicense',
        N'IX_RetakeTestApplications_PreviousTest',
        N'IX_ApplicantDocuments_Application_Type_Date',
        N'IX_TestAppointments_Application_Type_Date',
        N'UX_TestAppointments_OneUnlocked',
        N'IX_TestAppointments_Date_Type',
        N'UX_TestAppointments_RetakeRequest',
        N'UX_Licenses_Active_Driver_Class',
        N'IX_Licenses_Driver_Class_Expiry',
        N'UX_InternationalLicenses_OneActive',
        N'IX_InternationalLicenses_LocalLicense',
        N'UX_DetainedLicenses_OneOpenDetention',
        N'UX_DetainedLicenses_ReleaseApplication',
        N'IX_DetainedLicenses_Open_Date',
        N'UX_Payments_OneApplicationPaymentPerType',
        N'UX_Payments_OnePaymentPerAppointment',
        N'IX_Payments_Application_Date',
        N'IX_Payments_TestAppointment_Date',
        N'IX_Payments_Date_Receiver',
        N'IX_AuditLogs_Entity_Record_Date',
        N'IX_AuditLogs_Actor_Date'
    )
)
BEGIN
    THROW 52002, 'At least one planned index already exists. Review the database before rerunning this initial-build script.', 1;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    /*=========================================================================
      1. APPLICATION SEARCH AND LIST SCREENS
    =========================================================================*/

    -- Person-specific application history, newest first.
    CREATE NONCLUSTERED INDEX IX_Applications_Applicant_Date
    ON dbo.Applications (ApplicantPersonID, ApplicationDateUtc DESC)
    INCLUDE (ApplicationTypeID, ApplicationStatus);

    -- Application queues filtered by status and sorted by date.
    CREATE NONCLUSTERED INDEX IX_Applications_Status_Date
    ON dbo.Applications (ApplicationStatus, ApplicationDateUtc DESC)
    INCLUDE (ApplicationTypeID, ApplicantPersonID);

    /*=========================================================================
      2. SERVICE APPLICATIONS, RETAKES, AND DOCUMENTS
    =========================================================================*/

    -- Find all renewals/replacements that targeted a particular license.
    CREATE NONCLUSTERED INDEX IX_LicenseServiceApplications_TargetLicense
    ON dbo.LicenseServiceApplications (TargetLicenseID, ApplicationID);

    -- Find retake requests that originate from a failed test.
    CREATE NONCLUSTERED INDEX IX_RetakeTestApplications_PreviousTest
    ON dbo.RetakeTestApplications (PreviousTestID);

    -- Retrieve a request's uploaded documents by type and upload time.
    CREATE NONCLUSTERED INDEX IX_ApplicantDocuments_Application_Type_Date
    ON dbo.ApplicantDocuments (ApplicationID, DocumentType, UploadedAtUtc DESC);

    /*=========================================================================
      3. TEST APPOINTMENTS AND RESULTS
    =========================================================================*/

    -- Appointment history for one application and test type.
    CREATE NONCLUSTERED INDEX IX_TestAppointments_Application_Type_Date
    ON dbo.TestAppointments (ApplicationID, TestTypeID, AppointmentDateUtc DESC)
    INCLUDE (IsLocked);

    -- Enforce at most one unlocked appointment for each application/test type.
    CREATE UNIQUE NONCLUSTERED INDEX UX_TestAppointments_OneUnlocked
    ON dbo.TestAppointments (ApplicationID, TestTypeID)
    WHERE IsLocked = 0;

    -- Daily appointment schedule by date and test type.
    CREATE NONCLUSTERED INDEX IX_TestAppointments_Date_Type
    ON dbo.TestAppointments (AppointmentDateUtc, TestTypeID)
    INCLUDE (ApplicationID, IsLocked);

    -- A retake request can fund at most one appointment in the current scope.
    CREATE UNIQUE NONCLUSTERED INDEX UX_TestAppointments_RetakeRequest
    ON dbo.TestAppointments (RetakeTestApplicationID)
    WHERE RetakeTestApplicationID IS NOT NULL;

    /*=========================================================================
      4. LOCAL AND INTERNATIONAL LICENSES
    =========================================================================*/

    -- One current (not superseded/cancelled) local license per driver/class.
    CREATE UNIQUE NONCLUSTERED INDEX UX_Licenses_Active_Driver_Class
    ON dbo.Licenses (DriverID, LicenseClassID)
    WHERE IsActive = 1;

    -- Driver's license history and expiry checks by class.
    CREATE NONCLUSTERED INDEX IX_Licenses_Driver_Class_Expiry
    ON dbo.Licenses (DriverID, LicenseClassID, ExpirationDate)
    INCLUDE (LicenseNumber, IsActive);

    -- At most one active international license per driver.
    CREATE UNIQUE NONCLUSTERED INDEX UX_InternationalLicenses_OneActive
    ON dbo.InternationalLicenses (DriverID)
    WHERE IsActive = 1;

    -- Browse international permits issued using a specific local license.
    CREATE NONCLUSTERED INDEX IX_InternationalLicenses_LocalLicense
    ON dbo.InternationalLicenses (IssuedUsingLocalLicenseID);

    /*=========================================================================
      5. DETENTIONS AND RELEASES
    =========================================================================*/

    -- A local license can have only one currently open detention.
    CREATE UNIQUE NONCLUSTERED INDEX UX_DetainedLicenses_OneOpenDetention
    ON dbo.DetainedLicenses (LicenseID)
    WHERE IsReleased = 0;

    -- A release application can close at most one detention record.
    CREATE UNIQUE NONCLUSTERED INDEX UX_DetainedLicenses_ReleaseApplication
    ON dbo.DetainedLicenses (ReleaseApplicationID)
    WHERE ReleaseApplicationID IS NOT NULL;

    -- Active detention list, newest detention first.
    CREATE NONCLUSTERED INDEX IX_DetainedLicenses_Open_Date
    ON dbo.DetainedLicenses (DetainDate DESC)
    INCLUDE (LicenseID, FineFees)
    WHERE IsReleased = 0;

    /*=========================================================================
      6. PAYMENTS
    =========================================================================*/

    -- One payment of each application-level type per application.
    -- The current design does not support installments or duplicate payments
    -- of the same type for a single application.
    CREATE UNIQUE NONCLUSTERED INDEX UX_Payments_OneApplicationPaymentPerType
    ON dbo.Payments (ApplicationID, PaymentType)
    WHERE ApplicationID IS NOT NULL;

    -- At most one test-fee payment for each test appointment.
    CREATE UNIQUE NONCLUSTERED INDEX UX_Payments_OnePaymentPerAppointment
    ON dbo.Payments (TestAppointmentID)
    WHERE TestAppointmentID IS NOT NULL;

    -- Payment history for one application, newest first.
    CREATE NONCLUSTERED INDEX IX_Payments_Application_Date
    ON dbo.Payments (ApplicationID, PaidAtUtc DESC)
    INCLUDE (PaymentType, Amount, ReceivedByUserID)
    WHERE ApplicationID IS NOT NULL;

    -- Payment details for a particular test appointment.
    CREATE NONCLUSTERED INDEX IX_Payments_TestAppointment_Date
    ON dbo.Payments (TestAppointmentID, PaidAtUtc DESC)
    INCLUDE (Amount, ReceivedByUserID)
    WHERE TestAppointmentID IS NOT NULL;

    -- Cash/revenue report by date range and receiving employee.
    CREATE NONCLUSTERED INDEX IX_Payments_Date_Receiver
    ON dbo.Payments (PaidAtUtc DESC, ReceivedByUserID)
    INCLUDE (PaymentType, Amount);

    /*=========================================================================
      7. AUDIT LOGS
    =========================================================================*/

    -- Timeline of changes for a particular entity record.
    CREATE NONCLUSTERED INDEX IX_AuditLogs_Entity_Record_Date
    ON dbo.AuditLogs (EntityName, RecordKey, OccurredAtUtc DESC);

    -- Audit activity performed by a particular user, newest first.
    CREATE NONCLUSTERED INDEX IX_AuditLogs_Actor_Date
    ON dbo.AuditLogs (ActorUserID, OccurredAtUtc DESC);

    COMMIT TRANSACTION;

    PRINT '02_Indexes.sql completed successfully. The 23 planned additional indexes were created.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO
