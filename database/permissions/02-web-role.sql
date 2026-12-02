-- Windows hizmet hesabı için veritabanı rolü veya yerel geliştirme uygulama rolü kullanılır.
CREATE OR ALTER PROCEDURE dbo.usp_SetupWebApplicationRole @Secret nvarchar(128)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(IS_ROLEMEMBER(N'db_owner'),0)<>1 OR @Secret IS NULL OR LEN(@Secret)<32
        THROW 53011,N'Yerel rol kurulumu için veritabanı sahibi ve güçlü sır gerekir.',1;
    DECLARE @Quoted nvarchar(258)=QUOTENAME(@Secret,'''');
    DECLARE @Statement nvarchar(400)=
        CASE WHEN DATABASE_PRINCIPAL_ID(N'SmartResidenceWeb') IS NULL THEN N'CREATE' ELSE N'ALTER' END
        + N' APPLICATION ROLE SmartResidenceWeb WITH PASSWORD = '+@Quoted;
    EXEC sys.sp_executesql @Statement;
    EXEC(N'
        DENY SELECT,INSERT,UPDATE,DELETE ON SCHEMA::dbo TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebLogin TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebIdentity TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebAdminSites TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebAlertSites TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebAdminOptions TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebAdminRead TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebDashboard TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebDashboardAnalytics TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebResidentRead TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveDefinition TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveResident TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebEditRelation TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_WebGenerateDues TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_RecordPaymentAndAllocate TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_RefreshOverdueAlerts TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_CreateMaintenanceRequest TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_UpdateMaintenanceRequest TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_RecordExpense TO SmartResidenceWeb;
        GRANT EXECUTE ON OBJECT::dbo.usp_GetSiteReport TO SmartResidenceWeb;');
    -- Yönetici yönetimi nesneleri sonraki geçişte eklenebilir; izin yalnızca nesne varsa verilir.
    IF OBJECT_ID(N'dbo.usp_WebAdministrators',N'P') IS NOT NULL
        EXEC(N'GRANT EXECUTE ON OBJECT::dbo.usp_WebAdministrators TO SmartResidenceWeb;');
    IF OBJECT_ID(N'dbo.usp_WebSaveAdministrator',N'P') IS NOT NULL
        EXEC(N'GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveAdministrator TO SmartResidenceWeb;');
    IF OBJECT_ID(N'dbo.usp_WebSetAdministratorSite',N'P') IS NOT NULL
        EXEC(N'GRANT EXECUTE ON OBJECT::dbo.usp_WebSetAdministratorSite TO SmartResidenceWeb;');
END;
GO
GRANT EXECUTE ON OBJECT::dbo.usp_WebLogin TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebIdentity TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebAdminSites TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebAlertSites TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebAdminOptions TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebAdminRead TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebDashboard TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebDashboardAnalytics TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebResidentRead TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveDefinition TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveResident TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebEditRelation TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebGenerateDues TO SmartResidenceApp;
GO
