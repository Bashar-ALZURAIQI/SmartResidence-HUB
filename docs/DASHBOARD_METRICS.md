# Pano ölçüleri ve filtreler

`usp_WebDashboardAnalytics` site yöneticisini ve seçilen bloğun siteye ait olduğunu doğrular. Başlangıçta tüm tarihler ve bloklar seçilir. Açık tarih aralığı ay/yıl seçiminden, ay seçimi yıldan önceliklidir. Tahakkuk ay üzerinden, ödeme ve gider kendi gerçek günleri üzerinden seçilir. Açık bakiye, bakım, uyarılar ve doluluk bugüne aittir. Giderlerde blok kimliği olmadığı için gider serisi ve toplamı siteye aittir.

| Ölçü veya grafik | SQL kaynağı ve hesap |
|---|---|
| Tahakkuk, tahsilat, aylık karşılaştırma | DuesAccruals.BillingPeriod ve Payments.PaymentDate ayrı olay kümeleridir. Birleşim ay bazında toplanır |
| Gider ve dağılım | Expenses.ExpenseDate ve ExpenseTypes seçili site hesapları üzerinden gruplanır |
| Gelir/gider | Tahsilatlar ve giderler olay tarihinin ayına göre ayrı toplanır |
| Güncel borç ve dağılım | fn_GetAccrualBalances bugünkü kalan anapara ve gecikmeyi verir |
| Tahsilat oranı ve dönem dağılımı | Seçili tahakkuklara bitiş gününe kadar ayrılan anapara, seçili tahakkuk tutarına bölünür. Ödeme tarihi tahakkuk döneminin yerini almaz |
| Gecikmiş aidat | Vadesi geçmiş, pozitif kalan tutarlı tahakkuk adedi |
| Bakım | Açık veya işlemde kayıtlar ve hedefi geçen açık kayıtlar. Durum ve öncelik grupları tüm kayıtları içerir |
| Doluluk | Etkin birimlerde geçerli ilişki bulunan tekil birim sayısı. Boş bölüm etkin birim eksi dolu birim |
| Diğer göstergeler | Yetkili etkin site, blok, birim, etkin birim, geçerli tekil sakin ve açık uyarı sayıları |

Sekiz grafik sunulur. Tarihsel gecikme eğilimi için yürürlük tarihli günlük ücret ve geçmiş bakiye anlık görüntüleri gerekir. Sahte geçmiş veya yüzde değişimi üretilmez.
