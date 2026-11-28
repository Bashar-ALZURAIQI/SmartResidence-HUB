# Phase 7 ilerleme kaydı

## Doğrulanmış başlangıç

Yerel çalışma ağacı temizdi, diff denetimi geçti ve PUBLIC GitHub deposundaki main ile yerel HEAD c193f8fd69660b1e74dedf9c3a2b13b74157620a değerinde eşleşti. Akademik v0.5.0-academic-baseline etiketi e9d96e8b2f4c8a6141986a7c78aee8f9fae0ea69 değerinde doğrulandı. Ticari temel etiketi henüz bulunmuyor. Migration uygulanmadı.

Mevcut SQL Server Express 17.0.1155.3, SmartResidenceDB uyumluluk düzeyi 170 ve .NET SDK 10.0.403 gözlendi. NuGet doğrudan ve geçişli güvenlik sorgusu kullanılan kaynaklarda bildirim döndürmedi. Bu iki sorgu dışında önceki aşamadan aktarılan sayımlar yeni test sonucu sayılmaz.

| Öncelik | İş ve risk | Doğrulama ve beklenen sonuç | Durum |
|---|---|---|---|
| 1 | Yalıtılmış kurulum ve sabit yerel hedefler | Boşluklu temiz klonda ayrı SQL hedefi ve ayrı loopback portu ile restore, Release ve dört CMD komutu | Devam ediyor |
| 2 | Yetki, dosya ve bağımlılıklar | Kaynak incelemesi, normal yetki davranışı, paket ve lisans denetimi | NuGet ilk taraması tamamlandı |
| 3 | SQL bütünlüğü, migration ve ER | Akademik ve ticari katalog, K3–K8 ve bağımsız SQL bağlantıları | Bekliyor |
| 4 | Yedek ve hata senaryoları | İzole geri yükleme, manifest ve hata reddi, ölçülen geri yükleme süresi | Bekliyor |
| 5 | Yük, çevrimdışı çalışma ve erişilebilirlik | Kademeli sentetik istek, harici ağ engeli ve gerçek tarayıcı kontrolleri | Bekliyor |
| 6 | Kapanış ve yerel sürüm adayı | Güncel regresyon ve GitHub SHA doğrulaması | Bekliyor |

İlk değişen dosya bu kayıttır. Kaynak güvenlik incelemesi henüz tamamlanmadı. Sıradaki adım START.cmd ve SQL kurulum girişlerini inceleyerek izole kurulum yolunu doğrulamaktır. İlk yerel ayrıştırma komutu `Get-Content scripts/LocalWeb.ps1, database/install.sql, database/apply-phase-6.sql` olacaktır.
