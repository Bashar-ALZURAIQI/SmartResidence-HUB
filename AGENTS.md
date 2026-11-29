# SmartResidence HUB

- Teknik belgeler, kod yorumları, hata iletileri, kurulum ve kullanıcı kılavuzları, akademik teslim metinleri, commit mesajları, GitHub issue ve pull request açıklamaları Türkçe yazılır. Varsayılan uygulama dili Türkçedir. İngilizce teknik terimler ve kod tanımlayıcıları kullanılabilir. Arapça proje açıklamaları yalnızca sohbet içindir. İleride Arapça arayüz metinleri yalnızca ilgili yerelleştirme kaynaklarına eklenebilir.
- ASP.NET Core Razor Pages ve Microsoft SQL Server 2016 veya üstü kullan. Zorunlu iş kurallarını T-SQL'de uygula ve Microsoft.Data.SqlClient ile çağır. Yedi ekranı, dört raporu ve K3–K8'i koru. Akademik çekirdeği çevrimdışı çalıştır.
- Rol ve kayıt kapsamını sunucuda uygula. Parametreli komut, asgari yetki, parola karması ve sentetik veri kullan.
- Kişisel teslim belgelerini submission-local/ altında tut. Öğretim elemanının PDF'sini, sırları ve veritabanı yedeklerini Git dışında tut. Sistem ayarlarını ve Git geçmişini açık onay olmadan değiştirme.
- Her anlamlı geliştirmede diff'i incele, ilgili testleri çalıştır, Türkçe belgeleri güncelle, güncel dosyaları ve gönderilecek geçmişi hassas bilgi açısından tara. İlgili dosyaları stage et, küçük Türkçe commit'ler oluştur. Yetkilendirilmiş hedefi ve görünürlüğü doğrula. Kullanıcı PUBLIC depoya yalnızca içerik ve yazar üstverisi güvenli ise normal push yapılmasına izin verir. GitHub, DBS tesliminin yerine geçmez. Uzak geçmişi ezme ve force push kullanma. Çalışan main'i koru, özellik dallarını test ve inceleme sonrası birleştir. Hash, dal, test ve push sonucunu bildir. Hassas içerik veya yazar e-postası bulunursa push işlemini durdur.
- Yalnızca çalıştırılmış testlerin sonucunu kaydet. Öğrenci kendi katkılarını dürüstçe kaydeder, çalışmayı anlar ve sunar. AI yardımı sınırlarını öğretim elemanıyla doğrular. Canlı değişiklik görevi bireyseldir.

## Atomik geliştirme

Bağımsız ve anlamlı her değişiklik için ilgili testi çalıştır, diff ve hassas bilgi denetimlerini yap, ilgili dosyaları stage et ve Türkçe Conventional Commit oluştur. Güvenli yayın koşulları sağlandığında hemen push yap ve uzak SHA'yı yerel SHA ile karşılaştır. Çalışmayan özelliği main dalına birleştirme. Yayın engelini atlama. Git geçmişinde metadata düzeltmesi için ayrı açık onay, yerel yedek ve ağaç, sıra, mesaj ve tarih karşılaştırması gerekir.

## Yerel çalıştırma

Kullanıcının başlatma yolu START.cmd, STOP.cmd, STATUS.cmd ve ACCOUNTS.cmd dosyalarıdır. Çalışma zamanı PowerShell 7 gerektirmez. SQL geçişi ve örnek hesap güvenliği yerel başlatmada korunur. Parolalar, süreç dosyaları, günlükler ve sentetik ekran görüntüleri submission-local altında kalır.

## Phase 6

Ticari SQL uzantıları database/apply-phase-6.sql ile önce ayrı test kopyasında doğrulanır. Yeni site ve kullanıcı kapsamını SQL ve sunucu birlikte uygular. Depolanan belgeler ve fotoğraflar web kökü dışında kalır. Yedek ve geri yükleme yalnızca yerel operatör aracından yürütülür. Akademik temel etiketini koru. Phase 6 doğrulaması üretim yayını veya Phase 7 yetkisi vermez.

## Phase 7

Yazma, migration hatası, dosya ve yük denetimlerini ayrı sentetik SQL kopyasında yürüt. Dil geçişinde yerel POST, antiforgery ve CSP'yi koru. Dosya mutabakatı salt okunurdur. Akademik ve ticari temel etiketlerini koru ve gerçek ölçüm sınırlarını teknik belgelerde belirt.
