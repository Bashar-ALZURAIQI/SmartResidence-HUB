# Rapor dışa aktarma

Yönetici, Raporlar ekranında dört akademik rapordan birini seçip Excel indir düğmesini kullanır. Ekran ve indirme aynı SQL Server prosedürünü çağırır. Site ve rol SQL'de doğrulanır. Tarih, blok ve bölüm filtreleri seçili raporun SQL sözleşmesine göre uygulanır. Gider raporu site düzeyindedir. Borç raporu güncel bakiyeyi gösterir.

XLSX dosyası rapor başlığını, siteyi, filtreleri, İstanbul iş saatine göre oluşturulma tarihini, filtreli başlık satırını, biçimlendirilmiş tarih ve TRY sütunlarını ve uygun toplamları içerir. Para hücreleri sayısaldır. Metinler XLSX içinde düz metin hücresidir ve formül üretilmez.

.NET 10 ile yerel üretim için [Open XML SDK 3.5.1](https://www.nuget.org/packages/DocumentFormat.OpenXml/3.5.1) kullanılır. [SDK lisansı MIT'dir](https://github.com/dotnet/Open-XML-SDK/blob/main/LICENSE). Paket ilk derlemede NuGet üzerinden edinilir. Uygulamanın XLSX üretiminde Office veya ağ erişimi gerekmez.

Sentetik testte dört rapor indirildi. XLSX tablo filtresi ve formül bulunmadığı doğrulandı. Gider toplamı SQL ile eşleşti. Sakin rolü ve yetkisiz site reddedildi. Büyük raporların bellek ve süre ölçümü ayrı çalışmadır.
