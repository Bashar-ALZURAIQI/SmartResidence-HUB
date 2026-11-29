# Geliştirme planı

Phase 9 teknik teslim adayı yerelde paketlendi ve ayrı dizinde doğrulandı. Öğrenci seçimi ve değerlendirme koşulları [doğrulama kaydında](PHASE_9_VERIFICATION.md) açıktır.

| Aşama | İş ve kapanış kanıtı |
|---|---|
| 0 | Windows, SDK, Git, SSMS ve SQL Server incelemesi, bağlantı sorgusu |
| 1 | PDF, gereksinimler, tasarım ve test planı, öğrenci incelemesi |
| 2 | Tablo, anahtar, indeks, veri sözlüğü, ER ve fiziksel şema testleri. SSMS içi diyagram ayrı doğrulanır |
| 3 | K3–K8, SQL nesneleri, sentetik veri, finansal sınırlar, eşzamanlılık ve çok satırlı DML testleri |
| 4 | Giriş, rol ve kapsam, yedi ekran ve dört rapor. Yönetici ve sakin için gerçek SQL yolculuğu |
| 5 | Dashboard, grafik, mobil ve klavye, yerel varlıklarla çevrimdışı gösterim |
| 6 | Akademik çekirdek kararlı olduğunda ticari kapsamı değerlendir |
| 7 | Entegrasyon, güvenlik, ayrı veritabanına geri yükleme, temiz ortam ve çevrimdışı test |
| 8 | Türkçe Word, Benioku, ER ve 10 dakikalık bireysel prova |
| 9 | V1.0, dosya denetimi ve öğrencinin DBS teslimi |

İlk plan Aralık ilk haftasında SQL, ortasında ekranlar ve 24 Aralık'ta paket incelemesidir. Resmî akademik teslim 27 Aralık 23:59. Bağımlılıklar, yardım sınırını doğrulama, finans kararları, Seed sayıları, SSMS diyagramı, geri yükleme ve prova zamanıdır. Her aşamada gerçek test, kanıt, hata, düzeltme ve sonraki iş kaydedilir.

Phase 3 SQL çekirdeği, sentetik veri, SQL rolü, testler ve yerel geri yükleme doğrulandı. Phase 4 için ilk işler oturum kimliğini sunucuda bağlamak, SQL bağlantı rolünü güvenli atamak, sakin okuma kapsamını oluşturmak ve Türkçe ekranları bağlamaktır. Phase 3 sonunda GitHub yayını eski yazar üstverisi nedeniyle bekledi. Phase 4'te onaylı düzeltmeyle yayımlandı.

Phase 4 yerel uygulama ve yetki akışları test edildi. [Doğrulama](PHASE_4_VERIFICATION.md). Phase 5 ayrı onayla başlar. Temiz gösterim ortamı, Word raporu, öğrenci provası ve nihai DBS paketi açık işlerdir.

Phase 5 kullanıcı başlangıcı CMD dosyalarından yapılır. Tarihsel gecikme eğilimi ürün planında ayrı izlenir. Büyük veri ve erişilebilirlik sonuçları Phase 6 doğrulamasına kaydedildi.

Phase 6 ticari modüller, üç dil, birleşik yedek ve yerel büyük veri ölçümü ayrı adımlarla geliştirildi. [Phase 6 ilerleme](PHASE_6_PROGRESS.md) ve [doğrulama](PHASE_6_VERIFICATION.md). Phase 7, ticari dağıtım, bireysel canlı değişiklik, Word ve DBS teslimi ayrı durur.

Phase 7 izole kurulum, sistemin yerel güvenliği, SQL regresyonu, yük, erişilebilirlik ve anlık dil seçimini kapsar. [Doğrulama ve açık işler](PHASE_7_VERIFICATION.md). Phase 8, ticari yayın, akademik sunum ve DBS teslimi ayrı adımlardır.
