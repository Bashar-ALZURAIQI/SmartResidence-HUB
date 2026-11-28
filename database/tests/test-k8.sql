-- Yalnızca geri yüklenen sentetik test kopyasında çalışır.
IF DB_NAME()<>N'SmartResidenceDB_Phase3Test' THROW 52500,N'Test kopyası gerekir.',1;
SET NOCOUNT ON;
DECLARE @Today date=dbo.fn_BusinessDate();
DECLARE @Site int=(SELECT SiteId FROM dbo.Sites WHERE Code=N'DEMO-01');
DECLARE @Site2 int=(SELECT SiteId FROM dbo.Sites WHERE Code=N'DEMO-02');
DECLARE @Admin int=(SELECT UserId FROM dbo.Users WHERE Username=N'ornek-yonetici-01');
DECLARE @Resident int=(SELECT UserId FROM dbo.Users WHERE Username=N'ornek-sakin-01-1');
DECLARE @Unit int=(SELECT UnitId FROM dbo.Units WHERE SiteId=@Site AND UnitNumber=N'1');
DECLARE @Unit2 int=(SELECT UnitId FROM dbo.Units WHERE SiteId=@Site AND UnitNumber=N'2');
DECLARE @Unit3 int=(SELECT UnitId FROM dbo.Units WHERE SiteId=@Site AND UnitNumber=N'3');
DECLARE @Inactive int=(SELECT UnitId FROM dbo.Units WHERE SiteId=@Site AND UnitNumber=N'5');
DECLARE @Other int=(SELECT UnitId FROM dbo.Units WHERE SiteId=@Site2 AND UnitNumber=N'1');
DECLARE @Category int=(SELECT MIN(CategoryId) FROM dbo.MaintenanceCategories);

BEGIN TRY
    EXEC dbo.usp_CreateMaintenanceRequest @Resident,@Unit2,@Category,N'Test',@Today;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52021 THROW;
    PRINT N'PASS: K8 başka birim (52021).';
END CATCH;
BEGIN TRY
    EXEC dbo.usp_CreateMaintenanceRequest @Resident,@Other,@Category,N'Test',@Today;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52021 THROW;
    PRINT N'PASS: K8 başka site (52021).';
END CATCH;
BEGIN TRY
    EXEC dbo.usp_CreateMaintenanceRequest -1,@Unit,@Category,N'Test',@Today;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52021 THROW;
    PRINT N'PASS: K8 mevcut olmayan aktör (52021).';
END CATCH;
BEGIN TRY
    EXEC dbo.usp_CreateMaintenanceRequest @Admin,@Unit,@Category,N'Test',@Today;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52021 THROW;
    PRINT N'PASS: K8 sakin rolü olmayan aktör (52021).';
END CATCH;
DECLARE @OwnerId int=(SELECT ResidentId FROM dbo.Users WHERE UserId=@Resident);
DECLARE @Start date=(SELECT StartDate FROM dbo.UnitResidents WHERE UnitId=@Unit AND ResidentId=@OwnerId),@OldDate date=DATEADD(day,-1,@Today),@Future date=DATEADD(day,2,@Today);
UPDATE dbo.UnitResidents SET EndDate=@OldDate WHERE UnitId=@Unit AND ResidentId=@OwnerId;
BEGIN TRY
    EXEC dbo.usp_CreateMaintenanceRequest @Resident,@Unit,@Category,N'Test',@Today;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52021 THROW;
    PRINT N'PASS: K8 bitmiş ikamet (52021).';
END CATCH;
UPDATE dbo.UnitResidents SET StartDate=@Future,EndDate=NULL WHERE UnitId=@Unit AND ResidentId=@OwnerId;
BEGIN TRY
    EXEC dbo.usp_CreateMaintenanceRequest @Resident,@Unit,@Category,N'Test',@Today;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52021 THROW;
    PRINT N'PASS: K8 gelecekte başlayan ikamet (52021).';
END CATCH;
UPDATE dbo.UnitResidents SET StartDate=@Start WHERE UnitId=@Unit AND ResidentId=@OwnerId;
UPDATE dbo.Units SET IsActive=0 WHERE UnitId=@Unit;
BEGIN TRY
    EXEC dbo.usp_CreateMaintenanceRequest @Resident,@Unit,@Category,N'Test',@Today;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52021 THROW;
    PRINT N'PASS: K8 pasif bağımsız bölüm (52021).';
END CATCH;
UPDATE dbo.Units SET IsActive=1 WHERE UnitId=@Unit;
UPDATE dbo.Users SET IsActive=0 WHERE UserId=@Resident;
BEGIN TRY
    EXEC dbo.usp_CreateMaintenanceRequest @Resident,@Unit,@Category,N'Test',@Today;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52021 THROW;
    PRINT N'PASS: K8 pasif hesap (52021).';
END CATCH;
UPDATE dbo.Users SET IsActive=1 WHERE UserId=@Resident;
BEGIN TRANSACTION;
DECLARE @Req int;
EXEC dbo.usp_CreateMaintenanceRequest @Resident,@Unit,@Category,N'Yetkili örnek',@Today,@Req OUTPUT;
IF NOT (EXISTS(SELECT 1 FROM dbo.MaintenanceRequests WHERE RequestId=@Req AND UnitId=@Unit AND CreatedByUserId=@Resident)) THROW 52502,N'K8 geçerli sakin kendi birimine talep açar beklentisi sağlanmadı.',1;
PRINT N'PASS: K8 geçerli sakin kendi birimine talep açar.';
ROLLBACK;
