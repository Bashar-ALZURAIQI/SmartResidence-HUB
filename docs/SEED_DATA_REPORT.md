# Sentetik gösterim verisi

SQL Server üzerinde doğrulanan kayıt sayıları. Özgün öğrenci veya sakin kimliği kullanılmadı. Örnek hesap metinleri geçerli parola karması değildir. Giriş hesabı hazırlığı Phase 4 kapsamındadır.

| Tablo | Sayı | Sınıf |
|---|---:|---|
| Accounts | 10 | Tanım |
| Alerts | 36 | İşlem |
| Announcements | 36 | İşlem |
| AuditLogs | 180 | İşlem |
| Blocks | 10 | Tanım |
| DuesAccruals | 144 | İşlem |
| DuesTariffs | 100 | Tanım |
| Expenses | 36 | İşlem |
| ExpenseTypes | 10 | Tanım |
| MaintenanceCategories | 10 | Tanım |
| MaintenanceRequests | 36 | İşlem |
| MaintenanceStatusHistory | 45 | İşlem |
| PaymentAllocations | 37 | İşlem |
| Payments | 36 | İşlem |
| Residents | 50 | Tanım |
| Roles | 2 | Sabit referans |
| Settings | 10 | Site başına bir ayar |
| Sites | 10 | Tanım |
| Staff | 10 | Tanım |
| UnitResidents | 60 | İşlem |
| Units | 50 | Tanım |
| UnitTypes | 10 | Tanım |
| UserRoles | 60 | Teknik ilişki |
| Users | 60 | Hesap tanımı |

Tanım ve işlem hedefleri doğrulandı. İki görev rolü doğal sınırdır. Roles ve Settings gibi tablolarda akademik örnek kayıt değerlendirmesi öğretim elemanına doğrulatılır. Site 10 pasif, her sitede bir pasif bölüm ve geçmiş/gelecek ikamet örneği vardır. Tahakkuk, ödeme, gider, talep ve tarihçe gerçek prosedürlerden üretildi. Zamanı geçmiş bakım için hedef ve açılış zamanı kontrollü örnek düzenlemesiyle geçmişe taşındı. Tekrar çalıştırma aynı satırları çoğaltmadı.
