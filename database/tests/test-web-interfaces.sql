-- Web SQL sözleşmeleri ve yetki denetimi, yalnızca sentetik test veritabanında.
IF DB_NAME()<>N'SmartResidenceDB_Phase3Test' THROW 53100,N'Test kopyası gerekir.',1;
SET NOCOUNT ON;
DECLARE @Admin int=(SELECT UserId FROM dbo.Users WHERE Username=N'ornek-yonetici-01');
DECLARE @Resident int=(SELECT UserId FROM dbo.Users WHERE Username=N'ornek-sakin-01-1');
DECLARE @Site int=(SELECT SiteId FROM dbo.Sites WHERE Code=N'DEMO-01');
DECLARE @ForeignSite int=(SELECT SiteId FROM dbo.Sites WHERE Code=N'DEMO-02');
DECLARE @Unit int=(SELECT UnitId FROM dbo.Units WHERE SiteId=@Site AND UnitNumber=N'1');
DECLARE @ForeignUnit int=(SELECT UnitId FROM dbo.Units WHERE SiteId=@ForeignSite AND UnitNumber=N'1');
DECLARE @Sites TABLE (SiteId int,Name nvarchar(160),IsActive bit);
INSERT @Sites EXEC dbo.usp_WebAdminSites @Admin;
IF NOT EXISTS(SELECT 1 FROM @Sites WHERE SiteId=@Site) OR EXISTS(SELECT 1 FROM @Sites WHERE SiteId=@ForeignSite)
    THROW 53101,N'Site listesi yetki sınırını aştı.',1;
PRINT N'PASS: Yönetici site listesi kapsamı.';

BEGIN TRY
    EXEC dbo.usp_WebAdminOptions @Admin,@ForeignSite;
    THROW 53102,N'Yabancı site verisi döndü.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52001 THROW;
    PRINT N'PASS: Yetkisiz yönetici okuması reddedildi.';
END CATCH;

BEGIN TRY
    EXEC dbo.usp_WebResidentRead @Resident,@ForeignUnit;
    THROW 53103,N'Yabancı bölüm verisi döndü.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52021 THROW;
    PRINT N'PASS: Yetkisiz bölüm okuması reddedildi.';
END CATCH;

BEGIN TRY
    EXEC dbo.usp_WebSaveDefinition @Admin,@ForeignSite,'Block','Save',@Name=N'Kurallara aykırı';
    THROW 53104,N'Yabancı siteye yazıldı.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>52001 THROW;
    PRINT N'PASS: Yetkisiz site yazımı reddedildi.';
END CATCH;

BEGIN TRANSACTION;
CREATE USER Phase4PermissionTest WITHOUT LOGIN;
ALTER ROLE SmartResidenceApp ADD MEMBER Phase4PermissionTest;
EXECUTE AS USER=N'Phase4PermissionTest';
BEGIN TRY
    SELECT TOP(0) UserId FROM dbo.Users;
    THROW 53105,N'Uygulama bağlantısı tabloyu doğrudan okuyabildi.',1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER()<>229 BEGIN REVERT; THROW; END;
    PRINT N'PASS: Uygulama rolü doğrudan kullanıcı tablosunu okuyamıyor.';
END CATCH;
EXEC dbo.usp_WebSaveDefinition @Admin,@Site,'Block','Save',@Name=N'Geçici web SQL test bloğu';
REVERT;
IF (SELECT COUNT(*) FROM dbo.Blocks WHERE SiteId=@Site AND Name=N'Geçici web SQL test bloğu')<>1
    THROW 53106,N'Yetkili yazım sonucu bulunamadı.',1;
PRINT N'PASS: Yetkili prosedür yazımı gerçekleşti.';
ROLLBACK;

EXEC dbo.usp_WebResidentRead @Resident,@Unit;
PRINT N'PASS: Geçerli ikamet için okuma sözleşmesi çalıştı.';
