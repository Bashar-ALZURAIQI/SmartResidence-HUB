# Arayüz yerelleştirmesi

Desteklenen kültürler tr-TR, en-US ve ar-EG'dir. İlk açılış Türkçedir. Dil seçimi oturum açmadan önce veya içeride yapılabilir. Tercih bu tarayıcıda yerel kültür çereziyle sayfalar arasında korunur. Başka cihazlarda otomatik eşitlenmez.

Dil seçimi yerel JavaScript ile güvenli POST formunu doğrudan gönderir. Seçenek adları kendi dillerinde kalır. Güvenli yerel yol, sorgu ve adres parçası korunur. Düzenlenmiş form varsa dil değişiminden önce onay istenir. JavaScript kapalıysa aynı POST formunda dil değiştirme düğmesi ve kaydetme uyarısı görünür.

ASP.NET Core RequestLocalization, IStringLocalizer ve Resources/UiText kaynakları kullanılır. Arapça arayüzde belgenin dir değeri rtl olur. Yan menü, üst menü, içerik yolu, tablolar ve mobil gezinme mantıksal CSS özelliklerini kullanır. Chart.js araç ipuçları, açıklamalar ve kategori yönü kültüre uyarlanır. Tema ayrı olarak korunur.

Veritabanı adları, açıklamalar, duyurular ve kullanıcı girdisi korunur. Eksik eski sistem metinlerinde Türkçe kaynak kullanılır. TRY para birimi ve PDF/XLSX akademik raporlarının Türkçe başlıkları korunur. PDF oluşturma zamanı İstanbul iş saatidir.

Edge temel Türkçe görünümü, İngilizce ve Arapça giriş, yönetici pano ve ticari ekran başlıkları, Arapça grafik başlıkları, koyu tema, sağa yerleşen menü, 390 piksel sakin görünümü ve Türkçeye dönüşü doğruladı.

Phase 7 kaynak denetimi üç kültürde 491 eş anahtar doğruladı. Denetim Razor ve C# metin başvurularını, SQL sonuç başlıklarını ve boş değerleri kapsar. Sonuç tablosundaki sabit mantıksal değerler, önceki ve yeni durum, başlıklar, K3–K8 ile ilişkili bilinen kullanıcı hataları ve dosya boyutu sınırı için kaynaklar genişletildi. SQL iş kuralları ve akademik çıktı üretimi aynı kaldı.

Edge üç dilde 20 yönetici rotasının başlıklarını, mobil sakin portalının içeriğini ve iki rolün Türkçeye dönüşünü doğruladı. Chrome da girişte anlık dil geçişini ve betiksiz alternatifi doğruladı. Kullanıcı içeriği, Türkçe akademik dosyalar ve anahtar karşılığı olmayan eski SQL metinleri önceki biçiminde kalabilir. Statik kaynak denetimi tüm dinamik içeriklerin çeviri garantisi değildir.

K7 uyarısı, bakım gecikmesi ve durum değişimi ile sözleşme bitişi için bilinen bildirim gövdeleri görünümde biçimlenir. Pano K7 uyarısı ve bildirim ayrıntısının üç dilde gerçek metni Edge ile doğrulandı. Duyuru ve yazılmış açıklamalar kaynak verideki haliyle gösterilir.
