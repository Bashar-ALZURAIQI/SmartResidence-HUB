# Bağımlılık ve lisans denetimi

NuGet güvenlik sorgusu .NET 10 proje grafiğinde 5 doğrudan ve 23 geçişli paket için yapılandırılmış kaynaklardan zafiyet bildirimi döndürmedi. npm audit, dağıtılan Bootstrap 5.3.3 CSS ve Chart.js 4.5.1 ile yalnız testte kullanılan Playwright 1.65.1 ve axe-core 4.14.1 sürümlerini ayrı yerel paket kilidinde inceledi. Raporlanan bildirim sayısı sıfırdır. Taramalar kaynaklarda kayıtlı bildirimlerle sınırlıdır.

| Bileşen | Sürüm ve kapsam | Lisans |
|---|---|---|
| DocumentFormat.OpenXml | 3.5.1, XLSX | MIT |
| Microsoft.Data.SqlClient | 6.1.4, SQL | MIT |
| PDFsharp-MigraDoc | 6.2.4, PDF üretimi | MIT |
| SkiaSharp | 4.151.0, görsel kodlama | MIT |
| System.Security.Cryptography.Pkcs | 10.0.15, .NET kriptografi bağımlılığı | MIT |
| Bootstrap ve Chart.js | Yerel CSS ve çizim | MIT |
| Playwright ve axe-core | Yerel test araçları | Apache-2.0 ve MPL-2.0 |

Beş doğrudan NuGet lisansı yayımlanan paket manifestinden okundu. Yerel web kitaplıklarının lisans bildirimleri depodadır. Geçişli paketlerin ayrı bildirimleri üretim dağıtımında korunmalıdır.

Phase 6 üretim belgesindeki bakımı sona ermiş PDF kitaplığı ifadesi güncel paketle uyuşmuyordu. PDFsharp-MigraDoc 6.2.4 yayıncı tarafından .NET 10 destekli MIT sürüm olarak yayımlandı ve proje daha yeni 6.5.0 sürümünü duyurdu. Bu sonuç 6.2.4 dalının gelecek bakım taahhüdü değildir. Paket seçimi değiştirilmedi. Uygulama Türkçe rapor ve makbuzu kendi verisinden üretir. Yüklenen kullanıcı PDF'si bu kütüphane ile çözümlenmez. Kullanıcı dosyasının zararlı içerik taraması ayrı gereksinimdir. Alternatif değiştirme kararı, Türkçe font, tablo, sayfalama, makbuz ve yeniden dağıtım testlerine bağlıdır.

- [PDFsharp-MigraDoc 6.2.4 yayın duyurusu](https://github.com/empira/PDFsharp/discussions/326)
- [PDFsharp ve MigraDoc yayın duyuruları](https://github.com/empira/PDFsharp/discussions/categories/announcements)
