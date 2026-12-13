/*=============================================================================
  Project : DVLD Management System
  File    : 04_SeedData.sql
  Target  : Microsoft SQL Server 2022 (Express supported)

  PURPOSE
  -------
  Inserts the initial reference/configuration data required by the application:
  - Countries
  - ApplicationTypes
  - LicenseClasses
  - TestTypes
  - LicenseClassTestFees (provisional development fee matrix)
  - SystemSettings

  IMPORTANT DATA DECISIONS
  ------------------------
  1. Application IDs, license class IDs, and test type IDs are fixed because
     application logic depends on the approved identifiers in the design.
  2. CountryID is IDENTITY. Countries are matched by CountryName, not by a
     hard-coded identity value. The list follows ISO 3166-1 country/entity
     names (249 entries).
  3. The system requirements say international-license validity is configurable
     but do not prescribe its initial number of years. The value below is a
     PROVISIONAL DEVELOPMENT DEFAULT (1 year), not a requirement-derived fact.
     Change it before running if the project owner/instructor approves another
     initial duration.
  4. LicenseClassTestFees is populated with a PROVISIONAL DEVELOPMENT MATRIX.
     Vision ($10) and Theory ($20) are stated in the requirements as general
     test fees; because class-specific amounts are not supplied for them, the
     same baseline is used across classes. Practical fees are estimated by
     vehicle/test complexity. These values are for development and testing
     only, not an official tariff; replace them when approved prices exist.

  EXECUTION
  ---------
  Run after 01_CreateTables.sql, 02_Indexes.sql, and 03_Views.sql.
  This script is transaction-protected and safe to re-run. It inserts only
  missing rows; existing rows are never overwritten, preserving administrator
  configuration changes made after the initial seed.
=============================================================================*/

USE [DVLD];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

IF DB_NAME() <> N'DVLD'
BEGIN
    THROW 51040, 'Wrong database context. Run this script in the DVLD database.', 1;
END;

IF OBJECT_ID(N'dbo.Countries', N'U') IS NULL
   OR OBJECT_ID(N'dbo.ApplicationTypes', N'U') IS NULL
   OR OBJECT_ID(N'dbo.LicenseClasses', N'U') IS NULL
   OR OBJECT_ID(N'dbo.TestTypes', N'U') IS NULL
   OR OBJECT_ID(N'dbo.LicenseClassTestFees', N'U') IS NULL
   OR OBJECT_ID(N'dbo.SystemSettings', N'U') IS NULL
BEGIN
    THROW 51041, 'Required lookup/configuration tables are missing. Run 01_CreateTables.sql first.', 1;
END;

/*
  Provisional setting. The requirement mandates configurability, but does not
  state the initial duration. Replace 1 with the approved initial value.
*/
DECLARE @DefaultInternationalLicenseValidityYears TINYINT = 1;

IF @DefaultInternationalLicenseValidityYears IS NULL
   OR @DefaultInternationalLicenseValidityYears = 0
BEGIN
    THROW 51042, 'International license validity must be configured to a positive number of years.', 1;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    /*======================================================================
      1. COUNTRIES
      CountryID is IDENTITY, so we insert only the natural key (CountryName).
      The source list contains 249 ISO 3166-1 country/entity names.
    ======================================================================*/
    DECLARE @Countries TABLE
    (
        CountryName NVARCHAR(60) NOT NULL PRIMARY KEY
    );

    INSERT INTO @Countries (CountryName)
    VALUES
        (N'Afghanistan'),
        (N'Albania'),
        (N'Algeria'),
        (N'American Samoa'),
        (N'Andorra'),
        (N'Angola'),
        (N'Anguilla'),
        (N'Antarctica'),
        (N'Antigua and Barbuda'),
        (N'Argentina'),
        (N'Armenia'),
        (N'Aruba'),
        (N'Australia'),
        (N'Austria'),
        (N'Azerbaijan'),
        (N'Bahamas'),
        (N'Bahrain'),
        (N'Bangladesh'),
        (N'Barbados'),
        (N'Belarus'),
        (N'Belgium'),
        (N'Belize'),
        (N'Benin'),
        (N'Bermuda'),
        (N'Bhutan'),
        (N'Bolivia, Plurinational State of'),
        (N'Bonaire, Sint Eustatius and Saba'),
        (N'Bosnia and Herzegovina'),
        (N'Botswana'),
        (N'Bouvet Island'),
        (N'Brazil'),
        (N'British Indian Ocean Territory'),
        (N'Brunei Darussalam'),
        (N'Bulgaria'),
        (N'Burkina Faso'),
        (N'Burundi'),
        (N'Cabo Verde'),
        (N'Cambodia'),
        (N'Cameroon'),
        (N'Canada'),
        (N'Cayman Islands'),
        (N'Central African Republic'),
        (N'Chad'),
        (N'Chile'),
        (N'China'),
        (N'Christmas Island'),
        (N'Cocos (Keeling) Islands'),
        (N'Colombia'),
        (N'Comoros'),
        (N'Congo'),
        (N'Congo, The Democratic Republic of the'),
        (N'Cook Islands'),
        (N'Costa Rica'),
        (N'Croatia'),
        (N'Cuba'),
        (N'Curaçao'),
        (N'Cyprus'),
        (N'Czechia'),
        (N'Côte d''Ivoire'),
        (N'Denmark'),
        (N'Djibouti'),
        (N'Dominica'),
        (N'Dominican Republic'),
        (N'Ecuador'),
        (N'Egypt'),
        (N'El Salvador'),
        (N'Equatorial Guinea'),
        (N'Eritrea'),
        (N'Estonia'),
        (N'Eswatini'),
        (N'Ethiopia'),
        (N'Falkland Islands (Malvinas)'),
        (N'Faroe Islands'),
        (N'Fiji'),
        (N'Finland'),
        (N'France'),
        (N'French Guiana'),
        (N'French Polynesia'),
        (N'French Southern Territories'),
        (N'Gabon'),
        (N'Gambia'),
        (N'Georgia'),
        (N'Germany'),
        (N'Ghana'),
        (N'Gibraltar'),
        (N'Greece'),
        (N'Greenland'),
        (N'Grenada'),
        (N'Guadeloupe'),
        (N'Guam'),
        (N'Guatemala'),
        (N'Guernsey'),
        (N'Guinea'),
        (N'Guinea-Bissau'),
        (N'Guyana'),
        (N'Haiti'),
        (N'Heard Island and McDonald Islands'),
        (N'Holy See (Vatican City State)'),
        (N'Honduras'),
        (N'Hong Kong'),
        (N'Hungary'),
        (N'Iceland'),
        (N'India'),
        (N'Indonesia'),
        (N'Iran, Islamic Republic of'),
        (N'Iraq'),
        (N'Ireland'),
        (N'Isle of Man'),
        (N'Israel'),
        (N'Italy'),
        (N'Jamaica'),
        (N'Japan'),
        (N'Jersey'),
        (N'Jordan'),
        (N'Kazakhstan'),
        (N'Kenya'),
        (N'Kiribati'),
        (N'Korea, Democratic People''s Republic of'),
        (N'Korea, Republic of'),
        (N'Kuwait'),
        (N'Kyrgyzstan'),
        (N'Lao People''s Democratic Republic'),
        (N'Latvia'),
        (N'Lebanon'),
        (N'Lesotho'),
        (N'Liberia'),
        (N'Libya'),
        (N'Liechtenstein'),
        (N'Lithuania'),
        (N'Luxembourg'),
        (N'Macao'),
        (N'Madagascar'),
        (N'Malawi'),
        (N'Malaysia'),
        (N'Maldives'),
        (N'Mali'),
        (N'Malta'),
        (N'Marshall Islands'),
        (N'Martinique'),
        (N'Mauritania'),
        (N'Mauritius'),
        (N'Mayotte'),
        (N'Mexico'),
        (N'Micronesia, Federated States of'),
        (N'Moldova, Republic of'),
        (N'Monaco'),
        (N'Mongolia'),
        (N'Montenegro'),
        (N'Montserrat'),
        (N'Morocco'),
        (N'Mozambique'),
        (N'Myanmar'),
        (N'Namibia'),
        (N'Nauru'),
        (N'Nepal'),
        (N'Netherlands'),
        (N'New Caledonia'),
        (N'New Zealand'),
        (N'Nicaragua'),
        (N'Niger'),
        (N'Nigeria'),
        (N'Niue'),
        (N'Norfolk Island'),
        (N'North Macedonia'),
        (N'Northern Mariana Islands'),
        (N'Norway'),
        (N'Oman'),
        (N'Pakistan'),
        (N'Palau'),
        (N'Palestine, State of'),
        (N'Panama'),
        (N'Papua New Guinea'),
        (N'Paraguay'),
        (N'Peru'),
        (N'Philippines'),
        (N'Pitcairn'),
        (N'Poland'),
        (N'Portugal'),
        (N'Puerto Rico'),
        (N'Qatar'),
        (N'Romania'),
        (N'Russian Federation'),
        (N'Rwanda'),
        (N'Réunion'),
        (N'Saint Barthélemy'),
        (N'Saint Helena, Ascension and Tristan da Cunha'),
        (N'Saint Kitts and Nevis'),
        (N'Saint Lucia'),
        (N'Saint Martin (French part)'),
        (N'Saint Pierre and Miquelon'),
        (N'Saint Vincent and the Grenadines'),
        (N'Samoa'),
        (N'San Marino'),
        (N'Sao Tome and Principe'),
        (N'Saudi Arabia'),
        (N'Senegal'),
        (N'Serbia'),
        (N'Seychelles'),
        (N'Sierra Leone'),
        (N'Singapore'),
        (N'Sint Maarten (Dutch part)'),
        (N'Slovakia'),
        (N'Slovenia'),
        (N'Solomon Islands'),
        (N'Somalia'),
        (N'South Africa'),
        (N'South Georgia and the South Sandwich Islands'),
        (N'South Sudan'),
        (N'Spain'),
        (N'Sri Lanka'),
        (N'Sudan'),
        (N'Suriname'),
        (N'Svalbard and Jan Mayen'),
        (N'Sweden'),
        (N'Switzerland'),
        (N'Syrian Arab Republic'),
        (N'Taiwan, Province of China'),
        (N'Tajikistan'),
        (N'Tanzania, United Republic of'),
        (N'Thailand'),
        (N'Timor-Leste'),
        (N'Togo'),
        (N'Tokelau'),
        (N'Tonga'),
        (N'Trinidad and Tobago'),
        (N'Tunisia'),
        (N'Turkmenistan'),
        (N'Turks and Caicos Islands'),
        (N'Tuvalu'),
        (N'Türkiye'),
        (N'Uganda'),
        (N'Ukraine'),
        (N'United Arab Emirates'),
        (N'United Kingdom'),
        (N'United States'),
        (N'United States Minor Outlying Islands'),
        (N'Uruguay'),
        (N'Uzbekistan'),
        (N'Vanuatu'),
        (N'Venezuela, Bolivarian Republic of'),
        (N'Viet Nam'),
        (N'Virgin Islands, British'),
        (N'Virgin Islands, U.S.'),
        (N'Wallis and Futuna'),
        (N'Western Sahara'),
        (N'Yemen'),
        (N'Zambia'),
        (N'Zimbabwe'),
        (N'Åland Islands');

    INSERT INTO dbo.Countries (CountryName)
    SELECT source.CountryName
    FROM @Countries AS source
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.Countries AS target
        WHERE target.CountryName = source.CountryName
    );

    /*======================================================================
      2. APPLICATION TYPES
      ApplicationFee = 5 for all seven services.
      ServiceFee is NULL when the final fee depends on another record/rule:
      class fee, test fee, or detention fine.
    ======================================================================*/
    DECLARE @ApplicationTypes TABLE
    (
        ApplicationTypeID TINYINT NOT NULL PRIMARY KEY,
        ApplicationTypeTitle NVARCHAR(100) NOT NULL,
        ApplicationFee DECIMAL(9,2) NOT NULL,
        ServiceFee DECIMAL(9,2) NULL
    );

    INSERT INTO @ApplicationTypes
        (ApplicationTypeID, ApplicationTypeTitle, ApplicationFee, ServiceFee)
    VALUES
        (1, N'New Local Driving License (First-Time)', 5.00, NULL),
        (2, N'Retake Test',                              5.00, NULL),
        (3, N'Renew Driving License',                   5.00, 10.00),
        (4, N'Replacement for Lost License',             5.00, 20.00),
        (5, N'Replacement for Damaged License',          5.00, 20.00),
        (6, N'Release Detained Driving License',         5.00, NULL),
        (7, N'New International License',                5.00, 20.00);

    -- Insert only missing IDs. Do not overwrite fee values later configured by an administrator.
    INSERT INTO dbo.ApplicationTypes
        (ApplicationTypeID, ApplicationTypeTitle, ApplicationFee, ServiceFee)
    SELECT
        source.ApplicationTypeID,
        source.ApplicationTypeTitle,
        source.ApplicationFee,
        source.ServiceFee
    FROM @ApplicationTypes AS source
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.ApplicationTypes AS target
        WHERE target.ApplicationTypeID = source.ApplicationTypeID
    );

    /*======================================================================
      3. LICENSE CLASSES
      Names, permitted-vehicle descriptions, minimum ages, validity years,
      and class fees follow the approved requirements analysis.
    ======================================================================*/
    DECLARE @LicenseClasses TABLE
    (
        LicenseClassID TINYINT NOT NULL PRIMARY KEY,
        ClassName NVARCHAR(50) NOT NULL,
        ClassDescription NVARCHAR(250) NOT NULL,
        MinimumAllowedAge TINYINT NOT NULL,
        DefaultValidityLength TINYINT NOT NULL,
        ClassFees DECIMAL(9,2) NOT NULL
    );

    INSERT INTO @LicenseClasses
        (LicenseClassID, ClassName, ClassDescription,
         MinimumAllowedAge, DefaultValidityLength, ClassFees)
    VALUES
        (1, N'Small Motorcycles',
            N'Low-capacity, limited-power motorcycles.', 18, 5, 15.00),
        (2, N'Heavy Motorcycles',
            N'Large, high-power motorcycles.', 21, 5, 30.00),
        (3, N'Ordinary Driving License',
            N'Light vehicles and personal passenger cars.', 18, 10, 20.00),
        (4, N'Commercial (Taxi / Limousine)',
            N'Taxis and limousine passenger vehicles.', 21, 10, 200.00),
        (5, N'Agricultural Vehicles',
            N'Tractors and agricultural machinery.', 21, 10, 50.00),
        (6, N'Small & Medium Buses',
            N'Small and medium passenger buses.', 21, 10, 250.00),
        (7, N'Trucks & Heavy Vehicles',
            N'Heavy trucks and large commercial buses.', 21, 10, 300.00);

    -- Insert only missing IDs. Do not overwrite administrator-maintained class settings/fees.
    INSERT INTO dbo.LicenseClasses
        (LicenseClassID, ClassName, ClassDescription,
         MinimumAllowedAge, DefaultValidityLength, ClassFees)
    SELECT
        source.LicenseClassID,
        source.ClassName,
        source.ClassDescription,
        source.MinimumAllowedAge,
        source.DefaultValidityLength,
        source.ClassFees
    FROM @LicenseClasses AS source
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.LicenseClasses AS target
        WHERE target.LicenseClassID = source.LicenseClassID
    );

    /*======================================================================
      4. TEST TYPES
      Fee values do not belong in TestTypes because the approved schema stores
      test fees by license class in LicenseClassTestFees.
    ======================================================================*/
    DECLARE @TestTypes TABLE
    (
        TestTypeID TINYINT NOT NULL PRIMARY KEY,
        TestTypeTitle NVARCHAR(50) NOT NULL,
        TestTypeDescription NVARCHAR(250) NULL
    );

    INSERT INTO @TestTypes (TestTypeID, TestTypeTitle, TestTypeDescription)
    VALUES
        (1, N'Vision',
            N'Medical eyesight check.'),
        (2, N'Theory',
            N'Paper-based examination on traffic laws and driving safety; result is recorded in the system.'),
        (3, N'Practical',
            N'Road evaluation of vehicle control and compliance with traffic rules.');

    -- Insert only missing IDs; preserve existing lookup rows.
    INSERT INTO dbo.TestTypes (TestTypeID, TestTypeTitle, TestTypeDescription)
    SELECT
        source.TestTypeID,
        source.TestTypeTitle,
        source.TestTypeDescription
    FROM @TestTypes AS source
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.TestTypes AS target
        WHERE target.TestTypeID = source.TestTypeID
    );

    /*======================================================================
      5. LICENSE CLASS TEST FEES
      PROVISIONAL DEVELOPMENT VALUES — NOT AN OFFICIAL FEE TARIFF.

      Vision = 10 and Theory = 20 are stated in the original requirements as
      general test fees. The requirements do not provide different amounts
      for each license class, so these baseline values are repeated across
      the seven classes for now.

      Practical fees are estimates. They increase according to the expected
      complexity/specialization of the vehicle category:
        Class 1 Small Motorcycles                 = 15
        Class 2 Heavy Motorcycles                 = 20
        Class 3 Ordinary Driving License          = 25
        Class 4 Commercial (Taxi / Limousine)     = 30
        Class 5 Agricultural Vehicles             = 35
        Class 6 Small & Medium Buses               = 45
        Class 7 Trucks & Heavy Vehicles            = 50

      All 21 (class, test type) pairs are inserted. On re-runs, existing
      pairs are preserved so administrator changes are not overwritten.
      Replace this provisional matrix when an approved tariff is available.
    ======================================================================*/
    DECLARE @LicenseClassTestFees TABLE
    (
        LicenseClassID TINYINT NOT NULL,
        TestTypeID     TINYINT NOT NULL,
        TestFee        DECIMAL(9,2) NOT NULL,
        PRIMARY KEY (LicenseClassID, TestTypeID)
    );

    INSERT INTO @LicenseClassTestFees (LicenseClassID, TestTypeID, TestFee)
    VALUES
        -- Class 1: Small Motorcycles
        (1, 1, 10.00), (1, 2, 20.00), (1, 3, 15.00),
        -- Class 2: Heavy Motorcycles
        (2, 1, 10.00), (2, 2, 20.00), (2, 3, 20.00),
        -- Class 3: Ordinary Driving License
        (3, 1, 10.00), (3, 2, 20.00), (3, 3, 25.00),
        -- Class 4: Commercial (Taxi / Limousine)
        (4, 1, 10.00), (4, 2, 20.00), (4, 3, 30.00),
        -- Class 5: Agricultural Vehicles
        (5, 1, 10.00), (5, 2, 20.00), (5, 3, 35.00),
        -- Class 6: Small & Medium Buses
        (6, 1, 10.00), (6, 2, 20.00), (6, 3, 45.00),
        -- Class 7: Trucks & Heavy Vehicles
        (7, 1, 10.00), (7, 2, 20.00), (7, 3, 50.00);

    INSERT INTO dbo.LicenseClassTestFees (LicenseClassID, TestTypeID, TestFee)
    SELECT source.LicenseClassID, source.TestTypeID, source.TestFee
    FROM @LicenseClassTestFees AS source
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.LicenseClassTestFees AS target
        WHERE target.LicenseClassID = source.LicenseClassID
          AND target.TestTypeID = source.TestTypeID
    );

    /*======================================================================
      6. SYSTEM SETTINGS
      Single-row table enforced by CHECK (SettingID = 1).
      The 1-year value is provisional; see the warning in the file header.
      Existing administrator-configured values are not overwritten on re-runs.
    ======================================================================*/
    IF NOT EXISTS (SELECT 1 FROM dbo.SystemSettings WHERE SettingID = 1)
    BEGIN
        INSERT INTO dbo.SystemSettings
            (SettingID, DefaultInternationalLicenseValidityYears)
        VALUES
            (1, @DefaultInternationalLicenseValidityYears);
    END;
    -- Existing value is intentionally preserved on re-runs.

    COMMIT TRANSACTION;

    PRINT 'Missing seed data inserted successfully; existing rows were preserved.';
    PRINT 'Countries: ISO 3166-1 names; ApplicationTypes: 7; LicenseClasses: 7; TestTypes: 3; LicenseClassTestFees: 21; SystemSettings: 1.';
    PRINT 'WARNING: LicenseClassTestFees contains provisional development values, not an official fee tariff.';
    PRINT 'WARNING: International-license validity is currently seeded as a provisional 1-year development value.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;

/*==========================================================================
  POST-SEED VERIFICATION
  These result sets let the developer inspect exactly what was seeded.
==========================================================================*/
SELECT COUNT_BIG(*) AS CountryCount
FROM dbo.Countries;

SELECT CountryID, CountryName
FROM dbo.Countries
WHERE CountryName = N'Yemen';

SELECT ApplicationTypeID, ApplicationTypeTitle, ApplicationFee, ServiceFee
FROM dbo.ApplicationTypes
ORDER BY ApplicationTypeID;

SELECT LicenseClassID, ClassName, MinimumAllowedAge,
       DefaultValidityLength, ClassFees
FROM dbo.LicenseClasses
ORDER BY LicenseClassID;

SELECT TestTypeID, TestTypeTitle, TestTypeDescription
FROM dbo.TestTypes
ORDER BY TestTypeID;

SELECT LicenseClassID, TestTypeID, TestFee
FROM dbo.LicenseClassTestFees
ORDER BY LicenseClassID, TestTypeID;

SELECT SettingID, DefaultInternationalLicenseValidityYears
FROM dbo.SystemSettings;
