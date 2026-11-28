# Rapor dışa aktarma

Yönetici, Raporlar ekranında dört akademik rapordan birini seçip Excel indir düğmesini kullanır. Ekran ve indirme aynı SQL Server prosedürünü çağırır. Site ve rol SQL'de doğrulanır. Tarih, blok ve bölüm filtreleri seçili raporun SQL sözleşmesine göre uygulanır. Gider raporu site düzeyindedir. Borç raporu güncel bakiyeyi gösterir.

XLSX dosyası rapor başlığını, siteyi, filtreleri, İstanbul iş saatine göre oluşturulma tarihini, filtreli başlık satırını, biçimlendirilmiş tarih ve TRY sütunlarını ve uygun toplamları içerir. Para hücreleri sayısaldır. Metinler XLSX içinde düz metin hücresidir ve formül üretilmez.

.NET 10 ile yerel üretim için [Open XML SDK 3.5.1](https://www.nuget.org/packages/DocumentFormat.OpenXml/3.5.1) kullanılır. [SDK lisansı MIT'dir](https://github.com/dotnet/Open-XML-SDK/blob/main/LICENSE). Paket ilk derlemede NuGet üzerinden edinilir. Uygulamanın XLSX üretiminde Office veya ağ erişimi gerekmez.

Sentetik testte dört rapor indirildi. XLSX tablo filtresi ve formül bulunmadığı doğrulandı. Gider toplamı SQL ile eşleşti. Sakin rolü ve yetkisiz site reddedildi. Büyük raporların bellek ve süre ölçümü ayrı çalışmadır.

## PDF

Aynı ekranda PDF indir seçeneği, aynı SQL sonucu ve filtrelerle A4 yatay rapor üretir. Logo, site, oluşturulma zamanı, Türkçe sütunlar, TRY toplamları ve sayfa numarası bulunur. PDF indirmesi 10.000 satırla sınırlıdır.

[PDFsharp-MigraDoc 6.2.4](https://www.nuget.org/packages/PDFsharp-MigraDoc/6.2.4) .NET 10 ve MIT ile doğrulandı. PDF oluşturma Windows sistemindeki Arial yazı tipini kullanır. Kütüphane yalnızca uygulamanın kendi raporlarını oluşturur ve kullanıcı dosyası okumaz. Üretici 6.2 için yeni güncelleme yayımlamayacağını bildirir. Sonraki ana sürümlerin [AGPL veya ticari lisans koşulları](https://docs.pdfsharp.net/LICENSE.html) üretimden önce yeniden değerlendirilmelidir. NuGet taramasında doğrudan veya geçişli bilinen açık raporlanmadı.

Dört sentetik PDF sayfası Poppler ile görsel olarak incelendi. Türkçe metin ve alt bilgi PDF'den okundu. Gider toplamı PDF ve XLSX verisi üzerinden karşılaştırıldı. Dört SQL örneği birer sayfaydı. Ayrı 125 satırlık sentetik örnek beş sayfada başlık tekrarını, sayfa numarasını ve son toplamı doğruladı. Yüksek hacim ölçümü bekliyor.
