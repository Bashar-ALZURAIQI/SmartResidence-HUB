-- Bu rol yalnızca güvenilir web sunucusu bağlantısına verilir.
IF DATABASE_PRINCIPAL_ID(N'SmartResidenceApp') IS NULL CREATE ROLE SmartResidenceApp AUTHORIZATION dbo;
DENY SELECT,INSERT,UPDATE,DELETE ON SCHEMA::dbo TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_GenerateMonthlyDues TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_RecordPaymentAndAllocate TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_RefreshOverdueAlerts TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_CreateMaintenanceRequest TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_UpdateMaintenanceRequest TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_AssignResidentToUnit TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_RecordExpense TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_GetSiteReport TO SmartResidenceApp;
GO
