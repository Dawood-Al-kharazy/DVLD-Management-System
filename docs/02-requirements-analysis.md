# Phase 2: Requirements Engineering & System Analysis

## 1. Domain Overview & Functional Scope
* **System Name:** Driving & Vehicle License Department (DVLD) — Driver Licensing Management System[cite: 2]
* **Domain Purpose:** Regulate and automate citizen registration, driving license issuance, sequential testing, renewals, replacements, license detentions/releases, international driving permits, and system administration[cite: 2, 6, 7, 8].
* **Core Architectural Principle:** Strict separation between **Static System Configuration** (cached in memory, admin-editable) and **Dynamic Operational Transactions** (high-volume relational records with full audit trails)[cite: 2, 4, 8].

---

## 2. Core Domain Entities & Data Classification

### 2.1 Static Configuration & Lookup Entities
These entities define system rules, pricing, and reference lists[cite: 2, 3, 4, 5, 8]. They are small in volume, loaded into memory for fast $O(1)$ lookup, and editable only by authorized administrators[cite: 8]:

1. **Application Types (`ApplicationTypes`):** Defines the 7 core DVLD services and their base application fees[cite: 2, 8].
2. **License Classes (`LicenseClasses`):** Defines the 7 vehicle categories (`LicenseClassID`, `ClassName`, `ClassDescription`, `MinimumAllowedAge`, `ValidityLength`, `ClassFees`)[cite: 3, 4, 8].
3. **Test Types (`TestTypes`):** Defines the 3 mandatory exam stages (Vision, Theory, Practical) and their configurable fees[cite: 5, 8].
4. **Countries (`Countries`):** Normalized lookup table of nationalities (`الجنسية`) referenced by citizen and user profiles[cite: 3, 8].

### 2.2 Dynamic Operational & Transactional Entities
These entities represent daily operational workflows and grow continuously over time:

1. **People (`Persons`):** Core citizen identity registry (`PersonID`, `NationalNo`, `FirstName`, `SecondName`, `ThirdName`, `LastName`, `DateOfBirth`, `Gender`, `Address`, `Phone`, `Email`, `NationalityCountryID`, `ImagePath`)[cite: 3]. Enforces uniqueness on `NationalNo`[cite: 3, 8].
2. **Drivers (`Drivers`):** Created once when a `Person` is issued their very first driving license (`DriverID`, `PersonID`, `CreatedByUserID`, `CreatedDate`)[cite: 6]. All current and future licenses link to this single `DriverID`[cite: 6].
3. **System Users (`Users`):** Application operators linked to an existing `Person` (`UserID`, `PersonID`, `UserName`, `PasswordHash`, `Permissions`, `IsActive`)[cite: 7]. Supports account freezing (`IsActive = false`) and granular module permissions[cite: 7].
4. **Applications (`Applications`):** Base transactional header for every service request (`ApplicationID`, `ApplicantPersonID`, `ApplicationDate`, `ApplicationTypeID`, `ApplicationStatus` [`New`, `Cancelled`, `Completed`], `LastStatusDate`, `PaidFees`, `CreatedByUserID`)[cite: 2, 8].
5. **Local Driving License Applications (`LocalDrivingLicenseApplications`):** Specialization of `Applications` used exclusively for First-Time Local License requests (`LocalDrivingLicenseApplicationID`, `ApplicationID`, `LicenseClassID`)[cite: 2].
6. **Test Appointments (`TestAppointments`):** Scheduled exam slots (`TestAppointmentID`, `TestTypeID`, `LocalDrivingLicenseApplicationID`, `AppointmentDate`, `PaidFees`, `CreatedByUserID`, `IsLocked`, `RetakeTestApplicationID`)[cite: 5, 6].
7. **Tests (`Tests`):** Recorded exam outcomes linked 1-to-1 with a locked `TestAppointment` (`TestID`, `TestAppointmentID`, `TestResult` [`Pass`/`Fail`], `Score`, `Notes`, `CreatedByUserID`)[cite: 5].
8. **Local Licenses (`Licenses`):** Issued domestic driving licenses (`LicenseID`, `ApplicationID`, `DriverID`, `LicenseClassID`, `IssueDate`, `ExpirationDate`, `Notes`, `PaidFees`, `IsActive`, `IssueReason` [`FirstTime`, `Renew`, `DamagedReplacement`, `LostReplacement`], `CreatedByUserID`)[cite: 3, 4, 5, 6].
9. **International Licenses (`InternationalLicenses`):** Issued international driving permits (`InternationalLicenseID`, `ApplicationID`, `DriverID`, `IssuedUsingLocalLicenseID`, `IssueDate`, `ExpirationDate`, `IsActive`, `CreatedByUserID`)[cite: 7].
10. **Detained Licenses (`DetainedLicenses`):** Confiscation/impound and release ledger (`DetainID`, `LicenseID`, `DetainDate`, `FineFees`, `DetainReason`, `CreatedByUserID`, `IsReleased`, `ReleaseDate`, `ReleasedByUserID`, `ReleaseApplicationID`)[cite: 6, 8].
11. **Applicant Documents (`ApplicantDocuments`):** Metadata and disk file paths (`DocumentID`, `LocalDrivingLicenseApplicationID`, `DocumentType` [`NationalID`, `TrainingCertificate`], `FilePath`, `VerifiedByUserID`, `UploadedDate`)[cite: 4, 8].

---

## 3. Service Catalog & License Classes Matrix

### 3.1 Supported DVLD Services
| Service ID | Service Name | Application Fee | Issuance / Service Fee | Key Preconditions |
| :--- | :--- | :---: | :---: | :--- |
| **1** | **New Local Driving License (First-Time)**[cite: 2] | $5[cite: 2] | Class Fee ($15–$300)[cite: 3, 4] | Meets min age; no active license of same class; no open application of same class; passes 3 tests[cite: 2, 4, 5]. |
| **2** | **Retake Test**[cite: 2, 6] | $5[cite: 2, 6] | Test Fee ($10 / $20 / Class)[cite: 5, 6] | Must have failed the immediately preceding appointment for that test type; no duplicate open appointment[cite: 6]. |
| **3** | **Renew Driving License**[cite: 2, 6] | $5[cite: 2] | $10[cite: 6] | Existing local license must be **expired** and not detained; must pass a new Vision Test; old card surrendered[cite: 6]. |
| **4** | **Replacement for Lost License**[cite: 2, 6] | $5[cite: 2] | $20[cite: 6] | Existing local license must be **active (not expired)** and **not detained**[cite: 6]. |
| **5** | **Replacement for Damaged License**[cite: 2, 6] | $5[cite: 2] | $20[cite: 6] | Existing local license must be **active (not expired)** and **not detained**; damaged card surrendered[cite: 6]. |
| **6** | **Release Detained Driving License**[cite: 2, 6] | $5[cite: 2] | Detention Fine (`FineFees`)[cite: 6, 8] | Target license must currently be detained (`IsReleased = false`)[cite: 6]. |
| **7** | **New International License**[cite: 2, 7] | $5[cite: 2] | $20[cite: 7] | Must hold an active, non-expired, non-detained **Class 3 (Ordinary Vehicle)** local license[cite: 7]. |

### 3.2 License Classes Configuration
| Class ID | Class Name | Permitted Vehicles | Min Age | Validity | Class Fee |
| :---: | :--- | :--- | :---: | :---: | :---: |
| **1** | Small Motorcycles[cite: 3] | Low-capacity, limited-power motorcycles[cite: 3] | 18[cite: 3] | 5 Years[cite: 3] | $15[cite: 3] |
| **2** | Heavy Motorcycles[cite: 3] | Large, high-power motorcycles[cite: 3] | 21[cite: 3] | 5 Years[cite: 3] | $30[cite: 3] |
| **3** | Ordinary Driving License[cite: 3] | Light vehicles and personal passenger cars[cite: 3] | 18[cite: 3] | 10 Years[cite: 3] | $20[cite: 3] |
| **4** | Commercial (Taxi / Limousine)[cite: 3] | Taxis and limousine passenger vehicles[cite: 3] | 21[cite: 3] | 10 Years[cite: 3] | $200[cite: 3] |
| **5** | Agricultural Vehicles[cite: 4] | Tractors and agricultural machinery[cite: 4] | 21[cite: 4] | 10 Years[cite: 4] | $50[cite: 4] |
| **6** | Small & Medium Buses[cite: 4] | Small and medium passenger buses[cite: 4] | 21[cite: 4] | 10 Years[cite: 4] | $250[cite: 4] |
| **7** | Trucks & Heavy Vehicles[cite: 4] | Heavy trucks and large commercial buses[cite: 4] | 21[cite: 4] | 10 Years[cite: 4] | $300[cite: 4] |

---

## 4. Core Business Rules & State Machines

### 4.1 Application Lifecycle State Machine
* **`New (1)`:** Initial state upon creation and payment of the $5 Application Fee[cite: 2].
* **`Completed (3)`:** Terminal state reached automatically once the target license is issued, test is retaken, or detention is released[cite: 2].
* **`Cancelled (2)`:** Terminal state when an uncompleted application is cancelled by an operator[cite: 2]. Locked against further testing or license issuance.

### 4.2 Sequential Testing Pipeline (First-Time License)
Applicants must complete three tests in strict sequential order before a license can be issued[cite: 5]:
1. **Stage 1 — Vision Test ($10):** Medical eyesight check[cite: 5]. Must pass before Stage 2 can be scheduled[cite: 5].
2. **Stage 2 — Theory Test ($20):** Administered externally on paper; operator enters `Pass`/`Fail` and numeric score out of `100`[cite: 5]. Must pass before Stage 3 can be scheduled[cite: 5].
3. **Stage 3 — Practical Driving Test:** Road evaluation of vehicle control and traffic compliance[cite: 5]. Must pass to unlock license issuance[cite: 5].

**Testing Constraints:**
* Fees must be paid when booking the appointment[cite: 5].
* An applicant cannot have more than one active (unlocked) appointment for the same test type simultaneously[cite: 6].
* Once an exam result is recorded, the appointment is locked (`IsLocked = true`)[cite: 5]. If failed, the applicant must open a **Retake Test Application** ($5) and pay the test fee again for a new appointment[cite: 5, 6].

### 4.3 System Administration & Audit Rules
* **Universal Audit Attribution:** Every write operation (create, update, status change, test result, license issue, detention, release) must record `CreatedByUserID` (or `UpdatedByUserID`) and an exact timestamp[cite: 8].
* **Protected Historical Records:** Licenses and applications are never hard-deleted; superseding a license (via Renewal, Replacement, or new International Permit) sets `IsActive = false` on the prior record while preserving full history[cite: 6, 7].
* **Configurable Rules:** Administrators can update fees on Application Types, Test Types, and License Classes, as well as `MinimumAllowedAge` and `ValidityLength` on License Classes, and the global validity duration of International Licenses[cite: 7, 8].

---

## 5. Architectural Decisions & Requirements Triage

During requirements analysis, five specification ambiguities and engineering trade-offs were identified and formally resolved:

| # | Issue / Ambiguity | Engineering Decision & Rationale |
| :-: | :--- | :--- |
| **1** | **Fee Structure Contradiction:** Page 2 lists a $5 fee for all 7 services, while Pages 6–7 list $10 (Renew) and $20 (Lost/Damaged/International)[cite: 2, 6, 7]. | **Additive Two-Tier Fee Model:** Every service charges the **$5 Application Fee** upon request creation[cite: 2], plus the specific **Issuance/Service Fee** ($10, $20, Class Fee, or Detention Fine) upon completion[cite: 3, 4, 6, 7, 8]. This guarantees uniform financial accounting across all 7 application types. |
| **2** | **Lost License Surrender Bug:** Service 4 erroneously copied the requirement to hand over an expired license from Service 3[cite: 6]. | **Remove Surrender & Enforce Expiry Gate:** A lost license requires no physical card surrender[cite: 6]. Additionally, **Lost** and **Damaged** replacements are strictly blocked if the license is already expired—forcing expired licenses through **Renew** (and its mandatory Vision Test)[cite: 6]. |
| **3** | **International License Conflict:** Page 7 simultaneously states that issuing a new international license is prohibited if an active one exists, and that an active one is cancelled when a new one is issued[cite: 7]. | **Block with Explicit Confirmation Workflow:** By default, the system blocks issuing a new International License if an active one exists, displaying its details[cite: 7]. If the operator explicitly confirms replacement, the system deactivates the old license (`IsActive = false`) and issues the new one[cite: 7]. |
| **4** | **Binary File Storage (Photos, IDs, Certificates):** Storing multi-megabyte scans and images as SQL `VARBINARY(MAX)` BLOBs bloats database size, exhausts SQL Server's RAM Buffer Pool, and causes Large Object Heap spikes in ADO.NET. | **Hybrid File-Path Storage:** All images and supporting documents (Citizen Photos[cite: 3], National IDs[cite: 4], Training Certificates[cite: 4]) are saved on disk under a structured `Storage/` directory using unique `GUID` filenames. SQL Server stores only lightweight `NVARCHAR` relative file paths. |
| **5** | **User Authorization Granularity:** Specification requires user permissions without defining a storage or enforcement mechanism[cite: 7]. | **Bitwise Flag Permissions (`[Flags] enum`):** Permissions are encoded as powers of two in a single `Permissions INT` column on `Users` (`Admin = -1`, `ManagePeople = 1`, `ManageUsers = 2`, `ManageApplications = 4`, `ManageLocalLicenses = 8`, `ManageInternationalLicenses = 16`, `ManageDetentions = 32`, `ManageSystemSettings = 64`). Enables $O(1)$ zero-query permission checks in memory. |