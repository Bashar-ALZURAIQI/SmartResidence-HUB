# Yerel kaynak ve güvenlik denetimi

C#, Razor, tarayıcı JavaScript'i, SQL ve yerel PowerShell girişleri incelendi. Normal HTTP ve SQL izin denetimleri ayrı sentetik verilerde çalıştırıldı. Bu kapsamda doğrulanmış Critical veya High bulgu yoktur.

| Önem | Alan ve gözlem | Durum |
|---|---|---|
| Medium | Korumalı dosya dizini. Yalıtılmış kurulumda genel bir yerel gruba yazma izni veren bir Windows ACL girdisi bulundu. Yerel depolama bütünlüğü ve kullanılabilirliği etkilenebilir. | Üretim engeli. Hizmet hesabı ve operatörlerle sınırlı özel dizin ACL'si gerekli. Windows ACL değiştirilmedi. |
| Medium | Dosya yükleme. PDF için başlık ve bitiş işareti, görseller için biçim ve yeniden kodlama uygulanıyor. Defender hizmeti ve antivirüs açık göründü, gerçek zamanlı koruma False döndü ve uygulamaya bağlı tarama doğrulanmadı. | Üretim engeli. Uygulama kontrollü karantina ve tarama onayı gerekli. |
| Medium | Dosya ile SQL arasındaki hata aralığı. Bilinen SQL retlerinde ve yarım dosya yazımında temizleme var. Bağlantı kaybı veya işlem sonlanması sonrası kesinleşme durumu belirsiz bir dosya kalabilir. | Yerel salt okunur Audit komutu eksik, farklı ve kayıtsız dosyayı ayırır. Üretimde karantina ve operatör işlemi gerekir. Otomatik silme yapılmaz. |
| Low | Loopback geliştirme çerezi. Program.cs, SameAsRequest, HttpOnly, SameSite Strict ve 30 dakika ayarlar. | Yerel kapsam. Üretimde HTTPS, zorunlu Secure çerez ve ters vekil doğrulaması gerekli. |
| Informational | Yerel CMD hesabı kurulum için Windows kimliğiyle yetkilidir. SqlGateway rolü etkinleştirir ve izinli prosedürleri çağırır. | Üretimde ayrı ve asgari yetkili hizmet kimliği gerekli. |

## Doğrulanan kontroller

- SqlGateway komut argümanları parametrelidir. Yerel rol kurulum prosedüründeki dinamik komut, rol adını sabit tutar ve sır için QUOTENAME kullanır. Etkin SmartResidenceWeb rolünde Payments doğrudan SELECT ve INSERT, AuditLogs UPDATE ve DELETE reddedilir. İzinli pano prosedürü çalıştırılabilir.
- Razor HTML kodlaması, yetkili yönlendirme ve CSRF denetimi birleşik pakette doğrulandı. CSP yalnız yerel kaynaklara izin verdi. Dil dönüşü yerel URL denetiminden geçer. Giriş hatası geçersiz kimlik bilgileri için ortak mesaj kullanır.
- Yönetici, sakin ve site kapsamı HTTP, oturum ve SQL kontrollerinde doğrulandı. Yetkisiz makbuz, belge, sözleşme ve talep erişimleri reddedildi. Parola değişimi, yerel sıfırlama ve pasife alma eski oturumları geçersiz kıldı.
- Ayrı loopback uygulamasında giriş sayfasına kontrollü 16 istek gönderildi. İlk 15 istek 200 döndü ve son istek 429 ile sınırlandı. Oturumun 30 dakikalık ayarı kaynak kodunda kontrol edildi. Sürenin dolması ayrıca beklenmedi.
- Dosyalar web kökü dışında GUID adıyla saklanır. İndirmede kayıt kapsamı, uzunluk ve SHA-256 denetlenir. Geçersiz dosya, dizin bileşeni içeren ad, sınırı aşan dosya ve arşivlenmiş belge birleşik pakette reddedildi. Görsel yeniden kodlanır ve EXIF temizlenir.

Kullanıcı başına MFA, üretim hesabı kurtarma, gerçek zamanlı dosya taraması, üretim hizmet kimliği, TLS ve güvenlik gözlemi [üretim hazırlığında](PRODUCTION_READINESS.md) ayrıca izlenir. İşletim sistemi ayarları değiştirilmedi.
