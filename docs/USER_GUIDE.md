# Yerel kullanım kılavuzu

## Başlatma

PowerShell 7, .NET 10 SDK ve SQL Server Express ile depo kökünden çalıştırın. SQL şeması ve örnek veri yoksa [veritabanı kılavuzundaki](../database/README.md) kurulum ve veri adımlarını önce uygulayın.

```powershell
dotnet restore src/SmartResidence.Web
./scripts/Start-LocalWeb.ps1 -Initialize
./scripts/Start-LocalWeb.ps1
```

Tarayıcıda `http://127.0.0.1:5094` açılır. Örnek hesap parolalarını ikinci yerel konsolda `./scripts/Start-LocalWeb.ps1 -ShowDemoAccounts` ile görüntüleyin. Parolaları açık depoya veya ekrana alınan doğrulama kanıtlarına eklemeyin. Kişisel akademik teslim için Benioku kopyası yerel olarak hazırlanır. Kurulum sırasında SQL bağlantısı ve yetki hatasında `.\SQLEXPRESS`, Windows kimliği ve SmartResidenceDB adını kontrol edin.

## Ekranlar

- Yönetici Genel Bakış'ta siteyi seçer. Tanımlar bölümünde site, blok, daire, tür ve tarife kayıtlarını yönetir. Sakinler ekranında ilişki kurar veya bitiş tarihini günceller.
- Aidat ve gider bölümünde ayı ve isteğe bağlı türü seçer, gideri belge ve hesapla girer. Ödeme ekranında birimi seçer, borç dökümünü görür, tutar ve yöntemi gönderir. Dağıtımı ödeme geçmişinden açar.
- Yönetici arıza kaydını düzenleyerek atama, öncelik, durum ve çözümü günceller. Sakin kendi portalında bölüm, hesap hareketleri, duyuru ve bildirimleri görür; talep açar ve durum geçmişini seçer.
- Raporlar ekranında dört rapordan birini seçer. Rapor türüne göre blok, bölüm ve tarih filtrelerini uygular.
