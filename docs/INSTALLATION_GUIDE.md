# Windows yerel kurulum

.NET 10 SDK, SQL Server Express veya uygun bir SQL Server sürümü ve `sqlcmd` gereklidir. CMD dosyaları Windows PowerShell 5.1 kullanır. Kurulum ve geçiş için Windows hesabının ilgili veritabanında gerekli yönetim yetkisine sahip olması gerekir. Web sorguları kısıtlı uygulama rolüyle çalışır.

## Mevcut akademik ortam

Varsayılan hedef `.\SQLEXPRESS`, `SmartResidenceDB` ve `http://127.0.0.1:5094` adresidir. Akademik ilk SQL kurulumu [veritabanı kılavuzundadır](../database/README.md). `START.cmd` Web SQL geçişlerini önceden doğrulanmış yedekle uygular ve yerel sentetik hesapları hazırlar.

## Ayrı sentetik kurulum

GitHub'dan yeni bir klon alın. Bu komutları klon kökünde bir CMD penceresinde çalıştırın. Örnek veritabanı adını daha önce kullanılmamış bir son ek ile değiştirin.

```bat
set "SMARTRESIDENCE_SQL_INSTANCE=.\SQLEXPRESS"
set "SMARTRESIDENCE_LOCAL_DATABASE=SmartResidenceDB_Isolated_TemizKurulum"
set "SMARTRESIDENCE_LOCAL_PORT=5097"
sqlcmd -S "%SMARTRESIDENCE_SQL_INSTANCE%" -E -C -b -d master -Q "CREATE DATABASE [SmartResidenceDB_Isolated_TemizKurulum];"
sqlcmd -S "%SMARTRESIDENCE_SQL_INSTANCE%" -E -C -b -I -f 65001 -d "%SMARTRESIDENCE_LOCAL_DATABASE%" -i database/install-isolated.sql
START.cmd -NoBrowser
```

Her SQL komutunun başarılı bitmesini doğrulayın. İlk betik boş bir izole veritabanına akademik şema, iş kuralları ve sentetik veri yükler. `START.cmd` web ve ticari geçişleri, SQL yedeğini ve hesap hazırlığını yürütür. `STATUS.cmd`, `ACCOUNTS.cmd` ve `STOP.cmd` için aynı CMD ortamını kullanın. Ayarlar işlem ortamındadır. `ACCOUNTS.cmd` çıktısını paylaşmayın. DPAPI dosyaları yeni klonda kullanıcı ve veritabanı için yerel olarak oluşturulur.

İlk NuGet restore paket kaynaklarına erişim gerektirebilir. Daha sonraki CMD başlangıcı hazırlanan yerel paketleri kullanır. Loopback bağlantı noktası boş olmalıdır. Akademik SSMS diyagramı, SQL kurulum dosyasıyla oluşturulan yeni sentetik kopyaya eklenmez. Diyagramlı çalışma için doğrulanmış akademik BAK dosyasını uyumlu ayrı bir SQL örneğinde açın.

Başlangıç önce .NET 10 SDK, sqlcmd, bağlantı noktası ve SQL erişimini denetler. Yanlış SQL örneği, erişilemeyen veritabanı veya eksik Windows yetkisinde Türkçe hata gösterilir. Kullanılan port başka bir sürece aitse START durur. STOP yalnızca kaydedilmiş SmartResidence sürecini kapatır.

Başlangıç imzası şifreli yerel kimlik dosyasının karmasını da içerir. Yeni kimlik dosyası oluşturulursa mevcut SQL sürümünde de yeni sentetik parolalar ve rol sırrı hazırlanır. Başarılı SQL hazırlığı tamamlanmadan imza güncellenmez.

## Çoklu yönetici yönetimi

Çoklu yönetici ekranı `/Admin/Administrators` yolundadır ve "Site yönetimi" menüsünden açılır. Ekran yalnızca `SiteAdministrator` rolüne açıktır; her işlem aktörün yetkili olduğu sitelerle sınırlandırılır. Ayrıntılı yetki kuralları [kimlik ve yetki modelinde](AUTHORIZATION_MODEL.md), test sonuçları [ilerleme kaydında](MULTI_ADMIN_PROGRESS.md) bulunur.

Yalıtılmış kurulumda Nur ve Selam siteleri için dört sentetik yönetici hesabı oluşturulur: `nur-yonetici-01`, `nur-yonetici-02`, `selam-yonetici-01`, `selam-yonetici-02`. Parolalar diğer yerel hesaplar gibi rastgele üretilir, yalnızca `submission-local/<veritabanı>/phase5-credentials.clixml` dosyasında DPAPI ile korunur ve `ACCOUNTS.cmd` ile görüntülenebilir.

`START.cmd` sırası şöyledir: `apply-phase-4` → temel hesaplar ve uygulama rolü → `apply-phase-6` → yalnızca `SmartResidenceDB_Isolated_*` hedefinde `seed/02-multi-admin.sql` → dört yönetici parolasının hazırlanması → `apply-phase-10`. Yalıtılmış olmayan veritabanında çoklu yönetici tohumu çalışmaz ve dört parola ortam değişkeni kullanılmaz. Yeni yönetici oluşturmak mevcut yöneticilerin parolalarını değiştirmez.

Çoklu yönetici SQL testleri ve HTTP testleri sentetik kopyada çalıştırılır; üretim veya paylaşılan `SmartResidenceDB` üzerinde çalıştırılmaz. Test komutları ilerleme kaydında listelenmiştir.
