# Web mimarisi

`src/SmartResidence.Web` .NET 10 Razor Pages uygulamasıdır. Pages katmanı HTTP isteğini ve form doğrulamasını yönetir. Data/SqlGateway yazım ve okuma prosedürlerini tipli parametrelerle çağırır. Services oturumu, yerel örnek hesap hazırlığını, ekran alanlarını ve gecikme yenilemesini içerir. Razor kuralları yeniden hesaplamadan SQL sonuçlarını sunar.

Yedi akademik ekran için ayrı yol veya iş alanı vardır. Yönetici çalışma alanı ortak filtre, tablo ve form bileşenlerini kullanır. Sakin portalı ayrı bir sayfadır. SQL nesneleri Phase 4 kurulum dosyasıyla tek DDL transaction içinde eklenir. PK/FK, fiziksel tablo ve Phase 3 finans prosedürleri değiştirilmez.

Yönetici panelinde toplam site sayısı aktörün etkin site yetkisi, diğer göstergeler seçili site üzerinden hesaplanır. Dolu bölüm, etkin birimlerde geçerli en az bir ikamet kaydı bulunan tekil birimdir. Tahsilat oranı tahakkuk anaparasına ayrılan toplam anaparanın tahakkuka oranıdır. Tahsilat kartı tüm ödeme tutarını gösterir. Borç ve gecikme SQL fonksiyonlarından; açık/gecikmiş talepler ile gider toplamları SQL raporlarından gelir.

Uygulama başlangıcında, 15 dakikada bir ve başarılı finans işlemlerinden sonra uyarılar yenilenir. Uygulama kapalıyken arka plan görevi durur; tekrar açılışta kontrol yapılır. SQL Agent kullanılmaz. Uyarı tekilliğini SQL filtreli indeksi, işlem tutarlılığını SQL kilidi korur. Birden fazla süreç çalıştırılırsa SQL işlemleri sıraya girer; tek yerel web süreci önerilir.

[Yetkilendirme](AUTHORIZATION_MODEL.md) · [Ekran–SQL eşlemesi](SCREEN_DATABASE_MAPPING.md) · [Tasarım sistemi](DESIGN_SYSTEM.md)
