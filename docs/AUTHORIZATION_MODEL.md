# Kimlik ve yetki modeli

Users tablosundaki karma, ASP.NET Core PasswordHasher ile doğrulanır. Ayrı kullanıcı tablosu yoktur. Örnek iki hesap rastgele üretilir, yalnızca karma SQL'e yazılır ve yerel parolalar DPAPI ile korunan `submission-local/` dosyasında tutulur. Bu dosya aynı Windows hesabına bağlıdır. Uygulama rol sırrı ve SQL bağlantısı ortamdan okunur.

Girişte imzalı, HttpOnly ve SameSite=Strict oturum çerezi kullanılır. HTTPS kullanıldığında Secure işaretlenir. Yerel başlangıç betiği HTTP'yi yalnızca loopback üzerinde açar. Oturum süresi 30 dakikadır ve etkin kullanımda kayan süre uygulanır. Her yetkili istekte kullanıcının güncel rolleri SQL'den alınır. Çıkış ve diğer yazımlar POST ve Razor Pages antiforgery gerektirir. Giriş IP bazlı hız sınırına bağlıdır. Razor metni HTML olarak kodlar ve CSP yalnızca yerel kaynaklara izin verir.

Windows kimliği SQL bağlantısını açar. Özel Windows hizmet hesabı sysadmin/db_owner olmadan SmartResidenceApp rolüne üye olabilir. Yerel geliştirici oturumunda `sp_setapprole` ile SmartResidenceWeb etkinleştirilir. Uygulama sorgusu bu yetki geçişinden sonra çalışır. Havuz bu kipte devre dışıdır. Kurulumun sahip yetkisi ve çalışma zamanı rolü ayrıdır. Doğrudan dbo tablo okuma/yazma reddedilir.

SQL'e aktör çerezden aktarılır. Site yöneticisi seçilen site için tekrar doğrulanır. Sakin aktif ilişki, etkin hesap, rol, bölüm ve site ile sınırlandırılır. Güncel borç birime aittir. Ayrıntı hareketleri geçerli ikametin tarih aralığına girer. Talep geçmişinde oluşturan kullanıcı doğrulanır. Önceki sakinlerin adları ve iletişim bilgileri dönmez.

## Çoklu yönetici yönetimi

`/Admin/Administrators` ekranı yalnızca `SiteAdministrator` rolüne açıktır. Aktör yalnızca `fn_HasSiteRole` ile yetkili olduğu sitelerin yöneticilerini listeleyebilir; başka site seçildiğinde istek reddedilir. Yönetici hesapları sakin hesabına bağlanmaz ve mevcut sakin ekranı değişmez.

Yeni hesap açma, kimlik/durum güncelleme ve parola sıfırlama SQL tarafında yeniden yetkilendirilir. Çok siteli hesapta işlem tüm siteleri etkilediği için aktörün hesabın her sitesinde yetkili olması gerekir. Aktör kendi hesabını bu ekrandan değiştiremez ve sahip olmadığı bir siteye yetki veremez. Her sitede en az bir etkin yönetici kalması ve bir hesabın son site yetkisinin kaldırılmaması korunur.

Yönetici işlemleri `SmartResidence.Administrators` uygulama kilidi ve işlem sınırı içinde yürür. `UserRoles` değişiminde `SecurityStamp` yenilenir; yetkisi değişen hesabın eski oturumu bir sonraki istekte reddedilir. Parolalar mevcut `PasswordHasher` ile saklanır; düz metin veya karma denetim kaydına yazılmaz. Ayrıntılı doğrulama sonuçları [çoklu yönetici ilerleme kaydında](MULTI_ADMIN_PROGRESS.md) bulunur.

Bu uygulama yerel akademik gösterim kapsamındadır. Ağ üzerinden dış erişim ve çok kullanıcılı canlı ortam HTTPS, ayrı Windows hizmet kimliği ve dağıtım yapılandırması gerektirir.
