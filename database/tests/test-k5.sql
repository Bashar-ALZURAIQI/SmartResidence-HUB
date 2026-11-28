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

DECLARE @Old int=(SELECT TOP(1) AccrualId FROM dbo.fn_GetAccrualBalances(@Unit2,@Today) WHERE PrincipalDue+LateFeeDue>0 ORDER BY BillingPeriod,AccrualId);
DECLARE @OldDebt decimal(19,2),@OldLate decimal(19,2);
SELECT @OldDebt=PrincipalDue+LateFeeDue,@OldLate=LateFeeDue FROM dbo.fn_GetAccrualBalances(@Unit2,@Today) WHERE AccrualId=@Old;
DECLARE @Amount decimal(19,2)=@OldDebt+1,@Op uniqueidentifier=NEWID(),@Payment int,@Retry int;
BEGIN TRANSACTION;
EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@Unit2,@Amount,'Transfer',@Op,@Payment OUTPUT;
EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@Unit2,@Amount,'Transfer',@Op,@Retry OUTPUT;
IF NOT (@Retry=@Payment AND (SELECT COUNT(*) FROM dbo.PaymentAllocations WHERE PaymentId=@Payment)=2 AND (SELECT LateFeeAmount FROM dbo.PaymentAllocations WHERE PaymentId=@Payment AND AccrualId=@Old)=@OldLate AND (SELECT SUM(PrincipalAmount+LateFeeAmount) FROM dbo.PaymentAllocations WHERE PaymentId=@Payment)=@Amount AND (SELECT ClosedOn FROM dbo.DuesAccruals WHERE AccrualId=@Old)=@Today) THROW 52502,N'K5 en eski borç, gecikme önceliği, çoklu dağıtım ve eşit tutar beklentisi sağlanmadı.',1;
PRINT N'PASS: K5 en eski borç, gecikme önceliği, çoklu dağıtım ve eşit tutar.';
ROLLBACK;
DECLARE @SingleOp uniqueidentifier=NEWID();
BEGIN TRANSACTION;
EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@Unit2,1,'Cash',@SingleOp,@Payment OUTPUT;
IF NOT ((SELECT COUNT(*) FROM dbo.PaymentAllocations WHERE PaymentId=@Payment AND AccrualId=@Old AND PrincipalAmount=0 AND LateFeeAmount=1)=1) THROW 52502,N'K5 tek tahakkuk ve gecikme önce beklentisi sağlanmadı.',1;
PRINT N'PASS: K5 tek tahakkuk ve gecikme önce.';
ROLLBACK;
DECLARE @OtherAccrual int=(SELECT MIN(AccrualId) FROM dbo.DuesAccruals WHERE UnitId=@Unit3);
DECLARE @ExistingPayment int=(SELECT MIN(PaymentId) FROM dbo.Payments WHERE UnitId=@Unit2);
BEGIN TRY
    INSERT dbo.PaymentAllocations(PaymentId,AccrualId,UnitId,PrincipalAmount) VALUES(@ExistingPayment,@OtherAccrual,@Unit2,1);
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>547 THROW;
    PRINT N'PASS: K5 çapraz birim dağıtımı (547).';
END CATCH;
-- Test kopyasına özel hata, ödeme başlığı yazıldıktan sonra dağıtım INSERT'inde tetiklenir.
EXEC(N'CREATE OR ALTER TRIGGER dbo.trg_Phase3TestForcedFailure ON dbo.PaymentAllocations AFTER INSERT AS THROW 52505,N''Yapay dağıtım hatası.'',1;');
SET @Op=NEWID();
BEGIN TRY
    BEGIN TRY
    EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@Unit2,1,'Cash',@Op;
    THROW 52501,N'Beklenen ret gerçekleşmedi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52505 THROW;
    PRINT N'PASS: K5 dağıtım ortasında yapay hata (52505).';
END CATCH;
    DROP TRIGGER dbo.trg_Phase3TestForcedFailure;
END TRY
BEGIN CATCH
    IF OBJECT_ID(N'dbo.trg_Phase3TestForcedFailure',N'TR') IS NOT NULL DROP TRIGGER dbo.trg_Phase3TestForcedFailure;
    THROW;
END CATCH;
IF NOT (NOT EXISTS(SELECT 1 FROM dbo.Payments WHERE OperationId=@Op) AND @@TRANCOUNT=0) THROW 52502,N'K5 yapay hata sonrası ödeme ve dağıtım geri alındı beklentisi sağlanmadı.',1;
PRINT N'PASS: K5 yapay hata sonrası ödeme ve dağıtım geri alındı.';
