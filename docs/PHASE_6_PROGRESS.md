# Phase 6 ilerleme kaydı

## Akademik temel

- Yerel ve uzak main başlangıçta e9d96e8b2f4c8a6141986a7c78aee8f9fae0ea69 ile eşleşti. v0.5.0-academic-baseline aynı commit'e sabitlendi, hassas içerik ve yazar üstverisi denetiminden sonra GitHub'da doğrulandı. Etiket akademik teslim veya öğretim elemanı onayı değildir.
- SQL Express üzerinde SmartResidenceDB için COPY_ONLY ve CHECKSUM yedeği alındı. RESTORE VERIFYONLY WITH CHECKSUM yedeği geçerli buldu. Yedek SQL Server'ın yerel yedek dizinindedir ve Git dışındadır. Bu işlemde geri yükleme yapılmadı.
- Debug ve Release başlangıç derlemeleri ve sentetik HTTP paketi geçti. START.cmd ve STATUS.cmd uygulama rolüyle SQL bağlantısını doğruladı. İlk yalıtılmış SQL denemesi bağlantı zaman aşımı verdi, aynı yerel işlem yetkili süreçte geçti.
- PRODUCT_SPEC.md çalışan Phase 5 kapsamına göre güncellendi. Akademik SQL şeması değişmedi.
- Sıradaki adım dört raporun Excel ve PDF çıktısını doğrulamak. Makbuz, belgeler, diğer ticari modüller ve kapanış doğrulaması bekliyor.

## Excel raporları

Önceki doğrulanan push 6ccff7e. Workspace, ReportSpreadsheet ve web entegrasyon paketi dört raporun XLSX çıktısını destekliyor. SQL migration uygulanmadı. Dört dosya, gider toplamı ve rol/site reddi geçti. REPORT_EXPORTS.md belgeyi ve MIT bağımlılığını açıklar. Sıradaki adım PDF çıktısı.

## PDF ve temel regresyon

Önceki doğrulanan push bb1519d. ReportPdf, rapor ekranı, yerel logo ve test paketi dört PDF çıktısını ekledi. CMD paket değişikliğini algılayıp varlık dosyasını yeniler. Dört PDF indirildi ve görüntüsü incelendi. Gider toplamı PDF, XLSX ve SQL ile eşleşti. Site ve sakin reddi geçti. Phase 5 tarayıcı grupları yeniden geçti.

Akademik yedek ayrı SmartResidenceDB_Phase6Regression kopyasına CHECKSUM ile geri yüklendi. Bu kopyada 52 kural, 7 web SQL sözleşmesi ve 3 eşzamanlılık kontrolü geçti. SQL testlerinin veritabanı adı yerel kopyalarda değiştirildi. Depodaki akademik testler ve canlı şema korunuyor. Makbuz bir sonraki geliştirmedir.

Devam oturumunda Edge üzerinden sekiz dosya indirildi ve harici istek görülmedi. =, +, - ve @ ile başlayan sentetik XLSX değerleri metin olarak korundu. 125 satırlık PDF beş sayfada başlık, sayfa numarası ve toplam doğrulamasını geçti. START.cmd ile paket yenileme ve SQL sağlık denetimi geçti.

## Elektronik ödeme makbuzu

Önceki doğrulanan push 5aa62f3. Phase 6 betiğinde salt okunur usp_WebPaymentReceipt eklendi. Mevcut Payments ve PaymentAllocations kullanılıyor. Yeni tablo yok. SQL betiği yedekten dönen kopyada iki kez ve START.cmd tarafından ana yerel veritabanında doğrulanmış yedek sonrasında bir kez geçti. SQL_OBJECT_CATALOG.md, DATA_DICTIONARY.md ve USER_GUIDE.md güncellendi.

Yönetici ve sakin HTML erişimi, bölüm ve site reddi, içerik tutarlılığı, PDF önbellek koruması ve yeni ödeme oluşturulmaması doğrulandı. İlk HTTP denemesinde PowerShell sorgu dizesindeki değişken sınırı eksikti. Test adresi düzeltildi ve gerçek ödeme kimlikleriyle geçti. Sentetik PDF görsel olarak incelendi. Sıradaki geliştirme korumalı belge yükleme ve indirme.

## Korumalı belge yükleme ve indirme

Önceki doğrulanan push 8911b57. Documents tablosu, site/bölüm/kullanıcı ilişkileri, yükleme ve arşivleme prosedürü, yetkili liste ve indirme prosedürü eklendi. Phase 6 SQL geçişi geri yüklenen test kopyasında iki kez çalıştı. START.cmd yerel ana veritabanını yedekleyip doğruladı ve geçişi uyguladı. Yeni nesneler ve saklama kararları DOCUMENT_STORAGE.md ile veri sözlüğünde yer alır.

Edge'de PDF yükleme, yanlış biçim ve dosya adı reddi, 10 MB sınırı, aynı byte dizisinin indirilmesi, site kapsamı, sakin reddi ve arşivleme geçti. SQL'de yükleme, indirme isteği ve arşiv kaydı ile EXECUTE izinleri doğrulandı. PDF içeriğinde antivirüs taraması yoktur. Sıradaki geliştirme sözleşme kaydı ve bitiş uyarısıdır. Bakım fotoğrafı, personel, bildirim merkezi, kullanıcı, ayarlar, denetim arayüzü, yerelleştirme, yedekleme aracı ve büyük veri sınaması bekliyor.

## Sözleşme yönetimi

Önceki doğrulanan push 46b118b. Contracts tablosu, yönetici ekranı, AuditLogs geçmişi, isteğe bağlı PDF eki ve veri kaynaklı bitiş uyarısı eklendi. Phase 6 migration betiği ayrı SQL kopyasında çalıştı. İlk Edge denemesi rowversion değerini dönüştürürken boş metin aldı. SQL'de önce binary(8) dönüşümü kullanıldı. Tekrarda oluşturma, uyarı, düzenleme, geçmiş, eski sürüm reddi ve site sınırı geçti.

Sıradaki adım talebe bağlı, yeniden kodlanan arıza fotoğraflarıdır. Personel, bildirim merkezi, hesap yönetimi, ayarlar, denetim ekranı, yerelleştirme ve yedek araçları bekliyor.

Sözleşme ek doğrulaması cb1e1fa üzerindeki modülü yeniden yazmadan tamamlandı. Edge'de sentetik PDF sözleşmeye bağlandı ve tekrar açıldığında ilişki korundu. Aynı güncel revision ile eşzamanlı iki istekten biri kaydedildi, diğeri HTTP 409 döndürdü. SQL migration daha önce izole kopyada ve CMD ile doğrulandı. Fotoğraf iş ağacındaki bağımsız değişiklikler korundu.

## Arıza fotoğrafları

Önceki doğrulanan push 6aad81a. MaintenanceAttachments, talep yetki fonksiyonu, iki SQL prosedürü ve özel depolama üzerinde JPG/PNG yeniden kodlama eklendi. Phase 6 SQL betiği ayrı SQL kopyasında iki kez çalıştı. Derleme uyarısız ve NuGet denetimi temizdi.

Edge'de yönetici ve sakin aynı yetkili talebe iki sentetik fotoğraf yükledi. Mobil önizleme ve gerçek indirme, geçersiz görüntü reddi, EXIF yönü ve metadata temizleme ile farklı talep reddi geçti. Ayrı testte 5 MB üst sınırı, SQL'de iki rol için site izolasyonu ve 9 K8 kontrolü doğrulandı. PDF belge regresyonu ve Phase 5 tarayıcı paketi geçti. Fotoğraflar DOCUMENT_STORAGE.md dosyasında belgelenmiştir. Sıradaki modül personel yönetimi.

## Personel yönetimi

Önceki doğrulanan push d715f13. Phase 6 migration, Staff.Specialization ve iki site kapsamlı SQL prosedürünü ekledi. Ayrı veritabanında migration ve uyarısız yapı geçti. Edge personel oluşturma, uzmanlık güncellemesi, pasife alma, gerçek arıza ataması ve kapanış olayından SQL çözüm göstergesi ile site izolasyonunu doğruladı. Yeni rol veya kimlik tablosu yoktur. Sıradaki modül bildirim merkezi.

## Bildirim merkezi

Önceki doğrulanan push efc5e93. NotificationReadStates, kaynakları birleştiren SQL fonksiyonu ve üç dar yetkili prosedür eklendi. Ayrı SQL kopyasında migration, beş kaynak ve sözleşme tarafı denetimi geçti. Edge ayrıntı, farklı site reddi, aynı bildirimi eşzamanlı okundu işaretleme ve kullanıcı bazlı okundu/okunmamış durumunu doğruladı. Phase 5 tarayıcı paketi geçti. Sıradaki modül kullanıcı yönetimi.

## Sakin hesapları ve parola güvenliği

Önceki doğrulanan push 88c34a9. Users.SecurityStamp, oturum yenileme trigger'ı, beş SQL prosedürü, sakin hesabı ve parola değiştirme ekranları eklendi. SQL geçişi ayrı kopyada iki kez uygulandı. Edge'de yeni sakin hesabı, kendi yönetici hesabına müdahale reddi, rol yükseltmenin engellenmesi, farklı site reddi, kendi parolasını değiştirme, yerel sıfırlama, pasife alma ve eski oturum iptali geçti. Sıradaki modül site ayarlarıdır.

## Site ayarları

Önceki doğrulanan push 8bd2e79. Settings tablosuna yükleme ve bakım bildirimi seçenekleri, iki kapsamlı SQL prosedürü ve yönetici ekranı eklendi. SQL geçişi ayrı kopyada çalıştı. Edge kuruş gereksinimini, K7 eşiğini ve 1 MB belge sınırını doğruladı. SQL ödemelerin, dağıtımların ve kapanmış bedellerin korunmasını, bakım filtresini ve işlem geçmişini doğruladı. Sıradaki modül işlem geçmişi ekranıdır. Dil seçimi yerelleştirme adımındadır.

## İşlem geçmişi

Önceki doğrulanan push 454cf87. Mevcut AuditLogs üzerinde salt okunur sayfalı ekran ve güvenli özet filtresi eklendi. Gider yazımı akademik SQL prosedürüne bağlı kaldı ve aynı transaction içinde denetim kaydı üretti. SQL geçişi ayrı kopyada, rolün doğrudan yazım reddi katalogda ve filtreler Edge'de doğrulandı. Sıradaki modül Türkçe, İngilizce ve Arapça yerelleştirmedir.

## Yerelleştirme

Önceki doğrulanan push 64189bf. ASP.NET Core kültür çerezi, üç resource dosyası, ana görünüm ve ticari sayfa metinleri ile mantıksal RTL yerleşimi eklendi. SQL migration yok. Edge üç dil, giriş ve pano başlıkları, grafik, ticari ekranlar, koyu tema, sağ menü, 390 piksel ve Türkçeye dönüşü doğruladı. Eski SQL metinleri ve kullanıcı içeriği korunur. Sıradaki modül yerel belge ve SQL yedekleri.

## Birleşik yerel yedek

Önceki doğrulanan push 9bf9192. Backup-LocalData.ps1 SQL ve fiziksel belge manifestini eşler, yedek listesi ve yeni test veritabanına geri yükleme sağlar. CMD ve yedek aynı yerel kilidi paylaşır. Windows PowerShell 5.1 ilk ayrıştırmada satır başında mantıksal işleci reddetti. Satır düzeni düzeltildi ve Backup, List, Verify ve RestoreTest geçti. Bir sentetik PDF ve PNG boyut ve SHA-256 ile eşleşti. Sıradaki işler büyük sentetik veri, erişilebilirlik ve son doğrulamadır.

## Büyük veri ve sıralama

Önceki doğrulanan push 846c76c. Denetim sayfası izinli iki SQL sırasını tüm sonuçlara sayfalamadan önce uyguluyor. Sürüm SQL prosedürü ayrı geri yükleme kopyasında doğrulandı. 50.000 denetim ve 15.000 bakım kaydı ile 2500. sayfa, üç Edge pano yükü, 90 sayfa PDF, 50.000 satır XLSX ve 2 MB üstü gerçek PDF yüklemesi ölçüldü. Ayrıntılar PERFORMANCE.md dosyasındadır. Sıradaki adım erişilebilirlik ve akademik kapanış doğrulamasıdır.

## Akademik regresyon ve SQL envanteri

Önceki doğrulanan push ea98902. Akademik yedek iki ayrı kopyaya geri yüklendi. Şema denetimi akademik kopyada çalıştı. Temel 24 tablo ve 33 FK, genişletilmiş veritabanında 28 tablo ve 43 FK olarak sorgulandı. Diagram_0 kaydı korunuyor. DATABASE_DESIGN.md ve ayrı Mermaid diyagramı güncellendi.

İlk kapanış denemesinde 24 tablo bekleyen örnek veri kontrolü genişletilmiş kopyaya uygulanmıştı. Kontrol değiştirilmeden akademik kopyada çalıştırıldı. Genişletilmiş kopyada 51 SQL kural/nesne ve 7 web SQL sözleşmesi geçti. Akademik örnek veri kontrolü bir ek PASS ile toplamı 52 yaptı. Ayrı bağlantılarda 3 eşzamanlılık kontrolü geçti. Phase 6 migration genişletilmiş kopyada iki kez uygulandı. Sıradaki adım birleşik tarayıcı ve erişilebilirlik sonuçlarını kapatmak.


## Erişilebilirlik ve kapanış paketi

Önceki doğrulanan push 80faac7. Edge ve axe-core ile dört ekran tarandı, otomatik ihlal görülmedi. Klavye, RTL odak dönüşü, 320 piksel yeniden akış ve azaltılmış hareket kontrolleri geçti. Ekran okuyucu incelemesi bekliyor. Birleşik paketin ilk denemesinde Razor çıktısındaki HTML varlıkları metin kontrolünü etkiledi. Karşılaştırmadan önce çıktı çözümlendi ve sakin portalı kontrolü geçti. Sıradaki adım birleşik Edge ve Phase 4 tarayıcı sonuçları ile kapanış belgelerini bitirmek.

## Phase 4 Edge regresyonu

Önceki doğrulanan push 9cb3737. Phase 4 Edge aracı, ilk üç grafiğe ek olarak ayrıntılı analizleri açıp sekiz grafiğin tamamını denetliyor. İlk denemede iç içe veri tablosu özetleri de seçildi. Doğrudan alt öğe seçilince test geçti. START.cmd ile çalışan uygulamada iki sentetik rol, rapor, mobil menü ve sıfır dış ağ isteği doğrulandı. Sıradaki adım birleşik paket ve kanıt dosyalarıyla kapanış.

## Phase 6 kapanışı

Önceki doğrulanan push 219527b. Birleşik HTTP ve Edge paketi ayrı sentetik SQL kopyasında 101 PASS ile bitti. Phase 4 Edge testi ve CMD açılışı ayrı doğrulandı. Kanıt dizinine 14 masaüstü ve 5 mobil PNG kopyalandı, dosya başlıkları, boyutları ve SHA-256 eşitliği doğrulandı. Üretim öncesi gereksinimler, kullanım kılavuzu ve proje belgeleri güncellendi.

Ekran okuyucu, elle ayrıntılı kontrast, tam yerelleştirme, yerel Mermaid uzantısının ayrı bir SSMS diyagramına aktarılması ve üretim denetimleri açık. Öğrenci incelemesi, öğretim elemanı değerlendirmesi, bireysel değişiklik, Word ve DBS teslimi ayrı işlerdir. Phase 7 başlatılmadı.
