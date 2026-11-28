-- Bağımsız şema testi. Test satırları transaction sonunda geri alınır.
IF DB_NAME() <> N'SmartResidenceDB'
    THROW 51100, N'Test yalnızca SmartResidenceDB üzerinde çalışır.', 1;
SET NOCOUNT ON;
SET XACT_ABORT OFF;

DECLARE @Objects TABLE (TableName sysname, ObjectName sysname, Kind varchar(2));
INSERT @Objects VALUES
    ('Sites', 'PK_Sites', 'PK'),
    ('Sites', 'DF_Sites_IsActive', 'D'),
    ('Sites', 'UQ_Sites_Code', 'UQ'),
    ('Blocks', 'PK_Blocks', 'PK'),
    ('Blocks', 'DF_Blocks_IsActive', 'D'),
    ('Blocks', 'FK_Blocks_Sites_SiteId', 'F'),
    ('Blocks', 'UQ_Blocks_SiteId_Name', 'UQ'),
    ('Blocks', 'UQ_Blocks_SiteId_BlockId', 'UQ'),
    ('UnitTypes', 'PK_UnitTypes', 'PK'),
    ('UnitTypes', 'UQ_UnitTypes_Name', 'UQ'),
    ('Units', 'PK_Units', 'PK'),
    ('Units', 'DF_Units_IsActive', 'D'),
    ('Units', 'FK_Units_Blocks_SiteId_BlockId', 'F'),
    ('Units', 'FK_Units_UnitTypes_UnitTypeId', 'F'),
    ('Units', 'UQ_Units_BlockId_UnitNumber', 'UQ'),
    ('Units', 'UQ_Units_SiteId_UnitId', 'UQ'),
    ('Units', 'CK_Units_Area', 'C'),
    ('Units', 'IX_Units_SiteId_UnitTypeId_IsActive', 'IX'),
    ('Residents', 'PK_Residents', 'PK'),
    ('UnitResidents', 'PK_UnitResidents', 'PK'),
    ('UnitResidents', 'FK_UnitResidents_Units_UnitId', 'F'),
    ('UnitResidents', 'FK_UnitResidents_Residents_ResidentId', 'F'),
    ('UnitResidents', 'UQ_UnitResidents_UnitId_ResidentId_RelationshipType_StartDate', 'UQ'),
    ('UnitResidents', 'CK_UnitResidents_Type', 'C'),
    ('UnitResidents', 'CK_UnitResidents_Dates', 'C'),
    ('UnitResidents', 'IX_UnitResidents_ResidentId_StartDate_EndDate_UnitId', 'IX'),
    ('Users', 'PK_Users', 'PK'),
    ('Users', 'DF_Users_IsActive', 'D'),
    ('Users', 'FK_Users_Residents_ResidentId', 'F'),
    ('Users', 'UQ_Users_Username', 'UQ'),
    ('Users', 'IX_Users_ResidentId', 'IX'),
    ('Roles', 'PK_Roles', 'PK'),
    ('Roles', 'UQ_Roles_Code', 'UQ'),
    ('UserRoles', 'PK_UserRoles', 'PK'),
    ('UserRoles', 'FK_UserRoles_Users_UserId', 'F'),
    ('UserRoles', 'FK_UserRoles_Sites_SiteId', 'F'),
    ('UserRoles', 'FK_UserRoles_Roles_RoleId', 'F'),
    ('UserRoles', 'IX_UserRoles_SiteId_RoleId_UserId', 'IX'),
    ('DuesTariffs', 'PK_DuesTariffs', 'PK'),
    ('DuesTariffs', 'FK_DuesTariffs_Sites_SiteId', 'F'),
    ('DuesTariffs', 'FK_DuesTariffs_UnitTypes_UnitTypeId', 'F'),
    ('DuesTariffs', 'UQ_DuesTariffs_SiteId_UnitTypeId_TariffYear', 'UQ'),
    ('DuesTariffs', 'UQ_DuesTariffs_SiteId_TariffId', 'UQ'),
    ('DuesTariffs', 'CK_DuesTariffs_Terms', 'C'),
    ('DuesAccruals', 'PK_DuesAccruals', 'PK'),
    ('DuesAccruals', 'FK_DuesAccruals_Units_SiteId_UnitId', 'F'),
    ('DuesAccruals', 'FK_DuesAccruals_DuesTariffs_SiteId_TariffId', 'F'),
    ('DuesAccruals', 'UQ_DuesAccruals_UnitId_BillingPeriod', 'UQ'),
    ('DuesAccruals', 'UQ_DuesAccruals_UnitId_AccrualId', 'UQ'),
    ('DuesAccruals', 'CK_DuesAccruals_Terms', 'C'),
    ('DuesAccruals', 'CK_DuesAccruals_Closure', 'C'),
    ('DuesAccruals', 'IX_DuesAccruals_UnitId_DueDate', 'IX'),
    ('Payments', 'PK_Payments', 'PK'),
    ('Payments', 'FK_Payments_Units_UnitId', 'F'),
    ('Payments', 'FK_Payments_Users_RecordedByUserId', 'F'),
    ('Payments', 'UQ_Payments_UnitId_PaymentId', 'UQ'),
    ('Payments', 'UQ_Payments_OperationId', 'UQ'),
    ('Payments', 'CK_Payments_Amount', 'C'),
    ('Payments', 'IX_Payments_UnitId_PaymentDate', 'IX'),
    ('PaymentAllocations', 'PK_PaymentAllocations', 'PK'),
    ('PaymentAllocations', 'DF_PaymentAllocations_PrincipalAmount', 'D'),
    ('PaymentAllocations', 'DF_PaymentAllocations_LateFeeAmount', 'D'),
    ('PaymentAllocations', 'FK_PaymentAllocations_Payments_UnitId_PaymentId', 'F'),
    ('PaymentAllocations', 'FK_PaymentAllocations_DuesAccruals_UnitId_AccrualId', 'F'),
    ('PaymentAllocations', 'CK_PaymentAllocations_Amount', 'C'),
    ('PaymentAllocations', 'IX_PaymentAllocations_AccrualId_PaymentId', 'IX'),
    ('ExpenseTypes', 'PK_ExpenseTypes', 'PK'),
    ('ExpenseTypes', 'UQ_ExpenseTypes_Name', 'UQ'),
    ('Accounts', 'PK_Accounts', 'PK'),
    ('Accounts', 'DF_Accounts_IsActive', 'D'),
    ('Accounts', 'FK_Accounts_Sites_SiteId', 'F'),
    ('Accounts', 'UQ_Accounts_SiteId_Name', 'UQ'),
    ('Expenses', 'PK_Expenses', 'PK'),
    ('Expenses', 'FK_Expenses_Accounts_AccountId', 'F'),
    ('Expenses', 'FK_Expenses_ExpenseTypes_ExpenseTypeId', 'F'),
    ('Expenses', 'CK_Expenses_Amount', 'C'),
    ('Expenses', 'IX_Expenses_AccountId_ExpenseDate', 'IX'),
    ('Expenses', 'IX_Expenses_ExpenseTypeId_ExpenseDate', 'IX'),
    ('MaintenanceCategories', 'PK_MaintenanceCategories', 'PK'),
    ('MaintenanceCategories', 'UQ_MaintenanceCategories_Name', 'UQ'),
    ('Staff', 'PK_Staff', 'PK'),
    ('Staff', 'DF_Staff_IsActive', 'D'),
    ('Staff', 'FK_Staff_Sites_SiteId', 'F'),
    ('Staff', 'UQ_Staff_SiteId_StaffId', 'UQ'),
    ('MaintenanceRequests', 'PK_MaintenanceRequests', 'PK'),
    ('MaintenanceRequests', 'DF_MaintenanceRequests_Priority', 'D'),
    ('MaintenanceRequests', 'DF_MaintenanceRequests_Status', 'D'),
    ('MaintenanceRequests', 'DF_MaintenanceRequests_OpenedAt', 'D'),
    ('MaintenanceRequests', 'FK_MaintenanceRequests_Units_SiteId_UnitId', 'F'),
    ('MaintenanceRequests', 'FK_MaintenanceRequests_MaintenanceCategories_CategoryId', 'F'),
    ('MaintenanceRequests', 'FK_MaintenanceRequests_Users_CreatedByUserId', 'F'),
    ('MaintenanceRequests', 'FK_MaintenanceRequests_Staff_SiteId_AssignedStaffId', 'F'),
    ('MaintenanceRequests', 'CK_MaintenanceRequests_Priority', 'C'),
    ('MaintenanceRequests', 'CK_MaintenanceRequests_Status', 'C'),
    ('MaintenanceRequests', 'IX_MaintenanceRequests_SiteId_Status_TargetDate', 'IX'),
    ('MaintenanceRequests', 'IX_MaintenanceRequests_UnitId_OpenedAt', 'IX'),
    ('MaintenanceStatusHistory', 'PK_MaintenanceStatusHistory', 'PK'),
    ('MaintenanceStatusHistory', 'DF_MaintenanceStatusHistory_ChangedAt', 'D'),
    ('MaintenanceStatusHistory', 'FK_MaintenanceStatusHistory_MaintenanceRequests_RequestId', 'F'),
    ('MaintenanceStatusHistory', 'FK_MaintenanceStatusHistory_Users_ChangedByUserId', 'F'),
    ('MaintenanceStatusHistory', 'CK_MaintenanceStatusHistory_Status', 'C'),
    ('MaintenanceStatusHistory', 'IX_MaintenanceStatusHistory_RequestId_ChangedAt', 'IX'),
    ('Settings', 'PK_Settings', 'PK'),
    ('Settings', 'DF_Settings_OverdueAlertThreshold', 'D'),
    ('Settings', 'FK_Settings_Sites_SiteId', 'F'),
    ('Settings', 'CK_Settings_Values', 'C'),
    ('Announcements', 'PK_Announcements', 'PK'),
    ('Announcements', 'DF_Announcements_PublishedAt', 'D'),
    ('Announcements', 'FK_Announcements_Sites_SiteId', 'F'),
    ('Announcements', 'FK_Announcements_Units_SiteId_UnitId', 'F'),
    ('Announcements', 'IX_Announcements_SiteId_PublishedAt', 'IX'),
    ('Alerts', 'PK_Alerts', 'PK'),
    ('Alerts', 'DF_Alerts_OpenedAt', 'D'),
    ('Alerts', 'FK_Alerts_Units_UnitId', 'F'),
    ('Alerts', 'CK_Alerts_Dates', 'C'),
    ('Alerts', 'IX_Alerts_UnitId_AlertType', 'IX'),
    ('AuditLogs', 'PK_AuditLogs', 'PK'),
    ('AuditLogs', 'DF_AuditLogs_OccurredAt', 'D'),
    ('AuditLogs', 'FK_AuditLogs_Sites_SiteId', 'F'),
    ('AuditLogs', 'FK_AuditLogs_Users_ActorUserId', 'F'),
    ('AuditLogs', 'IX_AuditLogs_SiteId_OccurredAt', 'IX');

DECLARE @Actual TABLE (TableName sysname, ObjectName sysname, Kind varchar(2));
INSERT @Actual
SELECT t.name, o.name, o.type
FROM sys.objects AS o
JOIN sys.tables AS t ON t.object_id = o.parent_object_id
WHERE t.schema_id = SCHEMA_ID(N'dbo') AND t.name <> N'sysdiagrams' AND o.type IN ('PK','F','D','C','UQ')
UNION ALL
SELECT t.name, i.name, 'IX'
FROM sys.indexes AS i JOIN sys.tables AS t ON t.object_id=i.object_id
WHERE t.schema_id=SCHEMA_ID(N'dbo') AND t.name <> N'sysdiagrams' AND i.index_id > 0
  AND i.is_primary_key=0 AND i.is_unique_constraint=0 AND i.is_disabled=0;
IF EXISTS (SELECT * FROM @Objects EXCEPT SELECT * FROM @Actual)
   OR EXISTS (SELECT * FROM @Actual EXCEPT SELECT * FROM @Objects)
    THROW 51101, N'Kısıt veya indeks listesi şemayla eşleşmiyor.', 1;

DECLARE @Columns TABLE (TableName sysname, ColumnName sysname, SqlType varchar(40), Nullable bit, IdentityColumn bit);
INSERT @Columns VALUES
    ('Sites', 'SiteId', 'int', 0, 1),
    ('Sites', 'Code', 'nvarchar(24)', 0, 0),
    ('Sites', 'Name', 'nvarchar(160)', 0, 0),
    ('Sites', 'IsActive', 'bit', 0, 0),
    ('Blocks', 'BlockId', 'int', 0, 1),
    ('Blocks', 'SiteId', 'int', 0, 0),
    ('Blocks', 'Name', 'nvarchar(80)', 0, 0),
    ('Blocks', 'IsActive', 'bit', 0, 0),
    ('UnitTypes', 'UnitTypeId', 'int', 0, 1),
    ('UnitTypes', 'Name', 'nvarchar(80)', 0, 0),
    ('Units', 'UnitId', 'int', 0, 1),
    ('Units', 'SiteId', 'int', 0, 0),
    ('Units', 'BlockId', 'int', 0, 0),
    ('Units', 'UnitTypeId', 'int', 0, 0),
    ('Units', 'UnitNumber', 'nvarchar(24)', 0, 0),
    ('Units', 'Floor', 'smallint', 0, 0),
    ('Units', 'GrossArea', 'decimal(9,2)', 0, 0),
    ('Units', 'IsActive', 'bit', 0, 0),
    ('Residents', 'ResidentId', 'int', 0, 1),
    ('Residents', 'FullName', 'nvarchar(160)', 0, 0),
    ('Residents', 'Phone', 'nvarchar(32)', 1, 0),
    ('Residents', 'Email', 'nvarchar(254)', 1, 0),
    ('UnitResidents', 'UnitResidentId', 'int', 0, 1),
    ('UnitResidents', 'UnitId', 'int', 0, 0),
    ('UnitResidents', 'ResidentId', 'int', 0, 0),
    ('UnitResidents', 'RelationshipType', 'varchar(6)', 0, 0),
    ('UnitResidents', 'StartDate', 'date', 0, 0),
    ('UnitResidents', 'EndDate', 'date', 1, 0),
    ('Users', 'UserId', 'int', 0, 1),
    ('Users', 'ResidentId', 'int', 1, 0),
    ('Users', 'Username', 'nvarchar(100)', 0, 0),
    ('Users', 'PasswordHash', 'nvarchar(512)', 0, 0),
    ('Users', 'IsActive', 'bit', 0, 0),
    ('Roles', 'RoleId', 'int', 0, 1),
    ('Roles', 'Code', 'varchar(32)', 0, 0),
    ('UserRoles', 'UserId', 'int', 0, 0),
    ('UserRoles', 'SiteId', 'int', 0, 0),
    ('UserRoles', 'RoleId', 'int', 0, 0),
    ('DuesTariffs', 'TariffId', 'int', 0, 1),
    ('DuesTariffs', 'SiteId', 'int', 0, 0),
    ('DuesTariffs', 'UnitTypeId', 'int', 0, 0),
    ('DuesTariffs', 'TariffYear', 'smallint', 0, 0),
    ('DuesTariffs', 'MonthlyAmount', 'decimal(19,2)', 0, 0),
    ('DuesTariffs', 'DueDay', 'tinyint', 0, 0),
    ('DuesAccruals', 'AccrualId', 'int', 0, 1),
    ('DuesAccruals', 'SiteId', 'int', 0, 0),
    ('DuesAccruals', 'UnitId', 'int', 0, 0),
    ('DuesAccruals', 'TariffId', 'int', 0, 0),
    ('DuesAccruals', 'BillingPeriod', 'date', 0, 0),
    ('DuesAccruals', 'AccruedAmount', 'decimal(19,2)', 0, 0),
    ('DuesAccruals', 'DueDate', 'date', 0, 0),
    ('DuesAccruals', 'ClosedOn', 'date', 1, 0),
    ('DuesAccruals', 'FinalLateFee', 'decimal(19,2)', 1, 0),
    ('Payments', 'PaymentId', 'int', 0, 1),
    ('Payments', 'UnitId', 'int', 0, 0),
    ('Payments', 'RecordedByUserId', 'int', 0, 0),
    ('Payments', 'PaymentDate', 'date', 0, 0),
    ('Payments', 'Amount', 'decimal(19,2)', 0, 0),
    ('Payments', 'PaymentMethod', 'varchar(24)', 0, 0),
    ('Payments', 'OperationId', 'uniqueidentifier', 0, 0),
    ('PaymentAllocations', 'PaymentId', 'int', 0, 0),
    ('PaymentAllocations', 'AccrualId', 'int', 0, 0),
    ('PaymentAllocations', 'UnitId', 'int', 0, 0),
    ('PaymentAllocations', 'PrincipalAmount', 'decimal(19,2)', 0, 0),
    ('PaymentAllocations', 'LateFeeAmount', 'decimal(19,2)', 0, 0),
    ('ExpenseTypes', 'ExpenseTypeId', 'int', 0, 1),
    ('ExpenseTypes', 'Name', 'nvarchar(100)', 0, 0),
    ('Accounts', 'AccountId', 'int', 0, 1),
    ('Accounts', 'SiteId', 'int', 0, 0),
    ('Accounts', 'Name', 'nvarchar(100)', 0, 0),
    ('Accounts', 'IsActive', 'bit', 0, 0),
    ('Expenses', 'ExpenseId', 'int', 0, 1),
    ('Expenses', 'AccountId', 'int', 0, 0),
    ('Expenses', 'ExpenseTypeId', 'int', 0, 0),
    ('Expenses', 'ExpenseDate', 'date', 0, 0),
    ('Expenses', 'Description', 'nvarchar(1000)', 0, 0),
    ('Expenses', 'Amount', 'decimal(19,2)', 0, 0),
    ('Expenses', 'DocumentNumber', 'nvarchar(80)', 0, 0),
    ('MaintenanceCategories', 'CategoryId', 'int', 0, 1),
    ('MaintenanceCategories', 'Name', 'nvarchar(100)', 0, 0),
    ('Staff', 'StaffId', 'int', 0, 1),
    ('Staff', 'SiteId', 'int', 0, 0),
    ('Staff', 'FullName', 'nvarchar(160)', 0, 0),
    ('Staff', 'IsActive', 'bit', 0, 0),
    ('MaintenanceRequests', 'RequestId', 'int', 0, 1),
    ('MaintenanceRequests', 'SiteId', 'int', 0, 0),
    ('MaintenanceRequests', 'UnitId', 'int', 0, 0),
    ('MaintenanceRequests', 'CategoryId', 'int', 0, 0),
    ('MaintenanceRequests', 'CreatedByUserId', 'int', 0, 0),
    ('MaintenanceRequests', 'AssignedStaffId', 'int', 1, 0),
    ('MaintenanceRequests', 'Description', 'nvarchar(2000)', 0, 0),
    ('MaintenanceRequests', 'Priority', 'varchar(10)', 0, 0),
    ('MaintenanceRequests', 'Status', 'varchar(16)', 0, 0),
    ('MaintenanceRequests', 'OpenedAt', 'datetime2(0)', 0, 0),
    ('MaintenanceRequests', 'TargetDate', 'date', 0, 0),
    ('MaintenanceRequests', 'ResolutionNote', 'nvarchar(2000)', 1, 0),
    ('MaintenanceStatusHistory', 'HistoryId', 'int', 0, 1),
    ('MaintenanceStatusHistory', 'RequestId', 'int', 0, 0),
    ('MaintenanceStatusHistory', 'ChangedByUserId', 'int', 0, 0),
    ('MaintenanceStatusHistory', 'PreviousStatus', 'varchar(16)', 0, 0),
    ('MaintenanceStatusHistory', 'NewStatus', 'varchar(16)', 0, 0),
    ('MaintenanceStatusHistory', 'ChangedAt', 'datetime2(0)', 0, 0),
    ('MaintenanceStatusHistory', 'Description', 'nvarchar(1000)', 1, 0),
    ('Settings', 'SiteId', 'int', 0, 0),
    ('Settings', 'DailyLateFee', 'decimal(19,2)', 0, 0),
    ('Settings', 'OverdueAlertThreshold', 'int', 0, 0),
    ('Announcements', 'AnnouncementId', 'int', 0, 1),
    ('Announcements', 'SiteId', 'int', 0, 0),
    ('Announcements', 'UnitId', 'int', 1, 0),
    ('Announcements', 'Title', 'nvarchar(180)', 0, 0),
    ('Announcements', 'Body', 'nvarchar(4000)', 0, 0),
    ('Announcements', 'PublishedAt', 'datetime2(0)', 0, 0),
    ('Alerts', 'AlertId', 'int', 0, 1),
    ('Alerts', 'UnitId', 'int', 0, 0),
    ('Alerts', 'AlertType', 'varchar(32)', 0, 0),
    ('Alerts', 'OpenedAt', 'datetime2(0)', 0, 0),
    ('Alerts', 'ClosedAt', 'datetime2(0)', 1, 0),
    ('Alerts', 'Description', 'nvarchar(1000)', 0, 0),
    ('AuditLogs', 'AuditLogId', 'int', 0, 1),
    ('AuditLogs', 'SiteId', 'int', 0, 0),
    ('AuditLogs', 'ActorUserId', 'int', 1, 0),
    ('AuditLogs', 'EntityType', 'varchar(50)', 0, 0),
    ('AuditLogs', 'EntityId', 'int', 0, 0),
    ('AuditLogs', 'ActionCode', 'varchar(32)', 0, 0),
    ('AuditLogs', 'OccurredAt', 'datetime2(0)', 0, 0),
    ('AuditLogs', 'Description', 'nvarchar(1000)', 1, 0);

DECLARE @ActualColumns TABLE (TableName sysname, ColumnName sysname, SqlType varchar(40), Nullable bit, IdentityColumn bit);
INSERT @ActualColumns
SELECT t.name, c.name, CASE
    WHEN y.name='nvarchar' THEN CONCAT(y.name,'(',c.max_length/2,')')
    WHEN y.name='varchar' THEN CONCAT(y.name,'(',c.max_length,')')
    WHEN y.name='decimal' THEN CONCAT(y.name,'(',c.precision,',',c.scale,')')
    WHEN y.name='datetime2' THEN CONCAT(y.name,'(',c.scale,')')
    ELSE y.name END, c.is_nullable, c.is_identity
FROM sys.tables AS t
JOIN sys.columns AS c ON c.object_id=t.object_id
JOIN sys.types AS y ON y.user_type_id=c.user_type_id
WHERE t.schema_id=SCHEMA_ID(N'dbo') AND t.name <> N'sysdiagrams';
IF EXISTS (SELECT * FROM @Columns EXCEPT SELECT * FROM @ActualColumns)
   OR EXISTS (SELECT * FROM @ActualColumns EXCEPT SELECT * FROM @Columns)
    THROW 51102, N'Sütun türü, uzunluk, null veya kimlik özelliği farklı.', 1;

IF EXISTS (SELECT 1 FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1 OR delete_referential_action<>0 OR update_referential_action<>0)
   OR EXISTS (SELECT 1 FROM sys.check_constraints WHERE is_disabled=1 OR is_not_trusted=1)
    THROW 51103, N'Kısıt güvenilirliği veya silme/güncelleme davranışı farklı.', 1;

BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Tag nvarchar(24) = LEFT(REPLACE(CONVERT(nvarchar(36), NEWID()), N'-', N''), 24);
    INSERT dbo.Sites(Code, Name) VALUES (@Tag, N'Çağrı ve Şükrü');
    DECLARE @Site int = SCOPE_IDENTITY();
    INSERT dbo.Sites(Code, Name) VALUES (LEFT(@Tag,23)+N'!', N'Diğer test sitesi');
    DECLARE @OtherSite int = SCOPE_IDENTITY();
    IF NOT EXISTS (SELECT 1 FROM dbo.Sites WHERE SiteId=@Site AND IsActive=1
              AND CONVERT(varbinary(320), Name)=CONVERT(varbinary(320), N'Çağrı ve Şükrü'))
        THROW 51104, N'Unicode veya varsayılan değer beklentisi sağlanmadı.', 1;
    INSERT dbo.Settings(SiteId, DailyLateFee) VALUES (@Site, 2.50);
    IF NOT EXISTS (SELECT 1 FROM dbo.Settings WHERE SiteId=@Site AND OverdueAlertThreshold=3)
        THROW 51105, N'Varsayılan uyarı eşiği yanlış.', 1;
    INSERT dbo.Blocks(SiteId, Name) VALUES (@Site, @Tag);
    DECLARE @Block int = SCOPE_IDENTITY();
    INSERT dbo.UnitTypes(Name) VALUES (@Tag);
    DECLARE @Type int = SCOPE_IDENTITY();

    BEGIN TRY
        INSERT dbo.Units(SiteId,BlockId,UnitTypeId,UnitNumber,Floor,GrossArea)
        VALUES (@OtherSite,@Block,@Type,N'1',1,30);
        THROW 51106, N'Siteler arası blok ilişkisi kabul edildi.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER()<>547 OR ERROR_MESSAGE() NOT LIKE '%FK_Units_Blocks_SiteId_BlockId%' THROW;
    END CATCH;

    BEGIN TRY
        INSERT dbo.Units(SiteId,BlockId,UnitTypeId,UnitNumber,Floor,GrossArea)
        VALUES (@Site,@Block,@Type,N'1',1,0);
        THROW 51107, N'Geçersiz brüt alan kabul edildi.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER()<>547 OR ERROR_MESSAGE() NOT LIKE '%CK_Units_Area%' THROW;
    END CATCH;

    BEGIN TRY
        INSERT dbo.Sites(Code,Name) VALUES (@Tag,N'Tekrar');
        THROW 51108, N'Tekrarlanan site kodu kabul edildi.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER()<>2627 THROW;
    END CATCH;

    BEGIN TRY
        INSERT dbo.Sites(Code,Name) VALUES (LEFT(@Tag,23)+N'x',NULL);
        THROW 51109, N'Zorunlu ad boş kabul edildi.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER()<>515 THROW;
    END CATCH;

    INSERT dbo.Units(SiteId,BlockId,UnitTypeId,UnitNumber,Floor,GrossArea)
    VALUES (@Site,@Block,@Type,N'1',1,30);
    DECLARE @Unit int=SCOPE_IDENTITY();
    INSERT dbo.Units(SiteId,BlockId,UnitTypeId,UnitNumber,Floor,GrossArea)
    VALUES (@Site,@Block,@Type,N'2',1,30);
    DECLARE @OtherUnit int=SCOPE_IDENTITY();
    INSERT dbo.Users(Username,PasswordHash) VALUES (@Tag,N'Sentetik-test');
    DECLARE @User int=SCOPE_IDENTITY();
    INSERT dbo.DuesTariffs(SiteId,UnitTypeId,TariffYear,MonthlyAmount,DueDay)
    VALUES (@Site,@Type,2026,100,5);
    DECLARE @Tariff int=SCOPE_IDENTITY();
    INSERT dbo.DuesAccruals(SiteId,UnitId,TariffId,BillingPeriod,AccruedAmount,DueDate)
    VALUES (@Site,@Unit,@Tariff,'20261101',100,'20261105');
    DECLARE @Accrual int=SCOPE_IDENTITY();
    INSERT dbo.Payments(UnitId,RecordedByUserId,PaymentDate,Amount,PaymentMethod,OperationId)
    VALUES (@OtherUnit,@User,'20261110',10,'Cash',NEWID());
    DECLARE @Payment int=SCOPE_IDENTITY();
    BEGIN TRY
        INSERT dbo.PaymentAllocations(PaymentId,AccrualId,UnitId,PrincipalAmount)
        VALUES (@Payment,@Accrual,@OtherUnit,10);
        THROW 51110, N'Başka birimin tahakkukuna dağıtım kabul edildi.', 1;
    END TRY
    BEGIN CATCH
        IF ERROR_NUMBER()<>547 OR ERROR_MESSAGE() NOT LIKE '%FK_PaymentAllocations_DuesAccruals_UnitId_AccrualId%' THROW;
    END CATCH;

    ROLLBACK TRANSACTION;
    IF EXISTS (SELECT 1 FROM dbo.Sites WHERE Code=@Tag)
        THROW 51111, N'Test kayıtları geri alınmadı.', 1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;

SELECT Kind AS Tur, COUNT(*) AS Adet FROM @Actual GROUP BY Kind ORDER BY Kind;
SELECT COUNT(DISTINCT TableName) AS Tablo, COUNT(*) AS Sutun FROM @ActualColumns;
PRINT N'Şema, Unicode, varsayılanlar ve veri bütünlüğü testleri başarılı.';
