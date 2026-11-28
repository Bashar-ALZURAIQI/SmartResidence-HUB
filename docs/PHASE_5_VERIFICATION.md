# Phase 5 doğrulaması

## Çalışma zamanı düzeltmeleri

Yerel SmartResidenceDB katalog sorgusunda pano istatistik prosedürü ve yönetici duyuru dalı eksikti. START.cmd mevcut veritabanının COPY_ONLY/CHECKSUM yedeğini doğruladı ve web SQL paketini transaction içinde uyguladı. Çalışan tablo ve akademik kurallar korundu. Edge'de yönetici panosu, duyurular ve sakin portalı ana veritabanı üzerinde açıldı.

Windows PowerShell 5.1 komutları önce PowerShell 7'den miras kalan modül dizini nedeniyle güvenlik modülünü yükleyemedi. CMD giriş noktaları yalnızca kendi süreçlerinde yerleşik Windows modüllerini seçerek düzeltildi. Dört CMD komutu gerçek cmd.exe altında çalıştırıldı. DPAPI dosyasında iki yeni parola üretildi, eski yönetici parolası reddedildi. İkinci START/STATUS/STOP turu ve dolu port üzerinde başka dinleyiciyi koruma deneyi geçti.

Giriş sayfası önbelleğe alınmaz. Belirteçsiz POST hâlâ HTTP 400 döndürür. Yanıtta yeni form açmak için Türkçe bağlantı vardır. Kullanıcının önceki 400 yanıtının tam isteği elde değildi. Edge'de yeni form ve iki rolün normal girişi doğrulandı.

## Testler ve ölçüm

| Grup | Sonuç |
|---|---|
| Phase 4 başlangıç tarayıcı paketi | 49 HTTP ve 1 Edge PASS, değişiklik öncesi görüntüler kaydedildi |
| Son geliştirme Phase 4 paketi | 49 HTTP ve 1 Edge PASS, 0 FAIL |
| Yeni Phase 5 Edge grupları | 6 PASS, 0 FAIL. Tema ve kalıcılık, SQL toplamı ve grafik, tarih ve site, tablo sıralama ve sayfalama, mobil odak, yerel ağ ve CSP |
| SQL | 52 kural regresyonu, 7 web sözleşmesi, 3 eşzamanlılık kontrolü PASS. Ayrı SQL kopyası kullanıldı |
| Kontrast | İki temada 12 renk çifti PASS, en düşük 5,93:1 |
| Yapı | .NET 10.0.403 ile hata ve uyarı olmadan derlendi |

Tarayıcı 360, 390, 768, 1024, 1440 ve 1920 px genişliklerinde pano ile ödeme sayfasında yatay sayfa taşmasını denetledi. Klavye ile menü açılışı, Escape ve odak dönüşü ayrıca denendi. Test tarayıcısı dış istekleri engelledi ve dış istek gözlenmedi. İşletim sistemi ağı kapatılmadı. Tam WCAG taraması ve ekran okuyucu testi yapılmadı.

Sentetik test panosunda tek Edge ölçümü 2.194 ms sayfa yükü, 2.116 ms ilk yanıt bekleme süresi ve 11 kaynak gösterdi. Başlangıç için eşdeğer süre ölçümü ve yüksek hacimli sunucu deneyi yoktur. Ana liste sorguları 20 satırla sayfalanır ve SQL toplamını birlikte getirir. Tarayıcı sıralaması mevcut sayfaya uygulanır.

İlk görsel denemelerde sistem teması değişim olayı asenkron geldiği için test anında eski değer görüldü. Bekleme koşulu düzeltildi. CSP denetimi boş Razor doğrulama özetinin ürettiği satır içi stili yakaladı. Boş özet kaldırıldı ve başlık gevşetilmedi.

## Görüntüler

Sentetik ekran görüntüleri submission-local/phase5-screens altında before ve after dizinlerindedir. Yeni set giriş, yönetici pano ve koyu pano, site/blok, sakin yönetimi, aidat, ödeme, gider, bakım, rapor, duyuru ve sakin portalı ile altı mobil görünümü kapsar. Görüntüler public Git dışında kalır.

Akademik kapsam ve 100 puan korunur. Geçmiş gecikme eğilimi, tarihsel günlük ücret veya bakiye verisi olmadan sunulmaz. Sözleşme, dosya, makbuz ve dışa aktarma sonraki ürün kapsamındadır.
