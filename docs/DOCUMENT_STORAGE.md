# Korumalı belge depolama

## Yerel saklama

Belgeler ekranı, site yöneticisinin PDF belgelerini yüklemesini ve arşivlemesini sağlar. Dosya türleri sözleşme, fatura, gider, yönetim, bakım ve bölüm belgesidir. Bölüm belgesi için bağımsız bölüm seçilmelidir. Yükleme bu aşamada 10 MB ile sınırlıdır. PDF sürüm başlığı ve son işareti doğrulanır. Bu kontrol PDF içeriğinin güvenli olduğunu garanti etmez. Antivirüs taraması ve PDF içeriğini temizleme uygulanmaz.

START.cmd varsayılan olarak submission-local/documents dizinini kullanır. Mutlak yerel yol Documents__Root ile değiştirilebilir. Web kökü ve dosya sistemi bağlantıları reddedilir. Operatör, klasöre yalnızca uygulama kimliği ve yetkili işletim sistemi hesabının erişebildiğini doğrulamalıdır. Uygulama kullanıcı tarafından verilen dosya adını disk yolunda kullanmaz. Fiziksel dosya adı rastgele oluşturulur.

## Yetki ve arşiv

SQL Server, etkin site yöneticisini, belge kapsamını ve varsa site ile bölüm ilişkisini doğrular. Uygulama SQL sonucuyla eşleşen SHA-256 ve byte uzunluğunu doğrulayıp dosyayı ek olarak gönderir. Yükleme, yetkili indirme isteği ve arşivleme AuditLogs içinde saklanır. Arşivlenen kayıt listeden ve indirmeden çıkar, fiziksel dosya saklanır.

Yedek için STOP.cmd ile yeni yazımları durdurun. SQL yedeği ve belge kökünün kopyasını aynı durdurulmuş çalışma aralığında alın. Geri yüklemede aynı sürümün SQL ve dosya yedeklerini eşleştirin. Belirsiz SQL hatasının ardından metadata içermeyen dosyalar kalabilir. Bu dosyalar web üzerinden erişilemez. Yerel temizliği SQL karşılaştırması ve yedek doğrulaması sonrası yetkili operatör yapar.

## İlişkiler

Documents.SiteId Sites tablosuna, (SiteId,UnitId) Units tablosuna ve UploadedByUserId Users tablosuna bağlanır. Birincil anahtar DocumentId, fiziksel depolama anahtarı StorageKey alanıdır. Site ve arşiv durumu liste indeksindedir. Sözleşme ve bakım fotoğrafı ilişkileri ayrı özelliklerdir.

## Arıza fotoğrafları

Talep ayrıntısındaki Fotoğraflar sayfasından JPG ve PNG yüklenebilir. Girdi sınırı 5 MB, yeniden kodlanan çıktı sınırı 10 MB ve talep başına sınır 12 fotoğraftır. En fazla 20 megapiksel ve tek kare doğrulanır. Dosya imzası ve kod çözücü biçimi denetlenir. Görüntü kısıtlı piksel tamponuna açılır ve yön bilgisi piksellere uygulanarak yeni PNG oluşturulur. Özgün dosya, konum bilgisi ve EXIF alanları saklanmaz. Antivirüs taraması yapılmaz.

[SkiaSharp 4.151.0](https://www.nuget.org/packages/SkiaSharp/4.151.0) yerel görüntü kodlamasında kullanılır. Paket ve yerel Windows bağımlılığı MIT lisanslıdır. NuGet denetiminde bilinen açık bildirilmedi. Çalışma zamanı dış ağdan görüntü veya kitaplık çekmez.

Yönetici yalnızca yetkili sitesinin, sakin yalnızca etkin ilişkisi içindeki kendi oluşturduğu talebin fotoğraflarını görür. SQL, istek kimliğini ve fotoğrafın o isteğe ait olduğunu her okumada doğrular. Site dışı, başka sakin ve başka talep bağlantıları 404 döndürür. K8 talep oluşturma prosedürü değişmez.
