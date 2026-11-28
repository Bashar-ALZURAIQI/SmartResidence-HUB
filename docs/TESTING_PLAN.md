# Test planı

Phase 0 bağlantısı [ortam belgesinde](ENVIRONMENT.md). Phase 2 şema testleri [veritabanı çalışma kılavuzunda](../database/README.md). Aşağıdaki testler sonraki aşamalara aittir.

| Kimlik | İhlal veya sınır | Başarı |
|---|---|---|
| DB-K3 | Pasif birim, eksik tarife | Aktif birime doğru tarife, kısa ayda vade |
| DB-K4 | Sıfır, negatif, borcu aşan tutar | Borç sınırında ödeme ve dağıtım dengesi |
| DB-K5 | Yarıda hata veya iki eşzamanlı aşırı ödeme | En eski borç önce, tekrar isteğinde tek işlem |
| DB-K6 | Vade öncesi ve vade günü sıfır, kapalı borç sabit | Gün × ücret, kısmi ödeme, kapanış ve oran değişikliği |
| DB-K7 | İki gecikmiş aidat uyarı oluşturmaz | Üçte tek açık uyarı, tekrar ve ödeme sonrası kapanış |
| DB-K8 | Başka birim, bitmiş ikamet, değiştirilmiş birim kimliği | Güncel birimin sakini talep açar |

Kural dosyalarında önce ihlal, sonra kabul, beklenen Türkçe hata veya kayıt tanımlanır. Eşzamanlı test iki SQL oturumu kullanır. Trigger'lar çok satırlı DML, her SP/fonksiyon/view sabit beklenti, Seed 10/30 sayımları ile doğrulanır.

- APP-01 giriş, çıkış ve biten oturum. APP-02–07 yedi ekran kapsamını tamamlar. RPT-01–04 filtreleri ve SQL toplamlarını karşılaştırır.
- SEC-01 yanlış rol/nesne kapsamı, CSRF, çıktı kodlama ve parametreli SQL. Birim testleri yetki ve hata eşlemeyi, entegrasyon testleri gerçek SQL Server'ı kapsar.
- OPS-01 çevrimdışı paket, OPS-02 başka veritabanına geri yükleme ve ER/bakiye denetimi. UX-01 telefon, masaüstü, klavye, hata ve boş durum.
- Kanıt kaydında tarih, ortam, senaryo, beklenen, gerçekleşen, sonuç ve düzeltme referansı bulunur.

Phase 3 sonuçları [doğrulama kaydında](PHASE_3_VERIFICATION.md). Kurallar için test-k3.sql ile test-k8.sql, nesneler ve yetki için test-objects.sql, SQL bağlantı yarışması için test-concurrency.ps1 kullanılır. Uygulama ve temiz ortam testleri sonraki aşamalardadır.

Phase 4 testleri ayrı sentetik kopyada `tests/Invoke-WebIntegration.ps1` ile çalışır. `-CaptureDirectory` kullanıldığında `SMARTRESIDENCE_PLAYWRIGHT` ve `SMARTRESIDENCE_EDGE` yollarıyla tarayıcı denetimi de çalışır. [Test sonuçları](PHASE_4_VERIFICATION.md).

Phase 5 tarayıcı doğrulaması için tests/Invoke-WebIntegration.ps1 -Phase5 -CaptureDirectory <yerel-yol> kullanılır. Yalnızca tarayıcı turu için -BrowserOnly eklenebilir. Test koşucusu geliştirme aracıdır. Kullanıcı başlatma dosyaları Windows PowerShell 5.1 ile çalışır.
