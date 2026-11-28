# İşlevsel gereksinimler

Site Yöneticisi tanımları, ilişkileri, tahakkuku, tahsilatı, giderleri ve arızaları yönetir. Sakin kendi bağımsız bölümünün borcunu ve ödemelerini görür, güncel ilişkisine ait birim için talep oluşturur ve kendi taleplerini izler. Duyurular, ayarlar, uyarılar ve işlem kayıtları veritabanında tutulur.

| Ekran | Rol | İşlem ve SQL bağlantısı |
|---|---|---|
| Giriş | Herkes | Kullanıcı adı ve parola, role yönlendirme ve çıkış. Users, Roles, UserRoles |
| Tanımlar | Yönetici | Site, blok, birim ve türü, tarife ve gider türü için listeleme, ekleme, güncelleme ve ilişki güvenli silme. Sites, Blocks, Units, UnitTypes, DuesTariffs, ExpenseTypes |
| Sakin ve Bağımsız Bölüm | Yönetici | Malik veya kiracıyı kaydetme ve başlangıç/bitiş tarihleriyle ilişkilendirme. Residents, UnitResidents, usp_AssignResidentToUnit |
| Aidat ve Gider Yönetimi | Yönetici | Dönem tahakkuku, gider tarihi, türü, açıklaması, belgesi ve ödeme hesabı. Gelir ve gider görünümü. usp_GenerateMonthlyDues, usp_RecordExpense |
| Ödeme ve Borç | Yönetici ve sakin | Yönetici ödeme kaydeder. Sakin kendi biriminin borcunu, gecikmesini, kısmi ödemelerini ve dağılımı görür. usp_RecordPaymentAndAllocate, Payments, PaymentAllocations, fn_GetUnitOutstandingDebt |
| Arıza ve Hizmet Talepleri | Yönetici ve sakin | Talep açma ve izleme. Yönetici görevli, durum, öncelik ve çözümü günceller. usp_CreateMaintenanceRequest, usp_UpdateMaintenanceRequest, MaintenanceStatusHistory |
| Raporlar | Yönetici | Kapsamlı dört SQL raporu |

- **Borçlu Bağımsız Bölümler** seçilen tarih itibarıyla pozitif borcu, anaparayı ve gecikmeyi gösterir. Site, blok, birim ve tarih filtresi.
- **Aylık Tahakkuk ve Tahsilat** tahakkuk ayı ile tahsilat ayını ayrı gruplar. Dönem, site, blok ve birim filtresi.
- **Gider Türüne Göre Toplamlar** gider tarihi ve hesabın sitesi üzerinden tür bazında toplar. Ortak gideri blok ve birime paylaştırma ayrı ürün kararıdır.
- **Açık ve Geciken Hizmet Talepleri** durum ve hedef bitiş üzerinden açık/gecikmiş talepleri gösterir. Site, blok, birim, dönem ve durum filtresi.

Türkçe arayüz, yerel varlıklar ve anlaşılır Türkçe SQL iş kuralı iletileri kullanılır.

Yedi ekranın gerçek uygulama yolu ve kullandığı SQL nesneleri [ekran–SQL eşlemesinde](SCREEN_DATABASE_MAPPING.md) yer alır.
