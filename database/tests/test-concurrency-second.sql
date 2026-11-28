IF DB_NAME()<>N'SmartResidenceDB_Phase3Test' THROW 52500,N'Test kopyası gerekir.',1;
SET NOCOUNT ON;
DECLARE @Site int=(SELECT SiteId FROM dbo.Sites WHERE Code=N'DEMO-02');
DECLARE @Unit int=(SELECT UnitId FROM dbo.Units WHERE SiteId=@Site AND UnitNumber=N'4');
DECLARE @Actor int=(SELECT UserId FROM dbo.Users WHERE Username=N'ornek-yonetici-02');
DECLARE @Amount decimal(19,2)=CONVERT(decimal(19,2),'$(RaceAmount)');
-- İkinci oturum, ilk ödemenin ardından kalan borcu yeniden doğrular.
DECLARE @Started datetime2(3)=SYSUTCDATETIME();
BEGIN TRY
    EXEC dbo.usp_RecordPaymentAndAllocate @Actor,@Unit,@Amount,'Cash','$(SecondOperation)';
    THROW 52700,N'Birleşik ödemeler borcu aştı.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52010 THROW;
    IF DATEDIFF(millisecond,@Started,SYSUTCDATETIME())<1000
        THROW 52701,N'İkinci oturumun kilitte beklediği gösterilemedi.',1;
    PRINT N'PASS: İkinci SQL oturumu kilitte bekledi ve borç sınırında reddedildi.';
END CATCH;
IF (SELECT COUNT(*) FROM dbo.Payments WHERE OperationId IN ('$(FirstOperation)','$(SecondOperation)'))<>1
   OR (SELECT SUM(a.PrincipalAmount+a.LateFeeAmount) FROM dbo.PaymentAllocations a
       JOIN dbo.Payments p ON p.PaymentId=a.PaymentId WHERE p.OperationId='$(FirstOperation)')<>@Amount
    THROW 52702,N'Eşzamanlı ödeme kayıtları veya dağıtım toplamı tutarsız.',1;
PRINT N'PASS: Eşzamanlı işlemde tek ödeme ve dengeli dağıtım.';
