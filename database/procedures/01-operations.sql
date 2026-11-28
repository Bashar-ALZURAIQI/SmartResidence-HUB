-- Finans yazımları ve uyarı yenilemesi aynı uygulama kilidini kullanır.
CREATE OR ALTER PROCEDURE dbo.usp_GenerateMonthlyDues
    @ActorUserId int, @SiteId int, @BillingPeriod date, @UnitId int=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @LockResult int;
        EXEC @LockResult=sys.sp_getapplock @Resource=N'SmartResidence.Finance', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=15000;
        IF @LockResult<0 THROW 52000, N'Finans işlemi kilit bekleme süresini aştı.', 1;
        IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
            THROW 52001,N'Site işlemi için yönetici yetkisi gerekir.',1;
        IF @BillingPeriod IS NULL OR DAY(@BillingPeriod)<>1 OR @BillingPeriod<'19000101'
            THROW 52002,N'Tahakkuk dönemi ayın ilk günü olmalıdır.',1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Settings WHERE SiteId=@SiteId)
            THROW 52003,N'Sitenin finans ayarları eksik.',1;

        DECLARE @Targets TABLE(UnitId int PRIMARY KEY,TariffId int NULL,Amount decimal(19,2),DueDay tinyint);
        INSERT @Targets
        SELECT u.UnitId,t.TariffId,t.MonthlyAmount,t.DueDay
        FROM dbo.Units u
        LEFT JOIN dbo.DuesTariffs t ON t.SiteId=u.SiteId AND t.UnitTypeId=u.UnitTypeId AND t.TariffYear=YEAR(@BillingPeriod)
        WHERE u.SiteId=@SiteId AND u.IsActive=1 AND (@UnitId IS NULL OR u.UnitId=@UnitId);
        IF @UnitId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM @Targets)
            THROW 52004,N'Bağımsız bölüm etkin değil veya bu siteye ait değil.',1;
        IF EXISTS (SELECT 1 FROM @Targets WHERE TariffId IS NULL)
            THROW 52005,N'Seçilen dönem ve bağımsız bölüm türü için tarife yok.',1;
        INSERT dbo.DuesAccruals(SiteId,UnitId,TariffId,BillingPeriod,AccruedAmount,DueDate)
        SELECT @SiteId,t.UnitId,t.TariffId,@BillingPeriod,t.Amount,
               DATEADD(day,CASE WHEN t.DueDay>DAY(EOMONTH(@BillingPeriod)) THEN DAY(EOMONTH(@BillingPeriod)) ELSE t.DueDay END-1,@BillingPeriod)
        FROM @Targets t
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DuesAccruals a WHERE a.UnitId=t.UnitId AND a.BillingPeriod=@BillingPeriod);
        DECLARE @Created int=@@ROWCOUNT;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
    SELECT @Created AS CreatedCount;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_RecordPaymentAndAllocate
    @ActorUserId int, @UnitId int, @Amount decimal(19,2), @PaymentMethod varchar(24),
    @OperationId uniqueidentifier, @PaymentId int=NULL OUTPUT, @AuthorizedHistoricalDate date=NULL
AS
BEGIN
    DECLARE @Today date=dbo.fn_BusinessDate();
    DECLARE @AsOf date=COALESCE(@AuthorizedHistoricalDate,@Today);
    SET @PaymentId=NULL;
    IF @AuthorizedHistoricalDate IS NOT NULL AND ISNULL(IS_ROLEMEMBER(N'db_owner'),0)<>1
        THROW 52006,N'Geçmiş tarih yalnızca veritabanı sahibinin kontrollü işlemlerine açıktır.',1;
    IF @Amount IS NULL OR @Amount<=0 OR @OperationId IS NULL OR @AsOf>@Today
       OR @PaymentMethod IS NULL OR @PaymentMethod NOT IN ('Cash','Transfer','Card')
        THROW 52007,N'Ödeme tutarı, yöntemi, tarihi veya işlem kimliği geçersiz.',1;
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @LockResult int;
        EXEC @LockResult=sys.sp_getapplock @Resource=N'SmartResidence.Finance', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=15000;
        IF @LockResult<0 THROW 52000, N'Finans işlemi kilit bekleme süresini aştı.', 1;
        DECLARE @SiteId int=(SELECT SiteId FROM dbo.Units WHERE UnitId=@UnitId);
        IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
            THROW 52001,N'Site işlemi için yönetici yetkisi gerekir.',1;
        SELECT @PaymentId=p.PaymentId FROM dbo.Payments p WHERE p.OperationId=@OperationId;
        IF @PaymentId IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.Payments WHERE PaymentId=@PaymentId AND UnitId=@UnitId
                           AND RecordedByUserId=@ActorUserId AND Amount=@Amount AND PaymentMethod=@PaymentMethod
                           AND (@AuthorizedHistoricalDate IS NULL OR PaymentDate=@AsOf))
                THROW 52008,N'İşlem kimliği farklı bir ödeme için kullanılmış.',1;
        END
        ELSE
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.Payments WHERE UnitId=@UnitId AND PaymentDate>@AsOf)
                THROW 52009,N'Bu birimde sonraki tarihli ödeme var.',1;
            IF NOT EXISTS (SELECT 1 FROM dbo.Settings WHERE SiteId=@SiteId)
                THROW 52003,N'Sitenin finans ayarları eksik.',1;
            DECLARE @Balance TABLE(AccrualId int PRIMARY KEY,BillingPeriod date,PrincipalDue decimal(29,2),
                                    LateFeeDue decimal(29,2),CalculatedLateFee decimal(29,2));
            INSERT @Balance SELECT AccrualId,BillingPeriod,PrincipalDue,LateFeeDue,CalculatedLateFee
            FROM dbo.fn_GetAccrualBalances(@UnitId,@AsOf)
            WHERE ClosedOn IS NULL AND PrincipalDue+LateFeeDue>0;
            IF @Amount>COALESCE((SELECT SUM(PrincipalDue+LateFeeDue) FROM @Balance),0)
                THROW 52010,N'Ödeme tutarı birimin toplam borcunu aşamaz.',1;
            INSERT dbo.Payments(UnitId,RecordedByUserId,PaymentDate,Amount,PaymentMethod,OperationId)
            VALUES (@UnitId,@ActorUserId,@AsOf,@Amount,@PaymentMethod,@OperationId);
            SET @PaymentId=CONVERT(int,SCOPE_IDENTITY());

            ;WITH Ordered AS (
                SELECT *,SUM(PrincipalDue+LateFeeDue) OVER (
                    ORDER BY BillingPeriod,AccrualId ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
                ) AS EarlierDebt FROM @Balance
            ), Applied AS (
                SELECT *,CONVERT(decimal(29,2),@Amount-COALESCE(CONVERT(decimal(29,2),EarlierDebt),0)) AS Available
                FROM Ordered WHERE @Amount>COALESCE(EarlierDebt,0)
            )
            INSERT dbo.PaymentAllocations(PaymentId,AccrualId,UnitId,PrincipalAmount,LateFeeAmount)
            SELECT @PaymentId,AccrualId,@UnitId,
                CASE WHEN Available<=LateFeeDue THEN 0 WHEN Available-LateFeeDue>PrincipalDue THEN PrincipalDue ELSE Available-LateFeeDue END,
                CASE WHEN Available<LateFeeDue THEN Available ELSE LateFeeDue END
            FROM Applied;
            IF @Amount<>COALESCE((SELECT SUM(PrincipalAmount+LateFeeAmount) FROM dbo.PaymentAllocations WHERE PaymentId=@PaymentId),0)
                THROW 52011,N'Ödeme ve dağıtım toplamı eşleşmedi.',1;
            UPDATE a SET ClosedOn=@AsOf,FinalLateFee=b.CalculatedLateFee
            FROM dbo.DuesAccruals a JOIN @Balance b ON b.AccrualId=a.AccrualId
            JOIN dbo.PaymentAllocations p ON p.AccrualId=a.AccrualId AND p.PaymentId=@PaymentId
            WHERE p.PrincipalAmount=b.PrincipalDue AND p.LateFeeAmount=b.LateFeeDue;
            INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode)
            VALUES(@SiteId,@ActorUserId,'Payment',@PaymentId,'Insert');
        END;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
    SELECT @PaymentId AS PaymentId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_RefreshOverdueAlerts
    @ActorUserId int, @SiteId int, @AsOf date=NULL
AS
BEGIN
    SET @AsOf=COALESCE(@AsOf,dbo.fn_BusinessDate());
    IF @AsOf<>dbo.fn_BusinessDate() AND ISNULL(IS_ROLEMEMBER(N'db_owner'),0)<>1
        THROW 52006,N'Özel hesap tarihi için veritabanı sahibi gerekir.',1;
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @LockResult int;
        EXEC @LockResult=sys.sp_getapplock @Resource=N'SmartResidence.Finance', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=15000;
        IF @LockResult<0 THROW 52000, N'Finans işlemi kilit bekleme süresini aştı.', 1;
        IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
            THROW 52001,N'Site işlemi için yönetici yetkisi gerekir.',1;
        DECLARE @Threshold int=(SELECT OverdueAlertThreshold FROM dbo.Settings WHERE SiteId=@SiteId);
        IF @Threshold IS NULL THROW 52003,N'Sitenin finans ayarları eksik.',1;
        DECLARE @Eligible TABLE(UnitId int PRIMARY KEY,OverdueCount int);
        INSERT @Eligible SELECT u.UnitId,c.OverdueCount
        FROM dbo.Units u CROSS APPLY dbo.fn_GetOverdueDuesCount(u.UnitId,@AsOf) c
        WHERE u.SiteId=@SiteId AND c.OverdueCount>=@Threshold;

        UPDATE a SET ClosedAt=SYSUTCDATETIME()
        FROM dbo.Alerts a JOIN dbo.Units u ON u.UnitId=a.UnitId
        WHERE u.SiteId=@SiteId AND a.AlertType='OverdueDues' AND a.ClosedAt IS NULL
          AND NOT EXISTS (SELECT 1 FROM @Eligible e WHERE e.UnitId=a.UnitId);
        DECLARE @Closed int=@@ROWCOUNT;
        INSERT dbo.Alerts(UnitId,AlertType,Description)
        SELECT e.UnitId,'OverdueDues',CONCAT(e.OverdueCount,N' gecikmiş ve ödenmemiş aidat var.')
        FROM @Eligible e
        WHERE NOT EXISTS (SELECT 1 FROM dbo.Alerts a WHERE a.UnitId=e.UnitId AND a.AlertType='OverdueDues' AND a.ClosedAt IS NULL);
        DECLARE @Opened int=@@ROWCOUNT;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
    SELECT @Opened AS OpenedCount,@Closed AS ClosedCount;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_CreateMaintenanceRequest
    @ActorUserId int,@UnitId int,@CategoryId int,@Description nvarchar(2000),@TargetDate date,
    @RequestId int=NULL OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @RequestId=NULL;
    DECLARE @Today date=dbo.fn_BusinessDate();
    IF NULLIF(LTRIM(RTRIM(@Description)),N'') IS NULL OR @TargetDate IS NULL OR @TargetDate<@Today
       OR NOT EXISTS (SELECT 1 FROM dbo.MaintenanceCategories WHERE CategoryId=@CategoryId)
        THROW 52020,N'Talep açıklaması, kategorisi veya hedef tarihi geçersiz.',1;
    INSERT dbo.MaintenanceRequests(SiteId,UnitId,CategoryId,CreatedByUserId,Description,TargetDate)
    SELECT u.SiteId,u.UnitId,@CategoryId,@ActorUserId,@Description,@TargetDate
    FROM dbo.Units u
    JOIN dbo.Users usr ON usr.UserId=@ActorUserId
    WHERE u.UnitId=@UnitId AND u.IsActive=1 AND dbo.fn_HasSiteRole(@ActorUserId,u.SiteId,'Resident')=1
      AND EXISTS (SELECT 1 FROM dbo.UnitResidents ur WHERE ur.UnitId=u.UnitId AND ur.ResidentId=usr.ResidentId
                  AND ur.StartDate<=@Today AND (ur.EndDate IS NULL OR ur.EndDate>=@Today));
    IF @@ROWCOUNT<>1 THROW 52021,N'Bu bölüm için geçerli sakin ilişkiniz veya yetkiniz yok.',1;
    SET @RequestId=CONVERT(int,SCOPE_IDENTITY());
    SELECT @RequestId AS RequestId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_UpdateMaintenanceRequest
    @ActorUserId int,@RequestId int,@Status varchar(16),@Priority varchar(10),
    @AssignedStaffId int=NULL,@ResolutionNote nvarchar(2000)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @PreviousContext sql_variant=SESSION_CONTEXT(N'SmartResidence.Actor');
    IF @Status IS NULL OR @Status NOT IN ('Open','InProgress','Closed','Cancelled')
       OR @Priority IS NULL OR @Priority NOT IN ('Low','Normal','High','Urgent')
        THROW 52022,N'Talep durumu veya önceliği geçersiz.',1;
    BEGIN TRY
        EXEC sys.sp_set_session_context @key=N'SmartResidence.Actor',@value=@ActorUserId;
        UPDATE r SET Status=@Status,Priority=@Priority,AssignedStaffId=@AssignedStaffId,ResolutionNote=@ResolutionNote
        FROM dbo.MaintenanceRequests r
        WHERE r.RequestId=@RequestId AND dbo.fn_HasSiteRole(@ActorUserId,r.SiteId,'SiteAdministrator')=1
          AND (@AssignedStaffId IS NULL OR EXISTS (SELECT 1 FROM dbo.Staff s WHERE s.StaffId=@AssignedStaffId AND s.SiteId=r.SiteId AND s.IsActive=1));
        IF @@ROWCOUNT<>1 THROW 52023,N'Talep veya görevli bulunamadı ya da yönetici yetkisi yok.',1;
        EXEC sys.sp_set_session_context @key=N'SmartResidence.Actor',@value=@PreviousContext;
    END TRY
    BEGIN CATCH
        EXEC sys.sp_set_session_context @key=N'SmartResidence.Actor',@value=@PreviousContext;
        THROW;
    END CATCH;
    SELECT @RequestId AS RequestId,@Status AS Status;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_AssignResidentToUnit
    @ActorUserId int,@UnitId int,@ResidentId int,@RelationshipType varchar(6),@StartDate date,@EndDate date=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @RelationshipType IS NULL OR @RelationshipType NOT IN ('Owner','Tenant') OR @StartDate IS NULL
       OR @EndDate<@StartDate OR NOT EXISTS (SELECT 1 FROM dbo.Residents WHERE ResidentId=@ResidentId)
        THROW 52024,N'İkamet bilgileri geçersiz.',1;
    INSERT dbo.UnitResidents(UnitId,ResidentId,RelationshipType,StartDate,EndDate)
    SELECT UnitId,@ResidentId,@RelationshipType,@StartDate,@EndDate FROM dbo.Units
    WHERE UnitId=@UnitId AND dbo.fn_HasSiteRole(@ActorUserId,SiteId,'SiteAdministrator')=1;
    IF @@ROWCOUNT<>1 THROW 52001,N'Site işlemi için yönetici yetkisi gerekir.',1;
    SELECT CONVERT(int,SCOPE_IDENTITY()) AS UnitResidentId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_RecordExpense
    @ActorUserId int,@AccountId int,@ExpenseTypeId int,@ExpenseDate date,
    @Description nvarchar(1000),@Amount decimal(19,2),@DocumentNumber nvarchar(80)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @Amount IS NULL OR @Amount<=0 OR @ExpenseDate IS NULL OR @ExpenseDate>dbo.fn_BusinessDate()
       OR NULLIF(LTRIM(RTRIM(@Description)),N'') IS NULL OR NULLIF(LTRIM(RTRIM(@DocumentNumber)),N'') IS NULL
       OR NOT EXISTS (SELECT 1 FROM dbo.ExpenseTypes WHERE ExpenseTypeId=@ExpenseTypeId)
        THROW 52025,N'Gider tutarı, tarihi, türü veya belge bilgisi geçersiz.',1;
    INSERT dbo.Expenses(AccountId,ExpenseTypeId,ExpenseDate,Description,Amount,DocumentNumber)
    SELECT AccountId,@ExpenseTypeId,@ExpenseDate,@Description,@Amount,@DocumentNumber FROM dbo.Accounts
    WHERE AccountId=@AccountId AND IsActive=1 AND dbo.fn_HasSiteRole(@ActorUserId,SiteId,'SiteAdministrator')=1;
    IF @@ROWCOUNT<>1 THROW 52001,N'Etkin gider hesabı ve site yönetici yetkisi gerekir.',1;
    SELECT CONVERT(int,SCOPE_IDENTITY()) AS ExpenseId;
END;
GO
