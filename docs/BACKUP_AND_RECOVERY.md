# Yerel yedekleme ve geri yükleme

Ayrı kurulumda CMD ile aynı SQL örneği, izole veritabanı ve port ayarlarını kullanın. Araç, tek veri ve tek günlük dosyasının mantıksal adını yedekten okur. Geri yükleme yeni bir test veritabanı açar. Birden çok veri dosyası olan yedekler için operatörün ayrı geri yükleme planı gerekir.

Phase 7 testinde SQL CHECKSUM ve VERIFYONLY, iki sentetik dosyanın SHA-256 eşleşmesi, listeleme ve ayrı SQL/dosya geri yüklemesi geçti. Geri yükleme komutu 2,69 saniye sürdü. Eksik fiziksel dosya, göreli depolama yolu, tamamlanma kaydı olmayan yedek, geçersiz manifest ve bozuk ZIP reddedildi. Bozuk SQL BAK ile disk doluluğu ayrıca sınanmadı. Ölçüm bu küçük yerel pakete aittir. Üretim RPO ve RTO hedefleri için gerçek boyutta şifreli saha dışı yedek ve tatbikat gerekir.

Uygulama durduktan sonra `scripts/Backup-LocalData.ps1 -Action Audit` SQL manifestini fiziksel GUID dosyalarıyla karşılaştırır. Eksik, boyutu veya SHA-256 değeri geçersiz ve SQL kaydı bulunmayan dosyaları ayrı ayrı sayar. Fark varsa sıfırdan farklı kod döner. Dosyalar değiştirilmez, taşınmaz veya silinmez. Bir dosya için işlem sonucu belirsizse önce SQL kaydı ve yedekler yetkili operatör tarafından incelenir.

Kapanışta aynı sentetik paketin ayrı SQL ve dosya geri yüklemesi 2,72 saniyede yeniden doğrulandı. Bu ölçüm küçük paketin yerel provasıdır.

Araç Windows PowerShell 5.1 ve Windows kimlik doğrulamalı sqlcmd kullanır. SQL yedeği ve geri yükleme yetkisi yalnızca yetkili yerel operatördedir. Web rolüne sunucu yönetimi verilmez.

Depo kökünde başka SQL yazımlarını durdurun ve STOP.cmd çalıştırın. Aşağıdaki komutlar CMD üzerinden yürütülebilir.

```bat
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts\Backup-LocalData.ps1 -Action Backup
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts\Backup-LocalData.ps1 -Action List
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts\Backup-LocalData.ps1 -Action Verify -Id YEDEK_KIMLIGI
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts\Backup-LocalData.ps1 -Action RestoreTest -Id YEDEK_KIMLIGI
```

SQL .bak dosyası SQL Server'ın yerel yedek dizinindedir. Belge ZIP'i, metadata listesi ve tamamlanma işareti submission-local/backups altındadır. Bu iki dizini birlikte saklayın. Özel fiziksel belge yolu kullanılıyorsa Documents__Root ortam değerini koruyun veya Backup komutuna -DocumentsRoot geçin. Arşivlenmiş kayıtların dosyaları da yedeklenir. SQL'de eşleşmeyen fiziksel dosya kopyalanmaz.

Araç SQL kaydındaki boyut ve SHA-256 ile fiziksel arşivi karşılaştırır. SQL yedeğini COPY_ONLY ve CHECKSUM ile alır, RESTORE VERIFYONLY WITH CHECKSUM uygular. Geri yükleme yeni SmartResidenceDB_Restore_ önekli veritabanına ve ayrı dosya klasörüne yapılır. Veritabanı manifesti ve çıkarılan dosya bütünlüğü yeniden doğrulanır. Asıl veritabanı ve belge dizinine geri yükleme yapılmaz.

Sentetik bir PDF ve PNG içeren yerel test veritabanında Backup, List, Verify ve RestoreTest sınandı. Dosya çiftinin SQL kayıtları, boyutu ve karma değerleri eşleşti. Üretim için tüm paketleri erişimi kontrollü, şifreli ve saha dışı depolama yaşam döngüsüne ekleme planı gerekir.
