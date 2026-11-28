# Veritabanı tasarımı

Phase 7 katalog sorgusu ticari şemada 28 tablo, 164 sütun, 28 PK, 43 FK, 21 UNIQUE, 25 CHECK, 22 DEFAULT, 67 indeks, 43 prosedür, 6 trigger, 8 işlev ve 4 view doğruladı. Ayrı temiz akademik SQL kurulumu 24 tablo, 33 FK ve 8 çekirdek prosedür içerdi. Phase 5 akademik temel yedeği ayrıca web prosedürlerini içerir ve 22 prosedür ile Diagram_0 kaydı doğrulandı. Asıl veritabanında Diagram_0 korundu. [SQL sürüm ve kurulum kapsamı](SQL_SERVER_COMPATIBILITY.md).

SQL Server şeması 3NF hedefler. Site veya birim kimliğini taşıyan bileşik FK'ler, ilişkili satırların aynı kapsamda bulunmasını doğrular. AuditLogs geçmişi, Announcements isteğe bağlı birim hedefini, Alerts ise akademik uyarıları tutar. Alerts, bu aşamada önerilen Notifications adının akademik karşılığıdır. UserRoles her site için ayrı rol verebilir. Hesap ve sakin bağlantısı isteğe bağlıdır. Yetkili yazımlar ve yönetici raporları Phase 3 SQL işlemlerinde sınırlandırılır. Web oturumu ve sakin okuma akışı Phase 4 kapsamındadır.

- Sites → Blocks → Units yapısı konumu gösterir. UnitTypes bağımsız bölüm ve tarife tarafından paylaşılır. Residents kişi bilgisini, UnitResidents ise birimle tarihli malik veya kiracı ilişkisini tutar. Bu sayede taşınma ve geçmiş ilişkiler korunur.
- DuesTariffs site, yıl ve tür bazında fiyat kaynağıdır. DuesAccruals tarife kimliğiyle beraber tahakkuk tutarını ve vadeyi saklar. Tam kapanışta ClosedOn ve FinalLateFee birlikte saklanır. Kalan bakiye ve ödenmiş/kısmi durum dağıtımlardan hesaplanır.
- Payments bir tahsilatın başlığıdır. PaymentAllocations bir ödemenin her tahakkuka ayrılan anapara ve gecikme tutarını tutar. İki bileşik FK farklı birimlere dağıtımı reddeder. OperationId tekrar denemeyi tanımlamak için benzersizdir.
- Expenses gider türünü ve siteye bağlı Accounts hesabını kullanır. Giderin sitesi hesap üzerinden belirlenir. Aynı sitede olmayan görevli veya duyuru hedefi bileşik FK'lerle reddedilir. MaintenanceStatusHistory önceki/yeni durum, aktör ve değişiklik zamanını saklar.
- Tutarlar DECIMAL, iş tarihleri DATE, UTC zamanları DATETIME2 ve serbest metinler NVARCHAR kullanır. Silme ilişkileri NO ACTION. Finans kayıtlarında yetkili prosedürler ve değişmezlik triggerları Phase 3'te eklendi.

## Finansal işlem planı

K5 için finans uygulama kilidi transaction içinde alınır. Tahakkuk, ödeme ve uyarı yenilemesi aynı kilidi kullanır. K4 doğrulaması kilitten sonra yapılır. Dağıtım dönem ve kimlik sırasıyla ilerler, her tahakkuk içinde gecikme önce gelir. Aynı OperationId ve aynı içerik önceki sonucu döndürür, içerik farklıysa reddedilir. Dağıtım toplamı, kısmi ödeme ve kapanış tutarlılığı transaction içinde sınanır. [Kararlar ve sınır durumları](PROJECT_RULES.md).

## Phase 3 nesneleri

| Nesne | Kullanım ve doğrulama |
|---|---|
| usp_GenerateMonthlyDues | K3. Aktör, dönem ve kapsamdan Units, DuesTariffs ve DuesAccruals. Aktif/pasif ve eksik tarife testi |
| usp_RecordPaymentAndAllocate | K4–K6. Aktör, birim, tutar, yöntem ve işlem kimliğinden ödeme ve dağıtım. Kısmi, aşırı, eşzamanlı ve atomik geri alma testi |
| usp_CreateMaintenanceRequest | K8. Aktör, birim, kategori ve açıklamadan talep kimliği. Users, UserRoles, UnitResidents, MaintenanceRequests |
| usp_UpdateMaintenanceRequest | Aktör, talep, durum, öncelik, görevli ve çözümden güncel kayıt. Yönetici yetkisi ile tarihçe testi |
| usp_RefreshOverdueAlerts | İş tarihi, ayarlar, açık tahakkuklar ve Alerts. Açılan/kapanan kayıt sayısı. 2/3 eşiği ve tekrar testi |
| usp_AssignResidentToUnit, usp_RecordExpense | İkamet kaydı ve gider ekranı için yardımcı işlemler |
| trg_ValidateDuesAccrual, trg_MaintenanceStatusHistory, trg_DuesAuditLog | Tahakkuk ve tarife denetimi, durum geçmişi ve tahakkuk denetim kaydı. Çok satırlı DML ile test edilir |
| trg_ProtectPayments, trg_ValidateAllocations | Kayıt değişmezliği ve toplam sınırları. Birim kapsamı bileşik FK'lerle korunur |
| fn_CalculateLateFee, fn_GetUnitOutstandingDebt, fn_GetOverdueDuesCount | K4, K6, K7. Settings ile açık borçları kullanır. Tarih ve bakiye sınırları sınanır |
| vw_MonthlyAccrualAndCollection | Tahakkuk ve tahsilat önce kendi aylarında ayrı toplanır. Gider ve bakım view'ları ihtiyaç halinde eklenir |

[Veri sözlüğü](DATA_DICTIONARY.md) ve [harici ER](../database/diagrams/ER.md) uygulanan fiziksel yapıyı gösterir. SSMS diyagramı ve geri yükleme kanıtı ayrıca izlenir.

[Uygulanan SQL nesneleri](SQL_OBJECT_CATALOG.md) · [Finansal kararlar](FINANCIAL_RULES.md) · [Geri yükleme ve test](PHASE_3_VERIFICATION.md).

## Phase 6 son SQL envanteri

SQL Server Express katalog sayımı dbo kullanıcı nesnelerini kapsar. dbo.sysdiagrams ve SSMS diyagram yordamları toplam dışındadır. İndeks sayısına PK ve UNIQUE tarafından kullanılan fiziksel indeksler dahildir. Temel sayım doğrulanmış Phase 5 yedeğinden dönen kopyada, genişletilmiş sayım SmartResidenceDB ve yeniden migration uygulanmış ayrı kopyada eşleşti.

| Nesne | Akademik temel | Phase 6 |
|---|---:|---:|
| Tablo | 24 | 28 |
| Sütun | 126 | 164 |
| Primary Key | 24 | 28 |
| Foreign Key | 33 | 43 |
| UNIQUE | 19 | 21 |
| CHECK | 14 | 25 |
| DEFAULT | 16 | 22 |
| Fiziksel indeks | 58 | 67 |
| Stored Procedure | 22 | 43 |
| Trigger | 5 | 6 |
| Function | 6 | 8 |
| View | 4 | 4 |

Yeni tablolar Documents, Contracts, MaintenanceAttachments ve NotificationReadStates'tir. Mevcut Staff, Users ve Settings tabloları ticari alanlarla genişletildi. Ödeme, duyuru ve denetim yapıları tekrar oluşturulmadı. SQL sayımları uygulama nesnelerini kapsar ve akademik puanlamayı temsil etmez.

SQL kataloğunda akademik Diagram_0 kaydı her iki kopyada da bulundu. Phase 6 için ayrı SSMS diyagramı oluşturulmadı. [Ticari Mermaid uzantısı](../database/diagrams/PHASE_6_ER.md) mevcut akademik diyagramı tamamlar.
