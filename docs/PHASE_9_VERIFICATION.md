# Phase 9 teslim adayı doğrulaması

Teknik adayın kaynağı be9ffe782588f5828a31f14dad7e5e9c578aceb1. Phase 7 kararlı uygulama kodu korunur. Arşiv yapısı Uygulama, Kaynak_Kod, Veritabani, Rapor ve Benioku.txt. Teslim adayındaki mevcut ZIP yeniden oluşturulmadı. 311 dosyanın çıkarılan kopyaları kaynak dosyalarla SHA-256 bazında eşleşti. Dosya listesi ve arşiv karması yerel kontrol listesindedir.

| Kontrol | Sonuç |
|---|---|
| SQL geri yükleme | Çıkarılmış BAK için CHECKSUM ile VERIFYONLY ve iki ayrı izole gerçek geri yükleme geçti. Asıl veritabanı hedef olmadı. |
| SQL katalog | 28 tablo, 164 sütun, 28 PK, 43 FK, 43 SP, 6 trigger, 8 function, 4 view ve 67 indeks. Akademik referans 24 tablo, 126 sütun ve 33 FK. |
| Örnek veri | 144 tahakkuk, 36 ödeme, 37 dağıtım, 36 gider, 36 talep, 45 durum geçmişi, 36 duyuru, 36 uyarı, 180 log, 50 sakin, 60 ikamet, 60 kullanıcı, 60 kullanıcı rol ataması. Tüm tablo sayıları yerelde. Roles 2 ve dört ticari ek tablo 0. |
| Finans ve dosyalar | Ödeme ve dağıtım toplamları eşleşti. K7 eşiği üç. BAK'ta belge ve fotoğraf metadata kaydı yok, fiziksel ek gerekmiyor. |
| Temiz yerel kurulum | Aynı Windows'ta, boşluklu ayrı dizinde ve eski DPAPI olmadan Release ve Debug derlendi. Dört CMD komutu geçti. Asıl uygulama durmadı. |
| Yayın çıktısı | Arşivden çıkarılan framework-dependent Release, kendi dizininden SQL sağlık yanıtı ve iki gerçek sentetik Edge oturumu verdi. Yaklaşık 345 MB açılmış boyut. ASP.NET Core 10 Runtime gerekir. Self-contained paket ölçülmedi. |
| Hesaplar | Çıkarılmış Benioku içindeki iki sentetik parola, yeniden hazırlanmamış ayrı bir BAK kopyasında Edge ile doğrulandı. Yeni kurulumda START yerel parolaları yeniler ve ACCOUNTS yeni değerleri verir. |
| Web ve SQL | 79 HTTP, 22 Edge ve klavye, 7 web SQL sözleşmesi, 3 eşzamanlı ödeme ve ayrı Phase 4 Edge geçti. Güncel tohumlu ayrı akademik SQL kopyasında 52 kontrol ve şema doğrulaması geçti. |
| Çevrimdışı | Tarayıcı harici istek olmadan iki rolü, grafikleri ve rapor yolunu çalıştırdı. İşletim sistemi ağı kesilmedi. |
| Word | Phase 8 taslağı korundu, aday referansı güncellendi. Microsoft Word'de açıldı. PDF çıktısındaki beş sayfa görsel olarak incelendi. |

Diagram_0 geri yüklenen SQL kataloğunda korunuyor. Windows arayüz aracı çekirdek dosyalarını başlatamadığı için SSMS görsel açılışı ve 28 tablonun ayrı SSMS diyagramı bekliyor. Yerel kontrol listesi ve Benioku adımları açıklar. SQL Server 2025 Express 17.0.1155.3 kullanıldı. SQL Server 2016 motoru sınanmadı, yeni sürüm BAK dosyası eski motora açılamaz. Kurulum betikleri Kaynak_Kod/database altındadır. Betik alternatifi Diagram_0 kaydını üretmez.

Öğrenci sürüm seçimi, AI yardım sınırı, rol sayısı istisnası, kimlik, gerçek katkı, bağımsız prova ve öğretim elemanı değerlendirmesi açık. 79 puan ağırlığındaki teknik kapsam öğretim elemanı notu değildir. Teslim 27 Aralık 2026 saat 23:59, sunum 28–30 Aralık 2026 ve bireysel görev 10 dakikadır. DBS, RC etiketi ve V1.0 yayımlanmadı.
