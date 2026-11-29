# Phase 7 yerel HTTP yük ölçümü

SQL Server 2025 Express üzerinde 130 uyumluluk düzeyindeki ayrı sentetik veritabanı kullanıldı. İstemci, ASP.NET Core ve SQL aynı bilgisayardaydı. Bilgisayar Intel Core i7-12650H, 16 mantıksal işlemci ve .NET'in bildirdiği yaklaşık 15,7 GiB kullanılabilir bellekle çalışıyordu. Uygulama iki gerçek sentetik oturumu eşzamanlı istemci işçileri arasında paylaştırdı. Her işçi pano, rapor, aidat, sakin borcu, bildirim listesi, PDF ve Excel için birer HTTP isteği yaptı. Düzeyler sırasıyla tamamlandı. İlk turdan önce yedi rota ayrı ısıtıldı.

| Eşzamanlı istemci | İstek | Başarılı | Hata | Ortalama ms | P50 ms | P95 ms | P99 ms | Süre sn |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 7 | 7 | %0 | 1.692,5 | 1.670,3 | 2.323,1 | 2.323,1 | 11,85 |
| 5 | 35 | 35 | %0 | 2.212,7 | 2.452,4 | 2.629,3 | 2.735,1 | 15,70 |
| 10 | 70 | 70 | %0 | 3.671,8 | 3.938,5 | 4.766,6 | 5.162,2 | 26,67 |
| 25 | 175 | 175 | %0 | 9.503,0 | 10.467,5 | 11.558,5 | 11.931,8 | 67,46 |
| 50 | 350 | 350 | %0 | 18.835,6 | 20.688,8 | 22.394,6 | 22.863,2 | 133,14 |

Toplam 637 ölçülen istek başarılıydı. Uygulama süreci 22,11 CPU saniyesi ve 189,7 MiB tepe çalışma kümesi kaydetti. SQL işlemlerinin son çalışma kümesi 566,1 MiB idi. SQL CPU farkı güvenilir ölçülemedi, önbellek prosedür istatistiği sorguları satır döndürmedi. HTTP sırasında gözlenen bağlantı hatası sıfırdır. Bu tur okumalar ve dışa aktarma ağırlıklıdır. Ödeme çakışması ayrı iki SQL bağlantısında geçti. Eşzamanlı yazma, karışık dosya yükleme ve uzaktan ağ gecikmesi bu HTTP ölçümünde yer almaz.

50 istemcide P95 15 saniyelik durdurma sınırını aştı. 25 istemcide bile P95 11,56 saniye idi. Bu nedenle yerel ölçüm üretim kullanıcı kapasitesi olarak kullanılamaz. JSON kanıtı yerel teslim dizinindedir.

## 50 istemci sonucunun izlenmesi

Aynı izole SQL veritabanında havuzsuz Windows bağlantısı, mevcut SmartResidenceWeb rolü ve gerçek pano prosedürüyle 12 seri örnek alındı. İlk ısınma örneği dışarıda bırakıldı. Tanılama PowerShell'in System.Data.SqlClient sağlayıcısıyla çalıştı. Web uygulaması Microsoft.Data.SqlClient kullanır.

| Bileşen | P50 ms | P95 ms |
|---|---:|---:|
| Havuzsuz bağlantıyı açma | 2,4 | 2,9 |
| Uygulama rolünü etkinleştirme | 358,4 | 371,3 |
| Pano prosedürü ve sonuç kümelerini okuma | 21,4 | 24,6 |

Seri örnekte rol etkinleştirme baskındı. Kaynakta oturum doğrulaması, yetkili site listesi ve pano verisi ayrı SQL çağrılarıdır. Yerel uygulama rolü kipinde her çağrı bağlantıyı yeniden açar, rolü etkinleştirir ve yetkiyi doğrular. Bu maliyetin yük altında birikmesi olasıdır. İstek kuyruğu, kilit beklemeleri, sürücü farkı ve CPU atfı ölçülmedi. 50 istemci gecikmesinin tamamı bu örneğe bağlanamaz. Rol, havuz veya akademik SQL politikası değiştirilmedi. Gerçek hizmet kimliğiyle üretim kapasite incelemesi açık kalır.
