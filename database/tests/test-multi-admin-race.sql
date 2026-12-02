-- Aynı kullanıcı adıyla eşzamanlı iki yönetici oluşturma denemesinin ilk ayağı.
-- Uygulama kilidi ve benzersiz kullanıcı adı kuralı yarışı serileştirmelidir.
IF DB_NAME() NOT LIKE N'SmartResidenceDB[_]Isolated[_]%' AND DB_NAME()<>N'SmartResidenceDB_Phase3Test'
    THROW 52500,N'Yönetici yarış testi yalnızca sentetik kopyada çalıştırılabilir.',1;
SET NOCOUNT ON;
DECLARE @Delay nvarchar(8)=N'00:00:'+RIGHT(N'0'+N'$(Seconds)',2);
WAITFOR DELAY @Delay;
DECLARE @Site int=CONVERT(int,N'$(Site)');
DECLARE @Actor int=CONVERT(int,N'$(Actor)');
DECLARE @Name nvarchar(100)=N'$(Username)';
DECLARE @Hash nvarchar(512)=REPLICATE(N'A',64);
DECLARE @SiteText nvarchar(20)=CONVERT(nvarchar(20),@Site);
EXEC dbo.usp_WebSaveAdministrator @Actor,NULL,@Name,1,@Hash,@SiteText;
