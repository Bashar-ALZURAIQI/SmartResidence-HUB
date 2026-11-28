-- Yeni bir test veritabanına geri yükle. Var olan hedefte dur.
USE master;
SET NOCOUNT ON;
IF DB_ID(N'SmartResidenceDB_Phase3Test') IS NOT NULL
    THROW 52300,N'Test veritabanı zaten var. Var olan hedefin üzerine yazılmaz.',1;
DECLARE @Suffix nvarchar(36)=CONVERT(nvarchar(36),NEWID());
DECLARE @BackupDir nvarchar(260)=CONVERT(nvarchar(260),SERVERPROPERTY('InstanceDefaultBackupPath'));
DECLARE @DataDir nvarchar(260)=CONVERT(nvarchar(260),SERVERPROPERTY('InstanceDefaultDataPath'));
DECLARE @LogDir nvarchar(260)=CONVERT(nvarchar(260),SERVERPROPERTY('InstanceDefaultLogPath'));
DECLARE @Backup nvarchar(4000)=CONCAT(@BackupDir,N'\SmartResidenceDB_Phase3_',@Suffix,N'.bak');
DECLARE @Data nvarchar(4000)=CONCAT(@DataDir,N'\SmartResidenceDB_Phase3Test_',@Suffix,N'.mdf');
DECLARE @Log nvarchar(4000)=CONCAT(@LogDir,N'\SmartResidenceDB_Phase3Test_',@Suffix,N'.ldf');
BACKUP DATABASE SmartResidenceDB TO DISK=@Backup WITH COPY_ONLY,CHECKSUM;
RESTORE VERIFYONLY FROM DISK=@Backup WITH CHECKSUM;
RESTORE DATABASE SmartResidenceDB_Phase3Test FROM DISK=@Backup
    WITH MOVE N'SmartResidenceDB' TO @Data, MOVE N'SmartResidenceDB_log' TO @Log, CHECKSUM, RECOVERY;
SELECT @Backup AS YerelYedek;
GO
USE SmartResidenceDB_Phase3Test;
GO
IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID(N'dbo') AND name<>N'sysdiagrams')<>24
   OR (SELECT COUNT(*) FROM sys.foreign_keys)<>33
   OR OBJECT_ID(N'dbo.usp_RecordPaymentAndAllocate',N'P') IS NULL
   OR OBJECT_ID(N'dbo.trg_ValidateAllocations',N'TR') IS NULL
   OR OBJECT_ID(N'dbo.fn_CalculateLateFee',N'IF') IS NULL
   OR OBJECT_ID(N'dbo.vw_UnitDebtSummary',N'V') IS NULL
   OR NOT EXISTS (SELECT 1 FROM dbo.sysdiagrams WHERE name=N'Diagram_0' AND DATALENGTH(definition)>0)
    THROW 52301,N'Geri yüklenen şema, SQL nesnesi veya diyagram eksik.',1;
SELECT (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID(N'dbo') AND name<>N'sysdiagrams') AS Tablolar,
       (SELECT COUNT(*) FROM sys.foreign_keys) AS Iliskiler,name,DATALENGTH(definition) AS DiyagramBayt
FROM dbo.sysdiagrams WHERE name=N'Diagram_0';
