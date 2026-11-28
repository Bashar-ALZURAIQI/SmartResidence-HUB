# Phase 6 doğrulama kaydı

| Alan | Sonuç |
|---|---|
| Akademik referans | v0.5.0-academic-baseline, e9d96e8 ile GitHub üzerinde eşleşti |
| SQL yedek ve geri yükleme | COPY_ONLY ve CHECKSUM ile alındı, VERIFYONLY ile denetlendi ve ayrı SmartResidenceDB_Phase6Regression kopyasına geri yüklendi |
| Akademik SQL | Ayrı kopyada 52 kural, 7 web sözleşmesi, 3 eşzamanlılık kontrolü geçti |
| Raporlar | Edge sekiz indirmeyi, tarih ve yetkili site filtresini doğruladı. Dış istek engellendi ve görülmedi |
| Finansal toplamlar | Üç finansal raporda PDF ve XLSX toplamları eşleşti. Gider toplamı ayrıca SQL kaynağıyla eşleşti |
| PDF | Dört SQL raporu ve 125 satırlı beş sayfalık sentetik PDF incelendi. Türkçe metin, sayfa numarası ve tablo başlıkları doğrulandı |
| XLSX | Formül benzeri sentetik metinler satır içi metin olarak korundu. Testte formül düğümü yoktu |
| Makbuz | İki rolün HTML erişimi, bölüm ve site reddi, içerik kararlılığı, PDF ve önbellek koruması geçti. Okuma yeni ödeme oluşturmadı |
| CMD | Paket değişikliğinde derleme ve sonrasında doğrulanmış yedek ile salt okunur makbuz geçişi ve SQL sağlık kontrolü geçti |

Gerçek müşteri verisi kullanılmadı. PDF, XLSX, ekran görüntüleri ve yedekler yereldir. Kapsamın ilerleyen bölümleri [ilerleme kaydında](PHASE_6_PROGRESS.md) izlenir.

## Belgeler ve son tarayıcı kontrolleri

Edge gerçek PDF dosyasını yükledi ve yetkili indirmede byte eşitliğini doğruladı. Yanlış tür, bozuk başlık, dizin bileşeni taşıyan dosya adı ve 10 MB üzeri dosya reddedildi. Başka site kapsamı ve sakin rolü belgeye erişemedi. Arşivlenen belge indirilmedi. SQL işlemlerin üçünü AuditLogs içinde kaydetti. Belgeler için Phase 6 migration betiğinin iki kez uygulanması ve CMD SQL sağlık kontrolü geçti.

Phase 5 tarayıcı regresyonu yeniden geçti. Daha sonra ayrı sentetik veri yüküyle alınan yerel Edge süreleri [performans kaydındadır](PERFORMANCE.md). Ekran okuyucu sınaması bekliyor.

## Sözleşmeler

Edge'de sözleşme oluşturuldu, yaklaşan bitiş uyarısı gösterildi, sözleşme durumu değiştirildi ve geçmişten okundu. Eski rowversion gönderimi HTTP 409 döndürdü. Başka site kapsamında kayda erişilemedi. Sözleşme yazımı ikamet ve aidat tablolarını değiştirmez.

Sözleşmeye sentetik PDF eklendi ve tekrar açılışta bağ doğrulandı. Eşzamanlı iki aynı revision yazımı HTTP 302 ve 409 ile sonuçlandı.

## Arıza fotoğrafları

Edge ile JPG ve PNG yükleme, iki fotoğrafın önizlemesi, 390 pikselde indirme ve başka talebe erişim reddi geçti. EXIF yönü çıktıya doğru uygulandı ve PNG içinde EXIF alanı bulunmadı. Geçersiz içerik ve 5 MB üzeri dosya reddedildi. SQL'de iki rolün site sınırı, yeniden migration ve K8 grubundaki 9 kontrol geçti.

## Personel

Edge'de kayıt, atama, açık iş, kapanış olayı, ölçüm sayısı ve pasife alma doğrulandı. Farklı site kimliği ile personel ayrıntısı bulunamadı. Ortalama yalnızca kapanış kaydı mevcut görevlerden hesaplandı.

## Bildirim merkezi

SQL'de K7, bakım gecikmesi, bakım durumu, sözleşme ve duyuru kaynakları doğrulandı. Edge'de ayrıntı içerikleri, yinelenen okundu isteğinin kararlı davranışı, site sınırı, okunmamış filtresi ve diğer kullanıcıda durumun değişmemesi geçti.

## Hesaplar

Edge rastgele sentetik kimlik bilgileriyle gerçek giriş yaptı. Ek yönetici rolü alanı sakin rolünü değiştirmedi. Farklı site ve yöneticinin kendi rol kapsamı reddedildi. Parola değiştirme, sıfırlama ve pasife alma eski oturumları geçersiz kıldı. Hesap ve parola işlemlerinin denetim özeti parola ve karma içermez.

## Site ayarları

Edge üç ondalıklı örneği reddetti, iki ondalıklı oranı ve değişen 1 MB belge sınırını doğruladı. SQL transaction testinde K7 eşiği üç kaldı. Ödeme, dağıtım ve kapanmış gecikme alanlarının kontrol toplamları değişmedi. Bakım filtrelemesi ile ayar denetim kaydı geçti.

## İşlem geçmişi

Gider SQL aracılığıyla kaydedildi ve tek güvenli kayıt üretildi. Edge sayfalama, tarih, arama ve site filtrelerini doğruladı. Sentetik serbest metin ekrana gelmedi. SQL rolünde yalnızca prosedür çalıştırma izni vardı. Şema doğrudan yazma ve silme yetkisini reddetti.

## Dil ve RTL

Edge, Türkçe başlangıç ve dönüşü, İngilizce giriş ve pano, Arapça giriş, sağ kenar menüsü, grafik başlıkları, ticari ekran başlıkları, koyu tema ve 390 piksel sakin portalını doğruladı. Dil tercihi gezinmede korundu. Sabit metin ve eski SQL açıklamalarının kapsamı LOCALIZATION.md dosyasındadır.

## Birleşik yedek

Yerleşik Windows PowerShell 5.1 ile iki fiziksel dosyalı sentetik SQL kopyası yedeklendi. Yedek listelendi ve CHECKSUM ile doğrulandı. Ayrı veritabanına geri yükleme, SQL manifesti ve PDF/PNG karmaları eşleşti.

## Performans

Ayrı SQL kopyasında 50.000 denetim ve 15.000 bakım kaydı kullanıldı. SQL sıralaması ve 2500. sayfa HTTP için doğrulandı. Üç Edge pano yüklemesi 2.661–2.830 ms aralığında ölçüldü. PDF ve Excel büyük örnek toplamları doğrulandı. Ayrıntılı sonuçlar PERFORMANCE.md dosyasındadır.

## Akademik son regresyon ve katalog

Akademik şema testi ayrı akademik kopyada tamamlandı. Temel örnek veri denetimi 24 tablo varsayımını akademik kopyada korudu. Ticari kopyadaki kural/nesne kontrolleri 51 PASS verdi. Temel örnek veriyle toplam 52. Web SQL sözleşmeleri 7 PASS ve ayrı oturum eşzamanlılığı 3 PASS. Phase 6 migration ayrı test kopyasında iki kez çalıştı. Yeni SQL sayımları ve Diagram_0 kaydı DATABASE_DESIGN.md dosyasında ayrıdır.


## Erişilebilirlik

Edge ve axe-core 4.14.1 dört gerçek ekranda sıfır otomatik ihlal bildirdi. Üç kontrast incelemesi açık. Klavye, RTL odak dönüşü, 320 CSS pikselde yeniden akış ve azaltılmış hareket kontrolü geçti. Ayrıntılı elle kontrast ve ekran okuyucu incelemesi bekliyor.

## Phase 4 Edge regresyonu

START.cmd ile çalıştırılan sürümde Capture-WebScreens.cjs iki sentetik rolü, üç başlangıç grafiğini, açılan sekiz grafiğin tamamını, akademik raporu, mobil menüyü ve sıfır harici ağ isteğini doğruladı.

## Birleşik kapanış çalıştırması

Ayrı sentetik SQL veritabanında Invoke-WebIntegration.ps1, Phase5, ReportExports, PaymentReceipts, Documents, Contracts, Photos, Staff, Notifications, ManageUsers, Settings, Audit, Localization ve Accessibility seçenekleriyle sıfır çıkış kodu verdi. HTTP bölümünde 79, Edge ve klavye bölümünde 22 PASS satırı kaydedildi. Bir Edge satırı birden çok alt denetim içerebilir. Son çalıştırmada FAIL yok. Phase 4 Edge aracı 101 satıra dahil değildir ve ayrı geçti. Antiforgery yanıtlarının önbelleğini engelleyen uyarılar kaydedildi.

K3 tahakkuku, K4 ödeme sınırı, K5 dağıtım ve transaction, K6 gecikme hesabı, K7 üç gecikmiş aidat eşiği ve K8 sakin arıza yetkisi akademik regresyonda geçti. HTTP ve Edge; CSRF reddi, parametreli sorgu, HTML kodlama, CSP ve yerel kaynaklar, site/rol/sakin sınırı ile korumalı dosya akışlarını doğruladı. Geçersiz tür, imza, boyut ve dizin bileşenli ad reddedildi. Fotoğraf yeniden kodlandı ve EXIF verisi kaldırıldı. Antivirüs üretim öncesi açık gereksinimdir.

Birleşik axe taramasındaki kural sayıları 22, 30, 26 ve 25 olarak kaydedildi. Belge ekranındaki sonuç ayrı CMD çalıştırmasında 24'tü. İki çalıştırmada sıfır otomatik ihlal ve üç elle kontrast incelemesi görüldü. Gerçek ekran okuyucu incelemesi bekliyor.

START.cmd Release derlemesini ve migration öncesinde COPY_ONLY ve CHECKSUM yedeğini çalıştırdı. STATUS.cmd SQL bağlantısını uygulama rolüyle doğruladı. ACCOUNTS.cmd iki sentetik Edge hesabı için kullanıldı. Fiziksel dosya ve SQL birlikte ayrı bir test ortamına döndürüldü. Ticari ER uzantısı Mermaid olarak kaydedildi. SSMS içinde akademik Diagram_0 korundu, ayrı ticari SSMS diyagramı oluşturulmadı.

14 masaüstü ve 5 mobil PNG, Git dışında submission-local/phase6-screens dizininde tutulur. Birleşik çalıştırma günlüğü ve axe sonuçları da yereldir. [Üretim öncesi açık işler](PRODUCTION_READINESS.md) ve [yerelleştirme sınırları](LOCALIZATION.md) ayrı izlenir. Phase 7, ticari yayın ve DBS teslimi başlatılmadı.
