# Sentetik örnek veri planı

Phase 3'te kurallar tamamlandıktan sonra sentetik veri gerçek SQL arayüzlerinden oluşturulur. Sunum tarihine bağlı senaryolar kontrollü iş tarihiyle hazırlanır.

| Tür | Tablolar ve hedef |
|---|---|
| Tanım, en az 10 | Sites, Blocks, UnitTypes, Units, Residents, DuesTariffs, ExpenseTypes, Accounts, MaintenanceCategories, Staff. Gerçekçi çeşitli kayıtlar |
| İşlem, en az 30 | UnitResidents, DuesAccruals, Payments, PaymentAllocations, Expenses, MaintenanceRequests, MaintenanceStatusHistory, Announcements, Alerts, AuditLogs. Geçerli iş akışlarından oluşan kayıtlar |
| Teknik/referans | Users, Roles, UserRoles, Settings. Sınıflandırma ve minimum sayı öğretim elemanına sorulacak |

Aktif/pasif birim, malik/kiracı, güncel/eski ikamet, farklı tarife, açık/kapalı/gecikmiş aidat, kısmi ve birden çok tahakkuka dağıtılmış ödeme, üç gecikmiş aidat, açık/gecikmiş/kapalı bakım, gider türleri, duyuru ve işlem izleri hazırlanır. En az bir hesap her rolü gösterir. Rollerin sayısını doldurmak için hayalî yetki eklenmez. Settings siteye bire birdir. Kullanıcı, rol, yetki ve ayar kaydı için 10/30 koşulunun uygulanışı ile uyarı ve denetim kayıtlarının değerlendirileceği sınıf sorulur.

Phase 3 gerçekleşen sonuçlar [sentetik veri raporunda](SEED_DATA_REPORT.md). Gerçek uygulama hesapları Phase 4'te hazırlanacaktır.
