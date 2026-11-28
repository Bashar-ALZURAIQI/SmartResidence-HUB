# Phase 0 — فحص البيئة

فحص 28 نوفمبر 2026 بتوقيت إسطنبول.

| الأداة | النتيجة |
|---|---|
| Windows | 26H2، البناء 26300.9974 |
| .NET SDK | 10.0.403 و10.0.401 و9.0.309 |
| ASP.NET Core | رُصد Runtime ‏10.0.14 واختير هدف `net10.0` لإصدار LTS. راجع تحديثاته قبل الإصدار. [سياسة Microsoft](https://dotnet.microsoft.com/en-us/platform/support/policy/dotnet-core) |
| SQL Server | تحقق بالاتصال إلى `.\SQLEXPRESS` باستخدام Windows Authentication. أعاد الخادم 17.0.1155.3، Express Edition (64-bit) |
| SSMS | الملف التنفيذي مثبت، ProductVersion ‏22.11.12328.437. تشغيل واجهة SSMS واختبار Database Diagrams ضمن Phase 2 |
| sqlcmd | متاح مع ODBC Driver 18 |
| Git | 2.53.0.windows.3. المستودع بدأ بلا commits أو remote |
| IDE | Visual Studio Community موجود؛ تحقق من workload الخاص بـ ASP.NET إذا استُخدم بدل CLI |
| ملحقات البناء | تجهيز NuGet لـ Microsoft.Data.SqlClient وأصول Bootstrap 5 وChart.js محليًا في Phase 4. افحص Word وبيئة العرض النظيفة قبل Phase 8 |

محاولة الاتصال داخل العزل فشلت في اكتشاف المثيل، ومحاولة Shared Memory أعادت رفض الوصول. نجح الفحص خارج العزل بالاستعلام أدناه. استُخدم خيار الثقة بالشهادة لفحص الاتصال المحلي فقط. لم تُغيّر إعدادات النظام أو بيانات الخادم.

```powershell
sqlcmd -S '.\SQLEXPRESS' -E -C -l 5 -b -Q "SET NOCOUNT ON; SELECT CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(30)), CAST(SERVERPROPERTY('Edition') AS nvarchar(50));"
```

نجح استخراج النص من صفحات ملف الأستاذ الـ14. ظهرت رسالة عن خط Symbol عند تصيير الصفحات. اختبار البناء والتشغيل والاستعادة مؤجل إلى أن تتوفر ملفات التطبيق وقاعدة المشروع.
