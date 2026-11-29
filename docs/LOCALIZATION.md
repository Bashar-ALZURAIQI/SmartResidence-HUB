# Arayüz yerelleştirmesi

Desteklenen kültürler tr-TR, en-US ve ar-EG'dir. İlk açılış Türkçedir. Dil seçimi oturum açmadan önce veya içeride yapılabilir. Tercih bu tarayıcıda yerel kültür çereziyle sayfalar arasında korunur. Başka cihazlarda otomatik eşitlenmez.

Dil seçimi yerel JavaScript ile güvenli POST formunu doğrudan gönderir. Seçenek adları kendi dillerinde kalır. Güvenli yerel yol, sorgu ve adres parçası korunur. Düzenlenmiş form varsa dil değişiminden önce onay istenir. JavaScript kapalıysa aynı POST formunda dil değiştirme düğmesi ve kaydetme uyarısı görünür.

ASP.NET Core RequestLocalization, IStringLocalizer ve Resources/UiText kaynakları kullanılır. Arapça arayüzde belgenin dir değeri rtl olur. Yan menü, üst menü, içerik yolu, tablolar ve mobil gezinme mantıksal CSS özelliklerini kullanır. Chart.js araç ipuçları, açıklamalar ve kategori yönü kültüre uyarlanır. Tema ayrı olarak korunur.

Veritabanı adları, açıklamalar, duyurular ve kullanıcı girdisi korunur. Eksik eski sistem metinlerinde Türkçe kaynak kullanılır. TRY para birimi ve PDF/XLSX akademik raporlarının Türkçe başlıkları korunur. PDF oluşturma zamanı İstanbul iş saatidir.

Edge temel Türkçe görünümü, İngilizce ve Arapça giriş, yönetici pano ve ticari ekran başlıkları, Arapça grafik başlıkları, koyu tema, sağa yerleşen menü, 390 piksel sakin görünümü ve Türkçeye dönüşü doğruladı.
