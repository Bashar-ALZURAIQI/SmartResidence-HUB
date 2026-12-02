-- Yönetici hesabı ve site yetkisi uzantısını yerel proje veritabanına uygular.
:On Error exit
IF DB_NAME() NOT IN (N'SmartResidenceDB',N'SmartResidenceDB_Phase3Test',N'SmartResidenceDB_Phase6Regression')
   AND DB_NAME() NOT LIKE N'SmartResidenceDB[_]Isolated[_]%'
    THROW 53000,N'Yönetici yönetimi için yerel proje veya test veritabanını seçin.',1;
IF OBJECT_ID(N'dbo.Users',N'U') IS NULL OR OBJECT_ID(N'dbo.UserRoles',N'U') IS NULL
    THROW 53000,N'Yönetici yönetimi için önce temel şema kurulmalıdır.',1;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;
GO
:r database/procedures/15-administrators.sql
GRANT EXECUTE ON OBJECT::dbo.usp_WebAdministrators TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveAdministrator TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSetAdministratorSite TO SmartResidenceApp;
-- Uygulama rolü yerel hazırlıkta oluşturulur; yoksa sonraki hazırlık adımı izinleri verir.
IF DATABASE_PRINCIPAL_ID(N'SmartResidenceWeb') IS NOT NULL
BEGIN
    GRANT EXECUTE ON OBJECT::dbo.usp_WebAdministrators TO SmartResidenceWeb;
    GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveAdministrator TO SmartResidenceWeb;
    GRANT EXECUTE ON OBJECT::dbo.usp_WebSetAdministratorSite TO SmartResidenceWeb;
END;
COMMIT TRANSACTION;
GO
