# DVLD Database

هذا المجلد يحتوي على سكربتات إنشاء وتجهيز قاعدة بيانات **Driving & Vehicle License Department (DVLD) Management System**.

الهدف هو تمكين المطور من إنشاء قاعدة بيانات تطوير جديدة من الصفر، وبالترتيب نفسه، دون الحاجة إلى إنشاء الجداول أو الفهارس أو الـViews يدويًا.

## 1. التقنية المستهدفة

- **Database Engine:** Microsoft SQL Server 2022
- **Edition:** SQL Server Express مدعوم
- **Schema:** `dbo`
- **Database name used by scripts:** `DVLD`
- **Database design reference:** [`../docs/03-database-architecture.md`](../docs/03-database-architecture.md)

## 2. محتويات المجلد

| الملف | المسؤولية | المخرجات الرئيسية |
|---|---|---|
| `01_CreateTables.sql` | إنشاء البنية العلاقية | 21 جدولًا، والمفاتيح الأساسية والخارجية وقيود `UNIQUE` و`CHECK` و`DEFAULT` |
| `02_Indexes.sql` | إنشاء الفهارس الإضافية | 23 فهرسًا إضافيًا، بما فيها الفهارس المركبة والمفلترة |
| `03_Views.sql` | إنشاء واجهات القراءة | 6 SQL Views للاستعلامات المشتركة متعددة الجداول |
| `04_SeedData.sql` | إدخال بيانات التهيئة | الدول، أنواع الخدمات، فئات الرخص، أنواع الاختبارات، رسوم الاختبارات، وإعدادات النظام |

## 3. ترتيب التنفيذ

نفّذ السكربتات بالترتيب التالي، ولا تتجاوز أي خطوة:

1. `01_CreateTables.sql`
2. `02_Indexes.sql`
3. `03_Views.sql`
4. `04_SeedData.sql`

### متطلبات ما قبل التنفيذ

1. تثبيت SQL Server 2022 (Express أو إصدار أعلى متوافق) وSQL Server Management Studio.
2. إنشاء قاعدة بيانات فارغة باسم `DVLD` من SSMS.
3. فتح كل ملف في SSMS والتأكد من أن نافذة الاستعلام تعمل على قاعدة `DVLD`.
4. تنفيذ الملفات حسب الترتيب أعلاه، والتأكد من نجاح كل ملف قبل الانتقال إلى التالي.

> **تنبيه:** `01_CreateTables.sql` سكربت بناء أولي، ويتطلب قاعدة فارغة لا تحتوي جداول مستخدم في `dbo`. و`02_Indexes.sql` أيضًا سكربت بناء أولي، ويتوقف إذا وجد فهرسًا مخططًا موجودًا مسبقًا. لا تستخدم هذين الملفين كآلية تحديث (Migration) لقاعدة موجودة أو تشغيلهما عشوائيًا مرة أخرى. تغييرات المخطط المستقبلية يجب أن تُنفذ عبر سكربتات Migration مستقلة وموثقة.

## 4. تفاصيل السكربتات

### 4.1 `01_CreateTables.sql`

ينشئ الجداول الـ21 المعتمدة في تصميم قاعدة البيانات، ويطبق قواعد التكامل المرجعي والقيود المحددة. يتضمن حماية من التنفيذ في قاعدة غير `DVLD`، ويرفض البدء إذا لم تكن بنية `dbo` فارغة. ينفذ عمليات DDL داخل Transaction حتى يمكن التراجع عند حدوث فشل.

### 4.2 `02_Indexes.sql`

ينشئ 23 فهرسًا إضافيًا لدعم عمليات البحث والقوائم والربط وفرض بعض قواعد التفرد. لا يعيد إنشاء الفهارس التي أنشأتها قيود `PRIMARY KEY` أو `UNIQUE` في سكربت إنشاء الجداول. يتطلب نجاح `01_CreateTables.sql` أولًا.

وجود الفهرس لا يضمن أن SQL Server سيستخدمه في كل استعلام؛ يجب تقييم خطط التنفيذ (Execution Plans) باستخدام بيانات واستعلامات ممثلة قبل الحكم على الأداء.

### 4.3 `03_Views.sql`

ينشئ أو يحدّث الـViews التالية:

| View | الغرض |
|---|---|
| `vw_ApplicationList` | قائمة الطلبات مع مقدم الطلب ونوع الخدمة وإجمالي المدفوعات |
| `vw_TestAppointmentDetails` | تفاصيل مواعيد الاختبارات ونتائجها |
| `vw_DriverLicenseHistory` | سجل الرخص المحلية الحالية والسابقة للسائق |
| `vw_ActiveDetentions` | قائمة الرخص المحجوزة حاليًا |
| `vw_InternationalLicenseDetails` | تفاصيل الرخص الدولية ومصدرها من الرخص المحلية |
| `vw_PaymentHistory` | سجل المدفوعات المرتبطة بالطلبات ومواعيد الاختبارات |

تجمع الـViews منطق القراءة المشترك ولا تنشئ نسخًا مستقلة من البيانات. صلاحيات الوصول والتحقق من المستخدم تظل مسؤولية طبقة BLL وصلاحيات SQL Server، ولا تُعد الـView وحدها حدًا أمنيًا.

### 4.4 `04_SeedData.sql`

يدخل بيانات مرجعية وإعدادات أولية يحتاجها التطبيق. يتضمن حاليًا:

- 249 اسم دولة/كيان وفق قائمة ISO 3166-1 الموجودة في السكربت.
- 7 أنواع خدمات (Application Types).
- 7 فئات رخص (License Classes).
- 3 أنواع اختبارات (Vision, Theory, Practical).
- 21 سجلًا في `LicenseClassTestFees`، أي سعر لكل تركيبة من فئة رخصة ونوع اختبار.
- سجل إعدادات واحد في `SystemSettings`.

السكربت مصمم لإعادة التشغيل بأمان من ناحية بيانات التهيئة: يضيف السجلات الناقصة ولا يستبدل القيم الموجودة، حتى لا يمحو تعديلات إعدادات لاحقة أجراها مسؤول النظام.

#### قيم تطوير مؤقتة وليست تعرفة رسمية

بعض القيم لا تحددها مواصفات المشروع بالكامل؛ لذلك يحتوي Seed Data على افتراضات مؤقتة لغرض التطوير والاختبار:

- مدة الرخصة الدولية الأولية: سنة واحدة، مع أن المتطلب يفرض قابلية تغيير المدة ولا يحدد قيمتها الابتدائية.
- مصفوفة رسوم الاختبارات: قيم تطوير مبدئية. رسوم Vision البالغة 10 دولارات وTheory البالغة 20 دولارًا مستندة إلى المتطلبات، أما رسوم Practical وتوزيع المصفوفة حسب الفئات فهي تقديرية.

يجب اعتماد هذه القيم من صاحب المتطلبات/الجهة المعنية واستبدالها قبل اعتبار النظام جاهزًا للاستخدام الفعلي. لا تُعرض هذه الافتراضات على أنها رسوم رسمية.

## 5. التحقق بعد التنفيذ

بعد تنفيذ السكربتات الأربعة، يمكن استخدام الاستعلام التالي لمراجعة عدد الكائنات الأساسية وبيانات التهيئة:

```sql
USE [DVLD];
GO

SELECT
    (SELECT COUNT(*) FROM sys.tables
     WHERE schema_id = SCHEMA_ID(N'dbo')) AS TablesCount,
    (SELECT COUNT(*) FROM sys.views
     WHERE schema_id = SCHEMA_ID(N'dbo')) AS ViewsCount,
    (SELECT COUNT(*) FROM sys.indexes
     WHERE index_id > 0
       AND (name LIKE N'IX[_]%' OR name LIKE N'UX[_]%')) AS AdditionalIndexesCount;
GO

SELECT N'Countries' AS TableName, COUNT(*) AS Records
FROM dbo.Countries
UNION ALL SELECT N'ApplicationTypes', COUNT(*) FROM dbo.ApplicationTypes
UNION ALL SELECT N'LicenseClasses', COUNT(*) FROM dbo.LicenseClasses
UNION ALL SELECT N'TestTypes', COUNT(*) FROM dbo.TestTypes
UNION ALL SELECT N'LicenseClassTestFees', COUNT(*) FROM dbo.LicenseClassTestFees
UNION ALL SELECT N'SystemSettings', COUNT(*) FROM dbo.SystemSettings;
GO
```

القيم المتوقعة في بناء جديد باستخدام هذه الملفات:

| الفحص | العدد المتوقع |
|---|---:|
| Tables | 21 |
| Views | 6 |
| Additional indexes | 23 |
| Countries | 249 |
| ApplicationTypes | 7 |
| LicenseClasses | 7 |
| TestTypes | 3 |
| LicenseClassTestFees | 21 |
| SystemSettings | 1 |

يجب كذلك مراجعة نجاح جميع السكربتات، وعدم وجود Foreign Keys أو Check Constraints معطلة أو غير موثوقة. لا يغني عدّ الكائنات عن اختبار العلاقات والقيود وسلوك الاستعلامات الفعلية.

## 6. ملاحظات التطوير والصيانة

- ملفات SQL هي مصدر إعادة إنشاء قاعدة البيانات؛ لا ترفع ملفات قاعدة البيانات الثنائية مثل `.mdf` أو `.ldf` إلى Git.
- لا تضع كلمات مرور أو Connection Strings تحتوي أسرارًا في هذا المجلد.
- لا تعدّل سكربتات البناء الأولي بصمت بعد دمجها؛ وثّق تغييرات المخطط، وأنشئ Migration واضحًا عندما تصبح هناك قاعدة بيانات قائمة تحتاج إلى ترقية.
- عند تغيير جدول أو قيد أو فهرس أو View، راجع `docs/03-database-architecture.md` والـViews والاستعلامات المتأثرة، ثم اختبر التغيير على قاعدة تطوير.
- القيم التجريبية في Seed Data لا تعتبر سياسة رسوم نهائية.

---

**Project:** DVLD Management System  
**Database milestone:** Initial schema, indexes, views, and reference data  
**Status:** Initial development database scripts prepared and executed; validation should be repeated when rebuilding from a clean database.
