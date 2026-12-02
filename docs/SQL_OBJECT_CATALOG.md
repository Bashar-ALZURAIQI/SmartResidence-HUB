# SQL nesne kataloğu

Phase 7, temiz akademik betik kurulumunda 8 çekirdek prosedür ve ticari şemada 43 prosedür doğruladı. [Motor, uyumluluk düzeyi ve BAK kapsamı](SQL_SERVER_COMPATIBILITY.md).

İlk beş prosedür akademik gösterim için seçildi. Tarihler DATE, finansal tutarlar TRY ve DECIMAL'dir. Aktör parametresi güvenilir sunucu oturumundan gelir.

| Prosedür | Girdi ve çıktı | Tablolar ve ekran | Başarı ve ret kanıtı |
|---|---|---|---|
| usp_GenerateMonthlyDues | Aktör, site, ay, isteğe bağlı birim → CreatedCount | Units, DuesTariffs, DuesAccruals. Aidat ve Gider | Etkin birim ve toplu üretim; pasif veya tarifsiz bölüm |
| usp_RecordPaymentAndAllocate | Aktör, birim, tutar, yöntem, işlem kimliği, kontrollü tarih → PaymentId ve OUTPUT | Payments, PaymentAllocations, DuesAccruals, AuditLogs. Ödeme ve Borç | Kısmi ve tam ödeme; aşırı tutar ve geçersiz işlem |
| usp_CreateMaintenanceRequest | Aktör, bölüm, kategori, açıklama, hedef tarih → RequestId ve OUTPUT | Users, UserRoles, UnitResidents, MaintenanceRequests. Arıza ve Hizmet | Güncel ikamet; yanlış bölüm, site, zaman veya hesap |
| usp_UpdateMaintenanceRequest | Aktör, talep, durum, öncelik, görevli ve çözüm → RequestId, Status | MaintenanceRequests, MaintenanceStatusHistory. Arıza ve Hizmet | Geçerli durum ve tarihçe; sakin yetkisi reddi |
| usp_RefreshOverdueAlerts | Aktör, site, isteğe bağlı kontrollü tarih → OpenedCount, ClosedCount | Settings, DuesAccruals, Alerts. Yönetici paneli | 2/3 eşiği, tekrarsız yenileme, ödeme sonrası kapanış; eksik ayar ve yetki reddi yolları |
| usp_AssignResidentToUnit | Aktör, bölüm, sakin, ilişki ve tarihler → UnitResidentId | Residents, UnitResidents. Sakin ve Bağımsız Bölüm | Seed ilişkileri; geçersiz sakin reddi |
| usp_RecordExpense | Aktör, hesap, tür, tarih, açıklama, tutar ve belge → ExpenseId | Accounts, ExpenseTypes, Expenses. Aidat ve Gider | Seed giderleri; geçersiz gider reddi |
| usp_GetSiteReport | Aktör, site, rapor kodu, tarih, blok ve birim → rapor satırları | Dört view. Raporlar | Dört rapor ve başka site denemesi |
| usp_WebAdministrators | Aktör, site, arama, durum ve sayfa → yönetici listesi, site özeti ve işlem geçmişi | Users, UserRoles, Sites, AuditLogs. Yönetici hesapları | Site yalıtımı, arama, sayfalama ve yetkisiz site reddi |
| usp_WebSaveAdministrator | Aktör, hesap, kullanıcı adı, durum, karma ve site listesi → hesap kimliği | Users, UserRoles, AuditLogs. Yönetici hesapları | Çok siteli yetki, kendi hesabını değiştirme, son etkin yönetici ve yinelenen kullanıcı adı reddi |
| usp_WebSetAdministratorSite | Aktör, hesap, site ve ekleme/kaldırma → yetki değişimi | UserRoles, Users, AuditLogs. Yönetici hesapları | Son site yetkisi, son etkin yönetici ve yetkisiz site reddi |

## Trigger'lar

- `trg_ValidateDuesAccrual` eklenen satırların aktif bölüm, doğru tarife ve vade kurallarını korur. Kimlik, tutar ve kapanmış geçmiş değişmez.
- `trg_DuesAuditLog` her yeni tahakkuk için tek denetim satırı ekler. Tahakkuk denetim satırında aktör alanı boştur; ödeme denetiminde aktör kaydedilir.
- `trg_ProtectPayments` yazılmış ödemenin güncelleme ve silmesini reddeder.
- `trg_ValidateAllocations` ödeme ve tahakkuk anapara sınırlarını, kapalı tahakkuku ve değişmezliği denetler. Birim eşleşmesi bileşik FK ile sağlanır.
- `trg_MaintenanceStatusHistory` yetkili durum değişikliğinde inserted/deleted üzerinden tek satır oluşturur. Prosedür, işlem süresince aktörü bağlantı bağlamına koyar ve önceki değeri geri yükler.
- `trg_UserRoles_RevokeWebSession` yönetici rol ataması eklendiğinde, güncellendiğinde veya silindiğinde ilgili kullanıcının `SecurityStamp` değerini yeniler; eski oturum sonraki istekte reddedilir.

## Fonksiyonlar ve view'lar

- `fn_CalculateLateFee`, `fn_GetUnitOutstandingDebt` ve `fn_GetOverdueDuesCount` akademik üçlüdür. Yardımcı `fn_GetAccrualBalances`, `fn_BusinessDate` ve `fn_HasSiteRole`.
- Borç ve inceleme farkı `vw_UnitDebtSummary`, aylık iki kaynak `vw_MonthlyAccrualAndCollection`, gider toplamı `vw_ExpenseCategorySummary`, açık ve gecikmiş talepler `vw_OpenAndOverdueMaintenance` üzerinden sunulur.
- Aylık rapor ay düzeyinde, gider raporu site/tür/tarih, bakım raporu hedef tarih düzeyinde çalışır. Borç view'ı bugünkü bakiyeyi verir. Birim detay hesabı tarih parametreli fonksiyondan incelenebilir.
- Rapor view'ları kullanıcıya doğrudan açılmaz. `SmartResidenceApp` yalnızca açıkça listelenmiş prosedürleri çalıştırır. Bağlantı rolü güvenilir sunucuya aittir. Kullanıcı kimliği web isteği gövdesinden alınmaz.

## Kural eşlemesi

| Kural | SQL nesnesi | Test |
|---|---|---|
| K3 | usp_GenerateMonthlyDues, trg_ValidateDuesAccrual | test-k3.sql |
| K4 | usp_RecordPaymentAndAllocate, fn_GetAccrualBalances | test-k4.sql |
| K5 | usp_RecordPaymentAndAllocate, trg_ValidateAllocations, bileşik FK | test-k5.sql ve test-concurrency.ps1 |
| K6 | fn_CalculateLateFee, fn_GetAccrualBalances | test-k6.sql |
| Çoklu yönetici | usp_WebAdministrators, usp_WebSaveAdministrator, usp_WebSetAdministratorSite, trg_UserRoles_RevokeWebSession | test-multi-admin.sql, Invoke-MultiAdminIntegration.ps1, test-multi-admin-concurrency.ps1 |
| K7 | fn_GetOverdueDuesCount, usp_RefreshOverdueAlerts, filtreli indeks | test-k7.sql |
| K8 | usp_CreateMaintenanceRequest, fn_HasSiteRole, uygulama rolü | test-k8.sql ve test-objects.sql |

## Phase 5 okuma nesnesi

usp_WebDashboardAnalytics yetkili site ve isteğe bağlı blok, başlangıç ve bitiş tarihi alır. KPI, aylık hareketler, giderler, durumlar, uyarılar, gelir/gider, borç bileşenleri, öncelikler, doluluk ve dönem tahsilat oranı döndürür. [Kaynaklar ve formüller](DASHBOARD_METRICS.md).

## Phase 6 makbuz okuması

usp_WebPaymentReceipt ödeme kimliğini ve sunucudan gelen aktör kimliğini alır. Başlık ve tahakkuk dağıtımı olmak üzere iki sonuç döndürür. Site yöneticisi kendi sitesine erişir. Sakin için etkin bölüm, geçerli ikamet, ödeme tarihi ve ilişkili tüm tahakkuk dönemleri denetlenir. Erişim yoksa sonuçlar boştur. SQL nesnesi database/apply-phase-6.sql ile uygulanır ve çalışma zamanı rolüne yalnızca EXECUTE verilir.

## Phase 6 belge nesneleri

usp_WebDocuments yönetici ve site kapsamını, bir belge seçildiyse aktif kaydı doğrular. Liste 20 satırlık güvenli sayfalama ile gelir. usp_WebWriteDocument yükleme metadata kaydını veya arşivlemeyi denetim kaydıyla aynı transaction içinde tamamlar. Yeni tablo ve erişim izinleri Phase 6 betiğinin içinde uygulanır.

## Phase 6 sözleşme nesneleri

usp_WebContracts site sınırında listeyi, ilişkileri, uygun ek belgeleri, seçili sözleşmeyi ve denetim geçmişini döndürür. usp_WebWriteContract, yetki, belge ve ikamet ilişkisini denetler. Yazım ile AuditLogs kaydı aynı transaction içindedir. Düzenleme için rowversion eşleşmelidir.

## Phase 6 arıza fotoğrafı nesneleri

fn_WebCanReadMaintenancePhotos geçerli yönetici site rolü veya isteği oluşturan sakinin etkin ikametini denetler. usp_WebMaintenancePhotos liste veya korumalı dosya anahtarını, usp_WebAddMaintenancePhoto ise site ve oluşturucu denetimli ek kaydını döndürür. Yazım aynı talep üzerinde eşzamanlı işlemde 12 sınırını transaction kilidiyle korur.

usp_WebStaff, mevcut Staff ataması ve MaintenanceStatusHistory üzerinden site kapsamlı ölçüm ve kayıt listesini döndürür. usp_WebSaveStaff adı, uzmanlığı ve etkinliğini yalnızca yetkili sitede ekler veya günceller, değişikliği AuditLogs içinde kaydeder.

fn_WebNotifications site ve aktör kapsamında beş kaynağı birleştirir. usp_WebNotificationSites yetkili siteleri döndürür. usp_WebNotifications ayrıntı ve 20 satırlık listeyi, usp_WebReadNotification ise ancak görünür olan bir bildirime kişisel okundu kaydını sağlar.

usp_WebSessionLogin ve usp_WebSessionIdentity etkin hesabın oturum sürümünü verir. usp_WebResidentAccounts ve usp_WebSaveResidentAccount yalnızca tek siteye özel sakin hesaplarını yönetir. usp_WebChangeOwnPassword önceden doğrulanan karma hâlâ güncelse değiştirir. trg_Users_RevokeWebSession eski oturumları hesap değişikliğinde geçersiz kılar.

usp_WebSiteSettings ve usp_WebSaveSiteSettings, yetkili site ayarlarını okur ve değiştirir. Yazım ortak SmartResidence.Finance transaction kilidini alır ve AuditLogs içinde güvenli ayar özeti bırakır.

usp_WebAuditLog güvenli site kapsamlı sorgu ve sayfalamayı, usp_WebRecordAuditedExpense akademik gider prosedürüyle birlikte aynı transaction içindeki denetim yazımını sağlar. Uygulama rolüne AuditLogs üzerinde doğrudan yazım verilmez.

Phase 6 son sayımları ve kapsam filtresi [veritabanı tasarımında](DATABASE_DESIGN.md) yer alır. Üretim hazırlığı, bağımlılık ve şema geçişi [ayrı belgede](PRODUCTION_READINESS.md) izlenir.
