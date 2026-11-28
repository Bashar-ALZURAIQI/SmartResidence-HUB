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

Clean klon sınaması var olan Windows ve SQL örneğinde yürütüldü. Ayrı Windows kurulumu, SQL Server 2016 motoru ve gerçek ağ kesintisi sınanmadı. Akademik Diagram_0 asıl veritabanında ve daha önce akademik yedekten kurtarılan kopyada görüldü.
