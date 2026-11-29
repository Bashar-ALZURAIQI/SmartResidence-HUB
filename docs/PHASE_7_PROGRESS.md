# Phase 7 ilerleme kaydı

## Doğrulanmış başlangıç

Yerel çalışma ağacı temizdi, diff denetimi geçti ve PUBLIC GitHub deposundaki main ile yerel HEAD c193f8fd69660b1e74dedf9c3a2b13b74157620a değerinde eşleşti. Akademik v0.5.0-academic-baseline etiketi e9d96e8b2f4c8a6141986a7c78aee8f9fae0ea69 değerinde doğrulandı. Ticari temel etiketi henüz bulunmuyor. Migration uygulanmadı.

Mevcut SQL Server Express 17.0.1155.3, SmartResidenceDB uyumluluk düzeyi 170 ve .NET SDK 10.0.403 gözlendi. NuGet doğrudan ve geçişli güvenlik sorgusu kullanılan kaynaklarda bildirim döndürmedi. Bu iki sorgu dışında önceki aşamadan aktarılan sayımlar yeni test sonucu sayılmaz.

| Öncelik | İş ve risk | Doğrulama ve beklenen sonuç | Durum |
|---|---|---|---|
| 1 | Yalıtılmış kurulum ve sabit yerel hedefler | Boşluklu temiz klonda ayrı SQL hedefi ve ayrı loopback portu ile restore, Release ve dört CMD komutu | Doğrulandı |
| 2 | Yetki, dosya ve bağımlılıklar | Kaynak incelemesi, normal yetki davranışı, paket ve lisans denetimi | Yerel denetim tamamlandı, üretim ACL ve tarama açık |
| 3 | SQL bütünlüğü, migration ve ER | Akademik ve ticari katalog, K3–K8 ve bağımsız SQL bağlantıları | Doğrulandı |
| 4 | Yedek ve hata senaryoları | İzole geri yükleme, manifest ve hata reddi, ölçülen geri yükleme süresi | Doğrulandı, bozuk BAK ve disk doluluğu açık |
| 5 | Yük, çevrimdışı çalışma ve erişilebilirlik | Kademeli sentetik istek, harici ağ engeli ve gerçek tarayıcı kontrolleri | Ölçüldü, ekran okuyucu ve üretim kapasitesi açık |
| 6 | Kapanış ve yerel sürüm adayı | Güncel regresyon ve GitHub SHA doğrulaması | Yerel doğrulama tamamlandı |

İlk değişen dosya bu kayıttır. Kaynak güvenlik incelemesi henüz tamamlanmadı. Sıradaki adım START.cmd ve SQL kurulum girişlerini inceleyerek izole kurulum yolunu doğrulamaktır. İlk yerel ayrıştırma komutu `Get-Content scripts/LocalWeb.ps1, database/install.sql, database/apply-phase-6.sql` olacaktır.

## Taşınabilir temiz kurulum

Önceki doğrulanmış push 9d85132. GitHub klonu boşluk içeren yeni bir dizine alındı ve bu değişiklikler klonda sınandı. Başlangıçta bin, obj, yerel kimlik bilgisi ve paket klasörü yoktu. Yeni paket dizinine NuGet restore ve Release derlemesi geçti, uyarı ve hata sayısı sıfırdı. Ayrı boş SQL veritabanına akademik şema ve sentetik veri yüklendi. START.cmd SQL yedeğini doğrulayıp web geçişlerini uyguladı. STATUS, ACCOUNTS, ikinci START ve STOP geçti. Edge iki hesabı, sekiz grafiği, raporu, mobil menüyü ve sıfır harici isteği doğruladı. STOP sonrasında asıl uygulama aynı PID ile çalışıyordu. Geçersiz örnek, port ve veritabanı ayarları reddedildi. Test aynı Windows ve SQL Server örneğinde yapıldı.

Değişen öğeler yerel başlatıcı, hesap hazırlayıcısı, üç SQL giriş koruması, yalıtılmış SQL kurulum betiği ve kurulum kılavuzudur. Asıl veritabanına migration uygulanmadı. Öğretim elemanının yerel 14 sayfalık belgesinde SQL 2016, Project D ve K3–K8 yeniden görüldü. Birleşik regresyon ayrı test kopyasında başlatıldı. Sıradaki adım akademik SQL ve uyumluluk denetimidir.

## İzole yedek ve hata denetimleri

Önceki doğrulanmış push c150fba. Yerel başlatma ve yedek SQL örneği, veritabanı ve port ayarlarını ortak okuyor. RestoreTest mantıksal dosya adlarını yedekten alıyor. İlk denemede sqlcmd satır sayısı bildirimini dosya olarak okudu. SET NOCOUNT ON ile düzeltildi. Windows PowerShell 5.1 üzerinde Backup, List, Verify ve RestoreTest geçti. Ayrı SQL ve iki fiziksel dosya geri yüklemesi 2,69 saniye sürdü. Eksik dosya, göreli yol, yarım paket, geçersiz manifest ve bozuk ZIP reddedildi. Migration yok. Bozuk BAK, gerçek disk doluluğu ve üretim RPO/RTO açık. Sıradaki adım SQL uyumluluk ve kontrollü HTTP yük kanıtıdır.

## SQL bütünlüğü ve uyumluluk

Önceki doğrulanmış push e96c8fd. SQL Server 2025 Express 17.0.1155.3 üzerinde 130 düzeyindeki ayrı akademik ve ticari kopyalarda şema, 52 akademik kural/örnek veri, 7 web sözleşmesi ve 3 eşzamanlı ödeme kontrolü geçti. Migration tekrarları ve sentetik hata ile transaction geri alma geçti. Ödeme, dağıtım ve tahakkuk SHA-256 değerleri değişmedi. Katalog ve Diagram_0 denetlendi. SQL Server 2016 motoru çalıştırılmadı. Asıl veritabanı sadece okundu. Sıradaki adım CMD hata senaryoları ve kademeli yük çalıştırmasıdır.

## CMD önkoşul hataları

Önceki doğrulanmış push c9ad43a. Windows PowerShell 5.1 altında geçici PATH ile eksik SDK, bağımsız TCP dinleyicisiyle dolu port ve bulunmayan örnekle SQL erişim reddi denetlendi. STOP bağımsız dinleyiciyi etkilemedi. İlk testte yerel sqlcmd stderr ve betik kodlaması anlaşılır mesajı engelledi. Betik kapsamındaki stderr ve UTF-8 BOM düzeltildi. Yeniden Release derlemesi ve izole başlatma geçti. SQL hizmeti durdurulmadı ve migration uygulanmadı. Sıradaki adım mevcut izole başlangıçta yük testidir.

## Paket ve lisans incelemesi

Önceki doğrulanmış push e583f72. NuGet 5 doğrudan ve 23 geçişli pakette, npm dört seçili kitaplık ve bağımlılıklarında bildirim döndürmedi. Doğrudan NuGet lisansları paket manifestlerinden doğrulandı. PDFsharp-MigraDoc 6.2.4 için yayımlanan .NET 10 ve MIT koşulları doğrulandı. Üretim belgesindeki eski bakım ifadesi düzeltildi. Paket değişikliği ve migration yok. Sıradaki adım çalışan izole kopyada yük ve güvenlik doğrulamasıdır.

## Güvenlik ve birleşik doğrulama

Önceki doğrulanmış push d3f468b. Birleşik paket 79 HTTP ve 22 Edge/klavye grubu ile tamamlandı. Gerçek SmartResidenceWeb rolünde tablo okuma ve yazma ile denetim değiştirme izinleri kapalıydı. İzole dosya ACL'sinde genel gruba yazma izni bulundu. Defender sorgusu gerçek zamanlı korumayı kapalı bildirdi ve uygulama taraması doğrulanmadı. Bulgular üretim hazırlığında açık tutuldu, sistem ayarı ve migration değişmedi. Bozuk BAK örneği SQL yedek dizini yazma izni olmadan oluşturulamadı. Ticari temel v0.6.0-commercial-baseline etiketi c193f8f üzerinde GitHub'da doğrulandı.

## Tamamlanan HTTP yükü

Önceki doğrulanmış push 4373c36. Yerel JSON kanıtı 1, 5, 10, 25 ve 50 istemci düzeylerinin tamamlandığını gösterdi. 637 istek başarılı, 50 istemci P95 değeri 22,39 saniyeydi. Betik, ölçüm ve kapsam sınırları kaydedildi. Migration yok. Anlık dil seçimi kodu bağımsız son regresyonda.

## Anlık dil seçimi

Eski izole uygulamada Edge dil seçiminin Uygula düğmesine kadar sonuç vermediğini doğruladı. Yeni Edge denemesinde Türkçe, İngilizce ve Arapça yalnız seçimle değişti. Her POST yönlendirmesi başarıyla döndü, dil adları kendi dillerinde kaldı. Kaydedilmemiş kullanıcı adı, onay iptal edildiğinde korundu. JavaScript kapalı tarayıcı formu da çalıştı. Debug ve ayrı çıktı dizininde Release derlendi. Migration yok. Genişletilmiş yönetici, sakin ve RTL paketi çalışıyor.

## DPAPI dosyası yenileme

Önceki push abf740b. İzole klondaki şifreli dosya yerel bir kenar kopyasına taşındı. START mevcut SQL sürüm işaretine rağmen yeni kimlik dosyasını algıladı, yedeği doğruladı, rolü yeniden hazırladı ve STATUS SQL bağlantısını doğruladı. Asıl veritabanı ve hesap dosyası kullanılmadı. Sıradaki iş genişletilmiş dil testi ve dosya mutabakatıdır.

## Fiziksel dosya mutabakatı

Önceki push 5212264. İzole uygulama çalışırken mutabakat reddedildi. Durdurulmuş uygulamanın iki gerçek sentetik dosyası eşleşti. Ayrı test dizininde bir eksik, bir değiştirilmiş ve bir kayıtsız dosya ayrı ayrı bulundu ve hiçbir dosya silinmedi. Windows PowerShell 5.1 çıktı biçimi ilk testten sonra sadeleştirildi. Asıl SQL veritabanında migration veya ACL değişikliği yapılmadı.

## Çeviri kapsamı ve erişilebilirlik

Önceki push 5bedd49. Üç kültürde 487 anahtar eşleşti. Edge 20 yönetici rotası ve mobil sakin portalında üç dili, Türkçeye dönüşü ve altı PNG'yi doğruladı. Edge ek denemesinde SQL tablo başlığı, İngilizce hata, yenileme ve sorgu kalıcılığı geçti. Chrome anlık geçiş ve betiksiz POST'u doğruladı. Axe üç kontrast uyarısını elle örneklemeye ayırdı. En düşük örnek oran 5,77:1 idi. Ekran okuyucu sınanmadı. Bilinen hata metinleri ve dosya boyutu mesajları kaynaklara eklendi, SQL değişmedi. Son birleşik paket yeniden başlatıldı.

## Sistem bildirim metinleri

Önceki push 321eaac. Arapça pano görüntüsünde eski K7 açıklamasının Türkçe kaldığı görüldü. Görünüm, bilinen uyarı ve bildirim biçimlerini kaynak anahtarlarından üretir. Kullanıcı duyuruları ve SQL saklanan metinleri değişmedi. İlk derlemedeki Razor bağlamı düzeltilince Debug ve Release geçti. Edge üç dilde K7 pano ve bildirim ayrıntısını doğruladı ve masaüstü kanıtını yeniledi. Kaynak sayısı 491, migration yok.

## Kapanış kontrol noktası

Önceki push 2d85d61. Önceki birleşik kapanış komutunun çıkış kodu sıfırdı. İngilizce ve Arapça makbuz ve fotoğraf başlıkları ile çıkıştan ve yeniden girişten sonra İngilizce tercihi Edge denetimine eklendi. Yeni SQL içermeyen görünüm değişikliği için güncel kaynakta birleşik doğrulama tekrar başlatıldı. Sonraki adım üretim dışı SQL maliyet bileşenlerini ölçmek ve asıl yerel Release başlatmasını doğrulamaktır.

## SQL maliyet ayrıştırması

Önceki push 897ac29. İzole veritabanında 12 seri örnekte bağlantı açma, rol etkinleştirme ve pano prosedürü için P50 sırasıyla 2,4, 358,4 ve 21,4 ms ölçüldü. Rol güvenliği ve bağlantı havuzu değişmedi. Kuyruk ve yüksek eşzamanlılık altında maliyet atfı açık. Başlangıç performans kayıtları korundu, migration yok.

## Son doğrulama

Önceki doğrulanmış push 8f793bb. Güncel kaynakta birleşik paket çıkış kodu 0, HTTP 79 PASS ve Edge ile klavye 22 PASS verdi. Yerel kayıt submission-local/phase7-verified-regression.log. Komut `tests/Invoke-WebIntegration.ps1 -Phase5 -ReportExports -PaymentReceipts -Documents -Contracts -Photos -Staff -Notifications -ManageUsers -Settings -Audit -Localization -Accessibility -CaptureDirectory submission-local/phase7-verified-regression` idi. Ayrı Phase 4 Edge, 52 akademik SQL kontrolü, 7 web SQL sözleşmesi, 3 eşzamanlı ödeme kontrolü ve üç dilde K7 gövde ve başlık doğrulaması geçti. Axe otomatik ihlal bildirmedi. Narrator kurulu, gerçek ekran okuyucu akışı sınanmadı.

5094 güncel Release ile çalışıyor. Asıl SQL'de yeniden başlatma öncesi doğrulanmış yedek ve sonrasında finansal SHA-256 eşleşmesi sağlandı. Ayrı geri yükleme 2,72 saniyede geçti. Asıl veritabanında Diagram_0 ve tüm K7 eşikleri üç olarak tekrar okundu. 491 kaynak anahtarı ve altı yerel PNG doğrulandı. Üretim güvenliği ve kapasite gereksinimleri [sürüm değerlendirmesinde](RELEASE_READINESS.md) açık. Phase 8 başlatılmadı.
