-- Bağımsız bölüm, finans ve sistem tabloları.
CREATE TABLE dbo.Sites (
    SiteId int IDENTITY(1,1) NOT NULL,
    Code nvarchar(24) NOT NULL,
    Name nvarchar(160) NOT NULL,
    IsActive bit NOT NULL CONSTRAINT DF_Sites_IsActive DEFAULT (1),
    CONSTRAINT PK_Sites PRIMARY KEY (SiteId)
);

CREATE TABLE dbo.Blocks (
    BlockId int IDENTITY(1,1) NOT NULL,
    SiteId int NOT NULL,
    Name nvarchar(80) NOT NULL,
    IsActive bit NOT NULL CONSTRAINT DF_Blocks_IsActive DEFAULT (1),
    CONSTRAINT PK_Blocks PRIMARY KEY (BlockId)
);

CREATE TABLE dbo.UnitTypes (
    UnitTypeId int IDENTITY(1,1) NOT NULL,
    Name nvarchar(80) NOT NULL,
    CONSTRAINT PK_UnitTypes PRIMARY KEY (UnitTypeId)
);

CREATE TABLE dbo.Units (
    UnitId int IDENTITY(1,1) NOT NULL,
    SiteId int NOT NULL,
    BlockId int NOT NULL,
    UnitTypeId int NOT NULL,
    UnitNumber nvarchar(24) NOT NULL,
    Floor smallint NOT NULL,
    GrossArea decimal(9,2) NOT NULL,
    IsActive bit NOT NULL CONSTRAINT DF_Units_IsActive DEFAULT (1),
    CONSTRAINT PK_Units PRIMARY KEY (UnitId)
);

CREATE TABLE dbo.Residents (
    ResidentId int IDENTITY(1,1) NOT NULL,
    FullName nvarchar(160) NOT NULL,
    Phone nvarchar(32) NULL,
    Email nvarchar(254) NULL,
    CONSTRAINT PK_Residents PRIMARY KEY (ResidentId)
);

CREATE TABLE dbo.UnitResidents (
    UnitResidentId int IDENTITY(1,1) NOT NULL,
    UnitId int NOT NULL,
    ResidentId int NOT NULL,
    RelationshipType varchar(6) NOT NULL,
    StartDate date NOT NULL,
    EndDate date NULL,
    CONSTRAINT PK_UnitResidents PRIMARY KEY (UnitResidentId)
);

CREATE TABLE dbo.Users (
    UserId int IDENTITY(1,1) NOT NULL,
    ResidentId int NULL,
    Username nvarchar(100) NOT NULL,
    PasswordHash nvarchar(512) NOT NULL,
    IsActive bit NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT (1),
    CONSTRAINT PK_Users PRIMARY KEY (UserId)
);

CREATE TABLE dbo.Roles (
    RoleId int IDENTITY(1,1) NOT NULL,
    Code varchar(32) NOT NULL,
    CONSTRAINT PK_Roles PRIMARY KEY (RoleId)
);

CREATE TABLE dbo.UserRoles (
    UserId int NOT NULL,
    SiteId int NOT NULL,
    RoleId int NOT NULL,
    CONSTRAINT PK_UserRoles PRIMARY KEY (UserId,SiteId,RoleId)
);

CREATE TABLE dbo.DuesTariffs (
    TariffId int IDENTITY(1,1) NOT NULL,
    SiteId int NOT NULL,
    UnitTypeId int NOT NULL,
    TariffYear smallint NOT NULL,
    MonthlyAmount decimal(19,2) NOT NULL,
    DueDay tinyint NOT NULL,
    CONSTRAINT PK_DuesTariffs PRIMARY KEY (TariffId)
);

CREATE TABLE dbo.DuesAccruals (
    AccrualId int IDENTITY(1,1) NOT NULL,
    SiteId int NOT NULL,
    UnitId int NOT NULL,
    TariffId int NOT NULL,
    BillingPeriod date NOT NULL,
    AccruedAmount decimal(19,2) NOT NULL,
    DueDate date NOT NULL,
    ClosedOn date NULL,
    FinalLateFee decimal(19,2) NULL,
    CONSTRAINT PK_DuesAccruals PRIMARY KEY (AccrualId)
);

CREATE TABLE dbo.Payments (
    PaymentId int IDENTITY(1,1) NOT NULL,
    UnitId int NOT NULL,
    RecordedByUserId int NOT NULL,
    PaymentDate date NOT NULL,
    Amount decimal(19,2) NOT NULL,
    PaymentMethod varchar(24) NOT NULL,
    OperationId uniqueidentifier NOT NULL,
    CONSTRAINT PK_Payments PRIMARY KEY (PaymentId)
);

CREATE TABLE dbo.PaymentAllocations (
    PaymentId int NOT NULL,
    AccrualId int NOT NULL,
    UnitId int NOT NULL,
    PrincipalAmount decimal(19,2) NOT NULL CONSTRAINT DF_PaymentAllocations_PrincipalAmount DEFAULT (0),
    LateFeeAmount decimal(19,2) NOT NULL CONSTRAINT DF_PaymentAllocations_LateFeeAmount DEFAULT (0),
    CONSTRAINT PK_PaymentAllocations PRIMARY KEY (PaymentId,AccrualId)
);

CREATE TABLE dbo.ExpenseTypes (
    ExpenseTypeId int IDENTITY(1,1) NOT NULL,
    Name nvarchar(100) NOT NULL,
    CONSTRAINT PK_ExpenseTypes PRIMARY KEY (ExpenseTypeId)
);

CREATE TABLE dbo.Accounts (
    AccountId int IDENTITY(1,1) NOT NULL,
    SiteId int NOT NULL,
    Name nvarchar(100) NOT NULL,
    IsActive bit NOT NULL CONSTRAINT DF_Accounts_IsActive DEFAULT (1),
    CONSTRAINT PK_Accounts PRIMARY KEY (AccountId)
);

CREATE TABLE dbo.Expenses (
    ExpenseId int IDENTITY(1,1) NOT NULL,
    AccountId int NOT NULL,
    ExpenseTypeId int NOT NULL,
    ExpenseDate date NOT NULL,
    Description nvarchar(1000) NOT NULL,
    Amount decimal(19,2) NOT NULL,
    DocumentNumber nvarchar(80) NOT NULL,
    CONSTRAINT PK_Expenses PRIMARY KEY (ExpenseId)
);

CREATE TABLE dbo.MaintenanceCategories (
    CategoryId int IDENTITY(1,1) NOT NULL,
    Name nvarchar(100) NOT NULL,
    CONSTRAINT PK_MaintenanceCategories PRIMARY KEY (CategoryId)
);

CREATE TABLE dbo.Staff (
    StaffId int IDENTITY(1,1) NOT NULL,
    SiteId int NOT NULL,
    FullName nvarchar(160) NOT NULL,
    IsActive bit NOT NULL CONSTRAINT DF_Staff_IsActive DEFAULT (1),
    CONSTRAINT PK_Staff PRIMARY KEY (StaffId)
);

CREATE TABLE dbo.MaintenanceRequests (
    RequestId int IDENTITY(1,1) NOT NULL,
    SiteId int NOT NULL,
    UnitId int NOT NULL,
    CategoryId int NOT NULL,
    CreatedByUserId int NOT NULL,
    AssignedStaffId int NULL,
    Description nvarchar(2000) NOT NULL,
    Priority varchar(10) NOT NULL CONSTRAINT DF_MaintenanceRequests_Priority DEFAULT ('Normal'),
    Status varchar(16) NOT NULL CONSTRAINT DF_MaintenanceRequests_Status DEFAULT ('Open'),
    OpenedAt datetime2(0) NOT NULL CONSTRAINT DF_MaintenanceRequests_OpenedAt DEFAULT (SYSUTCDATETIME()),
    TargetDate date NOT NULL,
    ResolutionNote nvarchar(2000) NULL,
    CONSTRAINT PK_MaintenanceRequests PRIMARY KEY (RequestId)
);

CREATE TABLE dbo.MaintenanceStatusHistory (
    HistoryId int IDENTITY(1,1) NOT NULL,
    RequestId int NOT NULL,
    ChangedByUserId int NOT NULL,
    PreviousStatus varchar(16) NOT NULL,
    NewStatus varchar(16) NOT NULL,
    ChangedAt datetime2(0) NOT NULL CONSTRAINT DF_MaintenanceStatusHistory_ChangedAt DEFAULT (SYSUTCDATETIME()),
    Description nvarchar(1000) NULL,
    CONSTRAINT PK_MaintenanceStatusHistory PRIMARY KEY (HistoryId)
);

CREATE TABLE dbo.Settings (
    SiteId int NOT NULL,
    DailyLateFee decimal(19,2) NOT NULL,
    OverdueAlertThreshold int NOT NULL CONSTRAINT DF_Settings_OverdueAlertThreshold DEFAULT (3),
    CONSTRAINT PK_Settings PRIMARY KEY (SiteId)
);

CREATE TABLE dbo.Announcements (
    AnnouncementId int IDENTITY(1,1) NOT NULL,
    SiteId int NOT NULL,
    UnitId int NULL,
    Title nvarchar(180) NOT NULL,
    Body nvarchar(4000) NOT NULL,
    PublishedAt datetime2(0) NOT NULL CONSTRAINT DF_Announcements_PublishedAt DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_Announcements PRIMARY KEY (AnnouncementId)
);

CREATE TABLE dbo.Alerts (
    AlertId int IDENTITY(1,1) NOT NULL,
    UnitId int NOT NULL,
    AlertType varchar(32) NOT NULL,
    OpenedAt datetime2(0) NOT NULL CONSTRAINT DF_Alerts_OpenedAt DEFAULT (SYSUTCDATETIME()),
    ClosedAt datetime2(0) NULL,
    Description nvarchar(1000) NOT NULL,
    CONSTRAINT PK_Alerts PRIMARY KEY (AlertId)
);

CREATE TABLE dbo.AuditLogs (
    AuditLogId int IDENTITY(1,1) NOT NULL,
    SiteId int NOT NULL,
    ActorUserId int NULL,
    EntityType varchar(50) NOT NULL,
    EntityId int NOT NULL,
    ActionCode varchar(32) NOT NULL,
    OccurredAt datetime2(0) NOT NULL CONSTRAINT DF_AuditLogs_OccurredAt DEFAULT (SYSUTCDATETIME()),
    Description nvarchar(1000) NULL,
    CONSTRAINT PK_AuditLogs PRIMARY KEY (AuditLogId)
);
