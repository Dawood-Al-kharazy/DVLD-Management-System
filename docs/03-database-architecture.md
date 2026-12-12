# DVLD Management System — Database Architecture

> **حالة الوثيقة:** Approved Database Design Baseline — معتمدة كمرجع تصميم، وليست إثباتًا على إنشاء قاعدة البيانات  
> **المرحلة:** Stage 3 — System Architecture & Detailed Design  
> **قاعدة البيانات المستهدفة:** Microsoft SQL Server  
> **نطاق الوثيقة:** التصميم المنطقي والفيزيائي المقترح، قواعد التكامل، الفهارس، والـViews. لا تحتوي هذه الوثيقة على سكربتات إنشاء قاعدة البيانات.

---

## 1. الغرض وحدود الوثيقة

تحدد هذه الوثيقة التصميم المقترح لقاعدة بيانات نظام **Driving & Vehicle License Department (DVLD)**. وهي المرجع التصميمي المعتمد الذي تُبنى عليه ملفات SQL في Stage 4. أي تغيير لاحق يجب أن يمر بمراجعة موثقة.

تغطي الوثيقة:

- نموذج البيانات والعلاقات (ERD).
- الجداول والأعمدة والمفاتيح وأنواع البيانات.
- قواعد التطبيع وسلامة البيانات.
- استراتيجية الفهارس (Indexing Strategy).
- مواصفات SQL Views واستخداماتها.
- القرارات التصميمية وملاحظات التنفيذ اللاحقة.

**حدود مهمة:** وجود جدول أو فهرس أو View في هذه الوثيقة يعني أنه جزء من التصميم المقترح فقط. لا يعني أنه أُنشئ في SQL Server. إنشاء الكائنات الفعلية سيتم لاحقًا في Stage 4 باستخدام ملفات SQL محفوظة في Git.

## 2. مصادر التصميم وطريقة التعامل معها

اعتمد إعداد هذه الوثيقة على:

1. وثيقة المتطلبات الأصلية `DVLD - Project 1 - Requirements v1`، وبالأخص خدمات النظام وفئات الرخص والاختبارات وإدارة الأشخاص والطلبات والمستخدمين والحجز.
2. `docs/02-requirements-analysis.md`، باعتبارها تحليلًا للمتطلبات وقرارات المعالجة السابقة.
3. `dvld_project_handoff_document.md`، لاستعادة المخطط ذي الجداول الستة عشر والقرارات التي وصل إليها العمل السابق. هذه الوثيقة **مرجع تسليم للمحادثة وليست ملفًا رسميًا في مستودع المشروع**.
4. `docs/01-planning.md`، لتحديد الحد الفاصل بين التصميم والتنفيذ.

عند وجود تعارض بين المصدر الأصلي وقرار ورد في وثيقة التسليم، يُذكر بوضوح وتوثق طريقة التعامل معه في قسم القرارات وملاحظات التنفيذ.

## 3. السياق الوظيفي الذي يجب أن يدعمه التصميم

### 3.1 الخدمات السبع

| ID المقترح | الخدمة | البيانات الإضافية التي تحتاجها |
|---:|---|---|
| 1 | New Local Driving License (First-Time) | فئة الرخصة المطلوبة، المستندات، الاختبارات الثلاثة |
| 2 | Retake Test | الاختبار السابق الراسب ونوع الاختبار المعاد |
| 3 | Renew Driving License | الرخصة المحلية المستهدفة، وفحص النظر |
| 4 | Replacement for Lost License | الرخصة المحلية المستهدفة |
| 5 | Replacement for Damaged License | الرخصة المحلية المستهدفة وإثبات استلام البطاقة التالفة |
| 6 | Release Detained License | سجل الحجز المستهدف والغرامة |
| 7 | New International License | الرخصة المحلية المؤهلة التي ستُبنى عليها الرخصة الدولية |

هذه الأرقام هي قيم Seed Data مقترحة لـ`ApplicationTypeID`، ويجب أن تطابقها بيانات التهيئة وطبقة BLL.

### 3.2 فئات الرخص

| ID | الفئة | الحد الأدنى للعمر | الصلاحية الافتراضية | رسوم الفئة |
|---:|---|---:|---:|---:|
| 1 | Small Motorcycles | 18 | 5 سنوات | 15 |
| 2 | Heavy Motorcycles | 21 | 5 سنوات | 30 |
| 3 | Ordinary Driving License | 18 | 10 سنوات | 20 |
| 4 | Commercial (Taxi / Limousine) | 21 | 10 سنوات | 200 |
| 5 | Agricultural Vehicles | 21 | 10 سنوات | 50 |
| 6 | Small & Medium Buses | 21 | 10 سنوات | 250 |
| 7 | Trucks & Heavy Vehicles | 21 | 10 سنوات | 300 |

القيم المالية أعلاه مأخوذة من مواصفات المشروع، وتُخزن في `LicenseClasses`. لا تُعامل هذه القيم كبيانات ثابتة في الكود؛ يمكن للإدارة تعديل الرسوم والعمر والصلاحية وفق المتطلبات.

قيم `ServiceFee` المقترحة في Seed Data: Renew = 10، Lost Replacement = 20، Damaged Replacement = 20، International License = 20. تكون NULL للخدمة التي يعتمد رسمها على فئة الرخصة أو الاختبار أو غرامة الحجز. جميع أنواع الطلبات تحمل `ApplicationFee = 5` بحسب قائمة الخدمات في المتطلبات الأصلية. يسجل `Payments` كل عملية تحصيل مستقلة؛ وتطبق BLL توقيت التحصيل المعتمد في القسم 12 مع إبقاء تعارض صياغة التوقيت الأصلي موثقًا.

### 3.3 الاختبارات

توجد ثلاثة أنواع: Vision وTheory وPractical. يجب احترام ترتيب الاختبارات في مسار إصدار الرخصة لأول مرة. تنص المتطلبات أيضًا على أن رسوم الاختبار تعتمد على فئة الرخصة؛ لذلك لا يكفي تخزين رسم واحد في `TestTypes` إذا كان السعر يختلف بين الفئات.

التصميم المقترح يستخدم جدول ربط `LicenseClassTestFees` لتخزين رسم كل زوج (License Class, Test Type). المبالغ النهائية لكل زوج يجب أن تُراجع وتُدخل في Seed Data من قائمة أسعار معتمدة؛ لا نفترض أسعارًا غير مذكورة.

## 4. مبادئ التصميم

1. **Relational integrity first:** كل علاقة دائمة يجب أن تكون ممثلة بمفتاح خارجي مناسب.
2. **No destructive deletion for historical records:** استخدام `ON DELETE NO ACTION` للعلاقات التاريخية، وتعطيل السجلات أو تغيير حالتها بدل حذفها.
3. **Separate configuration from transactions:** جداول القوائم والأسعار صغيرة نسبيًا، بينما الطلبات والمواعيد والاختبارات والتراخيص والمدفوعات سجلات تشغيلية متنامية.
4. **Store facts once; store financial events explicitly:** لا نكرر بيانات الشخص في الطلب أو الرخصة. أما المبالغ التي دُفعت فعليًا فتُسجل كأحداث مالية مستقلة في `Payments`.
5. **Preserve historical prices:** عند الدفع، يُحفظ المبلغ الفعلي في سجل الدفع؛ تعديل سعر الفئة أو الاختبار لاحقًا لا يغير الدفع القديم.
6. **Audit important operations:** كل عملية تغيير حساسة تسجل المستخدم والوقت في `AuditLogs`، بالإضافة إلى حقول الإنشاء الموجودة في الجداول التشغيلية.
7. **Business rules belong in BLL, database enforces invariants:** قواعد العبور بين عدة جداول تنفذ في BLL داخل Transaction، بينما تفرض قاعدة البيانات المفاتيح والقيود والفهارس الفريدة الممكنة.
8. **Avoid speculative indexing:** لا ننشئ فهرسًا لكل عمود. كل فهرس يجب أن يخدم استعلامًا معروفًا أو قاعدة تفرد/تكامل.

## 5. ERD — النموذج العلاقي المعتمد

يعرض ملف diagrams.net المصاحب العلاقات الأساسية بأسلوب Chen. صفحة Overview تعرض العلاقات الوظيفية الأساسية، وتوجد صفحة خامسة مستقلة لعلاقات الإسناد والتدقيق (Audit Attribution) حتى تبقى Cardinality لهذه المفاتيح واضحة دون تشابك المخطط الرئيسي.

ملف ERD المستقل القابل للتحرير: [`03-database-architecture.drawio`](./03-database-architecture.drawio).

أُعدّ الرسم باستخدام **Chen Notation**:
- المستطيلات تمثل الكيانات (Entities).
- المعينات تمثل العلاقات (Relationships).
- البيضاويات تمثل الصفات (Attributes)، مع تمييز PK وFK.
- تظهر Cardinality عند أطراف العلاقات.

يتكون ملف diagrams.net من صفحة Overview تعرض العلاقات بين الكيانات الـ21، وثلاث صفحات تفصيلية تعرض صفات كل كيان، وصفحة أخيرة لعلاقات التدقيق والإسناد بين المستخدمين وبقية السجلات.


### 5.1 ملاحظات على العلاقات

- `Applications` هو رأس الطلب المشترك للخدمات السبع. تفاصيل كل نوع خدمة تحفظ في جدول امتداد متخصص عند الحاجة.
- `TestAppointments.ApplicationID` يشير إلى الطلب الأصلي الجاري اختباره، وليس إلى طلب إعادة الفحص. بذلك يمكن ربط اختبار النظر بطلب تجديد أيضًا.
- `RetakeTestApplications` يربط طلب إعادة الفحص بالاختبار السابق الذي رسب فيه المتقدم.
- `LicenseServiceApplications` يحدد الرخصة المحلية التي يستهدفها طلب التجديد أو بدل الفاقد أو بدل التالف. أما الرخصة الدولية فتحتفظ بالرخصة المحلية المصدر مباشرة في `InternationalLicenses.IssuedUsingLocalLicenseID` لتجنب تكرار نفس العلاقة في جدولين.
- `DetainedLicenses.ReleaseApplicationID` يربط سجل الحجز بطلب فك الحجز الذي أنهى ذلك الحجز.
- `Payments` يسمح بتسجيل دفعات متعددة للطلب الواحد (مثل ApplicationFee وServiceFee)، ودفعة واحدة مرتبطة بموعد الاختبار.
- `AuditLogs` سجل عام؛ لا يملك FK إلى كل جدول أعمال لأن `EntityName` و`RecordKey` يشيران إلى أنواع سجلات مختلفة. يرتبط بالمستخدم المنفذ فقط.

## 6. قاموس البيانات — Data Dictionary (21 Tables)

### 6.1 قواعد مشتركة للأنواع والتسمية

- `INT IDENTITY(1,1)` للمفاتيح التشغيلية ذات النمو الطبيعي.
- `TINYINT` للقيم المحدودة مثل أنواع الخدمات والاختبارات والحالات.
- `SMALLINT` لمعرفات قوائم قد تتجاوز عددًا صغيرًا من القيم، مثل الدول.
- `DATE` لتاريخ الميلاد، و`DATETIME2(0)` للتوقيتات التشغيلية.
- `DECIMAL(9,2)` للرسوم والمبالغ وفق نطاق المشروع الحالي.
- `VARCHAR` للبيانات النصية ذات الطابع التقني/ASCII مثل أسماء الدخول وأرقام الهوية والبريد، و`NVARCHAR` للنصوص التي قد تتضمن العربية.
- تُخزن التوقيتات في قاعدة البيانات بصيغة UTC باستخدام `SYSUTCDATETIME()` كقيمة افتراضية عند الإنشاء، ثم تحول إلى توقيت العرض في التطبيق.
- أسماء الجداول والأعمدة بصيغة PascalCase، والمفاتيح باسم الكيان متبوعًا بـ`ID`.

> إذا كان نطاق الرسوم أو حجم البيانات المتوقع سيتجاوز سعة `DECIMAL(9,2)` أو `INT`، يجب تعديل النوع قبل التنفيذ؛ لا نحتاج إلى استخدام `BIGINT` لكل جدول احتياطًا دون مبرر.

### 6.2 جداول الإعدادات والقوائم (Configuration & Lookup)

#### 1. `Countries`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| CountryID | SMALLINT IDENTITY(1,1) | No | PK | معرف الدولة |
| CountryName | NVARCHAR(60) | No | UNIQUE | اسم الدولة |

#### 2. `ApplicationTypes`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| ApplicationTypeID | TINYINT | No | PK | معرف خدمة من القيم 1–7 |
| ApplicationTypeTitle | NVARCHAR(100) | No | UNIQUE | اسم الخدمة |
| ApplicationFee | DECIMAL(9,2) | No | CHECK >= 0 | رسم الطلب الأساسي؛ القيمة الحالية في المتطلبات 5 |
| ServiceFee | DECIMAL(9,2) | Yes | CHECK IS NULL OR >= 0 | رسم ثابت إضافي للخدمة إن وجد؛ NULL للخدمات ذات الرسم المتغير |

ملاحظات: `ServiceFee` المقترح يستخدم للخدمات ذات الرسم الثابت مثل التجديد والبدل والدولية. لا يستخدم لفئة الرخصة أو رسم الاختبار أو غرامة الحجز؛ لكل منها مصدر سعر مستقل. توقيت تحصيل الرسم يُحسم في قواعد العمل، ولا يحدده هذا العمود.

#### 3. `LicenseClasses`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| LicenseClassID | TINYINT | No | PK | معرف الفئة |
| ClassName | NVARCHAR(50) | No | UNIQUE | اسم الفئة |
| ClassDescription | NVARCHAR(250) | No | — | وصف الفئة |
| MinimumAllowedAge | TINYINT | No | CHECK BETWEEN 16 AND 100 | الحد الأدنى للعمر |
| DefaultValidityLength | TINYINT | No | CHECK > 0 | مدة صلاحية الرخصة بالسنوات |
| ClassFees | DECIMAL(9,2) | No | CHECK >= 0 | رسم إصدار هذه الفئة |

#### 4. `TestTypes`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| TestTypeID | TINYINT | No | PK | معرف نوع الاختبار |
| TestTypeTitle | NVARCHAR(50) | No | UNIQUE | Vision / Theory / Practical |
| TestTypeDescription | NVARCHAR(250) | Yes | — | وصف الاختبار |

لا يحتوي هذا الجدول على رسم موحد؛ لأن متطلبات المشروع تنص على اختلاف رسم الاختبار بحسب فئة الرخصة.

#### 5. `LicenseClassTestFees` **(جدول إضافي موصى به)**

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| LicenseClassID | TINYINT | No | PK part, FK → LicenseClasses | فئة الرخصة |
| TestTypeID | TINYINT | No | PK part, FK → TestTypes | نوع الاختبار |
| TestFee | DECIMAL(9,2) | No | CHECK >= 0 | رسم هذا الاختبار لهذه الفئة |

المفتاح الأساسي مركب `(LicenseClassID, TestTypeID)`. يضمن وجود سعر واحد حالي لكل زوج. سجل الدفع يحفظ السعر الذي دفعه المستخدم فعلًا حتى لو تغير جدول الأسعار لاحقًا. يجب تعبئة المصفوفة بالأسعار المعتمدة قبل الإطلاق.

#### 6. `SystemSettings`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| SettingID | TINYINT | No | PK, CHECK = 1 | يفرض سجل إعدادات واحدًا |
| DefaultInternationalLicenseValidityYears | TINYINT | No | CHECK > 0 | مدة الرخصة الدولية الافتراضية |

يجب أن تحتوي قاعدة البيانات على سجل واحد فقط. يمكن فرض ذلك بمفتاح وقيد `CHECK`، مع التحقق من وجود السجل في Seed Data.

### 6.3 جداول الأشخاص والمستخدمين والسائقين

#### 7. `Persons`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| PersonID | INT IDENTITY(1,1) | No | PK | المعرف الداخلي |
| NationalNo | VARCHAR(20) | No | UNIQUE | الرقم الوطني، لا يتكرر |
| FirstName | NVARCHAR(30) | No | — | الاسم الأول |
| SecondName | NVARCHAR(30) | No | — | الاسم الثاني |
| ThirdName | NVARCHAR(30) | Yes | — | الاسم الثالث؛ اختياري |
| LastName | NVARCHAR(30) | No | — | اسم العائلة |
| DateOfBirth | DATE | No | BLL validation: must not be in the future | تاريخ الميلاد |
| Gender | TINYINT | No | CHECK IN (0,1) | رمز الجنس وفق قاموس النظام |
| Address | NVARCHAR(250) | No | — | العنوان |
| Phone | VARCHAR(20) | No | — | رقم الهاتف مع رمز الدولة عند الحاجة |
| Email | VARCHAR(254) | Yes | — | البريد الإلكتروني |
| NationalityCountryID | SMALLINT | No | FK → Countries | الجنسية |
| ImagePath | NVARCHAR(260) | Yes | — | مسار الصورة داخل Storage |
| CreatedByUserID | INT | Yes | FK → Users | المستخدم المنشئ؛ يسمح بـNULL للتهيئة الأولية فقط |
| CreatedAtUtc | DATETIME2(0) | No | DEFAULT SYSUTCDATETIME() | وقت الإنشاء |

يبقى `ThirdName` اختياريًا لأن الاسم الرباعي قد لا يتوفر لكل شخص، ولا يوجد في المتطلبات ما يفرض إلزاميته.

#### 8. `Users`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| UserID | INT IDENTITY(1,1) | No | PK | معرف المستخدم |
| PersonID | INT | No | UNIQUE, FK → Persons | ربط حساب المستخدم بشخص واحد |
| UserName | VARCHAR(30) | No | UNIQUE | اسم الدخول |
| PasswordHash | VARCHAR(255) | No | — | ناتج خوارزمية Password Hashing، لا كلمة المرور الأصلية |
| Permissions | INT | No | DEFAULT 0 | Bitwise permission flags |
| IsActive | BIT | No | DEFAULT 1 | حالة الحساب |
| CreatedByUserID | INT | Yes | FK → Users | منشئ الحساب؛ NULL لحساب التهيئة الأول |
| CreatedAtUtc | DATETIME2(0) | No | DEFAULT SYSUTCDATETIME() | وقت الإنشاء |

يجب ألا تُحفظ كلمات المرور كنص صريح. قيمة `PasswordHash` تحفظ صيغة الهاش الكاملة مع بيانات الخوارزمية/الملح عند استخدام صيغة تخزين ذاتية الوصف. يجب حسم خوارزمية الهاش في تصميم الأمان قبل التنفيذ.

قيم الصلاحيات المقترحة من وثيقة التسليم: `Admin = -1`, `ManagePeople = 1`, `ManageUsers = 2`, `ManageApplications = 4`, `ManageLocalLicenses = 8`, `ManageInternationalLicenses = 16`, `ManageDetentions = 32`, `ManageSystemSettings = 64`. يجب أن تكون هذه القيم موحدة بين C# والبيانات المحفوظة، وأن يتم فحصها في BLL.

#### 9. `Drivers`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| DriverID | INT IDENTITY(1,1) | No | PK | معرف السائق |
| PersonID | INT | No | UNIQUE, FK → Persons | كل شخص يتحول إلى سائق مرة واحدة |
| CreatedByUserID | INT | No | FK → Users | الموظف الذي أنشأ سجل السائق |
| CreatedAtUtc | DATETIME2(0) | No | DEFAULT SYSUTCDATETIME() | وقت الإنشاء |

ينشأ سجل `Drivers` عند إصدار أول رخصة محلية للشخص، وتربط به الرخص اللاحقة.

### 6.4 جداول الطلبات والخدمات والمستندات

#### 10. `Applications`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| ApplicationID | INT IDENTITY(1,1) | No | PK | رقم الطلب الداخلي |
| ApplicantPersonID | INT | No | FK → Persons | مقدم الطلب |
| ApplicationDateUtc | DATETIME2(0) | No | DEFAULT SYSUTCDATETIME() | تاريخ/وقت تقديم الطلب |
| ApplicationTypeID | TINYINT | No | FK → ApplicationTypes | نوع الخدمة |
| ApplicationStatus | TINYINT | No | CHECK IN (1,2,3) | 1 New, 2 Cancelled, 3 Completed |
| LastStatusDateUtc | DATETIME2(0) | No | — | آخر وقت تغيرت فيه الحالة |
| CreatedByUserID | INT | No | FK → Users | الموظف الذي أنشأ الطلب |

لا نخزن `PaidFees` كمجموع داخل `Applications`؛ لأن الطلب قد يتضمن أكثر من دفعة في أوقات مختلفة. تحفظ الدفعات كسجلات مستقلة في `Payments`، ويُحسب الإجمالي عند الاستعلام.

#### 11. `LocalDrivingLicenseApplications`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| ApplicationID | INT | No | PK and FK → Applications | نفس معرف الطلب الأساسي؛ امتداد 1:1 |
| LicenseClassID | TINYINT | No | FK → LicenseClasses | فئة الرخصة المطلوبة لأول مرة |

استخدام `ApplicationID` كمفتاح أساسي وخارجي في الوقت نفسه يقلل مفتاحًا بديلًا لا يضيف معنى؛ لأن هذا الجدول امتداد واحد-إلى-واحد لرأس الطلب.

#### 12. `LicenseServiceApplications` **(جدول إضافي موصى به)**

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| ApplicationID | INT | No | PK and FK → Applications | طلب خدمة تتعلق برخصة محلية موجودة |
| TargetLicenseID | INT | No | FK → Licenses | الرخصة التي يجري تجديدها أو استبدالها أو استخدامها لإصدار دولية |
| OriginalCardReceived | BIT | Yes | — | هل استلمت البطاقة الأصلية؟ NULL للخدمات التي لا تتطلب تسليمها |

يستخدم لطلبات Renew وLost Replacement وDamaged Replacement فقط. طلب International License يخزن الرخصة المحلية المصدر في `InternationalLicenses.IssuedUsingLocalLicenseID`، ولا يكررها هنا. معنى `OriginalCardReceived` يطبق حسب نوع الخدمة: التجديد وبدل التالف يتطلبان الاستلام وفق المتطلبات؛ بدل الفاقد لا يتطلب تسليم بطاقة غير موجودة، لذلك تكون القيمة NULL. يتحقق BLL من مطابقة نوع الطلب للبيانات.

#### 13. `RetakeTestApplications` **(جدول إضافي موصى به)**

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| ApplicationID | INT | No | PK and FK → Applications | طلب إعادة الاختبار |
| PreviousTestID | INT | No | FK → Tests | الاختبار السابق الذي رسب فيه المتقدم |

هذا الربط ضروري لأن إعادة الاختبار تُطلب باستخدام رقم الاختبار السابق. لا يكفي تخزين `RetakeTestApplicationID` في الموعد دون معرفة الاختبار الفاشل الذي أنشأ طلب الإعادة.

#### 14. `ApplicantDocuments`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| DocumentID | INT IDENTITY(1,1) | No | PK | معرف المستند |
| ApplicationID | INT | No | FK → LocalDrivingLicenseApplications.ApplicationID | طلب الرخصة لأول مرة |
| DocumentType | TINYINT | No | CHECK IN (1,2,3) | 1 National ID, 2 Passport, 3 Training Certificate |
| FilePath | NVARCHAR(260) | No | — | مسار نسبي إلى ملف في Storage |
| UploadedByUserID | INT | No | FK → Users | من رفع المستند |
| UploadedAtUtc | DATETIME2(0) | No | DEFAULT SYSUTCDATETIME() | وقت الرفع |
| VerifiedByUserID | INT | Yes | FK → Users | من تحقق من المستند |
| VerifiedAtUtc | DATETIME2(0) | Yes | — | وقت التحقق |

يدعم `DocumentType` بطاقة الهوية الوطنية أو جواز السفر كمستند هوية، إضافة إلى شهادة التدريب. قيد تحقق: إما أن يكون `VerifiedByUserID` و`VerifiedAtUtc` كلاهما NULL، أو كلاهما غير NULL. يمكن الاحتفاظ بأكثر من نسخة من المستند لتوثيق إعادة الرفع؛ لا نستخدم `UNIQUE(ApplicationID, DocumentType)` ما لم يُعتمد أن كل نوع مستند يسمح بنسخة واحدة فقط.

### 6.5 جداول الاختبارات والمواعيد

#### 15. `TestAppointments`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| TestAppointmentID | INT IDENTITY(1,1) | No | PK | معرف الموعد |
| ApplicationID | INT | No | FK → Applications | الطلب الأصلي الذي يُجرى الاختبار ضمن مساره |
| TestTypeID | TINYINT | No | FK → TestTypes | نوع الاختبار |
| AppointmentDateUtc | DATETIME2(0) | No | — | تاريخ/وقت الموعد |
| CreatedByUserID | INT | No | FK → Users | الموظف الذي حجز الموعد |
| IsLocked | BIT | No | DEFAULT 0 | يصبح 1 بعد تسجيل نتيجة الاختبار وفق النموذج الحالي |
| RetakeTestApplicationID | INT | Yes | FK → RetakeTestApplications.ApplicationID | طلب إعادة الاختبار الذي موّل هذا الموعد، إن وجد |

لا يوجد `PaidFees` هنا؛ رسوم الموعد تسجل في `Payments` بنوع TestFee. `ApplicationID` هو طلب الرخصة الأصلي أو التجديد، بينما `RetakeTestApplicationID` يشير مباشرة إلى امتداد طلب إعادة الفحص `RetakeTestApplications.ApplicationID` لضمان المرجعية على مستوى قاعدة البيانات. يضاف هذا الـFK بعد إنشاء `Tests` و`RetakeTestApplications` بسبب الاعتماد الدائري في نموذج الاختبارات.

#### 16. `Tests`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| TestID | INT IDENTITY(1,1) | No | PK | معرف نتيجة الاختبار |
| TestAppointmentID | INT | No | UNIQUE, FK → TestAppointments | لكل موعد نتيجة واحدة كحد أقصى |
| TestResult | BIT | No | — | Pass / Fail |
| Score | TINYINT | Yes | CHECK BETWEEN 0 AND 100 | الدرجة عند وجودها؛ لا تُشترط لكل الاختبارات |
| Notes | NVARCHAR(500) | Yes | — | ملاحظات الفاحص |
| TestedAtUtc | DATETIME2(0) | No | — | وقت إجراء الاختبار فعليًا |
| CreatedByUserID | INT | No | FK → Users | الموظف الذي سجل النتيجة |

قيد `UNIQUE(TestAppointmentID)` يحقق علاقة موعد واحد إلى نتيجة واحدة كحد أقصى. وجود نتيجة يعني أن الموعد قد اكتمل ويجب قفله في نفس Transaction.

### 6.6 جداول الرخص والحجز

#### 17. `Licenses`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| LicenseID | INT IDENTITY(1,1) | No | PK | المعرف الداخلي |
| LicenseNumber | VARCHAR(30) | No | UNIQUE | الرقم الظاهر على الرخصة |
| ApplicationID | INT | No | UNIQUE, FK → Applications | الطلب الذي نتج عنه الإصدار |
| DriverID | INT | No | FK → Drivers | حامل الرخصة |
| LicenseClassID | TINYINT | No | FK → LicenseClasses | فئة الرخصة |
| IssueDate | DATE | No | — | تاريخ الإصدار |
| ExpirationDate | DATE | No | CHECK > IssueDate | تاريخ الانتهاء |
| Notes | NVARCHAR(500) | Yes | — | شروط أو ملاحظات الرخصة |
| IsActive | BIT | No | DEFAULT 1 | السجل الحالي غير المستبدل/غير الملغى |
| CreatedByUserID | INT | No | FK → Users | الموظف الذي أصدر الرخصة |
| CreatedAtUtc | DATETIME2(0) | No | DEFAULT SYSUTCDATETIME() | وقت الإصدار في النظام |

`IsActive` لا يعني وحده أن الرخصة غير منتهية اليوم؛ صلاحية الرخصة تُحدد أيضًا بمقارنة `ExpirationDate` بتاريخ اليوم. يعبّر العلم عن كون السجل هو السجل الحالي غير المستبدل أو غير الملغى. عند التجديد أو الاستبدال تُعطل الرخصة السابقة وتحفظ كسجل تاريخي. سبب الإصدار يمكن استخلاصه من `Applications.ApplicationTypeID` المرتبط بالرخصة؛ لذلك لا نكرر `IssueReason` في هذا الجدول.

#### 18. `InternationalLicenses`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| InternationalLicenseID | INT IDENTITY(1,1) | No | PK | المعرف الداخلي |
| InternationalLicenseNumber | VARCHAR(30) | No | UNIQUE | رقم الرخصة الدولية |
| ApplicationID | INT | No | UNIQUE, FK → Applications | طلب الإصدار |
| DriverID | INT | No | FK → Drivers | حامل الرخصة |
| IssuedUsingLocalLicenseID | INT | No | FK → Licenses | الرخصة المحلية المؤهلة، ويجب أن تكون الفئة 3 |
| IssueDate | DATE | No | — | تاريخ الإصدار |
| ExpirationDate | DATE | No | CHECK > IssueDate | تاريخ الانتهاء |
| IsActive | BIT | No | DEFAULT 1 | السجل الدولي الحالي غير المستبدل |
| CreatedByUserID | INT | No | FK → Users | الموظف الذي أصدرها |
| CreatedAtUtc | DATETIME2(0) | No | DEFAULT SYSUTCDATETIME() | وقت الإصدار |

يجب أن يطابق `DriverID` مالك `IssuedUsingLocalLicenseID`. هذا تحقق عابر للجداول ينفذ في BLL داخل Transaction. يجب أن يكون المصدر من الفئة 3، غير منتهي وغير محجوز.

#### 19. `DetainedLicenses`

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| DetainID | INT IDENTITY(1,1) | No | PK | معرف سجل الحجز |
| LicenseID | INT | No | FK → Licenses | الرخصة المحجوزة |
| DetainDate | DATETIME2(0) | No | — | وقت الحجز |
| FineFees | DECIMAL(9,2) | No | CHECK >= 0 | الغرامة المقدرة |
| DetainReason | NVARCHAR(250) | No | — | سبب الحجز |
| CreatedByUserID | INT | No | FK → Users | الموظف الذي سجل الحجز |
| IsReleased | BIT | No | DEFAULT 0 | هل تم فك الحجز؟ |
| ReleaseDate | DATETIME2(0) | Yes | — | وقت فك الحجز |
| ReleasedByUserID | INT | Yes | FK → Users | الموظف الذي فك الحجز |
| ReleaseApplicationID | INT | Yes | UNIQUE filtered, FK → Applications | طلب فك الحجز |

قيد الحالة الذرية:

- إذا `IsReleased = 0` فيجب أن تكون حقول `ReleaseDate` و`ReleasedByUserID` و`ReleaseApplicationID` كلها NULL.
- إذا `IsReleased = 1` فيجب أن تكون الحقول الثلاثة كلها غير NULL.

#### 20. `Payments` **(جدول إضافي موصى به)**

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| PaymentID | BIGINT IDENTITY(1,1) | No | PK | معرف حركة الدفع |
| ApplicationID | INT | Yes | FK → Applications | يستخدم لرسوم الطلب أو الخدمة أو غرامة فك الحجز |
| TestAppointmentID | INT | Yes | FK → TestAppointments | يستخدم لرسوم موعد الاختبار |
| PaymentType | TINYINT | No | CHECK IN (1,2,3,4) | 1 ApplicationFee, 2 ServiceFee, 3 TestFee, 4 DetentionFine |
| Amount | DECIMAL(9,2) | No | CHECK > 0 | المبلغ المقبوض فعليًا |
| PaidAtUtc | DATETIME2(0) | No | DEFAULT SYSUTCDATETIME() | وقت الدفع |
| ReceivedByUserID | INT | No | FK → Users | الموظف الذي استلم المبلغ |
| PaymentReference | VARCHAR(50) | Yes | — | رقم الإيصال أو المرجع إن وجد |

قيد التوجيه:

- إذا `PaymentType = 3` فيجب تعبئة `TestAppointmentID` ويجب أن يكون `ApplicationID` NULL، مع دفعة واحدة كحد أقصى لكل موعد.
- إذا `PaymentType IN (1,2,4)` فيجب تعبئة `ApplicationID` ويجب أن يكون `TestAppointmentID` NULL.
- لا يجوز أن يكون العمودان كلاهما NULL أو كلاهما غير NULL. وتضاف قيود UNIQUE filtered تمنع تكرار دفعة النوع نفسه للطلب أو تكرار دفعة الموعد الواحد؛ التصميم الحالي لا يدعم الأقساط.

هذا الجدول يسجل كل دفعة بشكل مستقل، ويسمح بأن يدفع الطلب رسومه الأساسية ورسوم خدمته في وقتين مختلفين، وأن يسجل رسوم كل موعد اختبار. لا يقرر الجدول توقيت الدفع؛ قواعد العمل هي التي تحدد متى يصبح الدفع مطلوبًا. يفترض التصميم دفعة واحدة لكل نوع رسم على الطلب، ودفعة اختبار واحدة لكل موعد، ولا يفترض دعم الأقساط. سجلات الدفع لا تُعدل أو تُحذف بعد الترحيل؛ أي معالجة لرد المبالغ أو عكسها تحتاج قرارًا ونموذجًا ماليًا مستقلًا قبل إضافتها.

#### 21. `AuditLogs` **(جدول إضافي موصى به)**

| العمود | النوع | Null؟ | المفتاح / القيد | الغرض |
|---|---|---|---|---|
| AuditLogID | BIGINT IDENTITY(1,1) | No | PK | معرف سجل التدقيق |
| ActorUserID | INT | Yes | FK → Users | المستخدم المنفذ؛ NULL لعمليات النظام/التهيئة |
| EntityName | NVARCHAR(128) | No | — | اسم الكيان المتأثر |
| RecordKey | NVARCHAR(100) | No | — | المفتاح النصي للسجل المتأثر |
| ActionType | TINYINT | No | CHECK IN (1,2,3,4) | 1 Create, 2 Update, 3 StatusChange, 4 BusinessAction |
| OccurredAtUtc | DATETIME2(0) | No | DEFAULT SYSUTCDATETIME() | وقت العملية |
| CorrelationID | UNIQUEIDENTIFIER | Yes | — | ربط عدة أحداث بعملية واحدة |
| ChangeSummary | NVARCHAR(1000) | Yes | — | ملخص آمن للتغيير، دون أسرار أو كلمات مرور |

السجل Append-only من منظور التطبيق: لا يعرض التطبيق وظيفة تعديل أو حذف لسجل التدقيق. لا تحفظ كلمات المرور أو PasswordHash أو محتويات الملفات أو أسرار الاتصال داخل سجل التدقيق. إذا احتجنا لاحقًا إلى تخزين فروق تفصيلية، يجب تحديد سياسة إخفاء البيانات الحساسة والاحتفاظ بها أولًا.

## 7. العلاقات وCardinality

| العلاقة | Cardinality | السبب |
|---|---|---|
| Countries → Persons | 1 : Many | الدولة قد تكون جنسية لعدد كبير من الأشخاص |
| Persons → Users | 1 : 0..1 | ليس كل شخص مستخدمًا للنظام، وحساب واحد لكل شخص |
| Persons → Drivers | 1 : 0..1 | لا يصبح كل شخص سائقًا؛ سجل سائق واحد للشخص |
| Persons → Applications | 1 : Many | الشخص يمكنه تقديم طلبات عديدة |
| ApplicationTypes → Applications | 1 : Many | نوع الخدمة يصنف طلبات عديدة |
| Applications → LocalDrivingLicenseApplications | 1 : 0..1 | تفاصيل إضافية لطلب إصدار محلي لأول مرة فقط |
| LicenseClasses → LocalDrivingLicenseApplications | 1 : Many | فئة واحدة يمكن طلبها في طلبات متعددة |
| LocalDrivingLicenseApplications → ApplicantDocuments | 1 : Many | يمكن إرفاق عدة مستندات/نسخ للطلب |
| Applications → LicenseServiceApplications | 1 : 0..1 | تفاصيل استهداف رخصة موجودة لخدمات محددة |
| Licenses → LicenseServiceApplications | 1 : Many | الرخصة قد تكون هدفًا لطلبات التجديد أو البدل المتعددة عبر الزمن |
| Applications → RetakeTestApplications | 1 : 0..1 | تفاصيل طلب إعادة الاختبار فقط |
| Tests → RetakeTestApplications | 1 : Many | الاختبار الراسب قد ينتج عنه طلب/محاولات إعادة وفق قواعد النظام |
| LicenseClasses → LicenseClassTestFees | 1 : Many | لكل فئة رسوم مرتبطة بأنواع الاختبارات |
| TestTypes → LicenseClassTestFees | 1 : Many | نوع الاختبار له رسم بحسب كل فئة |
| Applications → TestAppointments | 1 : Many | يمكن للطلب أن يمر بعدة مواعيد واختبارات |
| RetakeTestApplications → TestAppointments | 1 : 0..1 | طلب إعادة الاختبار يمول موعد إعادة واحدًا كحد أقصى في النطاق الحالي |
| TestTypes → TestAppointments | 1 : Many | نوع الاختبار يظهر في مواعيد كثيرة |
| TestAppointments → Tests | 1 : 0..1 | قد لا يكون الموعد قد أُجري بعد؛ ولكل موعد نتيجة واحدة كحد أقصى |
| Applications → Licenses | 1 : 0..1 | طلب إصدار محلي ينتج عنه رخصة واحدة كحد أقصى |
| Drivers → Licenses | 1 : Many | السائق قد يحمل رخصًا لفئات مختلفة ويحتفظ بتاريخها |
| LicenseClasses → Licenses | 1 : Many | كل فئة تصنف رخصًا عديدة |
| Applications → InternationalLicenses | 1 : 0..1 | طلب الإصدار الدولي ينتج عنه رخصة دولية واحدة كحد أقصى |
| Drivers → InternationalLicenses | 1 : Many | يحتفظ السائق بتاريخ رخصه الدولية |
| Licenses → InternationalLicenses | 1 : Many | الرخصة المحلية المؤهلة قد تكون مصدرًا لرخص دولية متعددة عبر الزمن |
| Licenses → DetainedLicenses | 1 : Many over time | يمكن أن تتكرر عمليات الحجز والفك عبر الزمن، مع حجز نشط واحد كحد أقصى |
| Applications → DetainedLicenses | 1 : 0..1 | طلب فك الحجز يرتبط بسجل حجز واحد كحد أقصى، ويكون FK اختياريًا حتى الفك |
| Applications → Payments | 1 : Many | يمكن أن يحتوي الطلب على دفعات الطلب والخدمة والغرامة |
| TestAppointments → Payments | 1 : 0..1 | موعد الاختبار له دفعة رسوم واحدة كحد أقصى في النطاق الحالي |
| Users → Payments / AuditLogs | 1 : Many | المستخدم قد يستلم دفعات أو ينفذ عمليات عديدة |

### 7.1 علاقات الإسناد والتدقيق (Audit Attribution)

توجد مفاتيح خارجية من `Users` إلى السجلات التي أنشأها أو نفذ عليها إجراءً. هذه العلاقات موضحة أيضًا في صفحة Audit Attribution داخل ملف ERD:

| FK column | العلاقة | Cardinality من User إلى السجلات | ملاحظة |
|---|---|---|---|
| `Persons.CreatedByUserID` | Users → Persons | 1 : 0..Many | Nullable لتهيئة البيانات/أول حساب فقط |
| `Users.CreatedByUserID` | Users → Users (self-reference) | 1 : 0..Many | Nullable لحساب bootstrap الأول |
| `Drivers.CreatedByUserID` | Users → Drivers | 1 : Many | منشئ سجل السائق |
| `Applications.CreatedByUserID` | Users → Applications | 1 : Many | منشئ الطلب |
| `ApplicantDocuments.UploadedByUserID` | Users → ApplicantDocuments | 1 : Many | رافع المستند |
| `ApplicantDocuments.VerifiedByUserID` | Users → ApplicantDocuments | 1 : 0..Many | اختياري حتى يتم التحقق |
| `TestAppointments.CreatedByUserID` | Users → TestAppointments | 1 : Many | حاجز الموعد |
| `Tests.CreatedByUserID` | Users → Tests | 1 : Many | مسجل النتيجة |
| `Licenses.CreatedByUserID` | Users → Licenses | 1 : Many | مصدر الإصدار |
| `InternationalLicenses.CreatedByUserID` | Users → InternationalLicenses | 1 : Many | مصدر الإصدار |
| `DetainedLicenses.CreatedByUserID` | Users → DetainedLicenses | 1 : Many | مسجل الحجز |
| `DetainedLicenses.ReleasedByUserID` | Users → DetainedLicenses | 1 : 0..Many | اختياري حتى فك الحجز |
| `Payments.ReceivedByUserID` | Users → Payments | 1 : Many | مستلم الدفعة |
| `AuditLogs.ActorUserID` | Users → AuditLogs | 1 : 0..Many | Nullable لأحداث النظام/التهيئة |


## 8. Normalization & Data Integrity

### 8.1 1NF

كل عمود يحمل قيمة واحدة لكل صف؛ لا نخزن قائمة مستندات أو اختبارات أو صلاحيات نصية متعددة القيم داخل عمود واحد. `Permissions` استثناء مقصود كـbitmask محدود، وليس قائمة بيانات وصفية أو علاقات متعددة.

### 8.2 2NF

في `LicenseClassTestFees`، قيمة `TestFee` تعتمد على المفتاح المركب كاملًا `(LicenseClassID, TestTypeID)`، ولا تعتمد على جزء منه فقط.

### 8.3 3NF

بيانات الشخص محفوظة في `Persons` ولا تُكرر في `Applications` أو `Licenses`. اسم فئة الرخصة ورسومها الافتراضية في `LicenseClasses`، وأسماء أنواع الطلبات والاختبارات في جداولها المرجعية. سجلات الدفع تحفظ المبلغ المدفوع وقت الحدث بدل نسخ أسماء الأسعار في عدة جداول.

### 8.4 قيود قاعدة البيانات المطلوبة

1. Primary Keys على كل الجداول.
2. Foreign Keys على كل العلاقات الموثقة، مع `ON DELETE NO ACTION`.
3. Unique: `Persons.NationalNo`, `Users.UserName`, `Users.PersonID`, `Drivers.PersonID`, أرقام الرخص، وFKs التي تمثل 1:1.
4. Check constraints: المبالغ غير سالبة/موجبة حسب معناها، العمر والصلاحية، درجات الاختبار، حالات الطلب، أسباب إصدار الرخصة، نوع المستند، وتناسق حقول فك الحجز والدفع.
5. Default constraints: تواريخ الإنشاء UTC، القيم الافتراضية للأعلام، والحالة الابتدائية عند ملاءمتها.
6. لا تستخدم `ON DELETE CASCADE` للجداول التاريخية أو المالية أو القانونية.

### 8.5 قواعد يجب أن تتحقق في BLL داخل Transactions

لا تستطيع `CHECK` عادية التحقق من بيانات صفوف في جداول أخرى. لذلك يجب فرض القواعد التالية في BLL، وإجراء العمليات متعددة الخطوات في Transaction واحدة:

- عمر المتقدم يساوي أو يتجاوز `MinimumAllowedAge` وقت التقديم.
- في طلب First-Time لا توجد أي رخصة سابقة للشخص من الفئة نفسها، ولا يوجد طلب مفتوح مكرر للفئة نفسها. التجديد يستخدم مسار Renew وليس First-Time.
- الاختبارات متسلسلة: لا يحجز Theory قبل نجاح Vision، ولا Practical قبل نجاح Theory.
- طلب Retake يشير إلى اختبار سابق فاشل، ويتحقق من عدم وجود طلب/موعد إعادة مفتوح مكرر.
- طلب التجديد يستهدف رخصة منتهية وغير محجوزة، ويتطلب فحص Vision وفق المتطلبات.
- Lost/Damaged replacement لا يسمح به إذا كانت الرخصة منتهية؛ وبدل التالف يتطلب تسجيل استلام البطاقة، بينما بدل الفاقد لا يتطلب تسليم بطاقة غير موجودة.
- لا يتم إصدار رخصة بديلة/مجَددة دون تعطيل السجل السابق في نفس Transaction.
- Release request يستهدف حجزًا نشطًا فقط، ويسجل دفع الغرامة ثم فك الحجز في عملية ذرية.
- International License يتطلب رخصة محلية من Class 3، سارية وغير محجوزة، ولا يسمح بأكثر من رخصة دولية نشطة إلا بعد تأكيد الاستبدال وتعطيل السابقة.
- `LicenseServiceApplications.TargetLicenseID` يجب أن تخص نفس الشخص مقدم الطلب.
- `InternationalLicenses.DriverID` يجب أن يطابق مالك `IssuedUsingLocalLicenseID`.
- نوع `ApplicationTypeID` يجب أن يتوافق مع جدول الامتداد المستخدم؛ مثلًا لا ينشأ `RetakeTestApplications` لطلب من نوع Renew.
- مجموع المدفوعات والمبالغ المستحقة وتوقيت التحصيل يطابق قواعد الرسوم المعتمدة.
- الصلاحيات تُفحص في BLL لكل عملية، ولا يكفي إخفاء الأزرار في UI.

## 9. Indexing Strategy

### 9.1 قواعد عامة

- المفتاح الأساسي ينشئ فهرسًا تلقائيًا. المقترح استخدام Clustered PK على المفاتيح الرقمية المتزايدة في الجداول التشغيلية، وعلى المفتاح المركب في جدول الرسوم.
- قيود `UNIQUE` تنشئ فهارس فريدة؛ لا نكرر إنشاء فهرس منفصل للعمود نفسه.
- SQL Server لا ينشئ تلقائيًا فهرسًا لكل Foreign Key. نضيف فهارس FK عند وجود استعلامات ربط/بحث فعلية.
- لا ننشئ فهرسًا على عمود منخفض الانتقائية مثل `IsActive` وحده أو `ApplicationStatus` وحده.
- نستخدم Filtered Index عندما نحتاج فرض التفرد أو تسريع البحث في subset محدد، مثل السجلات النشطة.
- نستخدم `INCLUDE` للأعمدة المطلوبة في شاشة قائمة فقط عندما يقلل ذلك Key Lookups بشكل ملموس؛ لا نضمّن أعمدة نصية كبيرة مثل Notes أو مسارات الملفات بلا سبب.
- الفهارس تحسن القراءة لكنها تزيد مساحة التخزين وتكلفة الكتابة؛ الأداء النهائي يقاس باستخدام بيانات ممثلة وExecution Plans بعد التنفيذ.

### 9.2 الفهارس المقترحة

| الاسم المقترح | الجدول | المفاتيح / INCLUDE / Filter | سبب الاستخدام |
|---|---|---|---|
| UX_Persons_NationalNo | Persons | UNIQUE (NationalNo) | البحث الأساسي عن الشخص ومنع تكرار الرقم الوطني؛ يمكن أن ينشأ من قيد UNIQUE |
| UX_Users_UserName | Users | UNIQUE (UserName) | تسجيل الدخول ومنع تكرار أسماء المستخدمين؛ ينشأ من قيد UNIQUE |
| IX_Applications_Applicant_Date | Applications | (ApplicantPersonID, ApplicationDateUtc DESC) INCLUDE (ApplicationTypeID, ApplicationStatus) | سجل طلبات شخص معين |
| IX_Applications_Status_Date | Applications | (ApplicationStatus, ApplicationDateUtc DESC) INCLUDE (ApplicationTypeID, ApplicantPersonID) | فلترة الطلبات حسب الحالة وعرض الأحدث |
| IX_LicenseServiceApplications_TargetLicense | LicenseServiceApplications | (TargetLicenseID, ApplicationID) | تاريخ الخدمات التي استهدفت رخصة معينة |
| IX_RetakeTestApplications_PreviousTest | RetakeTestApplications | (PreviousTestID) | البحث عن طلبات إعادة الاختبار للاختبار السابق |
| IX_ApplicantDocuments_Application_Type_Date | ApplicantDocuments | (ApplicationID, DocumentType, UploadedAtUtc DESC) | عرض مستندات طلب معين حسب النوع والتاريخ |
| IX_TestAppointments_Application_Type_Date | TestAppointments | (ApplicationID, TestTypeID, AppointmentDateUtc DESC) INCLUDE (IsLocked) | استرجاع سجل مواعيد الاختبار للطلب، بما في ذلك المواعيد المقفلة |
| UX_TestAppointments_OneUnlocked | TestAppointments | UNIQUE (ApplicationID, TestTypeID) WHERE IsLocked = 0 | منع أكثر من موعد غير مقفل لنفس الاختبار في الطلب الواحد |
| IX_TestAppointments_Date_Type | TestAppointments | (AppointmentDateUtc, TestTypeID) INCLUDE (ApplicationID, IsLocked) | شاشة جدول المواعيد حسب اليوم ونوع الاختبار |
| UX_TestAppointments_RetakeRequest | TestAppointments | UNIQUE (RetakeTestApplicationID) WHERE RetakeTestApplicationID IS NOT NULL | منع ربط طلب إعادة واحد بأكثر من موعد |
| UX_Licenses_Active_Driver_Class | Licenses | UNIQUE (DriverID, LicenseClassID) WHERE IsActive = 1 | سجل محلي حالي واحد لكل سائق وفئة؛ يجب تعريف IsActive كغير مستبدل/ملغى |
| IX_Licenses_Driver_Class_Expiry | Licenses | (DriverID, LicenseClassID, ExpirationDate) INCLUDE (LicenseNumber, IsActive) | فحص أهلية التجديد/البدل وسجل رخص الشخص |
| UX_InternationalLicenses_OneActive | InternationalLicenses | UNIQUE (DriverID) WHERE IsActive = 1 | رخصة دولية نشطة واحدة لكل سائق |
| IX_InternationalLicenses_LocalLicense | InternationalLicenses | (IssuedUsingLocalLicenseID) | استعراض الرخص الدولية المرتبطة برخصة محلية |
| UX_DetainedLicenses_OneOpenDetention | DetainedLicenses | UNIQUE (LicenseID) WHERE IsReleased = 0 | منع وجود حجزين نشطين على الرخصة نفسها |
| UX_DetainedLicenses_ReleaseApplication | DetainedLicenses | UNIQUE (ReleaseApplicationID) WHERE ReleaseApplicationID IS NOT NULL | منع استخدام طلب فك واحد لأكثر من سجل حجز |
| IX_DetainedLicenses_Open_Date | DetainedLicenses | (DetainDate DESC) INCLUDE (LicenseID, FineFees) WHERE IsReleased = 0 | قائمة الحجوزات النشطة مرتبة بالتاريخ؛ الفهرس المفلتر يخدم السجلات المفتوحة دون جعل IsReleased مفتاحًا منخفض الانتقائية |
| UX_Payments_OneApplicationPaymentPerType | Payments | UNIQUE (ApplicationID, PaymentType) WHERE ApplicationID IS NOT NULL | يمنع تكرار دفعة من النوع نفسه للطلب؛ يفترض عدم دعم الأقساط في النطاق الحالي |
| UX_Payments_OnePaymentPerAppointment | Payments | UNIQUE (TestAppointmentID) WHERE TestAppointmentID IS NOT NULL | يمنع تسجيل رسوم الاختبار مرتين للموعد الواحد |
| IX_Payments_Application_Date | Payments | (ApplicationID, PaidAtUtc DESC) INCLUDE (PaymentType, Amount, ReceivedByUserID) WHERE ApplicationID IS NOT NULL | سجل الدفعات لطلب معين |
| IX_Payments_TestAppointment_Date | Payments | (TestAppointmentID, PaidAtUtc DESC) INCLUDE (Amount, ReceivedByUserID) WHERE TestAppointmentID IS NOT NULL | رسوم موعد اختبار معين |
| IX_Payments_Date_Receiver | Payments | (PaidAtUtc DESC, ReceivedByUserID) INCLUDE (PaymentType, Amount) | كشف المقبوضات حسب التاريخ والموظف |
| IX_AuditLogs_Entity_Record_Date | AuditLogs | (EntityName, RecordKey, OccurredAtUtc DESC) | تتبع تاريخ التغييرات على سجل معين |
| IX_AuditLogs_Actor_Date | AuditLogs | (ActorUserID, OccurredAtUtc DESC) | مراجعة حركات مستخدم معين |

**ملاحظات مهمة على الفهارس الفريدة المفلترة:**

- `UX_Licenses_Active_Driver_Class` صالح فقط إذا كانت `IsActive = 1` تعني أن السجل هو السجل الحالي غير المستبدل/الملغى، وليس مجرد أن تاريخ الانتهاء لم يأت بعد. صلاحية التاريخ تُفحص منفصلة.
- `UX_TestAppointments_OneUnlocked` يفرض التفرد لكل `ApplicationID + TestTypeID`. إذا قررت المتطلبات أن المنع يجب أن يكون على مستوى الشخص عبر عدة طلبات مفتوحة، فذلك يحتاج تحقق BLL إضافيًا أو إعادة تصميم لنطاق التفرد.
- الفهرس `IX_DetainedLicenses_Open_Date` مصمم مباشرة كـFiltered Index على `WHERE IsReleased = 0` لخدمة قائمة الحجوزات النشطة.
- أسماء الفهارس أعلاه مقترحة، وتراجع قبل كتابة `02_Indexes.sql` لتجنب تكرار فهارس أنشأتها قيود `PK` و`UNIQUE`.

### 9.3 أعمدة لا تستحق فهرسًا منفردًا حاليًا

لا نقترح فهرسًا منفردًا على `Gender`, `IsActive`, `IsReleased`, `ApplicationStatus`, `Permissions` أو `DocumentType`. يمكن أن تكون هذه الأعمدة جزءًا من فهرس مركب/مفلتر عند وجود استعلام واضح.

## 10. SQL Views — مواصفات الاستخدام

الـViews التالية مخصصة لتوحيد استعلامات القراءة المعقدة لشاشات UI. هي ليست بديلًا عن صلاحيات BLL ولا يجب اعتبارها حدًا أمنيًا بحد ذاتها.

| View | الغرض | البيانات الرئيسية |
|---|---|---|
| `vw_ApplicationList` | شاشة البحث وقائمة الطلبات | Application + Person + ApplicationType + حالة الطلب + إجمالي المدفوعات |
| `vw_TestAppointmentDetails` | شاشة مواعيد الاختبارات | Appointment + Application + Applicant + TestType + نتيجة الاختبار إن وجدت |
| `vw_DriverLicenseHistory` | عرض كل الرخص الحالية والسابقة لشخص/سائق | Driver + Person + License + LicenseClass |
| `vw_ActiveDetentions` | قائمة الرخص المحجوزة حاليًا | DetainedLicense + License + Driver + Person |
| `vw_InternationalLicenseDetails` | تفاصيل الرخص الدولية ومصدرها المحلي | InternationalLicense + Driver + Person + LocalLicense |
| `vw_PaymentHistory` | كشف الدفعات حسب الطلب أو الموعد | Payment + Application/Appointment + Receiver |

### 10.1 ضوابط كتابة Views

- تحديد الأعمدة صراحة وعدم استخدام `SELECT *`.
- عدم وضع `ORDER BY` داخل View؛ ترتيب النتائج يحدده استعلام المستهلك.
- عدم تضمين `PasswordHash` أو `Permissions` أو بيانات لا تحتاجها شاشة العرض.
- عدم افتراض أن View يخفي البيانات عن مستخدم يملك وصولًا مباشرًا للجداول؛ التفويض في BLL وصلاحيات SQL Server.
- لا نستخدم `NOLOCK` كحل افتراضي لمشكلات الأداء؛ قد يعيد بيانات غير ملتزمة أو غير متسقة.
- لا نستخدم Indexed Views الآن؛ لا يوجد قياس يبرر تعقيدها ومتطلباتها.

## 11. ملفات التنفيذ المتوقعة في Stage 4

بعد اعتماد هذه الوثيقة، تنشأ ملفات SQL بهذا الترتيب:

```text
database/
├── 01_CreateTables.sql  -- الجداول، PK/FK، CHECK، DEFAULT، UNIQUE constraints
├── 02_Indexes.sql       -- الفهارس الإضافية والمفلترة
├── 03_Views.sql         -- مواصفات القراءة التي اعتمدناها
└── 04_SeedData.sql      -- الدول، أنواع الطلبات، فئات الرخص، الاختبارات، الرسوم والإعدادات
```

قواعد التنفيذ:

1. يجب أن تعمل السكربتات على قاعدة بيانات تطوير فارغة وفق ترتيب موثق.
2. يجب أن تكون العلاقات مرتبة حسب الاعتماد، أو تُضاف بعض FKs بعد إنشاء الجداول عند وجود اعتماد دائري.
3. Seed Data يجب أن تكون ثابتة وقابلة لإعادة التنفيذ بأمان، دون إدخال سجلات مكررة.
4. لا يُرفع ملف قاعدة بيانات SQL Server الفعلي (`.mdf` / `.ldf`) إلى Git؛ ترفع سكربتات إعادة الإنشاء والوثائق فقط.
5. بعد التنفيذ، تختبر الجداول والقيود والفهارس والـViews واستعلامات الاستخدام الأساسية على قاعدة نظيفة.

**ملاحظة ترتيب إنشاء:** توجد علاقة مرجعية دائرية بين `Persons.CreatedByUserID` و`Users.PersonID`/`Users.CreatedByUserID`. ينشأ الجدولان أولًا ثم تضاف قيود FK الدائرية بعد إنشاء الطرفين. يسمح `CreatedByUserID = NULL` فقط لتهيئة أول حساب إداري/بيانات bootstrap. توجد دورة اعتماد بين `TestAppointments` و`Tests` و`RetakeTestApplications`: ينشأ `TestAppointments` أولًا، ثم `Tests`، ثم `RetakeTestApplications`، وبعد اكتمال الجداول يضاف FK من `TestAppointments.RetakeTestApplicationID` إلى `RetakeTestApplications.ApplicationID` باستخدام `ALTER TABLE`.

## 12. القرارات التصميمية المعتمدة وملاحظات التنفيذ

اعتمد صاحب المشروع نموذج الجداول والأنواع والقرارات الإضافية في هذه الوثيقة. لذلك يُعامل هذا القسم على أنه **Approved Design Baseline**. الملاحظات أدناه لا تعيد فتح بنية النموذج، لكنها تحدد بيانات أو سياسات تشغيلية ينبغي استكمالها قبل/أثناء Stage 4.

| # | الموضوع | القرار المعتمد | توضيح التنفيذ / ما يلزم استكماله |
|---:|---|---|---|
| 1 | Test appointment ownership | `TestAppointments.ApplicationID → Applications.ApplicationID` | يسمح باستخدام مسار المواعيد للطلب الأصلي ولطلب التجديد الذي يحتاج Vision Test. |
| 2 | Test fees by license class | اعتماد `LicenseClassTestFees` بمفتاح مركب `(LicenseClassID, TestTypeID)` | تصميم الجدول معتمد. يجب إدخال مصفوفة الرسوم الفعلية قبل Seed Data؛ لا تُخترع أسعار غير منصوص عليها. |
| 3 | Existing license target | اعتماد `LicenseServiceApplications.TargetLicenseID` لطلبات التجديد وبدل الفاقد وبدل التالف، و`InternationalLicenses.IssuedUsingLocalLicenseID` للرخصة الدولية | فصل رابط الطلب الخدمي عن رابط الرخصة الدولية المصدر يمنع تكرار نفس العلاقة في موضعين. |
| 4 | Retake source | اعتماد `RetakeTestApplications.PreviousTestID` | يثبت الاختبار السابق الراسب الذي بُني عليه طلب الإعادة. ويرتبط موعد الإعادة بطلب الإعادة نفسه. |
| 5 | Payments | اعتماد جدول `Payments` وتسجيل كل دفعة كسجل مستقل | النموذج الحالي لا يدعم الأقساط أو رد الأموال/عكس القيود. إذا أضيفت هذه المتطلبات لاحقًا، يلزم توسيع النموذج قبل التنفيذ. |
| 6 | Audit | اعتماد `AuditLogs` كسجل Append-only من منظور التطبيق | تُحدد قائمة الأحداث التي تسجلها BLL، وسياسة الاحتفاظ، ومستوى تفاصيل ChangeSummary قبل إكمال خدمة التدقيق. لا تُخزن أسرار أو كلمات مرور. |
| 7 | Fee model | اعتماد رسم الطلب الأساسي ورسوم الخدمة كعنصرين منفصلين، مع تسجيل كل تحصيل في `Payments` | رسم الطلب الأساسي 5 وفق قائمة الخدمات. أوقات التحصيل تُطبق في BLL؛ وثيقة التسليم السابقة اعتمدت تحصيل رسم الخدمة عند اكتمال الخدمة، بينما بعض عبارات المصدر الأصلي تصفه عند تقديم الطلب. يجب توثيق هذا الاختيار في قواعد العمل قبل كتابة منطق الدفع، دون تغيير بنية `Payments`. |
| 8 | Appointment lifecycle | الإبقاء على `IsLocked` في النطاق الحالي | يقفل الموعد بعد تسجيل النتيجة. حالات Cancelled/NoShow غير محددة في المتطلبات المتاحة؛ لا نضيفها ضمنيًا. |
| 9 | License `IsActive` semantics | `IsActive` تعني أن سجل الرخصة هو السجل الحالي غير المستبدل/غير الملغى، وليست مرادفًا لكون تاريخ الصلاحية لم ينتهِ | تُفحص `ExpirationDate` منفصلة. هذا التعريف شرط لصحة الفهرس الفريد المفلتر. |
| 10 | External license numbers | اعتماد `LicenseNumber` و`InternationalLicenseNumber` مع UNIQUE | صيغة الرقم وآلية توليده تُحدد في مرحلة تنفيذ BLL؛ لا تُشتق من Identity PK. |
| 11 | Lost/Damaged expiry gate | اعتماد قاعدة التحليل السابقة: لا يسمح بالبدل عند انتهاء الرخصة، ويوجه صاحبها إلى Renew | بدل التالف يسجل استلام البطاقة؛ بدل الفاقد لا يتطلب استلام بطاقة غير موجودة. |
| 12 | SQL Server version | لا يؤثر في النموذج المنطقي المعتمد | يجب تسجيل الإصدار المستهدف قبل تنفيذ السكربتات، والتأكد من توافق الخصائص المستخدمة معه. |
| 13 | Test fee values | بنية التسعير حسب الفئة معتمدة | المتطلبات المتاحة تذكر رسومًا لبعض الاختبارات وتذكر اختلاف الرسوم بحسب الفئة، لكنها لا تقدم مصفوفة كاملة لكل فئة/اختبار؛ تُستكمل من صاحب المتطلبات قبل Seed Data. |
| 14 | Refunds and reversals | خارج نطاق النموذج الحالي | لا تُعدل أو تحذف سجلات الدفع بعد ترحيلها. أي Refund/Payment Reversal يتطلب قرارًا ونموذجًا ماليًا مستقلًا. |

### 12.1 الجداول الإضافية المعتمدة مقارنة بمخطط التسليم ذي 16 جدولًا

أصبح النموذج المعتمد يتكون من **21 جدولًا**. الجداول الخمسة الإضافية هي:

| الجدول | الغرض المعتمد |
|---|---|
| `LicenseClassTestFees` | تمثيل رسم الاختبار بحسب فئة الرخصة ونوع الاختبار |
| `LicenseServiceApplications` | حفظ الرخصة المستهدفة في طلبات التجديد وبدل الفاقد وبدل التالف |
| `RetakeTestApplications` | حفظ الاختبار السابق الراسب الذي يستند إليه طلب إعادة الاختبار |
| `Payments` | تسجيل الدفعات وتوقيتها والمبلغ المقبوض فعليًا |
| `AuditLogs` | حفظ أثر العمليات المهمة ونسبتها إلى المستخدم والوقت |

### 12.2 حالة الاعتماد

- اعتماد الجداول الـ21، أسماءها، مفاتيحها الأساسية والخارجية، وأنواع البيانات كما هو موثق في هذه النسخة.
- اعتماد العلاقات والـCardinality الواردة في القسمين 5 و7 وملف diagrams.net المصاحب.
- اعتماد اتجاه الفهارس والـViews المحدد في القسمين 9 و10 كتصميم أولي قابل للتحقق بعد التنفيذ باستخدام Execution Plans وبيانات ممثلة.
- البنود في عمود «توضيح التنفيذ» لا تعني أن قاعدة البيانات موجودة أو أن جميع بيانات Seed جاهزة؛ بل هي أعمال تكميلية في Stage 4.

## 13. معايير قبول تصميم قاعدة البيانات (Design Exit Criteria)

لا نعتبر Stage 3 مكتملة حتى تتحقق النقاط التالية:

- [x] ERD النهائي يعكس الكيانات والعلاقات المعتمدة؛ راجع ملف diagrams.net المصاحب.
- [x] العلاقات الأساسية وعلاقات الإسناد موضحة بمفاتيحها وCardinality.
- [x] الجداول والأعمدة وأنواع البيانات وNullability موثقة في Data Dictionary.
- [x] قرارات 1NF/2NF/3NF موضحة، وأي denormalization مبرر.
- [x] القيود التي تنفذها SQL Server محددة، وقواعد BLL العابرة للجداول موثقة.
- [x] نموذج الرسوم والدفعات ممثل في `Payments`، وتفاصيل توقيت التحصيل موثقة كمهمة لقواعد العمل قبل تنفيذها.
- [x] Indexing Strategy مبنية على عمليات البحث والقوائم والقيود المتوقعة، وستُتحقق لاحقًا باستخدام Execution Plans وبيانات ممثلة.
- [x] Views محددة مع مستهلك واضح لكل View.
- [x] المسائل التي لا تحسمها المصادر مسجلة كملاحظات تنفيذ، لا كحقائق مفترضة.
- [x] تمت مراجعة واعتماد بنية التصميم من صاحب المشروع؛ يلزم رفع الوثيقة والرسم ودمجهما عبر Pull Request في Git قبل إنشاء قاعدة البيانات الفعلية.

## 14. مصفوفة التتبع المختصرة

| متطلب/سلوك | الجداول المعنية | موضع التحقق الأساسي |
|---|---|---|
| عدم تكرار الرقم الوطني | Persons | UNIQUE NationalNo |
| حساب المستخدم مرتبط بشخص | Users, Persons | UNIQUE + FK |
| السائق ينشأ مرة واحدة للشخص | Drivers, Persons | UNIQUE PersonID |
| الطلبات السبعة | Applications, ApplicationTypes | FK + BLL service workflow |
| فئة الإصدار الأول | LocalDrivingLicenseApplications, LicenseClasses | FK + BLL eligibility |
| المستندات المطلوبة | ApplicantDocuments | FK + DocumentType (National ID / Passport / Training Certificate) + verification workflow |
| رسوم الاختبارات حسب الفئة | LicenseClassTestFees, Payments | Composite PK + payment snapshot |
| تسلسل الاختبارات | TestAppointments, Tests, RetakeTestApplications | BLL transaction |
| التجديد/البدل/الدولية تستهدف رخصة | LicenseServiceApplications, Licenses | FK + BLL eligibility |
| إصدار الرخصة وحفظ التاريخ | Licenses, Applications | UNIQUE ApplicationID + IsActive history |
| رخصة دولية مبنية على محلية | InternationalLicenses, Licenses | FK + BLL checks |
| حجز وفك حجز | DetainedLicenses, Applications, Payments | CHECK + filtered unique + BLL transaction |
| تسجيل المقبوضات | Payments | CHECK + FKs + append-only policy |
| نسبة العمليات إلى المستخدم وتاريخها | AuditLogs, Users | FK + application audit service |
| صلاحيات المستخدم | Users | Permissions bit flags + BLL authorization |

---

**نهاية وثيقة التصميم المعتمدة.** هذه الوثيقة وملف ERD المصاحب يمثلان مخرجات Stage 3. لم تُنشأ قاعدة البيانات بعد؛ الخطوة التالية بعد رفع الوثيقتين ودمجهما هي Stage 4: إعداد SQL Scripts، تنفيذها على قاعدة SQL Server تطويرية، ثم التحقق من مكوناتها.
