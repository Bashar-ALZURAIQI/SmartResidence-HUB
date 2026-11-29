# Phase 7 doğrulama kaydı

| Alan | Güncel test sonucu |
|---|---|
| .NET | Debug ve Release başarılı, her birinde sıfır uyarı ve hata |
| Temiz klon | Boşluklu dizin, yeni NuGet paket klasörü, ayrı SQL şeması ve DPAPI ile iki yeni sentetik hesap doğrulandı |
| CMD | Dört komut, ikinci START, eksik SDK, yanlış SQL örneği ve dolu port denetimi geçti, bağımsız dinleyici STOP işleminden sonra çalıştı |
| Akademik SQL | 51 kural/nesne ve ayrı temiz akademik örnek veri denetimi geçti. 7 web SQL sözleşmesi ve 3 ayrı bağlantı eşzamanlılık kontrolü geçti |
| Migration | 130 düzeyinde tekrar, sentetik hata geri alması ve ödeme, dağıtım, tahakkuk SHA-256 bütünlüğü geçti |
| Son web paketi | Ayrı sentetik SQL üzerinde 79 HTTP kontrolü ve 22 Edge/klavye grubu geçti. Phase 4 Edge kontrolü ayrıca geçti |
| Dosyalar | PDF ve XLSX, makbuz, korumalı belge, sözleşme eki ve arıza fotoğrafı doğrulandı. SQL rolünde doğrudan veri ve denetim değişikliği izinleri kapalı |
| Çevrimdışı çalışma | Edge iki rol ve rapor akışında dış istek görmedi, dış istek engeli etkin. Ağ bağdaştırıcı durumu değiştirilmedi |
| Yedek | SQL CHECKSUM, VERIFYONLY, iki dosya SHA-256 ve ayrı geri yükleme geçti. Yerel RestoreTest süresi 2,69 saniyeydi |

Birleşik paketteki Edge grupları birden çok alt adım içerebilir. Bu paket Phase 4 Edge testini, SQL paketini, yedek testini veya yük testini saymaz. İlk CMD denemelerindeki yerel hata iletisi ve yedek dosya listesi ayrıştırması düzeltildi. Birleşik çalıştırmada test hatası görülmedi. Bozuk SQL BAK hazırlamak için uygulama kullanıcısının SQL hizmeti yedek dizinine yazma yetkisi yoktu. Gerçek disk doluluğu ayrıca sınanmadı.

Temiz klon sınaması var olan Windows ve SQL örneğinde yürütüldü. Ayrı Windows kurulumu, SQL Server 2016 motoru ve gerçek ağ kesintisi sınanmadı. Akademik Diagram_0 asıl veritabanında ve daha önce akademik yedekten kurtarılan kopyada görüldü.

## Dil, erişilebilirlik ve son akademik tekrar

Edge ve Chrome anlık dil seçimini, JavaScript kapalıyken güvenli POST alternatifini ve değişiklik onayı iptal edilince form verisinin korunmasını doğruladı. Edge üç dilde 20 yönetici rotası ve mobil sakin portalını kontrol etti. Son kaynak denetiminde üç dil için 491 anahtar eşleşti. K7 uyarı başlığı ve gövdesi pano ve bildirim ayrıntısında doğrulandı. Altı PNG, Git dışındaki `submission-local/phase7-screens` dizinindedir.

K6 önceki günün sentetik verisiyle kısmi ödeme beklentisini karşılamadı. Aynı iş gününde yeni oluşturulan ayrı akademik kopyada şema, örnek veri ve 51 kural/nesne denetimi geçti. Akademik test betikleri ve iş kuralları değişmedi. 7 web SQL sözleşmesi ve 3 iki bağlantılı ödeme kontrolü bu aşamanın ayrı ticari SQL çalıştırmasında geçti.

Axe dört gerçek sayfada otomatik ihlal bildirmedi. Üç kontrast grubu için görünür örnek oranları ve ekran okuyucu kapsamı [erişilebilirlik incelemesindedir](ACCESSIBILITY_REVIEW.md). Salt okunur mutabakat iki sağlam fiziksel dosyayı doğruladı. Ayrı kopyada bir eksik, bir değişmiş ve bir kayıtsız dosya bulundu. Bu işlem dosya silmedi.

Beş düzeyde 637 HTTP isteği başarılıydı. 50 istemcide P95 22,39 saniyeydi. Üretim kapasitesi ve eşzamanlı yazma sonucu değildir. [Yük kapsamı](LOAD_TEST_RESULTS.md). Üretim yayını, V1.0 ve Phase 8 başlatılmadı.

## Asıl yerel Release ve geri yükleme

STOP.cmd yalnız proje sürecini kapattı. START.cmd güncel Release derlemesini ve doğrulanmış COPY_ONLY SQL yedeğini tamamladı. Yeniden başlatma öncesi ve sonrası tahakkuk, ödeme ve dağıtım verisinin SHA-256 değerleri eşleşti. STATUS.cmd rol bağlantısını doğruladı. ACCOUNTS.cmd ile alınan iki sentetik hesap Edge üzerinde 5094'te giriş yaptı. Sekiz grafik, rapor, mobil menü, sıfır harici istek ve iki rolde üç dil geçişi geçti.

Ayrı SQL ve iki fiziksel dosya için RestoreTest kapanışta yeniden geçti. Arşiv ve SQL manifestiyle dosya SHA-256 değerleri eşleşti. Çalıştırma 2,72 saniye sürdü. Asıl veritabanı geri yükleme hedefi değildi.

Güncel son birleşik çalışma sıfır çıkış koduyla bitti. 79 HTTP kontrolü ve 22 çok adımlı Edge ve klavye grubu geçti. FAIL kaydı yoktu. Axe dört görünümde 23, 31, 27 ve 26 başarılı kural ve sıfır otomatik ihlal bildirdi. Üç kontrast grubu için görünür renk örnekleri ayrıca değerlendirildi.
