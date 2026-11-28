# SQL Server kurulum ve doğrulama

Depo kökünden Windows Authentication ile çalıştırın. Yerel deneme ortamındaki sertifika için `-C` kullanılır.

```powershell
sqlcmd -S '.\SQLEXPRESS' -E -C -b -f 65001 -i database/install.sql
sqlcmd -S '.\SQLEXPRESS' -E -C -b -f 65001 -d SmartResidenceDB -i database/tests/verify-schema.sql
```

Kurulum aynı adlı mevcut veritabanında durur. Tablo, kısıt ve indeksler tek DDL transaction içindedir. Kurulumun veritabanı oluşturma adımı ayrı olduğundan şema başarısız olursa boş veritabanı kalabilir. Bu durumda önce veritabanının proje için yeni ve boş olduğuna bakın, sonra şema adımlarını inceleyin.

Test şemayı katalogla karşılaştırır. Sentetik satırlar geri alınır, ancak IDENTITY sayaçlarında boşluk kalabilir. DML bölümü Phase 2 şemasını hedefler. İleride iş kuralları ve seed için ayrı test veritabanı kullanılır.

## SSMS

Nesne Gezgini → Veritabanları → SmartResidenceDB → Tablolar altında dbo tablolarını görüntüleyin. Veritabanı Diyagramları altında sağ tıklayıp Yeni Veritabanı Diyagramı seçin. Destek nesneleri sorulursa yalnızca proje veritabanında onaylayın. Tüm proje tablolarını seçip ekleyin, otomatik yerleşimi düzenleyip kaydedin. Diyagramı kapatıp yeniden açın. Yedekten geri yükleme sonrasında aynı denetim yapılır.

[Harici ER](diagrams/ER.md) · [Veri sözlüğü](../docs/DATA_DICTIONARY.md) · [Test kaydı](../docs/PHASE_2_VERIFICATION.md)
