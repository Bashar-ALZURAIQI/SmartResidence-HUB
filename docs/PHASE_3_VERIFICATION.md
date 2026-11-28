# Phase 3 doğrulama kaydı

28 Kasım 2026, SQL Server Express 17.0.1155.3, Windows Authentication. Öğretim elemanının PDF'si yeniden okundu. K3–K8 ve 100 puanlık dağılım korundu.

| Denetim | Gözlenen sonuç |
|---|---|
| Başlangıç güvenliği | SmartResidenceDB için COPY_ONLY ve CHECKSUM yedeği alındı. RESTORE VERIFYONLY başarılı |
| Fiziksel yapı | 24 proje tablosu, 126 sütun, 33 FK, 106 kısıt ve 58 indeks korundu. Uygulama rolü ve SQL nesneleri eklendi |
| İndeks incelemesi | Anahtar sırası ve filtre tanımı eşit indeks grubu bulunmadı. Bileşik benzersiz indeksler FK hedefidir. Dağıtımın tahakkukla başlayan indeksi ödeme PK yönünden farklıdır. Gerçek üretim yükü ölçülene kadar indeks kaldırılmadı |
| SQL nesneleri | Projeye ait 8 prosedür, 5 trigger, 6 fonksiyon ve 4 view |
| K3 | Pasif birim, eksik ve yanlış tarife, yetkisiz aktör reddi. Dört etkin birim, farklı türler, kısa ay vadesi, tekrarsız üretim ve çok satırlı denetim |
| K4 | Sıfır, negatif, borcu aşan ve borçsuz birim reddi. Kısmi ve tam ödeme başarılı |
| K5 | Tekli ve çoklu dağıtım, gecikme önceliği, işlem kimliği tekrarı ve dağıtım toplamı. Çapraz birim FK reddi. Yapay trigger hatasında ödeme başlığı ve dağıtım geri alındı |
| K6 | Vade öncesi/günü sıfır, pozitif günler, tarihli tahsilat, tutar artışı/azalışı, inceleme farkı, kapalı bedelin korunması |
| K7 | Birden dört gecikmeye kadar sayım. Eşik altı, yeni uyarı, tekrar, kısmi ödeme ve tam ödeme ile kapanış |
| K8 | Kendi bölümü kabul. Başka bölüm/site, geçmiş/gelecek ikamet, pasif birim veya hesap, yanlış rol ve olmayan kimlik reddi |
| SQL izinleri | Test bağlantı rolü doğrudan INSERT yapamadı. Aynı rol yetkili sakinin prosedürünü çalıştırdı |
| Eşzamanlı ödeme | İki bağımsız oturum aynı borcun %60'ını istedi. İlk işlem kilidi tuttu ve tamamlandı. İkinci bekledi, güncel borçla reddedildi. Bir ödeme ve tutarlı dağıtım kaldı |
| Seed | 24 tablo sayısı doğrulandı. Tekrar çağrısı yeni satır oluşturmadı |
| Geri yükleme | Yeni COPY_ONLY/CHECKSUM yedeği doğrulandı ve SmartResidenceDB_Phase3Test'e farklı MDF/LDF yollarıyla geri yüklendi. 24 tablo, 33 FK ve örnek nesneler doğrulandı. Diagram_0 kaydı 139.780 bayt tanımla korundu |
| GitHub | Doğru PUBLIC hedef, oturum ve boş uzak referanslar doğrulandı. Eski commit yazar/committer üstverisinde noreply dışı e-posta bulundu. Push durduruldu; adresler belgelenmedi ve geçmiş yeniden yazılmadı |

Son SQL test paketi 52 PASS ve 0 FAIL üretti. İki oturumlu test ayrıca 3 PASS ve 0 FAIL üretti. SQL testleri test kopyasında çalıştı. Eşzamanlılık testi kopyada tek ek ödeme bırakır. Asıl veritabanı gösterim verisini korur.

## Gerçek rapor sonuçları

| Rapor | Sonuç |
|---|---|
| Borçlu bağımsız bölümler | 36 bölüm, 41.658,00 TRY toplam |
| Aylık tahakkuk ve tahsilat | Tüm ayların toplamı 18.720,00 TRY tahakkuk ve 507,00 TRY tahsilat |
| Gider türleri | 10 tür, 2.700,00 TRY |
| Açık ve geciken bakım | 27 açık, bunların 9'u gecikmiş |

Dört rapor bağımsız kaynak sorgularıyla karşılaştırıldı. Bakiyeler ölçüm günü değişebilir.

## Hata ve düzeltmeler

- İlk seed çağrısında filtreli uyarı indeksi için QUOTED_IDENTIFIER kapalıydı (1934). Transaction geri alındı. Nesne kurulumu ve sqlcmd komutları uygun seçenekle tekrarlandı. Seed ve yeniden çalıştırma geçti.
- Son katalog sorgusunun ilk ad hoc sürümü GROUP BY hatası (8120) verdi. Düzeltilen sorgu gerçek nesne ve rapor sayımlarını döndürdü.
- Fiziksel tablo değişikliği olmadı. Phase 2 Mermaid ve veri sözlüğü ilişkileri geçerlidir. Geri yüklenen SSMS nesnesi katalogdan doğrulandı; geri yüklenen kopyada görsel yeniden açma ayrıca kapsam dışındadır.
