# SQL Server sürüm uyumluluğu

Akademik kapsam SQL Server 2016 veya üzeridir. Kullanılan `CREATE OR ALTER` nedeniyle SQL Server 2016 için en az SP1 gerekir. Gerçekten sınanan motor SQL Server 2025 Express x64, 17.0.1155.3'tür. Asıl proje uyumluluk düzeyi 170'tir. Bu motorda 130 düzeyli iki ayrı sentetik veritabanında temiz akademik SQL kurulumu, ticari yeniden geçiş, K3–K8, web sözleşmeleri ve eşzamanlı ödeme testi çalıştı. SQL Server 2016 motorunda çalışma sınanmadı.

Yeni motorun BAK dosyası daha eski bir motora geri yüklenemez. Ayrı sentetik kurulum için [SQL betiklerini](INSTALLATION_GUIDE.md) kullanın. Betik, SSMS içindeki Diagram_0 kaydını yeniden oluşturmaz. Diyagramı içeren akademik yedek uyumlu motor ve SSMS ile açılır. SQL Server 2025 Express için yayımlanan ilişkisel veritabanı sınırı 50 GB'dır. Sürüm, CPU ve bellek sınırları dağıtım planında hesaba katılır.

- [SQL Server 2016 SP1 sürüm notları](https://learn.microsoft.com/en-us/sql/sql-server/sql-server-2016-release-notes?view=sql-server-ver17)
- [SQL Server 2025 Express sınırları](https://learn.microsoft.com/en-us/sql/sql-server/editions-and-components-of-sql-server-latest?view=sql-server-ver17)
- [BAK sürüm kısıtı](https://learn.microsoft.com/en-us/sql/relational-databases/backup-restore/create-a-full-database-backup-sql-server?view=sql-server-ver17)
