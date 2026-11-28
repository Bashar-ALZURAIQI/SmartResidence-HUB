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

DECLARE @Future date=DATEFROMPARTS(YEAR(@Today)+2,2,1);
BEGIN TRY
    EXEC dbo.usp_GenerateMonthlyDues @Admin,@Site,@Future,@Inactive;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52004 THROW;
    PRINT N'PASS: K3 pasif birim (52004).';
END CATCH;
BEGIN TRY
    EXEC dbo.usp_GenerateMonthlyDues @Admin,@Site,@Future;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52005 THROW;
    PRINT N'PASS: K3 eksik tarife (52005).';
END CATCH;
BEGIN TRY
    EXEC dbo.usp_GenerateMonthlyDues @Resident,@Site,@Future;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52001 THROW;
    PRINT N'PASS: K3 yetkisiz tahakkuk (52001).';
END CATCH;
DECLARE @TodayMonth date=DATEFROMPARTS(YEAR(@Today),MONTH(@Today),1);
DECLARE @Wrong int=(SELECT TOP(1) TariffId FROM dbo.DuesTariffs WHERE SiteId=@Site AND TariffYear=YEAR(@Today)
    AND UnitTypeId<>(SELECT UnitTypeId FROM dbo.Units WHERE UnitId=@Unit));
IF @Wrong IS NULL
    SELECT TOP(1) @Wrong=TariffId FROM dbo.DuesTariffs WHERE SiteId=@Site;
BEGIN TRY
    INSERT dbo.DuesAccruals(SiteId,UnitId,TariffId,BillingPeriod,AccruedAmount,DueDate) VALUES(@Site,@Unit,@Wrong,@TodayMonth,1,@TodayMonth);
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52101 THROW;
    PRINT N'PASS: K3 yanlış tarife (52101).';
END CATCH;
BEGIN TRANSACTION;
INSERT dbo.DuesTariffs(SiteId,UnitTypeId,TariffYear,MonthlyAmount,DueDay)
SELECT @Site,UnitTypeId,YEAR(@Future),125+UnitTypeId,31 FROM dbo.Units WHERE SiteId=@Site AND IsActive=1;
EXEC dbo.usp_GenerateMonthlyDues @Admin,@Site,@Future;
EXEC dbo.usp_GenerateMonthlyDues @Admin,@Site,@Future;
IF NOT ((SELECT COUNT(*) FROM dbo.DuesAccruals a JOIN dbo.DuesTariffs t ON t.TariffId=a.TariffId JOIN dbo.Units u ON u.UnitId=a.UnitId WHERE a.SiteId=@Site AND a.BillingPeriod=@Future AND t.UnitTypeId=u.UnitTypeId AND a.AccruedAmount=t.MonthlyAmount AND a.DueDate=EOMONTH(@Future))=4) THROW 52502,N'K3 çok birimli, farklı tür ve ay sonu, tekrarsız üretim beklentisi sağlanmadı.',1;
PRINT N'PASS: K3 çok birimli, farklı tür ve ay sonu, tekrarsız üretim.';
IF NOT ((SELECT COUNT(*) FROM dbo.AuditLogs l JOIN dbo.DuesAccruals a ON a.AccrualId=l.EntityId WHERE l.EntityType='DuesAccrual' AND a.SiteId=@Site AND a.BillingPeriod=@Future)=4) THROW 52502,N'Tahakkuk audit trigger çok satırlı beklentisi sağlanmadı.',1;
PRINT N'PASS: Tahakkuk audit trigger çok satırlı.';
ROLLBACK;
