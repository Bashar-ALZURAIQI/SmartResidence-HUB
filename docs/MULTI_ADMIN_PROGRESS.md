# Çoklu yönetici yönetimi ilerleme kaydı

Dal: `feature/multi-admin-management`. Ana dal değiştirilmedi, birleştirme yapılmadı.

## Amaç

Site yöneticisinin yalnızca yetkili olduğu sitelerde yönetici hesabı oluşturabildiği, parola ve durum yönetimi yapabildiği, site yetkisi ekleyip kaldırabildiği `/Admin/Administrators` ekranını eklemek. Mevcut Razor Pages, SQL Server saklı yordam, `Microsoft.Data.SqlClient`, TR/EN/AR RTL ve yerel CMD başlatma yapısı korunur. SuperAdmin, organizasyon, kiracı, faturalama ve internet yayını kapsam dışıdır.

## Tamamlanan çalışmalar

- `Users`, `Roles`, `Sites`, `UserRoles` şeması yeniden kullanıldı; şema genişletilmedi. Yönetici hesapları sakin hesabına dönüştürülmez, `ResidentId` bağı kurulmaz.
- Üç yeni saklı yordam ve bir oturum iptal trigger'ı eklendi.
- `/Admin/Administrators` ekranı liste, arama, durum filtresi, sayfalama, oluşturma, kimlik/durum güncelleme, parola oluşturma/sıfırlama, site yetkisi ekleme/kaldırma ve işlem geçmişi ile tamamlandı.
- "Site yönetimi" menüsüne bağlantı, denetim türü ve işlem etiketleri eklendi.
- Üç dil dosyasına aynı anahtarlar eklendi; Razor ve SQL başlıklarıyla eşleşme doğrulandı.
- Yalıtılmış veritabanı için Nur Sitesi ve Selam Sitesi sentetik verisi hazırlandı.
- Yerel başlatma betiği geçiş sırası, yalıtılmış tohumlama ve DPAPI parola üretimiyle güncellendi.
- SQL yetki, web yetki, yarış ve gerileme testleri çalıştırıldı.

## Eklenen ve değişen dosyalar

| Dosya | Durum | Açıklama |
|---|---|---|
| `database/procedures/15-administrators.sql` | Yeni | Yönetici listeleme, kaydetme, site yetkisi yordamları ve oturum iptal trigger'ı |
| `database/apply-phase-10.sql` | Yeni | Şema denetimi, yordam oluşturma ve yalnızca EXECUTE izinleri |
| `database/seed/02-multi-admin.sql` | Yeni | Nur ve Selam siteleri için yalıtılmış sentetik veri |
| `database/tests/test-multi-admin.sql` | Yeni | 13 SQL yetki, yalıtım, son yönetici ve trigger testi |
| `database/tests/test-multi-admin-race.sql` | Yeni | Eşzamanlı oluşturma yarışının SQL ayağı |
| `database/permissions/02-web-role.sql` | Değişti | Yordam izinleri koşullu olarak eklendi |
| `src/SmartResidence.Web/Pages/Admin/Administrators.cshtml` | Yeni | Yönetici ekranı arayüzü |
| `src/SmartResidence.Web/Pages/Admin/Administrators.cshtml.cs` | Yeni | Sayfa mantığı, doğrulama ve hata yönetimi |
| `src/SmartResidence.Web/Pages/Admin/Audit.cshtml.cs` | Değişti | `Administrator` türü ve işlem etiketleri |
| `src/SmartResidence.Web/Pages/Shared/_Layout.cshtml` | Değişti | Menü bağlantısı |
| `src/SmartResidence.Web/Resources/UiText*.resx` | Değişti | TR/EN/AR anahtarları |
| `src/SmartResidence.Web/Services/LocalProvisioner.cs` | Değişti | Dört çoklu yönetici parolasının hazırlanması |
| `scripts/LocalWeb.ps1` | Değişti | Geçiş sırası, yalıtılmış tohumlama, DPAPI hesapları |
| `tests/Invoke-MultiAdminIntegration.ps1` | Yeni | 48 HTTP yetki ve güvenlik denetimi |
| `tests/test-multi-admin-concurrency.ps1` | Yeni | Eşzamanlı oluşturma yarış testi |

## Yeni SQL nesneleri

- `dbo.usp_WebAdministrators`: Aktörün yetkili olduğu sitelerde yönetici listesi, site özeti ve son 20 denetim kaydı. Sayfalama 20 satır, arama ve durum filtresi sunucuda uygulanır.
- `dbo.usp_WebSaveAdministrator`: Yeni hesap açar; kimlik, durum ve parola günceller. Çok siteli hesapta aktörün tüm sitelerde yetkili olmasını ister; kendi hesabını değiştirmeyi reddeder; her sitede en az bir etkin yönetici kalmasını korur.
- `dbo.usp_WebSetAdministratorSite`: Tek site yetkisi ekler veya kaldırır. Son site yetkisinin kaldırılmasını ve sitenin son etkin yöneticisinin çıkarılmasını engeller.
- `dbo.trg_UserRoles_RevokeWebSession`: `UserRoles` değişiminde `SecurityStamp` yeniler; eski oturum bir sonraki istekte reddedilir.
- `database/apply-phase-10.sql`: Veritabanı adı koruması, şema denetimi, yordam oluşturma, `SmartResidenceApp` ve `SmartResidenceWeb` için yalnızca EXECUTE izni.

## Güvenlik kararları

- Aktör kimliği formdan değil, imzalı oturum çerezinden alınır ve her işlemde SQL tarafında yeniden doğrulanır.
- Site kapsamı `fn_HasSiteRole` ile etkin kullanıcı, eşleşen rol ve etkin site üzerinden denetlenir.
- Çok siteli hesapta kimlik, parola ve durum değişikliği tüm siteleri etkilediği için aktörün her sitede yetkili olması zorunludur.
- Kendi hesabını değiştirme, başka sitenin hesabına dokunma ve sahip olunmayan siteye yetki verme reddedilir.
- `sp_getapplock` (`SmartResidence.Administrators`) ve işlem sınırı eşzamanlı değişiklikleri serileştirir; yarış testi tek hesap ve tek denetim kaydı ürettiğini doğruladı.
- Parolalar mevcut `PasswordHasher` ile karma hâlinde saklanır; düz metin, karma veya sır günlüğe ve ekrana yazılmaz.
- Yordamlar parametreli komutlarla çağrılır; uygulama rolüne yalnızca EXECUTE verilir, tablo okuma/yazma reddedilir.
- Tüm yazma formları POST ve antiforgery belirteci gerektirir; ekran `no-store` başlığıyla sunulur.
- Yalıtılmış olmayan veritabanında çoklu yönetici tohumu çalışmaz; varsayılan `SmartResidenceDB` korunur.

## Yerel yalıtılmış ortam

| Ayar | Değer |
|---|---|
| SQL örneği | `.\SQLEXPRESS` |
| Veritabanı | `SmartResidenceDB_Isolated_OpenCodeAdmin` |
| Bağlantı noktası | `5098` |
| Ortam değişkenleri | `SMARTRESIDENCE_SQL_INSTANCE`, `SMARTRESIDENCE_LOCAL_DATABASE`, `SMARTRESIDENCE_LOCAL_PORT` |
| Parola dosyası | `submission-local/SmartResidenceDB_Isolated_OpenCodeAdmin/phase5-credentials.clixml` |

Nur Sitesi: `nur-yonetici-01`, `nur-yonetici-02`. Selam Sitesi: `selam-yonetici-01`, `selam-yonetici-02`. Dört hesabın parolası ayrı üretilir ve yalnızca DPAPI dosyasında tutulur. Yeni yönetici oluşturmak mevcut yönetici parolalarını değiştirmez; provisioning yalnızca bu dört kullanıcı adını hedefler.

Geçiş sırası: `apply-phase-4` → provisioning (temel hesaplar ve uygulama rolü) → `apply-phase-6` → yalıtılmış `seed/02-multi-admin` → provisioning (çoklu yönetici parolaları) → `apply-phase-10`.

## Gerçek test sonuçları

Tarih: 2 Aralık 2026. Aşağıdaki sonuçlar yalnızca gerçekten çalıştırılan komutlara aittir.

| Test | Komut | Sonuç |
|---|---|---|
| Debug derleme | `dotnet build -c Debug` | Başarılı, 0 uyarı, 0 hata |
| Release derleme | `START.cmd` / `LocalWeb.ps1 -Action Start` | Başarılı, 0 uyarı, 0 hata |
| Yerelleştirme | `tests/Check-LocalizationResources.ps1` | PASS, üç dilde 541 anahtar |
| SQL güvenlik testleri | `database/tests/test-multi-admin.sql` | 13/13 PASS |
| HTTP ve yetki testleri | `tests/Invoke-MultiAdminIntegration.ps1` | 48/48 PASS |
| Eşzamanlı oluşturma | `tests/test-multi-admin-concurrency.ps1` | PASS |
| K3–K8 ve nesne gerilemesi | `database/tests/test-k3..k8.sql`, `test-objects.sql` | PASS |

SQL testleri ve K3–K8 gerilemesi, yalıtılmış veritabanının yedeğinden oluşturulan ayrı kopyalarda çalıştırıldı ve kopyalar silindi. Ana yalıtılmış veritabanında test hesabı ve test denetim kaydı bırakılmadı.

HTTP testleri şunları doğruladı: oturumsuz ve sakin erişiminin reddi, dört yönetici girişi, site listesi yalıtımı, başka site sorgusunun reddi, antiforgery zorunluluğu, site dışı ve kendi hesabını güncelleme reddi, yönetici oluşturma, parolanın düz metin saklanmaması, arama filtresi, SQL özel karakterlerinin zararsızlığı, çok siteli hesap uyarısı ve koruması, yetkisiz site yetkisi verme reddi, son site yetkisi koruması, parola sıfırlama ve eski parolanın reddi, pasife alma, eski oturumun sonlandırılması, işlem geçmişi, TR/EN/AR ve RTL yönü.

## Kapsam dışı ve uygulanmayan testler

- Playwright kurulu olmadığı için tarayıcı düzeyinde ekran görüntüsü, mobil görünüm ve görsel regresyon testi çalıştırılmadı. Mobil/desktop düzeni yalnızca mevcut duyarlı CSS ve HTTP düzeyinde doğrulandı; görsel doğrulama açık konudur.
- `verify-seed-data.sql` temel tohum için sabit satır sayısı beklediğinden çoklu yönetici verisiyle birlikte uygulanamaz (Units 58, Users 72). Bu bir gerileme değildir; betik temel veri kümesine özgüdür.
- Performans ölçümü, yük testi ve erişilebilirlik taraması bu geliştirmede yeniden çalıştırılmadı.

## Açık konular

- Tarayıcı ve mobil görsel doğrulama, Playwright kurulduğunda yapılmalıdır.
- Yönetici ekranının sayfalama ve arama davranışı büyük veri kümesinde ölçülmedi.
- Öğretim elemanının onayı olmadan ana dala birleştirme yapılmayacaktır.

## Sonraki görev

Tarayıcı düzeyinde TR/EN/AR ve mobil/desktop görsel doğrulamayı tamamlamak; ardından diff, hassas bilgi ve commit denetimini yineleyip özellik dalını gözden geçirilmek üzere sunmak. Ana dala birleştirme yalnızca açık onayla yapılır.

## Commit ve push

Bu belge ilk yazıldığında değişiklikler henüz commit edilmemişti. Gönderim sonrası yerel ve uzak SHA karşılaştırması bu bölüme eklenecektir.
