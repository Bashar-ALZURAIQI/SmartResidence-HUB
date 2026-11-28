# Mimari

Tek ASP.NET Core Razor Pages projesinde Identity, Properties, Billing, Maintenance ve Reporting modülleri bulunur. PageModel giriş biçimini ve rolü doğrular. Kullanım hizmeti, tipli SQL parametreleri ile Microsoft.Data.SqlClient erişimini çağırır. SQL Server iş kurallarını ve hesapları yürütür. Razor ve Chart.js sonucu sunar.

İmzalı güvenli oturum çerezi ve ASP.NET Core PasswordHasher kullanılır. SQL işlemleri oturumdan gelen aktör kimliğini, rolün sitesini ve gerektiğinde aktif ikamet kapsamını doğrular. Uygulama hesabı gerekli arayüzlerde EXECUTE alır. Kurulum yetkisi ayrıdır. Formlarda CSRF koruması, Razor çıktı kodlaması ve güvenli hata eşleme kullanılır. Bilinen Türkçe SQL hata numaraları gösterilir. Beklenmeyen teknik hata yerel kayda ve izleme kimliğine gider.

Bağlantı ayarı User Secrets veya ortam değişkenlerinde kalır. Bootstrap, Chart.js ve yazı tipleri yerel çalışır. BackgroundService SQL'deki uyarı güncelleyicisini zamanlar. Yedek başka veritabanına geri yüklenerek sınanır. İleride dosyalar wwwroot dışında saklanır ve yükleme/indirme yetkisi, türü ve boyutu doğrulanır.

| Yol | Görev |
|---|---|
| src/SmartResidence.Web | Pages, Models, Services, Data, Security, Resources, wwwroot, Program.cs (planlanan) |
| database | schema, constraints, indexes, test ve diyagramlar. functions, views, procedures, triggers, seed ve backup ilgili aşamalarda |
| tests | UnitTests, IntegrationTests, SecurityTests (planlanan) |
| docs | Tasarım, plan ve doğrulama kanıtı |
| submission-local | Kişisel Benioku.txt, Word, yedek ve teslim arşivi, Git dışında |

Kurulum sırası veritabanı, tablo, ilişkiler/kısıtlar ve indekslerdir. Sonraki aşamada bağımlılık sırasıyla fonksiyonlar, view'lar, prosedürler, trigger'lar, yetkiler, seed ve iş kuralı testleri eklenir.

Phase 3 bağlantı rolü SmartResidenceApp yalnızca belirlenen prosedürlere EXECUTE verir. Kullanıcı kimliği güvenilir uygulama sunucusundan gelmelidir. Phase 4 web kimlik doğrulaması, ikamete göre sakin okuma kapsamı ve uygulama zamanlayıcısı ayrı iş kalemleridir.

Phase 4 Razor Pages, SQL bağlantı katmanı, işlevsel ekranlar ve yetkilendirme [web mimarisinde](WEB_ARCHITECTURE.md) belgelenmiştir.

Phase 5 SQL okuma nesnesi filtreli istatistik döndürür. CMD başlangıcı sürüm değiştiğinde mevcut SQL veritabanının doğrulanmış kopya yedeğini alır ve çalışma zamanı bağlantısını kısıtlı rolle yoklar. [Pano ölçüleri](DASHBOARD_METRICS.md) · [Yerel başlatma](USER_GUIDE.md).
