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

-- Raporlar gerçek kaynak toplamlarıyla karşılaştırılır.
IF (SELECT SUM(AccruedAmount) FROM dbo.vw_MonthlyAccrualAndCollection)<>(SELECT SUM(AccruedAmount) FROM dbo.DuesAccruals)
 OR (SELECT SUM(CollectedAmount) FROM dbo.vw_MonthlyAccrualAndCollection)<>(SELECT SUM(Amount) FROM dbo.Payments)
    THROW 52600,N'Aylık rapor kaynakla eşleşmiyor.',1;
PRINT N'PASS: Aylık tahakkuk ve tahsilat.';
IF (SELECT SUM(TotalAmount) FROM dbo.vw_ExpenseCategorySummary)<>(SELECT SUM(Amount) FROM dbo.Expenses)
    THROW 52601,N'Gider raporu kaynakla eşleşmiyor.',1;
PRINT N'PASS: Gider türü toplamları.';
IF (SELECT COUNT(*) FROM dbo.vw_OpenAndOverdueMaintenance)<>(SELECT COUNT(*) FROM dbo.MaintenanceRequests WHERE Status IN ('Open','InProgress'))
 OR (SELECT COUNT(*) FROM dbo.vw_OpenAndOverdueMaintenance WHERE IsOverdue=1)<>(SELECT COUNT(*) FROM dbo.MaintenanceRequests WHERE Status IN ('Open','InProgress') AND TargetDate<@Today)
    THROW 52602,N'Bakım raporu kaynakla eşleşmiyor.',1;
PRINT N'PASS: Açık ve gecikmiş bakım.';
DECLARE @Debt decimal(38,2);
SELECT @Debt=SUM(CONVERT(decimal(29,2),a.AccruedAmount)-p.Principal+
    CASE WHEN fee.GrossFee>p.PaidFee THEN fee.GrossFee-p.PaidFee ELSE 0 END)
FROM dbo.DuesAccruals a JOIN dbo.Settings s ON s.SiteId=a.SiteId
CROSS APPLY (SELECT CONVERT(decimal(29,2),COALESCE(SUM(pa.PrincipalAmount),0)) Principal,
                    CONVERT(decimal(29,2),COALESCE(SUM(pa.LateFeeAmount),0)) PaidFee
    FROM dbo.PaymentAllocations pa JOIN dbo.Payments py ON py.PaymentId=pa.PaymentId
    WHERE pa.AccrualId=a.AccrualId AND py.PaymentDate<=@Today) p
CROSS APPLY (SELECT CONVERT(decimal(29,2),CASE WHEN a.ClosedOn<=@Today THEN a.FinalLateFee
    WHEN a.DueDate<@Today THEN CONVERT(decimal(8,0),DATEDIFF(day,a.DueDate,@Today))*s.DailyLateFee ELSE 0 END) GrossFee) fee
WHERE a.BillingPeriod<=@Today;
IF (SELECT SUM(OutstandingDebt) FROM dbo.vw_UnitDebtSummary)<>@Debt
    THROW 52603,N'Borç raporu kaynakla eşleşmiyor.',1;
PRINT N'PASS: Borç raporu bağımsız kaynak hesabı.';
EXEC dbo.usp_GetSiteReport @Admin,@Site,'Debt';
EXEC dbo.usp_GetSiteReport @Admin,@Site,'Monthly';
EXEC dbo.usp_GetSiteReport @Admin,@Site,'Expenses';
EXEC dbo.usp_GetSiteReport @Admin,@Site,'Maintenance';
BEGIN TRY
    EXEC dbo.usp_GetSiteReport @Admin,@Site2,'Debt';
    THROW 52604,N'Başka site raporu kabul edildi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52001 THROW;
    PRINT N'PASS: Rapor site kapsamı.';
END CATCH;

DECLARE @Req int=(SELECT MIN(RequestId) FROM dbo.MaintenanceRequests WHERE UnitId=@Unit2);
DECLARE @ExistingHistory int=(SELECT COUNT(*) FROM dbo.MaintenanceStatusHistory WHERE RequestId=@Req);
BEGIN TRANSACTION;
EXEC dbo.usp_UpdateMaintenanceRequest @Admin,@Req,'Closed','Normal',NULL,N'Test çözümü';
EXEC dbo.usp_UpdateMaintenanceRequest @Admin,@Req,'Closed','Normal',NULL,N'Test çözümü';
IF (SELECT COUNT(*) FROM dbo.MaintenanceStatusHistory WHERE RequestId=@Req)<>@ExistingHistory+1
    THROW 52605,N'Durum geçmişi eksik veya tekrarlandı.',1;
DECLARE @BeforeMulti int=(SELECT COUNT(*) FROM dbo.MaintenanceStatusHistory);
EXEC sys.sp_set_session_context @key=N'SmartResidence.Actor',@value=@Admin;
UPDATE dbo.MaintenanceRequests SET Status='Cancelled' WHERE SiteId=@Site;
EXEC sys.sp_set_session_context @key=N'SmartResidence.Actor',@value=NULL;
IF (SELECT COUNT(*) FROM dbo.MaintenanceStatusHistory)<>@BeforeMulti+4
    THROW 52615,N'Çok satırlı durum geçmişi eksik.',1;
ROLLBACK;
PRINT N'PASS: Bakım trigger çok satırlı işlem ve tekrarsız durum geçmişi.';

BEGIN TRY
    EXEC dbo.usp_UpdateMaintenanceRequest @Resident,@Req,'Closed','Normal';
    THROW 52606,N'Sakin yönetici bakımı yaptı.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52023 THROW;
    PRINT N'PASS: Bakım yönetiminde rol kontrolü.';
END CATCH;
BEGIN TRY
    EXEC dbo.usp_RecordExpense @Admin,-1,-1,@Today,N'Test',-1,N'TEST';
    THROW 52607,N'Geçersiz gider kabul edildi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52025 THROW;
    PRINT N'PASS: Geçersiz gider reddi.';
END CATCH;
BEGIN TRY
    EXEC dbo.usp_AssignResidentToUnit @Admin,@Unit,-1,'Owner',@Today;
    THROW 52608,N'Geçersiz ikamet kabul edildi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52024 THROW;
    PRINT N'PASS: Geçersiz ikamet reddi.';
END CATCH;

DECLARE @Payment int=(SELECT MIN(PaymentId) FROM dbo.Payments WHERE UnitId=@Unit2);
BEGIN TRY
    UPDATE dbo.Payments SET Amount=Amount+1 WHERE PaymentId=@Payment;
    THROW 52609,N'Ödeme değiştirilebildi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52103 THROW;
    PRINT N'PASS: Ödeme değişmezliği triggerı.';
END CATCH;
DECLARE @Accrual int=(SELECT MAX(AccrualId) FROM dbo.DuesAccruals WHERE UnitId=@Unit2);
BEGIN TRY
    INSERT dbo.PaymentAllocations(PaymentId,AccrualId,UnitId,PrincipalAmount) VALUES(@Payment,@Accrual,@Unit2,1);
    THROW 52610,N'Fazla dağıtım kabul edildi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52105 THROW;
    PRINT N'PASS: Fazla dağıtım triggerı.';
END CATCH;

-- Bağlantı hesabı yalnızca prosedürlerden yürür. Tarayıcı aktörü uygulama belirler.
BEGIN TRANSACTION;
CREATE USER Phase3PermissionTest WITHOUT LOGIN;
ALTER ROLE SmartResidenceApp ADD MEMBER Phase3PermissionTest;
EXECUTE AS USER=N'Phase3PermissionTest';
BEGIN TRY
    INSERT dbo.MaintenanceRequests(SiteId,UnitId,CategoryId,CreatedByUserId,Description,TargetDate)
    VALUES(@Site,@Unit,@Category,@Resident,N'Doğrudan test',@Today);
    THROW 52611,N'Doğrudan tablo yazımı kabul edildi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>229 BEGIN REVERT; THROW; END;
    PRINT N'PASS: Uygulama rolünün doğrudan tablo yazması engellendi.';
END CATCH;
BEGIN TRY
    EXEC dbo.usp_CreateMaintenanceRequest @Resident,@Unit,@Category,N'Prosedür erişimi testi',@Today;
    REVERT;
END TRY
BEGIN CATCH
    REVERT;
    THROW;
END CATCH;
ROLLBACK;
PRINT N'PASS: Uygulama rolü yetkili prosedürü çağırabiliyor.';

SELECT COUNT(*) AS BorcluBirim,SUM(OutstandingDebt) AS ToplamBorc FROM dbo.vw_UnitDebtSummary WHERE OutstandingDebt>0;
SELECT SUM(AccruedAmount) AS Tahakkuk,SUM(CollectedAmount) AS Tahsilat FROM dbo.vw_MonthlyAccrualAndCollection;
SELECT COUNT(DISTINCT ExpenseTypeId) AS GiderTuru,SUM(TotalAmount) AS GiderToplami FROM dbo.vw_ExpenseCategorySummary;
SELECT COUNT(*) AS AcikTalep,SUM(CONVERT(int,IsOverdue)) AS GecikenTalep FROM dbo.vw_OpenAndOverdueMaintenance;
