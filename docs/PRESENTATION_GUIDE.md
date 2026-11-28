# Canlı sunum planı

1. Yerel uygulamayı, yedi ekranı, veritabanı bağlantısını ve ilgili kodu gösterin.
2. SQL Server'daki ER diyagramında anahtarları, sakin–birim ve ödeme–tahakkuk bağlarını açıklayın.
3. Beş SP, dört trigger, bir view ve üç fonksiyonu ayrı ayrı çalıştırıp girdisini, çıktısını ve görevini anlatın. Trigger için uygun DML çalıştırın.
4. K3–K8 için önce ihlal veya beklenen uyarıyı, sonra uygun örneği gösterin. Tekrarlanabilir, geri yüklenebilir gösterim verisi kullanın.
5. Önceden bireysel ve 10 dakikalık prova yapın. Uyarı eşiği değişikliği, gecikme fonksiyonu, bakım sütunu, SP, trigger, view ve rapor sorgusu çalışılabilir. Resmî görevde yalnızca madde 14'te izin verilen kendi dosyalarınızı ve araçları kullanın.

## Word raporu taslağı

1. Projenin amacı ve kısa açıklaması.
2. D projesi, öğrenci numarası (yerel kopyada), S = 14, R = 3 ve K3–K8.
3. Tablolar ve görevleri. ER diyagramı, anahtarlar ve ilişkilerin özeti.
4. Stored Procedure, Trigger, Function ve View listeleri. Her biri için görev, girdi ve çıktı.
5. Kural–nesne tablosu. Kural, SQL nesnesi, ihlal denemesi ve başarılı örnek.
6. Ekran–veritabanı eşleme tablosu. Yedi ekranın kullandığı tablolar, SP, fonksiyonlar ve view'lar.
7. Test sonuçları ve gösterilen örnekler. Nihai rapora doğrulanmış davranışları ekleyin.

SQL incelemesi için [nesne kataloğu](SQL_OBJECT_CATALOG.md) ve [çalıştırma adımları](../database/README.md) kullanılır. Test kopyasında önce ilgili ret senaryosu, ardından doğru örnek çalıştırılır. Rapor View ile, gecikme SELECT ve fonksiyon ile, prosedür EXEC ile, trigger ise bağlı DML ile gösterilir. Hazırlık kaynakları resmî canlı değişiklikte kullanılmaz.

Phase 4 gösteriminde iki oturumu ayrı tarayıcı profillerinde açın. Yönetici için kısa yol: Genel Bakış, Tanımlar, Sakinler, Aidat ve gider, Ödeme ve borç, Arıza talepleri, Raporlar. Sakin için kendi birimi, güncel borç ve talep oluşturma. SQL nesnesini ekranla birlikte açıklamak için [eşleme](SCREEN_DATABASE_MAPPING.md).
