-- Phase 6 web uzantılarını yerel proje veritabanına ekler.
:On Error exit
IF DB_NAME() NOT IN (N'SmartResidenceDB',N'SmartResidenceDB_Phase3Test',N'SmartResidenceDB_Phase6Regression')
   AND DB_NAME() NOT LIKE N'SmartResidenceDB[_]Isolated[_]%'
    THROW 53000,N'Phase 6 işlemi için yerel proje veya test veritabanını seçin.',1;
IF DATABASE_PRINCIPAL_ID(N'SmartResidenceWeb') IS NULL
    THROW 53011,N'Önce yerel web rolünü hazırlayın.',1;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;
GO
:r database/procedures/06-receipts.sql
:r database/procedures/13-site-settings.sql
:r database/procedures/07-documents.sql
:r database/procedures/08-contracts.sql
:r database/procedures/09-maintenance-photos.sql
:r database/procedures/10-staff.sql
:r database/procedures/11-notifications.sql
:r database/procedures/12-users.sql
:r database/procedures/14-audit.sql
GRANT EXECUTE ON OBJECT::dbo.usp_WebPaymentReceipt TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebPaymentReceipt TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebDocuments TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebWriteDocument TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebDocuments TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebWriteDocument TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebContracts TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebWriteContract TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebContracts TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebWriteContract TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebMaintenancePhotos TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebAddMaintenancePhoto TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebMaintenancePhotos TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebAddMaintenancePhoto TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebStaff TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveStaff TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebStaff TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveStaff TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebNotificationSites TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebNotifications TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebReadNotification TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebNotificationSites TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebNotifications TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebReadNotification TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSessionLogin TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSessionIdentity TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebResidentAccounts TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveResidentAccount TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebChangeOwnPassword TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSessionLogin TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSessionIdentity TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebResidentAccounts TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveResidentAccount TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebChangeOwnPassword TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSiteSettings TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveSiteSettings TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSiteSettings TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebSaveSiteSettings TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebAuditLog TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebRecordAuditedExpense TO SmartResidenceWeb;
GRANT EXECUTE ON OBJECT::dbo.usp_WebAuditLog TO SmartResidenceApp;
GRANT EXECUTE ON OBJECT::dbo.usp_WebRecordAuditedExpense TO SmartResidenceApp;
COMMIT TRANSACTION;
GO
