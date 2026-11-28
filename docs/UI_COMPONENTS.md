# Arayüz bileşenleri

- `_Brand`, `_ThemePicker` ve `brand.svg` giriş ve gezinme kabuğunda tekrar kullanılır. Temanın tek kalıcı tarayıcı değeri smartresidence.theme anahtarıdır.
- `_Dashboard` ve `_ChartPanel` SQL sonuç kümelerini kart, grafik ve erişilebilir tablo olarak sunar.
- `_DataTable` durum rozeti, satır işlemi, görünen satır sayısı ve varsa SQL toplamını gösterir. Tarayıcı sıralaması yalnızca mevcut sayfayı değiştirir. Sunucunun arama ve varsayılan sıralamasını değiştirmez. SQL ilk liste sorgularında sayfa başına 20 satır döndürür.
- `_StatusTimeline` eski/yeni bakım durumlarını ve SQL geçmiş zamanını gösterir. Sakin kendi yetkili kayıtlarını görür.
- Ödeme sayfasında önce birim seçilip SQL özeti açılır. Kayıt sonrası seçilen ödeme dağıtımına dönülür. Tutar istemcide hesaplanmaz.
- Sakin özeti, aidat, ödeme, bakım, duyuru ve bildirim bağlantılarıyla bölümlere ayrılmıştır. JS devre dışı kalırsa yerleşik açılır bölümler çalışır.
