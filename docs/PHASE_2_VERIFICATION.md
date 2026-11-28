# Phase 2 doğrulama kaydı

28 Kasım 2026, Windows Authentication, yerel .\SQLEXPRESS. SQL Server 17.0.1155.3 Express Edition (64-bit), SSMS 22.11.12328.437.

| Denetim | Gözlenen sonuç |
|---|---|
| Kurulum | Ön denetimde SmartResidenceDB bulunmadı. İlk kurulum başarılı |
| Yeniden kurulum koruması | İkinci çağrı 51000 ile durdu. Sonraki şema testi başarılı |
| Katalog | 24 proje tablosu, 126 sütun, 24 PK, 33 FK, 19 UNIQUE, 14 CHECK, 16 DEFAULT. 106 kısıt |
| İndeks | 15 açıkça oluşturulan indeks ve PK/UNIQUE için 43 destek indeksi, toplam 58 |
| Sütunlar | Tür, uzunluk, hassasiyet, ölçek, NULL ve IDENTITY beklenen listeyle eşleşti |
| DML | Türkçe Unicode değer ve varsayılanlar doğru. Çapraz site/blok, çapraz birim ödeme dağıtımı, sıfır alan, yinelenen site kodu ve NULL zorunlu ad reddedildi |
| Test temizliği | Transaction geri alındı, proje tablolarında toplam sıfır satır |
| Diğer veritabanları | Kurulum öncesi ve sonrası mevcut veritabanlarının ad, kimlik ve oluşturulma zamanı eşleşti. DDL/DML yalnızca proje veritabanına yönlendirildi |
| SSMS | Proje içi destek nesneleri oluşturuldu. Tüm proje tabloları seçildi. Diagram_0, dbo.sysdiagrams içinde 139.780 bayt tanım ile kaydedildi. Nesne Gezgini üzerinden kapatılıp yeniden açıldı ve tablolar görüntülendi. Geri yükleme testi bekliyor |
| GitHub | Hesap ve hedef URL doğrulandı. Uzak referans yoktu. GitHub görünürlüğü PUBLIC döndürdü, push yapılmadı |

İlk şema testi NULL alanını sınarken 24 karakterlik koda 1 karakter eklediği için 2628 ile durdu. Test girdisi düzeltildi ve test başarıyla tekrarlandı. Daha sonra doğrulama SSMS destek tablosunu proje sayımından ayıracak şekilde güncellendi ve yeniden başarılı oldu.

PDF'nin 14 sayfası tekrar okundu. D konusu, K3–K8, madde 21 dağılımı ve DBS koşulları korundu. Akademik SQL iş kuralları, gösterim verileri, uygulama ve geri yükleme bu testin kapsamı dışındadır.

## Karar ve katkı kaydı

Öğrenci Phase 2 kapsamını, Türkçe dil politikasını, özel GitHub hedefini, gecikme-önce dağıtımı, TRY ve ikamet gizliliği ilkelerini belirledi. Şema ve test taslağı geliştirme yardımıyla üretildi ve yerel SQL Server üzerinde çalıştırıldı. Öğrencinin kendi şema incelemesi, SSMS provası ve öğretim elemanıyla yardım sınırını doğrulaması bekliyor.
