# Phase 4 doğrulaması

28 Kasım 2026. Windows, .NET SDK 10.0.403, SQL Server Express 17.0.1155.3. Yönetici ve sakin oturumları hem Razor Pages hem gerçek SQL prosedürlerini kullanır.

| Doğrulama | Kanıt |
|---|---|
| Derleme | 0 hata, 0 uyarı |
| Phase 3 regresyonu | 52 SQL kontrolü ve iki bağlantıyla 3 eşzamanlılık kontrolü geçti |
| Web SQL sözleşmeleri | 7 PASS. Kapsamlı site seçimi, yabancı site ve birim reddi, tablo okumaya izin verilmemesi ve yetkili yazım |
| Ana veritabanı | Yerel 5094 üzerinde SmartResidenceDB'ye bağlanıldı, yönetici girişinden sonra SQL dashboard'u açıldı |
| HTTP | 49 PASS, 0 FAIL. Login, hatalı parola, çıkış, iki rol, CSRF, site ve nesne izolasyonu, özel karakterli SQL parametresi ve HTML kodlama denetimlerinden geçti |
| Web işlemleri | Yedi ekran ve dört rapor açıldı; blok ekleme/düzenleme/silme, sakin ve ikamet, gider, tahakkuk, ödeme ve dağıtım, bakım durum geçmişi doğrulandı |
| K7 | Açılışta uygun test birimine uyarı eklendi. Panelden tekrar yenileme açık uyarıyı çoğaltmadı. |
| Rapor | Dashboard birim sayısı kaynak tablo ile, tarih filtresi test kopyasındaki uygun tarih aralığı ile karşılaştırıldı. Dört rapor toplamı Phase 3 SQL testinde kaynaklarla karşılaştırıldı |
| Ağ | 1 Edge PASS, 0 FAIL. Edge sayfasında loopback dışındaki tüm istekler engellendi. Üç grafik ve iki rolün akışı çalıştı, harici istek gözlenmedi. İşletim sistemi ağ bağdaştırıcısı kapatılmadı |
| Görsel | Giriş, yönetici dashboard'u, borç raporu ve mobil sakin ekranı sentetik test verisiyle yakalandı |

HTTP yazım testleri `SmartResidenceDB_Phase3Test` kopyasında örnek hareket bırakır. Ana veritabanında doğrulama için yalnızca yeni SQL arayüzleri ve yerel örnek hesap karmaları hazırlandı. Görseller `submission-local/phase4-screens/` altında yereldir. DBS nihai teslim paketi ve temiz başka bilgisayar kurulumu ayrı çalışmadır.

## Karşılaşılan sorunlar

- Önceki derlemede isteğe bağlı rapor alanı Razor bağlama sırasında zorunlu kabul edildi ve dashboard 400 döndü. İsteğe bağlı GET filtreleri ile yazım doğrulaması ayrıldı.
- İlk paket geri yüklemesinde PKCS bağımlılığı güvenlik uyarıları verdi. Düzeltilmiş 10.0.15 sürümüyle temiz derleme alındı.
- Görsel kontrolde menü düğmesi masaüstünde de göründü, grafik yakalama geçiş sırasında yapıldı. Düğme görünürlüğü dar ekrana sınırlandı ve grafik geçişi kaldırıldı.

## Öğrenci incelemesi

Çalışma bireysel akademik teslim olarak sunulmadı. Öğrenciye [ekran–SQL eşlemesi](SCREEN_DATABASE_MAPPING.md) ve [sunum kılavuzu](PRESENTATION_GUIDE.md) üzerinden kodu inceleme, SQL işlemlerini yeniden çalıştırma ve öğretim elemanıyla yardım kapsamını doğrulama işi kalır.
