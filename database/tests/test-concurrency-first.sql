IF DB_NAME()<>N'SmartResidenceDB_Phase3Test' THROW 52500,N'Test kopyası gerekir.',1;
SET NOCOUNT ON;
DECLARE @Site int=(SELECT SiteId FROM dbo.Sites WHERE Code=N'DEMO-02');
DECLARE @Unit int=(SELECT UnitId FROM dbo.Units WHERE SiteId=@Site AND UnitNumber=N'4');
DECLARE @Actor int=(SELECT UserId FROM dbo.Users WHERE Username=N'ornek-yonetici-02');
DECLARE @Amount decimal(19,2)=CONVERT(decimal(19,2),'$(RaceAmount)');
-- İlk oturum başlık ve dağıtımı yazar, ikinci oturumun kilitte beklemesi için transaction açık kalır.
BEGIN TRANSACTION;
EXEC dbo.usp_RecordPaymentAndAllocate @Actor,@Unit,@Amount,'Cash','$(FirstOperation)';
WAITFOR DELAY '00:00:09';
COMMIT;
PRINT N'PASS: Birinci SQL oturumu işlemi tamamladı.';
