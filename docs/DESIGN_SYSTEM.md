# Tasarım sistemi

Koyu lacivert yan menü, açık içerik alanı, mavi eylemler ve teal vurgular kullanılır. Renk, odak, boşluk ve köşe değerleri `wwwroot/css/site.css` içindeki CSS değişkenlerinde yönetilir. Filtre, giriş, tablo, boş durum, hata ve başarı görünümleri ortak bileşenleri kullanır.

Geniş ekranda menü sabittir. Dar ekranda erişilebilir menü düğmesiyle açılır. Geniş tablolar kendi alanında kayar. Görünür klavye odağı, semantik başlıklar, etiketler, grafiklere karşılık gelen veri tabloları ve durum mesajları sağlanır.

- Bootstrap 5.3.3 CSS yereldir ve MIT lisansı aynı dizindedir.
- Chart.js 4.5.1 yereldir ve MIT lisansı `wwwroot/lib/chart/` altındadır.
- SVG simgeler proje için çizildi. Yazı tipi işletim sistemi üzerinden gelir.
- Para gösterimi TRY ve Türkçe sayı biçimi. Tarih gösterimi gün.ay.yıl. Mali hesap iş tarihi SQL'in İstanbul UTC+3 kuralını izler.

Phase 5 renk ve bileşenleri interface.css altında açık/koyu token çiftleriyle sunulur. Ortak kabuk, SVG marka, tema seçici, pano ve veri tablosu bileşenlerini kullanır. [Bileşenler](UI_COMPONENTS.md) · [Erişilebilirlik](ACCESSIBILITY_REVIEW.md).
