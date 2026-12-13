/*=============================================================================
  Project : DVLD Management System
  File    : 01_CreateTables.sql
  Target  : Microsoft SQL Server 2022 (Express supported)

  PURPOSE
  -------
  Creates the 21 relational tables and their declarative integrity rules:
  PRIMARY KEY, FOREIGN KEY, UNIQUE, CHECK, and DEFAULT constraints.

  PREREQUISITE
  ------------
  1. Create an empty database named [DVLD] in SQL Server Management Studio.
  2. Run this script against that empty database.

  SCOPE
  -----
  This script does NOT create indexes from the indexing plan, SQL Views, or
  reference/seed data. Those belong to scripts 02, 03, and 04 respectively.

  SAFETY
  ------
  - Designed for a clean, empty [DVLD] database; it intentionally refuses to
    run if user tables already exist in dbo.
  - All DDL is wrapped in one transaction. A failure rolls back this script's
    table and constraint creation.
  - No tables or data are dropped.
=============================================================================*/

USE [DVLD];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

-- Guard 1: prevent accidentally creating objects in the wrong database.
IF DB_NAME() <> N'DVLD'
BEGIN
    THROW 51000, 'Wrong database context. Run this script in the DVLD database.', 1;
END;

-- Guard 2: this is an initial-build script, not a migration or rerun script.
IF EXISTS
(
    SELECT 1
    FROM sys.tables
    WHERE schema_id = SCHEMA_ID(N'dbo')
)
BEGIN
    THROW 51001, 'The dbo schema is not empty. Use a clean DVLD database for this initial-build script.', 1;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    /*=========================================================================
      1. CONFIGURATION AND LOOKUP TABLES
      These small tables define system options and reference values.
    =========================================================================*/

    CREATE TABLE dbo.Countries
    (
        CountryID   SMALLINT IDENTITY(1,1) NOT NULL,
        CountryName NVARCHAR(60) NOT NULL,

        CONSTRAINT PK_Countries
            PRIMARY KEY CLUSTERED (CountryID),

        CONSTRAINT UQ_Countries_CountryName
            UNIQUE (CountryName)
    );

    CREATE TABLE dbo.ApplicationTypes
    (
        ApplicationTypeID    TINYINT NOT NULL,
        ApplicationTypeTitle NVARCHAR(100) NOT NULL,
        ApplicationFee       DECIMAL(9,2) NOT NULL,
        ServiceFee           DECIMAL(9,2) NULL,

        CONSTRAINT PK_ApplicationTypes
            PRIMARY KEY CLUSTERED (ApplicationTypeID),

        CONSTRAINT UQ_ApplicationTypes_Title
            UNIQUE (ApplicationTypeTitle),

        CONSTRAINT CK_ApplicationTypes_ApplicationFee
            CHECK (ApplicationFee >= 0),

        CONSTRAINT CK_ApplicationTypes_ServiceFee
            CHECK (ServiceFee IS NULL OR ServiceFee >= 0)
    );

    CREATE TABLE dbo.LicenseClasses
    (
        LicenseClassID       TINYINT NOT NULL,
        ClassName            NVARCHAR(50) NOT NULL,
        ClassDescription     NVARCHAR(250) NOT NULL,
        MinimumAllowedAge    TINYINT NOT NULL,
        DefaultValidityLength TINYINT NOT NULL,
        ClassFees            DECIMAL(9,2) NOT NULL,

        CONSTRAINT PK_LicenseClasses
            PRIMARY KEY CLUSTERED (LicenseClassID),

        CONSTRAINT UQ_LicenseClasses_ClassName
            UNIQUE (ClassName),

        CONSTRAINT CK_LicenseClasses_MinimumAllowedAge
            CHECK (MinimumAllowedAge BETWEEN 16 AND 100),

        CONSTRAINT CK_LicenseClasses_DefaultValidityLength
            CHECK (DefaultValidityLength > 0),

        CONSTRAINT CK_LicenseClasses_ClassFees
            CHECK (ClassFees >= 0)
    );

    CREATE TABLE dbo.TestTypes
    (
        TestTypeID          TINYINT NOT NULL,
        TestTypeTitle       NVARCHAR(50) NOT NULL,
        TestTypeDescription NVARCHAR(250) NULL,

        CONSTRAINT PK_TestTypes
            PRIMARY KEY CLUSTERED (TestTypeID),

        CONSTRAINT UQ_TestTypes_TestTypeTitle
            UNIQUE (TestTypeTitle)
    );

    CREATE TABLE dbo.LicenseClassTestFees
    (
        LicenseClassID TINYINT NOT NULL,
        TestTypeID     TINYINT NOT NULL,
        TestFee        DECIMAL(9,2) NOT NULL,

        CONSTRAINT PK_LicenseClassTestFees
            PRIMARY KEY CLUSTERED (LicenseClassID, TestTypeID),

        CONSTRAINT FK_LicenseClassTestFees_LicenseClasses
            FOREIGN KEY (LicenseClassID)
            REFERENCES dbo.LicenseClasses (LicenseClassID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_LicenseClassTestFees_TestTypes
            FOREIGN KEY (TestTypeID)
            REFERENCES dbo.TestTypes (TestTypeID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT CK_LicenseClassTestFees_TestFee
            CHECK (TestFee >= 0)
    );

    CREATE TABLE dbo.SystemSettings
    (
        SettingID TINYINT NOT NULL,
        DefaultInternationalLicenseValidityYears TINYINT NOT NULL,

        CONSTRAINT PK_SystemSettings
            PRIMARY KEY CLUSTERED (SettingID),

        CONSTRAINT CK_SystemSettings_SingleRow
            CHECK (SettingID = 1),

        CONSTRAINT CK_SystemSettings_InternationalValidity
            CHECK (DefaultInternationalLicenseValidityYears > 0)
    );

    /*=========================================================================
      2. PEOPLE, USERS, AND DRIVERS
      Persons and Users have a circular reference for CreatedByUserID.
      The Persons -> Users FK is added after both tables exist (see section 7).
    =========================================================================*/

    CREATE TABLE dbo.Persons
    (
        PersonID             INT IDENTITY(1,1) NOT NULL,
        NationalNo           VARCHAR(20) NOT NULL,
        FirstName            NVARCHAR(30) NOT NULL,
        SecondName           NVARCHAR(30) NOT NULL,
        ThirdName            NVARCHAR(30) NULL,
        LastName             NVARCHAR(30) NOT NULL,
        DateOfBirth          DATE NOT NULL,
        Gender               TINYINT NOT NULL,
        Address              NVARCHAR(250) NOT NULL,
        Phone                VARCHAR(20) NOT NULL,
        Email                VARCHAR(254) NULL,
        NationalityCountryID SMALLINT NOT NULL,
        ImagePath            NVARCHAR(260) NULL,
        CreatedByUserID      INT NULL,
        CreatedAtUtc         DATETIME2(0) NOT NULL
            CONSTRAINT DF_Persons_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),

        CONSTRAINT PK_Persons
            PRIMARY KEY CLUSTERED (PersonID),

        CONSTRAINT UQ_Persons_NationalNo
            UNIQUE (NationalNo),

        CONSTRAINT FK_Persons_Countries
            FOREIGN KEY (NationalityCountryID)
            REFERENCES dbo.Countries (CountryID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT CK_Persons_Gender
            CHECK (Gender IN (0, 1))
    );

    CREATE TABLE dbo.Users
    (
        UserID          INT IDENTITY(1,1) NOT NULL,
        PersonID        INT NOT NULL,
        UserName        VARCHAR(30) NOT NULL,
        PasswordHash    VARCHAR(255) NOT NULL,
        Permissions     INT NOT NULL
            CONSTRAINT DF_Users_Permissions DEFAULT (0),
        IsActive        BIT NOT NULL
            CONSTRAINT DF_Users_IsActive DEFAULT (1),
        CreatedByUserID INT NULL,
        CreatedAtUtc    DATETIME2(0) NOT NULL
            CONSTRAINT DF_Users_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),

        CONSTRAINT PK_Users
            PRIMARY KEY CLUSTERED (UserID),

        CONSTRAINT UQ_Users_PersonID
            UNIQUE (PersonID),

        CONSTRAINT UQ_Users_UserName
            UNIQUE (UserName),

        CONSTRAINT FK_Users_Persons
            FOREIGN KEY (PersonID)
            REFERENCES dbo.Persons (PersonID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_Users_CreatedByUser
            FOREIGN KEY (CreatedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION
    );

    CREATE TABLE dbo.Drivers
    (
        DriverID        INT IDENTITY(1,1) NOT NULL,
        PersonID        INT NOT NULL,
        CreatedByUserID INT NOT NULL,
        CreatedAtUtc    DATETIME2(0) NOT NULL
            CONSTRAINT DF_Drivers_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),

        CONSTRAINT PK_Drivers
            PRIMARY KEY CLUSTERED (DriverID),

        CONSTRAINT UQ_Drivers_PersonID
            UNIQUE (PersonID),

        CONSTRAINT FK_Drivers_Persons
            FOREIGN KEY (PersonID)
            REFERENCES dbo.Persons (PersonID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_Drivers_Users_CreatedBy
            FOREIGN KEY (CreatedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION
    );

    /*=========================================================================
      3. APPLICATIONS AND SERVICE-SPECIFIC DETAILS
    =========================================================================*/

    CREATE TABLE dbo.Applications
    (
        ApplicationID     INT IDENTITY(1,1) NOT NULL,
        ApplicantPersonID INT NOT NULL,
        ApplicationDateUtc DATETIME2(0) NOT NULL
            CONSTRAINT DF_Applications_ApplicationDateUtc DEFAULT (SYSUTCDATETIME()),
        ApplicationTypeID TINYINT NOT NULL,
        ApplicationStatus TINYINT NOT NULL,
        LastStatusDateUtc DATETIME2(0) NOT NULL,
        CreatedByUserID   INT NOT NULL,

        CONSTRAINT PK_Applications
            PRIMARY KEY CLUSTERED (ApplicationID),

        CONSTRAINT FK_Applications_Persons
            FOREIGN KEY (ApplicantPersonID)
            REFERENCES dbo.Persons (PersonID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_Applications_ApplicationTypes
            FOREIGN KEY (ApplicationTypeID)
            REFERENCES dbo.ApplicationTypes (ApplicationTypeID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_Applications_Users_CreatedBy
            FOREIGN KEY (CreatedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT CK_Applications_ApplicationStatus
            CHECK (ApplicationStatus IN (1, 2, 3))
    );

    CREATE TABLE dbo.LocalDrivingLicenseApplications
    (
        ApplicationID INT NOT NULL,
        LicenseClassID TINYINT NOT NULL,

        CONSTRAINT PK_LocalDrivingLicenseApplications
            PRIMARY KEY CLUSTERED (ApplicationID),

        CONSTRAINT FK_LocalDrivingLicenseApplications_Applications
            FOREIGN KEY (ApplicationID)
            REFERENCES dbo.Applications (ApplicationID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_LocalDrivingLicenseApplications_LicenseClasses
            FOREIGN KEY (LicenseClassID)
            REFERENCES dbo.LicenseClasses (LicenseClassID)
            ON DELETE NO ACTION ON UPDATE NO ACTION
    );

    /*=========================================================================
      4. APPOINTMENTS AND TEST RESULTS
      The RetakeTestApplications relationship is added after both related
      tables exist, avoiding a circular creation dependency.
    =========================================================================*/

    CREATE TABLE dbo.TestAppointments
    (
        TestAppointmentID  INT IDENTITY(1,1) NOT NULL,
        ApplicationID      INT NOT NULL,
        TestTypeID         TINYINT NOT NULL,
        AppointmentDateUtc DATETIME2(0) NOT NULL,
        CreatedByUserID    INT NOT NULL,
        IsLocked            BIT NOT NULL
            CONSTRAINT DF_TestAppointments_IsLocked DEFAULT (0),
        RetakeTestApplicationID INT NULL,

        CONSTRAINT PK_TestAppointments
            PRIMARY KEY CLUSTERED (TestAppointmentID),

        CONSTRAINT FK_TestAppointments_Applications
            FOREIGN KEY (ApplicationID)
            REFERENCES dbo.Applications (ApplicationID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_TestAppointments_TestTypes
            FOREIGN KEY (TestTypeID)
            REFERENCES dbo.TestTypes (TestTypeID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_TestAppointments_Users_CreatedBy
            FOREIGN KEY (CreatedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION
    );

    CREATE TABLE dbo.Tests
    (
        TestID           INT IDENTITY(1,1) NOT NULL,
        TestAppointmentID INT NOT NULL,
        TestResult       BIT NOT NULL,
        Score            TINYINT NULL,
        Notes            NVARCHAR(500) NULL,
        TestedAtUtc      DATETIME2(0) NOT NULL,
        CreatedByUserID  INT NOT NULL,

        CONSTRAINT PK_Tests
            PRIMARY KEY CLUSTERED (TestID),

        CONSTRAINT UQ_Tests_TestAppointmentID
            UNIQUE (TestAppointmentID),

        CONSTRAINT FK_Tests_TestAppointments
            FOREIGN KEY (TestAppointmentID)
            REFERENCES dbo.TestAppointments (TestAppointmentID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_Tests_Users_CreatedBy
            FOREIGN KEY (CreatedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT CK_Tests_Score
            CHECK (Score IS NULL OR Score BETWEEN 0 AND 100)
    );

    CREATE TABLE dbo.RetakeTestApplications
    (
        ApplicationID INT NOT NULL,
        PreviousTestID INT NOT NULL,

        CONSTRAINT PK_RetakeTestApplications
            PRIMARY KEY CLUSTERED (ApplicationID),

        CONSTRAINT FK_RetakeTestApplications_Applications
            FOREIGN KEY (ApplicationID)
            REFERENCES dbo.Applications (ApplicationID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_RetakeTestApplications_PreviousTest
            FOREIGN KEY (PreviousTestID)
            REFERENCES dbo.Tests (TestID)
            ON DELETE NO ACTION ON UPDATE NO ACTION
    );

    CREATE TABLE dbo.ApplicantDocuments
    (
        DocumentID      INT IDENTITY(1,1) NOT NULL,
        ApplicationID   INT NOT NULL,
        DocumentType    TINYINT NOT NULL,
        FilePath        NVARCHAR(260) NOT NULL,
        UploadedByUserID INT NOT NULL,
        UploadedAtUtc   DATETIME2(0) NOT NULL
            CONSTRAINT DF_ApplicantDocuments_UploadedAtUtc DEFAULT (SYSUTCDATETIME()),
        VerifiedByUserID INT NULL,
        VerifiedAtUtc   DATETIME2(0) NULL,

        CONSTRAINT PK_ApplicantDocuments
            PRIMARY KEY CLUSTERED (DocumentID),

        CONSTRAINT FK_ApplicantDocuments_LocalApplications
            FOREIGN KEY (ApplicationID)
            REFERENCES dbo.LocalDrivingLicenseApplications (ApplicationID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_ApplicantDocuments_Users_UploadedBy
            FOREIGN KEY (UploadedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_ApplicantDocuments_Users_VerifiedBy
            FOREIGN KEY (VerifiedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT CK_ApplicantDocuments_DocumentType
            CHECK (DocumentType IN (1, 2, 3)),

        CONSTRAINT CK_ApplicantDocuments_VerificationPair
            CHECK
            (
                (VerifiedByUserID IS NULL AND VerifiedAtUtc IS NULL)
                OR
                (VerifiedByUserID IS NOT NULL AND VerifiedAtUtc IS NOT NULL)
            )
    );

    /*=========================================================================
      5. LICENSES AND DETENTIONS
    =========================================================================*/

    CREATE TABLE dbo.Licenses
    (
        LicenseID       INT IDENTITY(1,1) NOT NULL,
        LicenseNumber   VARCHAR(30) NOT NULL,
        ApplicationID   INT NOT NULL,
        DriverID        INT NOT NULL,
        LicenseClassID  TINYINT NOT NULL,
        IssueDate       DATE NOT NULL,
        ExpirationDate  DATE NOT NULL,
        Notes           NVARCHAR(500) NULL,
        IsActive        BIT NOT NULL
            CONSTRAINT DF_Licenses_IsActive DEFAULT (1),
        CreatedByUserID INT NOT NULL,
        CreatedAtUtc    DATETIME2(0) NOT NULL
            CONSTRAINT DF_Licenses_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),

        CONSTRAINT PK_Licenses
            PRIMARY KEY CLUSTERED (LicenseID),

        CONSTRAINT UQ_Licenses_LicenseNumber
            UNIQUE (LicenseNumber),

        CONSTRAINT UQ_Licenses_ApplicationID
            UNIQUE (ApplicationID),

        CONSTRAINT FK_Licenses_Applications
            FOREIGN KEY (ApplicationID)
            REFERENCES dbo.Applications (ApplicationID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_Licenses_Drivers
            FOREIGN KEY (DriverID)
            REFERENCES dbo.Drivers (DriverID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_Licenses_LicenseClasses
            FOREIGN KEY (LicenseClassID)
            REFERENCES dbo.LicenseClasses (LicenseClassID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_Licenses_Users_CreatedBy
            FOREIGN KEY (CreatedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT CK_Licenses_ExpirationAfterIssue
            CHECK (ExpirationDate > IssueDate)
    );

    CREATE TABLE dbo.LicenseServiceApplications
    (
        ApplicationID       INT NOT NULL,
        TargetLicenseID     INT NOT NULL,
        OriginalCardReceived BIT NULL,

        CONSTRAINT PK_LicenseServiceApplications
            PRIMARY KEY CLUSTERED (ApplicationID),

        CONSTRAINT FK_LicenseServiceApplications_Applications
            FOREIGN KEY (ApplicationID)
            REFERENCES dbo.Applications (ApplicationID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_LicenseServiceApplications_Licenses
            FOREIGN KEY (TargetLicenseID)
            REFERENCES dbo.Licenses (LicenseID)
            ON DELETE NO ACTION ON UPDATE NO ACTION
    );

    CREATE TABLE dbo.InternationalLicenses
    (
        InternationalLicenseID     INT IDENTITY(1,1) NOT NULL,
        InternationalLicenseNumber VARCHAR(30) NOT NULL,
        ApplicationID              INT NOT NULL,
        DriverID                   INT NOT NULL,
        IssuedUsingLocalLicenseID  INT NOT NULL,
        IssueDate                  DATE NOT NULL,
        ExpirationDate             DATE NOT NULL,
        IsActive                   BIT NOT NULL
            CONSTRAINT DF_InternationalLicenses_IsActive DEFAULT (1),
        CreatedByUserID            INT NOT NULL,
        CreatedAtUtc               DATETIME2(0) NOT NULL
            CONSTRAINT DF_InternationalLicenses_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),

        CONSTRAINT PK_InternationalLicenses
            PRIMARY KEY CLUSTERED (InternationalLicenseID),

        CONSTRAINT UQ_InternationalLicenses_Number
            UNIQUE (InternationalLicenseNumber),

        CONSTRAINT UQ_InternationalLicenses_ApplicationID
            UNIQUE (ApplicationID),

        CONSTRAINT FK_InternationalLicenses_Applications
            FOREIGN KEY (ApplicationID)
            REFERENCES dbo.Applications (ApplicationID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_InternationalLicenses_Drivers
            FOREIGN KEY (DriverID)
            REFERENCES dbo.Drivers (DriverID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_InternationalLicenses_LocalLicense
            FOREIGN KEY (IssuedUsingLocalLicenseID)
            REFERENCES dbo.Licenses (LicenseID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_InternationalLicenses_Users_CreatedBy
            FOREIGN KEY (CreatedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT CK_InternationalLicenses_ExpirationAfterIssue
            CHECK (ExpirationDate > IssueDate)
    );

    CREATE TABLE dbo.DetainedLicenses
    (
        DetainID           INT IDENTITY(1,1) NOT NULL,
        LicenseID          INT NOT NULL,
        DetainDate         DATETIME2(0) NOT NULL,
        FineFees           DECIMAL(9,2) NOT NULL,
        DetainReason       NVARCHAR(250) NOT NULL,
        CreatedByUserID    INT NOT NULL,
        IsReleased         BIT NOT NULL
            CONSTRAINT DF_DetainedLicenses_IsReleased DEFAULT (0),
        ReleaseDate        DATETIME2(0) NULL,
        ReleasedByUserID   INT NULL,
        ReleaseApplicationID INT NULL,

        CONSTRAINT PK_DetainedLicenses
            PRIMARY KEY CLUSTERED (DetainID),

        CONSTRAINT FK_DetainedLicenses_Licenses
            FOREIGN KEY (LicenseID)
            REFERENCES dbo.Licenses (LicenseID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_DetainedLicenses_Users_CreatedBy
            FOREIGN KEY (CreatedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_DetainedLicenses_Users_ReleasedBy
            FOREIGN KEY (ReleasedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_DetainedLicenses_ReleaseApplication
            FOREIGN KEY (ReleaseApplicationID)
            REFERENCES dbo.Applications (ApplicationID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT CK_DetainedLicenses_FineFees
            CHECK (FineFees >= 0),

        CONSTRAINT CK_DetainedLicenses_ReleaseState
            CHECK
            (
                (IsReleased = 0
                 AND ReleaseDate IS NULL
                 AND ReleasedByUserID IS NULL
                 AND ReleaseApplicationID IS NULL)
                OR
                (IsReleased = 1
                 AND ReleaseDate IS NOT NULL
                 AND ReleasedByUserID IS NOT NULL
                 AND ReleaseApplicationID IS NOT NULL)
            )
    );

    /*=========================================================================
      6. PAYMENTS AND AUDIT
    =========================================================================*/

    CREATE TABLE dbo.Payments
    (
        PaymentID       BIGINT IDENTITY(1,1) NOT NULL,
        ApplicationID   INT NULL,
        TestAppointmentID INT NULL,
        PaymentType     TINYINT NOT NULL,
        Amount          DECIMAL(9,2) NOT NULL,
        PaidAtUtc       DATETIME2(0) NOT NULL
            CONSTRAINT DF_Payments_PaidAtUtc DEFAULT (SYSUTCDATETIME()),
        ReceivedByUserID INT NOT NULL,
        PaymentReference VARCHAR(50) NULL,

        CONSTRAINT PK_Payments
            PRIMARY KEY CLUSTERED (PaymentID),

        CONSTRAINT FK_Payments_Applications
            FOREIGN KEY (ApplicationID)
            REFERENCES dbo.Applications (ApplicationID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_Payments_TestAppointments
            FOREIGN KEY (TestAppointmentID)
            REFERENCES dbo.TestAppointments (TestAppointmentID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT FK_Payments_Users_ReceivedBy
            FOREIGN KEY (ReceivedByUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT CK_Payments_PaymentType
            CHECK (PaymentType IN (1, 2, 3, 4)),

        CONSTRAINT CK_Payments_Amount
            CHECK (Amount > 0),

        CONSTRAINT CK_Payments_TargetRouting
            CHECK
            (
                (PaymentType = 3
                 AND ApplicationID IS NULL
                 AND TestAppointmentID IS NOT NULL)
                OR
                (PaymentType IN (1, 2, 4)
                 AND ApplicationID IS NOT NULL
                 AND TestAppointmentID IS NULL)
            )
    );

    CREATE TABLE dbo.AuditLogs
    (
        AuditLogID    BIGINT IDENTITY(1,1) NOT NULL,
        ActorUserID   INT NULL,
        EntityName    NVARCHAR(128) NOT NULL,
        RecordKey     NVARCHAR(100) NOT NULL,
        ActionType    TINYINT NOT NULL,
        OccurredAtUtc DATETIME2(0) NOT NULL
            CONSTRAINT DF_AuditLogs_OccurredAtUtc DEFAULT (SYSUTCDATETIME()),
        CorrelationID UNIQUEIDENTIFIER NULL,
        ChangeSummary NVARCHAR(1000) NULL,

        CONSTRAINT PK_AuditLogs
            PRIMARY KEY CLUSTERED (AuditLogID),

        CONSTRAINT FK_AuditLogs_Users_Actor
            FOREIGN KEY (ActorUserID)
            REFERENCES dbo.Users (UserID)
            ON DELETE NO ACTION ON UPDATE NO ACTION,

        CONSTRAINT CK_AuditLogs_ActionType
            CHECK (ActionType IN (1, 2, 3, 4))
    );

    /*=========================================================================
      7. DEFERRED FOREIGN KEYS
      These relationships are added after all referenced tables exist.
    =========================================================================*/

    ALTER TABLE dbo.Persons
    ADD CONSTRAINT FK_Persons_Users_CreatedBy
        FOREIGN KEY (CreatedByUserID)
        REFERENCES dbo.Users (UserID)
        ON DELETE NO ACTION ON UPDATE NO ACTION;

    ALTER TABLE dbo.TestAppointments
    ADD CONSTRAINT FK_TestAppointments_RetakeTestApplications
        FOREIGN KEY (RetakeTestApplicationID)
        REFERENCES dbo.RetakeTestApplications (ApplicationID)
        ON DELETE NO ACTION ON UPDATE NO ACTION;

    COMMIT TRANSACTION;

    PRINT '01_CreateTables.sql completed successfully. The 21 DVLD tables were created.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO
