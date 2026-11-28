# البنية المقترحة

Modular Monolith في مشروع ASP.NET Core Razor Pages واحد يستهدف .NET 10 LTS. الوحدات الوظيفية هي Identity وProperties وBilling وMaintenance وReporting. ينفذ PageModel التحقق الشكلي والتفويض، ويستدعي خدمة استعمال تتولى الطلب، ثم بوابة SQL تستخدم Microsoft.Data.SqlClient بمعاملات محددة النوع. SQL Server يقرر أهلية العمليات ويحسب النتائج. تعرض Razor وChart.js المخرجات دون إعادة حساب الأرصدة.

تُستخرج هوية المستخدم من جلسة Cookies مؤمنة وموقّعة. تخزن قاعدة البيانات تجزئة كلمة المرور باستعمال PasswordHasher في ASP.NET Core. تستخدم الإجراءات هوية الممثل الموثق للتحقق من صلاحيات الحساب ونطاق وحدته، وتُطبّق قواعد النطاق في القراءة والكتابة. يُمنح حساب اتصال التطبيق EXECUTE على الواجهات المطلوبة وتُفصل صلاحيات إنشاء المخطط. تضمن النماذج حماية CSRF وترميز مخرجات Razor، وتعزل تفاصيل الاستثناءات في سجل محلي. تربط رسائل الأعمال المعروفة برقم الخطأ؛ تعرض الأعطال التقنية برسالة عامة ومعرّف تتبع.

تُحفظ إعدادات التطوير في User Secrets أو متغيرات البيئة. تتوفر أصول Bootstrap وChart.js والخطوط محليًا. يُستخدم BackgroundService لجدولة تحديث التنبيه ويعيد SQL حساب الأهلية. تُختبر النسخة الاحتياطية باستعادة فعلية في قاعدة منفصلة. رفع المستندات التجاري يتطلب تخزينًا خارج wwwroot وتحقق النوع والحجم والتفويض عند التنزيل.

## هيكل الملفات المستهدف

```text
src/SmartResidence.Web/
  Pages/  Models/  Services/  Data/  Security/  Resources/  wwwroot/
  Program.cs
database/
  schema/  constraints/  indexes/  functions/  views/
  procedures/  triggers/  seed/  tests/  diagrams/  backup/
tests/
  UnitTests/  IntegrationTests/  SecurityTests/
docs/
submission-local/
AGENTS.md  README.md  CHANGELOG.md  .gitignore  .editorconfig
```

ترتيب الإعداد المخطط هو قاعدة البيانات ثم الجداول والمفاتيح والفهارس، ثم الدوال من الأدنى اعتمادًا، ثم Views والإجراءات والمشغلات ثم الصلاحيات والبيانات والاختبارات. تُنفذ على قاعدة مخصصة. مجلد التسليم المحلي يحتوي Benioku.txt وتقرير Word والنسخة الاحتياطية والأرشيف بأسماء الطالب. تحفظ ملفات SQL العامة في Git ويراجَع كل تغيير قبل نشره.
