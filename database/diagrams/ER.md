# İlişkisel şema

PK satır kimliği, FK üst kayıt bağlantısıdır. UnitResidents, UserRoles ve PaymentAllocations çoktan çoğa bağları temsil eder. Bu çizim SSMS Database Diagram doğrulamasından ayrıdır.

```mermaid
erDiagram
    Sites ||--o{ Blocks : "SiteId"
    Blocks ||--o{ Units : "SiteId,BlockId"
    UnitTypes ||--o{ Units : "UnitTypeId"
    Units ||--o{ UnitResidents : "UnitId"
    Residents ||--o{ UnitResidents : "ResidentId"
    Residents |o--o{ Users : "ResidentId"
    Users ||--o{ UserRoles : "UserId"
    Sites ||--o{ UserRoles : "SiteId"
    Roles ||--o{ UserRoles : "RoleId"
    Sites ||--o{ DuesTariffs : "SiteId"
    UnitTypes ||--o{ DuesTariffs : "UnitTypeId"
    Units ||--o{ DuesAccruals : "SiteId,UnitId"
    DuesTariffs ||--o{ DuesAccruals : "SiteId,TariffId"
    Units ||--o{ Payments : "UnitId"
    Users ||--o{ Payments : "RecordedByUserId"
    Payments ||--o{ PaymentAllocations : "UnitId,PaymentId"
    DuesAccruals ||--o{ PaymentAllocations : "UnitId,AccrualId"
    Sites ||--o{ Accounts : "SiteId"
    Accounts ||--o{ Expenses : "AccountId"
    ExpenseTypes ||--o{ Expenses : "ExpenseTypeId"
    Sites ||--o{ Staff : "SiteId"
    Units ||--o{ MaintenanceRequests : "SiteId,UnitId"
    MaintenanceCategories ||--o{ MaintenanceRequests : "CategoryId"
    Users ||--o{ MaintenanceRequests : "CreatedByUserId"
    Staff |o--o{ MaintenanceRequests : "SiteId,AssignedStaffId"
    MaintenanceRequests ||--o{ MaintenanceStatusHistory : "RequestId"
    Users ||--o{ MaintenanceStatusHistory : "ChangedByUserId"
    Sites ||--o| Settings : "SiteId"
    Sites ||--o{ Announcements : "SiteId"
    Units |o--o{ Announcements : "SiteId,UnitId"
    Units ||--o{ Alerts : "UnitId"
    Sites ||--o{ AuditLogs : "SiteId"
    Users |o--o{ AuditLogs : "ActorUserId"
    Sites {
        int SiteId PK
        nvarchar(24) Code
        nvarchar(160) Name
        bit IsActive
    }
    Blocks {
        int BlockId PK
        int SiteId FK
        nvarchar(80) Name
        bit IsActive
    }
    UnitTypes {
        int UnitTypeId PK
        nvarchar(80) Name
    }
    Units {
        int UnitId PK
        int SiteId FK
        int BlockId FK
        int UnitTypeId FK
        nvarchar(24) UnitNumber
        smallint Floor
        decimal(9_2) GrossArea
        bit IsActive
    }
    Residents {
        int ResidentId PK
        nvarchar(160) FullName
        nvarchar(32) Phone
        nvarchar(254) Email
    }
    UnitResidents {
        int UnitResidentId PK
        int UnitId FK
        int ResidentId FK
        varchar(6) RelationshipType
        date StartDate
        date EndDate
    }
    Users {
        int UserId PK
        int ResidentId FK
        nvarchar(100) Username
        nvarchar(512) PasswordHash
        bit IsActive
    }
    Roles {
        int RoleId PK
        varchar(32) Code
    }
    UserRoles {
        int UserId PK, FK
        int SiteId PK, FK
        int RoleId PK, FK
    }
    DuesTariffs {
        int TariffId PK
        int SiteId FK
        int UnitTypeId FK
        smallint TariffYear
        decimal(19_2) MonthlyAmount
        tinyint DueDay
    }
    DuesAccruals {
        int AccrualId PK
        int SiteId FK
        int UnitId FK
        int TariffId FK
        date BillingPeriod
        decimal(19_2) AccruedAmount
        date DueDate
        date ClosedOn
        decimal(19_2) FinalLateFee
    }
    Payments {
        int PaymentId PK
        int UnitId FK
        int RecordedByUserId FK
        date PaymentDate
        decimal(19_2) Amount
        varchar(24) PaymentMethod
        uniqueidentifier OperationId
    }
    PaymentAllocations {
        int PaymentId PK, FK
        int AccrualId PK, FK
        int UnitId FK
        decimal(19_2) PrincipalAmount
        decimal(19_2) LateFeeAmount
    }
    ExpenseTypes {
        int ExpenseTypeId PK
        nvarchar(100) Name
    }
    Accounts {
        int AccountId PK
        int SiteId FK
        nvarchar(100) Name
        bit IsActive
    }
    Expenses {
        int ExpenseId PK
        int AccountId FK
        int ExpenseTypeId FK
        date ExpenseDate
        nvarchar(1000) Description
        decimal(19_2) Amount
        nvarchar(80) DocumentNumber
    }
    MaintenanceCategories {
        int CategoryId PK
        nvarchar(100) Name
    }
    Staff {
        int StaffId PK
        int SiteId FK
        nvarchar(160) FullName
        bit IsActive
    }
    MaintenanceRequests {
        int RequestId PK
        int SiteId FK
        int UnitId FK
        int CategoryId FK
        int CreatedByUserId FK
        int AssignedStaffId FK
        nvarchar(2000) Description
        varchar(10) Priority
        varchar(16) Status
        datetime2(0) OpenedAt
        date TargetDate
        nvarchar(2000) ResolutionNote
    }
    MaintenanceStatusHistory {
        int HistoryId PK
        int RequestId FK
        int ChangedByUserId FK
        varchar(16) PreviousStatus
        varchar(16) NewStatus
        datetime2(0) ChangedAt
        nvarchar(1000) Description
    }
    Settings {
        int SiteId PK, FK
        decimal(19_2) DailyLateFee
        int OverdueAlertThreshold
    }
    Announcements {
        int AnnouncementId PK
        int SiteId FK
        int UnitId FK
        nvarchar(180) Title
        nvarchar(4000) Body
        datetime2(0) PublishedAt
    }
    Alerts {
        int AlertId PK
        int UnitId FK
        varchar(32) AlertType
        datetime2(0) OpenedAt
        datetime2(0) ClosedAt
        nvarchar(1000) Description
    }
    AuditLogs {
        int AuditLogId PK
        int SiteId FK
        int ActorUserId FK
        varchar(50) EntityType
        int EntityId
        varchar(32) ActionCode
        datetime2(0) OccurredAt
        nvarchar(1000) Description
    }
```
