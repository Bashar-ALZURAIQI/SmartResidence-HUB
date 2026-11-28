# Erişilebilirlik incelemesi

WCAG 2.2 AA hedeflenir. İçeriğe geç bağlantısı, semantik gezinme ve ana içerik, görünür odak, etiketlenmiş alanlar, renk yanında durum metni, tablo başlıkları ve grafik veri tabloları vardır. Açık ve koyu tema değişkenleri ayrı yüzey ve metin renkleri sağlar.

Mobil menü açıldığında içerik etkisiz olur, odak kapatma düğmesine gider. Tab döngüsü menüde kalır, Escape odağı açma düğmesine döndürür. Masaüstü daraltma ayrı kontroldür. Grafik geçişi kapalıdır ve sistemin hareket azaltma tercihi dikkate alınır.

Tarayıcı kontrolleri 360, 390, 768, 1024, 1440 ve 1920 pikselde yürütülür. Tam WCAG uygunluğu için ekran okuyucu ve ayrıntılı elle kontrast, yeniden akış ve iş akışı incelemesi gerekir.

tests/Check-ThemeContrast.cjs altı renk çiftini iki temada doğruladı. En düşük sonuç 5,93:1. Edge testi mobil Enter ve Escape davranışını, odak dönüşünü ve belirlenen altı genişlikte pano ve ödeme sayfalarını denetler. Ekran okuyucu çalıştırılmadı.


Phase 6 kapanışında Edge ve axe-core 4.14.1 ile açık girişte 22, koyu panoda 30, belge formunda 24 ve Arapça mobil sakin portalında 25 kural geçti. Otomatik ihlal sayısı sıfırdı. Son üç ekranda axe birer kontrast incelemesini elle doğrulama için açık bıraktı.

Klavye ile içeriğe geçme, grafik veri tablosu, etiketli PDF alanı, RTL menüde odak dönüşü, 320 CSS pikselde yeniden akış ve azaltılmış hareket tercihi Edge ile doğrulandı. Ayrıntılı elle kontrast ve ekran okuyucu incelemesi bekliyor.
