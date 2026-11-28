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

DECLARE @Op uniqueidentifier=NEWID(),@NewId int;
DECLARE @Debt decimal(19,2)=(SELECT OutstandingDebt FROM dbo.fn_GetUnitOutstandingDebt(@Unit2,@Today));
DECLARE @TooMuch decimal(19,2)=@Debt+0.01;
BEGIN TRY
    EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@Unit2,0,'Cash',@Op;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52007 THROW;
    PRINT N'PASS: K4 sıfır ödeme (52007).';
END CATCH;
BEGIN TRY
    EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@Unit2,-1,'Cash',@Op;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52007 THROW;
    PRINT N'PASS: K4 negatif ödeme (52007).';
END CATCH;
BEGIN TRY
    EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@Unit2,@TooMuch,'Cash',@Op;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52010 THROW;
    PRINT N'PASS: K4 borcu aşan ödeme (52010).';
END CATCH;
BEGIN TRY
    EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@Inactive,1,'Cash',@Op;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52010 THROW;
    PRINT N'PASS: K4 borçsuz birim (52010).';
END CATCH;
BEGIN TRANSACTION;
EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@Unit2,1,'Cash',@Op,@NewId OUTPUT;
IF NOT ((SELECT OutstandingDebt FROM dbo.fn_GetUnitOutstandingDebt(@Unit2,@Today))=@Debt-1) THROW 52502,N'K4 kısmi ödeme beklentisi sağlanmadı.',1;
PRINT N'PASS: K4 kısmi ödeme.';
DECLARE @Rest decimal(19,2)=@Debt-1;
SET @Op=NEWID();
EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@Unit2,@Rest,'Cash',@Op;
IF NOT ((SELECT OutstandingDebt FROM dbo.fn_GetUnitOutstandingDebt(@Unit2,@Today))=0) THROW 52502,N'K4 tam ödeme beklentisi sağlanmadı.',1;
PRINT N'PASS: K4 tam ödeme.';
ROLLBACK;
