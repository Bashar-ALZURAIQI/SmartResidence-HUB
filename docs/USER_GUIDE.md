# Yerel kullanım kılavuzu

## Başlatma

Windows'ta depo kökünde START.cmd dosyasına çift tıklayın. .NET 10 SDK, SQL Server Express ve sqlcmd gerekir. Betik Windows PowerShell 5.1 kullanır. İlk kurulumda yerel proje veritabanı ve sentetik veri hazır olmalıdır. [SQL kurulum kılavuzu](../database/README.md).

- START.cmd SQL sürümü değiştiğinde yerel yedeği doğrular ve yeni arayüzleri uygular. SQL'e erişim sağlandığında tarayıcıyı http://127.0.0.1:5094 adresinde açar.
- ACCOUNTS.cmd iki gösterim hesabını bu Windows kullanıcısının yerel konsolunda gösterir. DPAPI ile korunan bilgileri GitHub'a veya görüntülere eklemeyin.
- STATUS.cmd süreç durumunu ve SQL erişimini gösterir.
- STOP.cmd yalnızca bu proje kökünün başlattığı sürece düzenli kapanış sinyali gönderir.

Giriş formu doğrulanamadığında sayfadaki bağlantıdan yeni bir form açın. Yerel hizmetin tanılama günlükleri submission-local/web-console.log ve submission-local/web-errors.log altındadır. Başka bir uygulama 5094 portunu kullanıyorsa betik o sürece dokunmadan durur.

## Ekranlar

- Yönetici Genel Bakış'ta siteyi seçer. Tanımlar bölümünde site, blok, daire, tür ve tarife kayıtlarını yönetir. Sakinler ekranında ilişki kurar veya bitiş tarihini günceller.
- Aidat ve gider bölümünde ayı ve isteğe bağlı türü seçer, gideri belge ve hesapla girer. Ödeme ekranında birimi seçer, borç dökümünü görür, tutar ve yöntemi gönderir. Dağıtımı ödeme geçmişinden açar.
- Yönetici arıza kaydını düzenleyerek atama, öncelik, durum ve çözümü günceller. Sakin kendi portalında bölüm, hesap hareketleri, duyuru ve bildirimleri görür; talep açar ve durum geçmişini seçer.
- Raporlar ekranında dört rapordan birini seçer. Rapor türüne göre blok, bölüm ve tarih filtrelerini uygular.

Pano filtrelerinde tarih aralığı ay ve yıl seçiminden önceliklidir. Borç ve doluluk bugünkü durumu gösterir. Ödeme öncesinde bölümü seçip borç özetini açın. Başarılı ödeme, kendi SQL dağıtım ayrıntısına döner. Tema üst menüden veya girişten değiştirilebilir. Yalnızca tema tercihi tarayıcıda saklanır.

## Rapor ve makbuz indirme

Raporlar bölümünde siteyi, rapor türünü ve varsa filtreleri seçin. PDF indir veya Excel indir düğmesine basın. Ödeme geçmişindeki İşlemler menüsünden Makbuz bağlantısını açın. Makbuz ekranında ödeme, kaydeden kullanıcı kimliği ve tahakkuk dağıtımı görünür. Sakin portalında bağlantı, ilgili bütün dağıtım kalemleri görmeye yetkili olduğunuz ödemelerde çıkar. Makbuz site yönetimi ödeme kaydıdır ve fatura yerine kullanılmaz.

## Belgeler

Operasyon menüsünde Belgeler sayfasını açın. Site ve belge türünü seçin ve en çok 10 MB PDF yükleyin. Bölüm belgesi yüklemek için ayrıca bağımsız bölüm seçin. İndir düğmesi dosyayı ek olarak verir. Arşivle düğmesi dosyayı etkin listeden ve indirme erişiminden çıkarır. Yerel saklama ve yedekleme için [belge kılavuzuna](DOCUMENT_STORAGE.md) bakın.

## Sözleşmeler

Operasyon menüsünde Sözleşmeler ekranını açın. Mevcut ikamet ilişkisi, tür, tarihler ve durum seçilir. Yüklü sözleşme PDF'si isteğe bağlı bağlanır. Düzenle bağlantısı geçmişi ve kaydı açar. Etkin sözleşmeler için 30 günlük bitiş bildirimi listede görünür. Ayrıntılar [sözleşme kılavuzundadır](COMMERCIAL_FEATURES.md).

## İşletim araçları

Personel ekranında uzmanlık ve etkinlik kaydını yönetebilir, atanan talepleri görüntüleyebilirsiniz. Bildirim merkezi ayrıntıda okundu işlemi sunar. Sakin hesapları ekranı yetkili site hesaplarına yöneliktir. Parola değiştir sayfası eski oturumları iptal eder. İşlem geçmişi site, tarih, tür, arama ve tam veri sırası ile çalışır.

Üst menüdeki dil seçimi sayfayı yeni dilde açar. Mevcut site ve filtreler korunur. Düzenlenen bir form varsa önce kaydedin veya dil değişiminde gösterilen uyarıyı iptal edin. Tarayıcı dil tercihini saklar. [Yedekleme aracı](BACKUP_AND_RECOVERY.md) yetkili yerel operatör içindir.
