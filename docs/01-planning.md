# DVLD Management System — Project Planning & SDLC Baseline

> **Document purpose:** Define how the DVLD project will be planned, designed, implemented, verified, released, and maintained. This document describes the project's working method and governance; it does not replace the requirements specification or detailed technical design documents.
>
> **Document status:** Approved planning baseline. Changes to this document should be reviewed and committed through the project's Git workflow.

---

## 1. Project Overview

- **Project Name:** Driving & Vehicle License Department (DVLD) Management System
- **System Type:** Desktop application for driving-license administration
- **Domain:** Citizen registration, driver licensing, testing, license renewals and replacements, license detention and release, international licenses, and system administration
- **Primary Engineering Objectives:**
  - Build a maintainable application with clear separation of concerns.
  - Preserve the integrity and auditability of licensing and application history.
  - Support the expected data volume through appropriate database design, indexing, and measured performance tuning.
  - Keep the user interface responsive during database operations.
  - Produce a well-documented codebase and a reproducible database setup suitable for a professional portfolio.

Performance statements in this document are **engineering targets**, not claims of measured performance. Specific response-time and data-volume acceptance thresholds must be defined for representative operations and verified through testing.

---

## 2. Technology Stack & Architectural Baseline

### 2.1 Technology Stack

| Layer / Component | Technology | Responsibility |
| :--- | :--- | :--- |
| Presentation Layer | C# / .NET Framework Windows Forms | User interface, input capture, and presentation concerns |
| Business Logic Layer | C# / .NET Framework | Business rules, validations, authorization, and workflow orchestration |
| Data Access Layer | ADO.NET | SQL Server communication and data mapping |
| Database Engine | Microsoft SQL Server | Relational storage, integrity constraints, transactions, indexes, and views |
| Version Control | Git & GitHub | Source control, review, change history, and release tracking |

The selected stack is a project constraint. The exact .NET Framework target version and SQL Server version must be recorded before implementation and checked against the APIs and features selected for the project.

### 2.2 Architectural Style: Strict 3-Tier Architecture

The application is organized into three layers with explicit dependency boundaries:

1. **Presentation Layer (`DVLD.UI`):** Displays screens and captures user input. It contains no SQL statements and does not own core business rules. It communicates with the BLL only.
2. **Business Logic Layer (`DVLD.BLL`):** Owns business validations, domain workflows, state transitions, and authorization decisions. It coordinates operations and uses the DAL for persistence.
3. **Data Access Layer (`DVLD.DAL`):** Owns SQL Server access through ADO.NET. It exposes application-oriented data operations and avoids leaking low-level database objects such as `SqlDataReader` to upper layers where practical.

**Dependency direction:** `DVLD.UI` → `DVLD.BLL` → `DVLD.DAL`.

The BLL and DAL must not depend on Windows Forms. This keeps presentation concerns replaceable without rewriting business rules or database access.

### 2.3 Architectural Principles

- Separation of concerns and explicit layer boundaries.
- Referential integrity and appropriate database constraints.
- Parameterized SQL commands for data access.
- Transactions for operations that must succeed or fail as a unit.
- Secure password storage using an appropriate password-hashing approach.
- Audit attribution and timestamps for relevant operational changes.
- Preservation of legally or operationally significant history; avoid destructive deletion where history must remain available.
- Deterministic disposal of ADO.NET resources through `using`/`using` declarations supported by the selected language version.
- Asynchronous database I/O where supported by the selected .NET Framework and provider APIs, so long-running I/O does not block the WinForms UI thread.

---

## 3. Software Development Life Cycle (SDLC) Methodology

### 3.1 Selected Model: Architecture-First Iterative Hybrid

DVLD uses an **Architecture-First Iterative Hybrid** lifecycle. It combines a planned, sequential foundation with iterative and incremental construction.

**A. Sequential Foundation (Waterfall-Inspired):**

Before building the application features, establish and review the project scope, requirements baseline, major architectural decisions, and database design. Each activity has defined outputs and an exit review. This reduces avoidable rework in a data-centric system whose modules share the same core data model.

**B. Iterative & Incremental Construction:**

After the foundational design is sufficiently understood, implement the system in small, testable increments. Each feature slice is taken through refinement, design, implementation, testing, review, and integration. Feedback may lead to a controlled update of earlier requirements or design artifacts.

**Important:** “Architecture-first” does not mean that the design is frozen forever. New evidence, failed tests, or a discovered requirement may justify a design change. Such changes must be assessed, documented, and traced rather than applied informally.

### 3.2 Iterative Feature-Slice Cycle

Each functional slice follows this cycle:

1. **Refine:** Confirm the applicable requirements, business rules, edge cases, and acceptance criteria.
2. **Design:** Decide the required database, DAL, BLL, and UI changes before coding.
3. **Implement:** Build the slice across the required layers (`SQL → DAL → BLL → UI`).
4. **Verify:** Run relevant unit, integration, and scenario tests; fix defects before integration.
5. **Review:** Review correctness, security, maintainability, and documentation impact.
6. **Integrate:** Merge the completed slice into the stable baseline through the repository workflow.

Iterative means improving the solution through feedback and repeated cycles. Incremental means adding usable system capabilities one slice at a time. DVLD uses both.

### 3.3 Lifecycle Is Not a One-Way Waterfall

The project has ordered lifecycle stages, but verification and feedback occur throughout the work. A finding in implementation or testing may send work back to requirements or design. The team must update affected artifacts and tests when a decision changes.

---

## 4. Project Lifecycle Stages, Activities & Exit Criteria

The following stages define the project-level lifecycle. Some activities overlap in practice, especially verification, documentation, and risk management.

### Stage 0 — Project Initiation & Feasibility

**Purpose:** Establish what problem the system addresses and determine the intended scope and constraints.

**Activities:**
- Describe the problem, intended users, and expected benefits.
- Define the initial system boundary and exclusions.
- Identify technical, operational, schedule, and resource constraints.
- Record major assumptions and initial risks.

**Expected outputs:**
- Project overview / charter.
- Initial scope and assumptions.
- Initial feasibility and risk notes.

**Exit criteria:** The project purpose, boundaries, major constraints, and initial risks are documented and understood.

### Stage 1 — Project Planning

**Purpose:** Decide how the project will be organized and controlled.

**Activities:**
- Select and document the SDLC model.
- Establish the roadmap, milestones, and deliverables.
- Confirm the technology stack and architectural baseline.
- Define repository structure, branch strategy, and commit conventions.
- Identify risks and planned mitigations.
- Define how progress, changes, reviews, and completion will be assessed.

**Expected outputs:**
- `docs/01-planning.md`.
- Project roadmap and lifecycle definition.
- Risk register.
- Git/GitHub workflow.

**Exit criteria:** The working method, technical constraints, milestones, repository workflow, and review/acceptance approach are documented.

### Stage 2 — Requirements Engineering & Analysis

**Purpose:** Establish what the system must do and the conditions under which it must operate.

**Activities:**
- Identify actors, system functions, and external interactions.
- Define functional and non-functional requirements.
- Extract business rules, constraints, state transitions, and edge cases.
- Resolve ambiguities and contradictions in the source specification.
- Define acceptance criteria for requirements where practical.
- Assign stable requirement identifiers and maintain traceability to design and tests.

**Expected outputs:**
- `docs/02-requirements-analysis.md` or an SRS document.
- Use-case descriptions and diagrams where useful.
- Business rules and state-transition definitions.
- Requirements traceability records.
- Open-issues / assumptions list.

**Exit criteria:** The in-scope requirements are sufficiently clear to design; unresolved ambiguities that affect architecture or data integrity are explicitly recorded and have an agreed disposition.

### Stage 3 — System Architecture & Detailed Design

**Purpose:** Define how the system will satisfy the approved requirements.

**Activities:**
- Define the system architecture and layer responsibilities.
- Design the conceptual and logical data models / ERD.
- Normalize the relational schema and define primary/foreign keys.
- Select data types and nullability.
- Define declarative constraints and integrity rules.
- Design the indexing strategy based on expected access patterns and queries.
- Design required SQL views and their intended consumers.
- Define important security, file-storage, transaction, audit, and error-handling decisions.
- Record significant decisions and their rationale.

**Expected outputs:**
- Architecture and design documentation.
- ERD and relational schema.
- Data dictionary.
- Constraints and indexing design.
- SQL view specifications.
- Architecture Decision Records (ADRs) for significant trade-offs, where useful.

**Exit criteria:** The design is internally consistent, covers the agreed requirements, and is detailed enough to implement. Known design issues that could invalidate the schema or core workflows must be resolved before database construction.

**Boundary clarification:** Designing indexes and views belongs to design. Writing and executing the SQL scripts that create them belongs to implementation/construction.

### Stage 4 — Implementation & Construction

**Purpose:** Turn the approved design into a working system.

Implementation is divided into three workstreams:

#### 4.1 Database Implementation

**Activities:**
- Create and execute SQL scripts for tables, keys, constraints, indexes, views, and initial/reference data.
- Build the database from a clean environment using the documented script order.
- Verify relationships, constraints, representative queries, and expected data behavior.
- Keep schema changes under version control.

**Expected outputs:**
- Version-controlled SQL scripts under `database/`.
- `docs/03-database-architecture.md`.
- A successfully created and verified development database.

**Exit criteria:** The database can be created from a clean state using the documented scripts; schema objects and essential integrity rules are verified; known defects are resolved or explicitly tracked.

#### 4.2 Core Infrastructure

**Activities:**
- Create the Visual Studio solution and projects (`DVLD.UI`, `DVLD.BLL`, `DVLD.DAL`).
- Configure project references to enforce the dependency direction.
- Implement connection/configuration handling without committing secrets.
- Establish foundational ADO.NET patterns and error-handling conventions.
- Add shared infrastructure only where a real cross-cutting need exists.

**Expected outputs:**
- Visual Studio solution and project structure under `src/`.
- Working database connectivity.
- Documented configuration and development setup.

**Exit criteria:** The solution builds, layer references follow the architecture, and a minimal database operation can be executed through the intended boundaries.

#### 4.3 Iterative Feature Development (Vertical Slices)

Build functional slices in a dependency-aware order. The initial sequence is:

1. People Management.
2. Users & Authentication / Authorization.
3. System Settings and lookup configuration.
4. Local Driving License Applications and Testing Workflow.
5. License Issuance, Renewal, and Replacement.
6. Detentions and Releases.
7. International Licenses.

The sequence may be adjusted when dependency analysis or testing demonstrates a better order.

**Exit criteria for each slice:** Its agreed acceptance criteria pass, relevant tests pass, architecture boundaries are respected, documentation is updated, and the change is reviewed and integrated.

### Stage 5 — Verification & Validation

**Purpose:** Establish that the implementation conforms to the design and satisfies user needs.

Verification and validation are continuous activities during Stages 3 and 4, followed by system-level testing when the integrated application is sufficiently complete.

**Activities:**
- Unit testing of business rules and individual components.
- Integration testing across DAL, BLL, and SQL Server.
- Workflow and regression testing.
- System and acceptance testing against requirements.
- Security checks for authentication, authorization, input handling, and data access.
- Performance testing using representative data and recorded acceptance thresholds.
- Defect tracking, prioritization, correction, and retesting.

**Expected outputs:**
- Test cases and test results.
- Defect records and resolutions.
- Requirements-to-test traceability.
- Performance findings and tuning records.
- Release readiness review.

**Exit criteria:** Critical workflows pass their acceptance tests; no unresolved critical defects remain; known limitations are documented; and release criteria are met.

### Stage 6 — Deployment & Release

**Purpose:** Package and deliver a reproducible, usable version of the application.

**Activities:**
- Produce a release build and installer/package appropriate to the target environment.
- Document prerequisites and installation steps.
- Configure database deployment and connection settings safely.
- Test installation and startup on a clean target environment.
- Prepare backup and restore instructions.
- Publish release notes and a versioned GitHub release when appropriate.

**Expected outputs:**
- Release build/package.
- Installation and configuration instructions.
- Database setup/upgrade instructions.
- Release notes and version tag.

**Exit criteria:** The release can be installed and started in the documented environment, required configuration is supplied safely, and the release has passed its agreed deployment checks.

### Stage 7 — Operations & Maintenance

**Purpose:** Keep the delivered system reliable and improve it in a controlled way.

**Activities:**
- Diagnose and fix defects.
- Manage enhancements and change requests.
- Monitor application/database performance where operational telemetry exists.
- Maintain backups and periodically test restoration.
- Apply controlled database and application updates.
- Review security and access permissions.
- Keep documentation and release history current.

**Expected outputs:**
- Maintenance releases and change records.
- Updated documentation.
- Backup/restore evidence and operational notes.

**Exit criteria:** Maintenance changes are tested, reviewed, documented, and released through the same controlled workflow.

---

## 5. Verification, Quality & Definition of Done

Testing is not postponed until the end. Each design or implementation increment must have a proportionate verification activity.

### 5.1 Verification by Work Type

| Work type | Minimum verification examples |
| :--- | :--- |
| Requirements | Review for clarity, consistency, testability, and traceability |
| Database design | ERD/schema review, key and cardinality review, normalization and constraint review |
| SQL implementation | Execute scripts on a clean database; test constraints, relationships, indexes, views, and representative queries |
| DAL | Test parameter handling, mapping, resource disposal, error behavior, and database interaction |
| BLL | Test business rules, state transitions, permissions, and invalid scenarios |
| UI | Test input validation, workflow behavior, error presentation, and responsiveness |
| Integrated feature | Test end-to-end scenarios and regression impact |
| Release | Test installation, configuration, startup, and database setup |

### 5.2 Definition of Done

A feature, database change, or milestone is not considered complete merely because code has been written. Its completion checklist should include, as applicable:

- The related requirement or change is identified.
- The design and impacted documentation are updated.
- Acceptance criteria are clear and satisfied.
- Relevant tests pass and results are reviewable.
- No known critical defect is left unresolved.
- Security, integrity, and error-handling implications are considered.
- Code and database changes follow the agreed architecture and conventions.
- No passwords, connection secrets, or other environment-specific secrets are committed.
- The change has been reviewed and is ready to merge.

Not every item applies to every documentation-only or code-only change; the review should record any non-applicable items where needed.

---

## 6. Requirements Traceability & Change Control

### 6.1 Traceability

Important requirements should be traceable through the project:

`Requirement → Business Rule / Design Decision → Database or Application Component → Test Case`

Stable requirement IDs should be added to the requirements baseline. The team should be able to identify which design elements and tests implement each important requirement, especially legal-history rules, eligibility checks, fees, test sequencing, and authorization.

### 6.2 Controlled Change Process

When a new finding requires changing an approved requirement or design:

1. Record the issue and its reason.
2. Identify affected requirements, diagrams, schema objects, code, tests, and documentation.
3. Assess impact on data integrity, compatibility, security, schedule, and existing records.
4. Agree on the proposed change before implementation.
5. Update the affected artifacts and traceability links.
6. Implement and test the change on a feature branch.
7. Review and merge it through the normal Git workflow.

This process allows the design to evolve without losing control of decisions or creating contradictory documents.

---

## 7. Risk Management

Risks must be reviewed as the project evolves. The following are initial engineering risks and mitigations:

| Risk | Potential impact | Mitigation |
| :--- | :--- | :--- |
| UI thread blocked by database I/O | Unresponsive application | Use supported asynchronous I/O patterns and test long-running operations |
| ADO.NET resources not disposed | Resource pressure or connection-pool exhaustion | Apply deterministic disposal and review all database access paths |
| SQL injection or unsafe data access | Unauthorized access or data corruption | Use parameterized SQL and validate authorization at the BLL boundary |
| Multi-step operation partially succeeds | Inconsistent licensing or payment-related state | Use transactions for operations that must be atomic |
| Tight coupling between layers | Difficult maintenance and replacement of UI | Enforce project-reference rules and review boundaries |
| Requirements ambiguity | Incorrect schema or business workflow | Record open issues and resolve high-impact ambiguities before implementation |
| Uncontrolled schema changes | Environment drift and deployment failures | Version-control database scripts and test clean database creation |
| Incorrect or missing historical data | Loss of legal/operational auditability | Enforce referential integrity, audit relevant changes, and avoid destructive deletion of required history |
| File paths become invalid or files are lost | Missing citizen/document images | Define storage, access, backup, and restore procedures; test them |

---

## 8. Version Control & Repository Governance

### 8.1 Repository Structure

```text
DVLD-Management-System/
├── .gitignore
├── README.md
├── docs/
│   ├── 01-planning.md
│   ├── 02-requirements-analysis.md
│   └── 03-database-architecture.md
├── database/
│   ├── 01_CreateTables.sql
│   ├── 02_Indexes.sql
│   ├── 03_Views.sql
│   └── 04_SeedData.sql
└── src/
    ├── DVLD.UI/
    ├── DVLD.BLL/
    └── DVLD.DAL/
```

This is the intended structure. Actual files and projects should be added as their corresponding work is completed.

### 8.2 Branching Strategy

Use a feature-branch workflow:

- **`main`:** Stable, reviewed baseline. Do not use it for day-to-day development.
- **`feature/<work-item>`:** Work on one coherent architecture milestone or functional slice.
- **`fix/<short-description>`:** A focused defect correction when it is useful to separate it from feature work.

Do not create a branch for every tiny task. Group related changes into a reviewable unit. Merge only after the relevant checks pass. Repository protection settings should be enabled on GitHub where available; local branch naming alone does not enforce protection.

**Current working branch recorded in the handoff:** `feature/database-architecture`. Verify the actual local branch and working tree before making changes.

### 8.3 Commit Convention

Use Conventional Commit-style prefixes:

- `docs:` Documentation, diagrams, and architectural decisions.
- `db:` Database schema, constraints, indexes, views, and seed scripts.
- `feat:` New application capabilities.
- `fix:` Bug fixes and validation corrections.
- `refactor:` Structural changes without intended behavior changes.
- `test:` Automated tests and test infrastructure.
- `build:` Build, tooling, or CI configuration changes.

Examples:

```bash
git commit -m "docs: define project lifecycle and exit criteria"
git commit -m "db: add license and application indexes"
git commit -m "test: cover application eligibility rules"
```

### 8.4 Pull Request / Merge Checklist

Before merging a feature branch into `main`:

- Confirm the change addresses an agreed work item or requirement.
- Review the diff for unrelated changes and accidental files/secrets.
- Run the relevant tests or database verification steps.
- Update documentation and scripts affected by the change.
- Confirm the branch is based on the current intended target branch.
- Record any remaining limitations in the pull request description.

For a solo project, a pull request is still useful as a deliberate self-review and a durable record of the change.

---

## 9. Project Roadmap & Current Status

Statuses below describe the project position recorded in the handoff and uploaded documents. They must be confirmed against the actual repository and executed database before being treated as verified implementation status.

| # | Lifecycle workstream | Main deliverables | Recorded status |
| :---: | :--- | :--- | :--- |
| 0 | Initiation & Scope | Project overview and scope | Initial project definition documented |
| 1 | Planning | `01-planning.md`, roadmap, risks, Git workflow | Planning baseline documented; this revision clarifies the lifecycle |
| 2 | Requirements Engineering | `02-requirements-analysis.md`, business rules, open issues | Analysis document prepared; cross-document alignment and traceability still need review |
| 3 | Architecture & Database Design | ERD, 3NF schema, data types, constraints, indexes and views design | ERD, normalization, data types, and constraints reported complete; indexing and views design remain |
| 4.1 | Database Implementation | Ordered SQL scripts and verified database | Not yet confirmed as executed; scripts and documentation remain |
| 4.2 | Core Infrastructure | Visual Studio solution, layer projects, configuration, ADO.NET foundation | Not started according to handoff |
| 4.3 | Vertical Slice Development | People, users, applications, tests, licenses, detentions, international licenses | Not started according to handoff |
| 5 | System Verification & Validation | Test evidence, regression, performance and security checks | Continuous during implementation; full system testing remains |
| 6 | Deployment & Release | Installable build, setup guide, release notes | Not started |
| 7 | Operations & Maintenance | Maintenance and operational procedures | Future work |

### 9.1 Immediate Work: Complete the Database Foundation

The next work is still within the database architecture and implementation workstream. It must be split into design decisions and executable construction:

**Design work remaining:**
1. Review the current ERD and physical schema against the approved requirements.
2. Resolve open data-model and business-rule questions that affect the schema.
3. Design indexes from expected query patterns and integrity requirements.
4. Define the required views and their consumers.
5. Update the database architecture documentation.

**Construction work after design review:**
1. Prepare the version-controlled SQL scripts in execution order.
2. Execute them against a clean development database.
3. Verify table definitions, keys, constraints, indexes, views, and seed data.
4. Record test evidence and resolve defects.
5. Review and merge the completed database milestone.

### 9.2 Known Alignment Items Before Database Construction

The following items have been identified from the current handoff and requirements-analysis documents. They must be reviewed and recorded as explicit decisions before the database schema is treated as final:

- **Test appointment ownership:** The requirements-analysis document describes a link to `LocalDrivingLicenseApplications`, while the later handoff describes the generalized `Applications` relationship so renewal applications can also schedule a Vision Test. The requirements document and ERD must agree on the approved relationship.
- **Test fee variation:** The source requirements state that test fees may vary by license class, while the current lookup design describes a fee on `TestTypes`. Confirm the fee rules and choose a model that represents them accurately.
- **Fee collection timing:** Reconcile the source wording for service fees with the adopted two-tier application/service-fee interpretation. Document when each fee is charged and stored.
- **Audit consistency:** Confirm which create/update/release actions require actor IDs and timestamps, and make the schema and application behavior consistent with that policy.

These are review items, not assumptions to silently implement. Any final decision must be reflected in the requirements analysis and database design documentation.
