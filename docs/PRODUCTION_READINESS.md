# Üretime geçiş gereksinimleri

Phase 6 yalnızca yerel SQL Server ve loopback web uygulamasında doğrulandı. Gerçek veriyle çalışma veya ticari yayın için ayrı hazırlık ve onay gerekir.

| Alan | Üretim öncesi çalışma |
|---|---|
| HTTPS ve barındırma | TLS, güvenli çerezler, güvenilir ters vekil, yönetilen kimlik ve dış ağ sınırları |
| Kimlik ve yetki | Üretim hesabı yaşam döngüsü, operatör rolleri, MFA ve kurtarma süreci |
| KVKK ve veri | Hukuki değerlendirme, saklama süreleri, erişim ve taleplerin izlenmesi |
| Dosya güvenliği | Karantina ve tarama, hizmet kimliğine özel ACL ve SQL ile fiziksel dosya mutabakatı. [Yerel güvenlik bulguları](SECURITY_REVIEW.md) |
| Felaket kurtarma | Şifreli saha dışı yedek, geri yükleme provası, RPO/RTO ve operasyon sorumlusu |
| Gözlemlenebilirlik | Hizmet sağlığı, güvenli ve kişisel veri içermeyen kayıt, alarm ve olay müdahalesi |
| Performans | Eşzamanlı kullanıcı, ağ gecikmesi, yoğun yükleme ve uzun süreli çalışma sınaması |
| Erişilebilirlik | Gerçek ekran okuyucu, ayrıntılı WCAG 2.2 AA ve gerçek cihaz sınaması |
| Bağımlılıklar | Üretim paketi için düzenli güvenlik sorgusu ve geçişli lisans envanteri. PDF üretimi için [mevcut paket değerlendirmesi](DEPENDENCY_REVIEW.md) |

Başka siteyi yöneten yetkililer web arayüzünde yalnızca kendi siteye özel sakin hesaplarını yönetir. Yönetici rolü terfisi yerel uygulama kapsamına girmez. Akademik teslim ve Phase 7 ayrı iş akışıdır.
