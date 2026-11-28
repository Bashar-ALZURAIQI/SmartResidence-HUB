# Academic Compliance Matrix

المصدر هو ملف الأستاذ، البندان 4 و8–21. المسارات التنفيذية أدناه مستهدفة. نتائج هذه المصفوفة تخص المرحلة التخطيطية.

الحالات المعتمدة هي `Not Started`، `In Progress`، `Implemented`، `Tested`، `Verified`. لا ترتفع الحالة دون أثر قابل للمراجعة. تشير خانة المراجعة إلى التحقق مع الطالب، وإلى عرض الأستاذ حيث ينطبق.

| البند | المتطلب | النقاط | الملفات | عناصر SQL | الاختبار أو دليل التحقق | التنفيذ | المراجعة |
|---|---|---:|---|---|---|---|---|
| 8 | ER diagram | 10 | database/diagrams/ + schema/ | Tables, PKs, FKs | إنشاء ومطابقة واستعادة | In Progress | Not Started |
| 9 | 5 Stored Procedures | 20 | database/procedures/ | GenerateMonthlyDues, RecordPaymentAndAllocate, CreateMaintenanceRequest, UpdateMaintenanceRequest, RefreshOverdueAlerts | تشغيل كل إجراء وشرح نتائجه | Not Started | Not Started |
| 10 | 4 Triggers | 16 | database/triggers/ | ValidateDuesAccrual, MaintenanceStatusHistory, DuesAuditLog, ValidateAllocationUnit | DML مفرد ومتعدد الصفوف | Not Started | Not Started |
| 11 | View | 2 | database/views/ | vw_MonthlyFinancialSummary | RPT-02 ومقارنة SQL | Not Started | Not Started |
| 12 | 3 Functions | 6 | database/functions/ | CalculateLateFee, GetUnitOutstandingDebt, GetOverdueDuesCount | حدود التاريخ والأرصدة | Not Started | Not Started |
| 13.4 | K3 | 3 | database/tests/ + [تصميم SQL](DATABASE_DESIGN.md) | usp_GenerateMonthlyDues | DB-K3 | Not Started | Not Started |
| 13.4 | K4 | 3 | database/tests/ + [تصميم SQL](DATABASE_DESIGN.md) | usp_RecordPaymentAndAllocate | DB-K4 | Not Started | Not Started |
| 13.4 | K5 | 3 | database/tests/ + [تصميم SQL](DATABASE_DESIGN.md) | usp_RecordPaymentAndAllocate, PaymentAllocations | DB-K5 | Not Started | Not Started |
| 13.4 | K6 | 3 | database/tests/ + [تصميم SQL](DATABASE_DESIGN.md) | fn_CalculateLateFee, Settings | DB-K6 | Not Started | Not Started |
| 13.4 | K7 | 3 | database/tests/ + [تصميم SQL](DATABASE_DESIGN.md) | usp_RefreshOverdueAlerts, Alerts | DB-K7 | Not Started | Not Started |
| 13.4 | K8 | 3 | database/tests/ + [تصميم SQL](DATABASE_DESIGN.md) | usp_CreateMaintenanceRequest, UnitResidents | DB-K8 | Not Started | Not Started |
| 4.4، 13 | سبع شاشات متصلة | 7 | src/SmartResidence.Web/Pages/ | [خريطة الشاشة–SQL](REQUIREMENTS.md) | APP-01–07, RPT-01–04, SEC-01 | Not Started | Not Started |
| 14 | التعديل المباشر | 15 | docs/PRESENTATION_GUIDE.md | SQL object selected by instructor | بروفة 10 دقائق وحالتا قبول ورفض | Not Started | Not Started |
| 20 | تقرير Word | 3 | submission-local/ + docs/PRESENTATION_GUIDE.md | جميع العناصر المنفذة | مطابقة التقرير للمخطط والتشغيل | In Progress | Not Started |
| 19 | Benioku.txt | 1 | submission-local/Benioku.txt | إصدار المثيل وحسابات التجربة | تشغيل على بيئة نظيفة | Not Started | Not Started |
| 18 | تعليقات الكود | 2 | src/ + database/ | إجراءات ودوال ومشغلات | مراجعة الطالب للتعليقات | Not Started | Not Started |
| 1–3، 5–7، 15–17 | التسليم والأصالة والعرض وSQL Server | — | submission-local/ + [المتطلبات](ACADEMIC_REQUIREMENTS.md) | قاعدة قابلة للاستعادة | OPS-01 وOPS-02 ومراجعة حزمة DBS | In Progress | Not Started |
| 4 | بيانات العرض | — | database/seed/ | جداول التعريف والعمليات | عدّ 10/30 وتحقق العلاقات | Not Started | Not Started |
| **21** | **المجموع** | **100** | — | — | — | — | — |

فقرة [شروط التقييم](ACADEMIC_REQUIREMENTS.md#شروط-تؤثر-مباشرة-في-التقييم) تشمل القيود التي تطبق فوق مجموع النقاط. الملخص العددي يقيس التغطية ولا يتنبأ بنتيجة تقييم الأستاذ.
