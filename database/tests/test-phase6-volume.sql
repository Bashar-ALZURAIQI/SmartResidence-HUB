-- Yalnızca yerel geri yükleme kopyasında ölçüm yapar. Ana veritabanına yazmaz.
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF DB_NAME() NOT LIKE N'SmartResidenceDB[_]Restore[_]%' OR LEN(DB_NAME())<>57
    THROW 54000,N'Yedekten geri yüklenen ayrı performans kopyası gerekir.',1;
IF EXISTS(SELECT 1 FROM dbo.AuditLogs WHERE ActionCode='PerfFixture')
    THROW 54000,N'Bu kopyada performans verisi zaten var.',1;

DECLARE @Site int=(SELECT SiteId FROM dbo.Sites WHERE Code='DEMO-01'),
        @Actor int=(SELECT UserId FROM dbo.Users WHERE Username='ornek-yonetici-01'),
        @Resident int=(SELECT UserId FROM dbo.Users WHERE Username='ornek-sakin-01-1');
DECLARE @Unit int=(SELECT UnitId FROM dbo.Units WHERE SiteId=@Site AND UnitNumber='1');
DECLARE @Category int=(SELECT MIN(CategoryId) FROM dbo.MaintenanceCategories);
DECLARE @Now datetime2(0)=SYSUTCDATETIME();
BEGIN TRANSACTION;
WITH n AS (
    SELECT TOP(50000) ROW_NUMBER() OVER(ORDER BY (SELECT NULL)) AS RowNo
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode,OccurredAt)
SELECT @Site,@Actor,'Expense',1000000+RowNo,'PerfFixture',DATEADD(second,-CONVERT(int,RowNo),@Now) FROM n;
WITH n AS (
    SELECT TOP(15000) ROW_NUMBER() OVER(ORDER BY (SELECT NULL)) AS RowNo
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT dbo.MaintenanceRequests(SiteId,UnitId,CategoryId,CreatedByUserId,Description,OpenedAt,TargetDate)
SELECT @Site,@Unit,@Category,@Resident,N'Sentetik performans talebi',DATEADD(second,-CONVERT(int,RowNo),@Now),
    DATEADD(day,(CONVERT(int,RowNo)%31)-15,dbo.fn_BusinessDate()) FROM n;
COMMIT TRANSACTION;

DECLARE @start datetime2(7)=SYSUTCDATETIME();
EXEC dbo.usp_WebDashboardAnalytics @Actor,@Site,NULL,NULL,NULL;
SELECT N'Ölçüm|Pano|'+CONVERT(varchar(20),DATEDIFF_BIG(millisecond,@start,SYSUTCDATETIME()));

SET @start=SYSUTCDATETIME();
DECLARE @Page TABLE (Position int IDENTITY,At datetime2(0),Actor nvarchar(100),Entity varchar(50),
    Id int,ActionCode varchar(32),Summary nvarchar(1000),Total int);
INSERT @Page(At,Actor,Entity,Id,ActionCode,Summary,Total)
EXEC dbo.usp_WebAuditLog @Actor,@Site,'Expense','PerfFixture',NULL,NULL,1,'Newest';
SELECT N'Ölçüm|Denetim ilk sayfa|'+CONVERT(varchar(20),DATEDIFF_BIG(millisecond,@start,SYSUTCDATETIME()));
IF (SELECT COUNT(*) FROM @Page)<>20 OR (SELECT MIN(Total) FROM @Page)<>50000
   OR (SELECT Id FROM @Page WHERE Position=1)<>1000001
    THROW 54001,N'En yeni sıralama veya toplam yanlış.',1;

SET @start=SYSUTCDATETIME();
INSERT @Page(At,Actor,Entity,Id,ActionCode,Summary,Total)
EXEC dbo.usp_WebAuditLog @Actor,@Site,'Expense','PerfFixture',NULL,NULL,2500,'Oldest';
SELECT N'Ölçüm|Denetim son sayfa|'+CONVERT(varchar(20),DATEDIFF_BIG(millisecond,@start,SYSUTCDATETIME()));
IF (SELECT COUNT(*) FROM @Page)<>40 OR (SELECT Id FROM @Page WHERE Position=21)<>1000020
   OR (SELECT Id FROM @Page WHERE Position=40)<>1000001
    THROW 54001,N'En eski sıralama son sayfada yanlış.',1;
SELECT N'PASS|50.000 satırda SQL sıralama ve sayfalama';
SELECT N'Sentetik|Denetim|'+CONVERT(varchar(20),(SELECT COUNT(*) FROM dbo.AuditLogs WHERE ActionCode='PerfFixture'));
SELECT N'Sentetik|Bakım|'+CONVERT(varchar(20),(SELECT COUNT(*) FROM dbo.MaintenanceRequests WHERE Description=N'Sentetik performans talebi'));
