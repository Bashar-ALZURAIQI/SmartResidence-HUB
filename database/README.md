# SQL Server kurulum ve doğrulama

Komutları depo kökünden Windows Authentication ile çalıştırın. `-C` yerel geliştirme sertifikası içindir. Bu paket SQL Server Express ile çalışır; CREATE OR ALTER için SQL Server 2016 SP1 veya üstü gerekir. Ölçülen ortam SQL Server 17.0.1155.3'tür.

```powershell
# Yalnızca yeni kurulum. Aynı ad varsa ilk komut durur.
sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -f 65001 -i database/install.sql

# Mevcut proje şemasına önce COPY_ONLY ve CHECKSUM yedeği alın.
sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -f 65001 -i database/apply-phase-3.sql

# Yalnızca boş proje veritabanında sentetik verileri başlatın.
sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -f 65001 -d SmartResidenceDB -i database/seed/01-demo.sql
sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -f 65001 -d SmartResidenceDB -i database/tests/verify-seed-data.sql

# Yedek oluşturur ve yeni, ayrı bir test kopyasına geri yükler.
sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -f 65001 -i database/backup/verify-restore.sql
sqlcmd -S '.\SQLEXPRESS' -E -C -b -I -f 65001 -d SmartResidenceDB_Phase3Test -i database/tests/run-all-tests.sql
./database/tests/test-concurrency.ps1
```

Test veritabanı zaten varsa geri yükleme durur. Mevcut bir hedefin üzerine yazmaz. Testler asıl veritabanına yöneltilmez. Birçok senaryo transaction sonunda geri alınır; IDENTITY sayacı boşlukları kalabilir. Eşzamanlılık testi ayrı kopyaya bir ödeme yazar. Tekrar için yeni bir test kopyası kullanın. Yedekler SQL Server örneğinin yerel yedek klasöründedir.

Kurulum çekirdek tablo, kısıt ve indeksleri tek DDL transaction içinde uygular. Phase 3 nesneleri ayrı bir DDL transaction ile eklenir. Mevcut yedek veya kişisel belge depoya alınmaz.

## SSMS ile inceleme

Nesne Gezgini → Veritabanları → SmartResidenceDB altında Tablolar, Programlama ve Görünümler'i açın. Veritabanı Diyagramları altında `dbo.Diagram_0` bulunur. Yeni kurulumda tüm proje tablolarını seçerek bir veritabanı diyagramı oluşturun. Destek nesneleri gerekiyorsa proje veritabanı içinde oluşturulur.

```sql
SELECT SiteId, UnitId, OutstandingDebt FROM dbo.vw_UnitDebtSummary;
SELECT * FROM dbo.fn_GetUnitOutstandingDebt(1, dbo.fn_BusinessDate());
```

İkinci sorguda 1 yerine Units tablosundan gerçek bir UnitId seçin. Parametreli EXEC örnekleri ve akademik hata senaryoları test dosyalarında yer alır. Deneme ödemesini test kopyasında çalıştırın.

[ER](diagrams/ER.md) · [Veri sözlüğü](../docs/DATA_DICTIONARY.md) · [SQL kataloğu](../docs/SQL_OBJECT_CATALOG.md) · [Test kaydı](../docs/PHASE_3_VERIFICATION.md)

## Web katmanı

Phase 4 için [yerel kılavuzdaki](../docs/USER_GUIDE.md) başlatma betiği seçili yerel veritabanına güvenli SQL arayüzlerini uygular. SQL nesnelerini test kopyasına kurmak için `database/apply-phase-4.sql` dosyasını `-d SmartResidenceDB_Phase3Test` ile çalıştırın. `database/tests/test-web-interfaces.sql` bağımsız sözleşme testidir.
