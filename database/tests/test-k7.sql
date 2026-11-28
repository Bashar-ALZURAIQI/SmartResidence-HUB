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

DECLARE @Count1 date,@Count2 date,@Count3 date,@Count4 date;
SELECT @Count1=MIN(DueDate) FROM dbo.DuesAccruals WHERE UnitId=@Unit3;
SELECT @Count1=DATEADD(day,1,@Count1),@Count2=DATEADD(month,1,@Count1),@Count3=DATEADD(month,2,@Count1),@Count4=DATEADD(month,3,@Count1);
IF NOT ((SELECT OverdueCount FROM dbo.fn_GetOverdueDuesCount(@Unit3,@Count1))=1 AND (SELECT OverdueCount FROM dbo.fn_GetOverdueDuesCount(@Unit3,@Count2))=2 AND (SELECT OverdueCount FROM dbo.fn_GetOverdueDuesCount(@Unit3,@Count3))=3 AND (SELECT OverdueCount FROM dbo.fn_GetOverdueDuesCount(@Unit3,@Count4))=4) THROW 52502,N'K7 bir, iki, üç ve dört gecikmiş aidat beklentisi sağlanmadı.',1;
PRINT N'PASS: K7 bir, iki, üç ve dört gecikmiş aidat.';
BEGIN TRY
    EXEC dbo.usp_RefreshOverdueAlerts @Resident,@Site;
    THROW 52501,N'Beklenen yetki reddi gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52001 THROW;
    PRINT N'PASS: K7 yetkisiz uyarı yenilemesi reddedildi.';
END CATCH;
DECLARE @InitialAlert int=(SELECT AlertId FROM dbo.Alerts WHERE UnitId=@Unit3 AND ClosedAt IS NULL);
BEGIN TRANSACTION;
EXEC dbo.usp_RefreshOverdueAlerts @Admin,@Site,@Count2;
IF NOT (NOT EXISTS(SELECT 1 FROM dbo.Alerts WHERE UnitId=@Unit3 AND ClosedAt IS NULL)) THROW 52502,N'K7 iki gecikmede açık uyarı yok beklentisi sağlanmadı.',1;
PRINT N'PASS: K7 iki gecikmede açık uyarı yok.';
EXEC dbo.usp_RefreshOverdueAlerts @Admin,@Site,@Count3;
EXEC dbo.usp_RefreshOverdueAlerts @Admin,@Site,@Count4;
IF NOT ((SELECT COUNT(*) FROM dbo.Alerts WHERE UnitId=@Unit3 AND ClosedAt IS NULL)=1 AND EXISTS(SELECT 1 FROM dbo.Alerts WHERE AlertId=@InitialAlert AND ClosedAt IS NOT NULL) AND EXISTS(SELECT 1 FROM dbo.Alerts WHERE UnitId=@Unit3 AND AlertId<>@InitialAlert AND ClosedAt IS NULL)) THROW 52502,N'K7 eşik, tekrar ve kısmi ödemede tek uyarı beklentisi sağlanmadı.',1;
PRINT N'PASS: K7 eşik, tekrar ve kısmi ödemede tek uyarı.';
DECLARE @Full decimal(19,2)=(SELECT OutstandingDebt FROM dbo.fn_GetUnitOutstandingDebt(@Unit3,@Today)),@Op uniqueidentifier=NEWID();
EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@Unit3,@Full,'Cash',@Op;
EXEC dbo.usp_RefreshOverdueAlerts @Admin,@Site;
IF NOT (NOT EXISTS(SELECT 1 FROM dbo.Alerts WHERE UnitId=@Unit3 AND ClosedAt IS NULL)) THROW 52502,N'K7 tam ödeme uyarıyı çözer beklentisi sağlanmadı.',1;
PRINT N'PASS: K7 tam ödeme uyarıyı çözer.';
ROLLBACK;
