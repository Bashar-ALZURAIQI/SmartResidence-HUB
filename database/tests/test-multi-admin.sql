-- Çoklu yönetici yetki, yalıtım ve son yönetici kurallarını sınar.
-- Yalnızca yalıtılmış sentetik kopyada çalıştırılır; üretim veritabanında çalıştırılmaz.
SET NOCOUNT ON;
IF DB_NAME() NOT LIKE N'SmartResidenceDB[_]Isolated[_]%'
    THROW 52200,N'Çoklu yönetici testleri yalnızca yalıtılmış kopyada çalıştırılabilir.',1;

DECLARE @Nur int=(SELECT SiteId FROM dbo.Sites WHERE Code=N'NUR-01');
DECLARE @Selam int=(SELECT SiteId FROM dbo.Sites WHERE Code=N'SELAM-01');
DECLARE @Nur1 int=(SELECT UserId FROM dbo.Users WHERE Username=N'nur-yonetici-01');
DECLARE @Nur2 int=(SELECT UserId FROM dbo.Users WHERE Username=N'nur-yonetici-02');
DECLARE @Selam1 int=(SELECT UserId FROM dbo.Users WHERE Username=N'selam-yonetici-01');
DECLARE @Selam2 int=(SELECT UserId FROM dbo.Users WHERE Username=N'selam-yonetici-02');
IF @Nur IS NULL OR @Selam IS NULL OR @Nur1 IS NULL OR @Nur2 IS NULL OR @Selam1 IS NULL OR @Selam2 IS NULL
    THROW 52201,N'Çoklu yönetici sentetik verisi eksik.',1;

DECLARE @Passed int=0;
DECLARE @TestUser int;
DECLARE @HashA nvarchar(512)=REPLICATE(N'A',64), @HashB nvarchar(512)=REPLICATE(N'B',64);
DECLARE @NurText nvarchar(20)=CONVERT(nvarchar(20),@Nur), @SelamText nvarchar(20)=CONVERT(nvarchar(20),@Selam);

-- 1. Aktör yalnızca kendi sitesinin yönetici listesini sorgulayabilir.
BEGIN TRY
    EXEC dbo.usp_WebAdministrators @Nur1,@Selam,NULL,NULL,1;
    THROW 52210,N'Başka sitenin yönetici listesi engellenmedi.',1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>52001 THROW;
    SET @Passed+=1;
END CATCH

-- 2. Başka sitenin yöneticisi kimlik değişikliği için hedef alınamaz.
BEGIN TRY
    EXEC dbo.usp_WebSaveAdministrator @Nur1,@Selam1,N'selam-yonetici-01',1,NULL,NULL;
    THROW 52211,N'Site dışı yönetici güncellemesi engellenmedi.',1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>52001 THROW;
    SET @Passed+=1;
END CATCH

-- 3. Aktör yetkili olmadığı siteye yeni yönetici atayamaz.
BEGIN TRY
    EXEC dbo.usp_WebSaveAdministrator @Nur1,NULL,N'test-yetkisiz-01',1,@HashA,@SelamText;
    THROW 52212,N'Yetki yükseltme denemesi engellenmedi.',1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>52001 THROW;
    SET @Passed+=1;
END CATCH

-- 4. Aktör kendi hesabını bu ekrandan değiştiremez.
BEGIN TRY
    EXEC dbo.usp_WebSaveAdministrator @Nur1,@Nur1,N'nur-yonetici-01',1,NULL,NULL;
    THROW 52213,N'Kendi hesabını değiştirme engellenmedi.',1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>52001 THROW;
    SET @Passed+=1;
END CATCH

-- 5. Kendi sitesinde yeni yönetici oluşturma başarılı ve sakin hesabına bağlanmaz.
EXEC dbo.usp_WebSaveAdministrator @Nur1,NULL,N'test-yonetici-01',1,@HashA,@NurText;
SET @TestUser=(SELECT UserId FROM dbo.Users WHERE Username=N'test-yonetici-01');
IF @TestUser IS NULL OR EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@TestUser AND ResidentId IS NOT NULL)
    THROW 52214,N'Yönetici hesabı oluşturulamadı veya sakin hesabına bağlandı.',1;
IF NOT EXISTS (SELECT 1 FROM dbo.UserRoles WHERE UserId=@TestUser AND SiteId=@Nur AND RoleId=(SELECT RoleId FROM dbo.Roles WHERE Code=N'SiteAdministrator'))
    THROW 52215,N'Yönetici site yetkisi atanmadı.',1;
SET @Passed+=1;

-- 6. Aynı kullanıcı adı ikinci kez oluşturulamaz.
BEGIN TRY
    EXEC dbo.usp_WebSaveAdministrator @Nur1,NULL,N'test-yonetici-01',1,@HashB,@NurText;
    THROW 52216,N'Yinelenen kullanıcı adı engellenmedi.',1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>53043 THROW;
    SET @Passed+=1;
END CATCH

-- 7. Yetkili olunmayan siteye tek site yetkisi eklenemez.
BEGIN TRY
    EXEC dbo.usp_WebSetAdministratorSite @Nur1,@TestUser,@Selam,1;
    THROW 52217,N'Başka siteye yetki ekleme engellenmedi.',1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>52001 THROW;
    SET @Passed+=1;
END CATCH

-- 8. Zaten var olan site yetkisi yeniden eklenemez.
BEGIN TRY
    EXEC dbo.usp_WebSetAdministratorSite @Nur1,@TestUser,@Nur,1;
    THROW 52218,N'Yinelenen site yetkisi engellenmedi.',1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>53001 THROW;
    SET @Passed+=1;
END CATCH

-- 9. Hesabın son site yetkisi kaldırılamaz.
BEGIN TRY
    EXEC dbo.usp_WebSetAdministratorSite @Nur1,@TestUser,@Nur,0;
    THROW 52219,N'Son site yetkisi kaldırma engellenmedi.',1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>52002 THROW;
    SET @Passed+=1;
END CATCH

-- 10. Kendi site yetkisini kaldırma engellenir.
BEGIN TRY
    EXEC dbo.usp_WebSetAdministratorSite @Nur1,@Nur1,@Nur,0;
    THROW 52220,N'Kendi site yetkisini kaldırma engellenmedi.',1;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER()<>52001 THROW;
    SET @Passed+=1;
END CATCH

-- 11. İkinci yönetici pasife alınabilir ve güvenlik damgası yenilenir.
DECLARE @StampBefore uniqueidentifier=(SELECT SecurityStamp FROM dbo.Users WHERE UserId=@Nur2);
EXEC dbo.usp_WebSaveAdministrator @Nur1,@Nur2,N'nur-yonetici-02',0,NULL,NULL;
IF EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@Nur2 AND IsActive=1)
    THROW 52221,N'Yönetici pasife alınamadı.',1;
IF (SELECT SecurityStamp FROM dbo.Users WHERE UserId=@Nur2)=@StampBefore
    THROW 52222,N'Pasife alma eski oturumu sonlandırmadı.',1;
SET @Passed+=1;
EXEC dbo.usp_WebSaveAdministrator @Nur1,@Nur2,N'nur-yonetici-02',1,NULL,NULL;

-- 12. Site yetkisi değişikliği hesabın güvenlik damgasını yeniler.
INSERT dbo.UserRoles(UserId,SiteId,RoleId)
SELECT @TestUser,@Selam,RoleId FROM dbo.Roles WHERE Code=N'SiteAdministrator';
DECLARE @StampGrant uniqueidentifier=(SELECT SecurityStamp FROM dbo.Users WHERE UserId=@TestUser);
EXEC dbo.usp_WebSetAdministratorSite @Nur1,@TestUser,@Nur,0;
IF (SELECT SecurityStamp FROM dbo.Users WHERE UserId=@TestUser)=@StampGrant
    THROW 52223,N'Site yetkisi değişikliği eski oturumu sonlandırmadı.',1;
SET @Passed+=1;

-- 13. Uygulama rolü doğrudan tablo okuma yetkisine sahip değildir.
IF NOT EXISTS (SELECT 1 FROM sys.database_permissions pe
    JOIN sys.database_principals pr ON pr.principal_id=pe.grantee_principal_id
    WHERE pr.name=N'SmartResidenceWeb' AND pe.state=N'D' AND pe.permission_name=N'SELECT')
    THROW 52224,N'Uygulama rolü tablo okuma denetimi eksik.',1;
SET @Passed+=1;

-- Test kayıtlarını temizle.
DELETE dbo.AuditLogs WHERE EntityType=N'Administrator' AND EntityId=@TestUser;
DELETE dbo.UserRoles WHERE UserId=@TestUser;
DELETE dbo.Users WHERE UserId=@TestUser;
SELECT @Passed AS [Geçen test];
