-- Tanım ve sakin işlemlerinde kimlik ve site kapsamı SQL'de doğrulanır.
CREATE OR ALTER PROCEDURE dbo.usp_WebSaveDefinition
    @ActorUserId int,@SiteId int,@Entity varchar(20),@Action varchar(12),
    @Id int=0,@Name nvarchar(160)=NULL,@Code nvarchar(24)=NULL,@Active bit=1,
    @BlockId int=NULL,@UnitTypeId int=NULL,@Floor smallint=NULL,@Area decimal(9,2)=NULL,
    @Year smallint=NULL,@Amount decimal(19,2)=NULL,@DueDay tinyint=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @Action NOT IN ('Save','Delete') OR @Action IS NULL OR @Id IS NULL OR @Id<0 OR (@Action='Delete' AND @Id=0)
        THROW 53001,N'İşlem türü geçersiz.',1;
    IF NOT EXISTS (SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId
        JOIN dbo.Users u ON u.UserId=ur.UserId
        WHERE ur.SiteId=@SiteId AND ur.UserId=@ActorUserId AND u.IsActive=1 AND r.Code='SiteAdministrator')
        THROW 52001,N'Site işlemi için yönetici yetkisi gerekir.',1;
    IF @Entity<> 'Site' AND dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    IF @Id>0 AND (
        (@Entity='Site' AND @Id<>@SiteId)
        OR (@Entity='Block' AND NOT EXISTS(SELECT 1 FROM dbo.Blocks WHERE BlockId=@Id AND SiteId=@SiteId))
        OR (@Entity='Unit' AND NOT EXISTS(SELECT 1 FROM dbo.Units WHERE UnitId=@Id AND SiteId=@SiteId))
        OR (@Entity='Tariff' AND NOT EXISTS(SELECT 1 FROM dbo.DuesTariffs WHERE TariffId=@Id AND SiteId=@SiteId))
    ) THROW 52001,N'Kayıt seçilen site kapsamında değil.',1;
    IF @Action='Save' AND @Entity<>'Tariff' AND NULLIF(LTRIM(RTRIM(@Name)),N'') IS NULL
        THROW 53002,N'Ad veya bölüm numarası gereklidir.',1;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @Entity='Site'
        BEGIN
            IF @Action='Delete'
            BEGIN
                IF @Id<>@SiteId THROW 52001,N'Site kapsamı geçersiz.',1;
                DELETE dbo.UserRoles WHERE SiteId=@Id;
                DELETE dbo.Settings WHERE SiteId=@Id;
                DELETE dbo.Sites WHERE SiteId=@Id;
            END
            ELSE IF @Id=0
            BEGIN
                IF NULLIF(LTRIM(RTRIM(@Code)),N'') IS NULL THROW 53003,N'Site kodu gereklidir.',1;
                INSERT dbo.Sites(Code,Name,IsActive) VALUES(@Code,@Name,@Active);
                DECLARE @NewSite int=CONVERT(int,SCOPE_IDENTITY());
                INSERT dbo.Settings(SiteId,DailyLateFee) VALUES(@NewSite,0);
                INSERT dbo.UserRoles SELECT @ActorUserId,@NewSite,RoleId FROM dbo.Roles WHERE Code='SiteAdministrator';
            END
            ELSE UPDATE dbo.Sites SET Code=@Code,Name=@Name,IsActive=@Active WHERE SiteId=@Id AND SiteId=@SiteId;
        END
        ELSE IF @Entity='Block'
        BEGIN
            IF @Action='Delete' DELETE dbo.Blocks WHERE BlockId=@Id AND SiteId=@SiteId;
            ELSE IF @Id=0 INSERT dbo.Blocks(SiteId,Name,IsActive) VALUES(@SiteId,@Name,@Active);
            ELSE UPDATE dbo.Blocks SET Name=@Name,IsActive=@Active WHERE BlockId=@Id AND SiteId=@SiteId;
        END
        ELSE IF @Entity='Unit'
        BEGIN
            IF @Action='Delete' DELETE dbo.Units WHERE UnitId=@Id AND SiteId=@SiteId;
            ELSE IF @Id=0 INSERT dbo.Units(SiteId,BlockId,UnitTypeId,UnitNumber,Floor,GrossArea,IsActive)
                VALUES(@SiteId,@BlockId,@UnitTypeId,@Name,@Floor,@Area,@Active);
            ELSE UPDATE dbo.Units SET BlockId=@BlockId,UnitTypeId=@UnitTypeId,UnitNumber=@Name,Floor=@Floor,GrossArea=@Area,IsActive=@Active
                WHERE UnitId=@Id AND SiteId=@SiteId;
        END
        ELSE IF @Entity='Tariff'
        BEGIN
            IF @Action='Delete' DELETE dbo.DuesTariffs WHERE TariffId=@Id AND SiteId=@SiteId;
            ELSE IF @Id=0 INSERT dbo.DuesTariffs(SiteId,UnitTypeId,TariffYear,MonthlyAmount,DueDay)
                VALUES(@SiteId,@UnitTypeId,@Year,@Amount,@DueDay);
            ELSE UPDATE dbo.DuesTariffs SET UnitTypeId=@UnitTypeId,TariffYear=@Year,MonthlyAmount=@Amount,DueDay=@DueDay
                WHERE TariffId=@Id AND SiteId=@SiteId;
        END
        ELSE IF @Entity='UnitType'
        BEGIN
            IF EXISTS(SELECT SiteId FROM dbo.Units WHERE UnitTypeId=@Id AND dbo.fn_HasSiteRole(@ActorUserId,SiteId,'SiteAdministrator')=0
                      UNION ALL SELECT SiteId FROM dbo.DuesTariffs WHERE UnitTypeId=@Id AND dbo.fn_HasSiteRole(@ActorUserId,SiteId,'SiteAdministrator')=0)
                THROW 53004,N'Bu ortak tanım başka yetkili site tarafından kullanılıyor.',1;
            IF @Action='Delete' DELETE dbo.UnitTypes WHERE UnitTypeId=@Id;
            ELSE IF @Id=0 INSERT dbo.UnitTypes(Name) VALUES(@Name);
            ELSE UPDATE dbo.UnitTypes SET Name=@Name WHERE UnitTypeId=@Id;
        END
        ELSE IF @Entity='ExpenseType'
        BEGIN
            IF EXISTS(SELECT 1 FROM dbo.Expenses e JOIN dbo.Accounts a ON a.AccountId=e.AccountId
                      WHERE e.ExpenseTypeId=@Id AND dbo.fn_HasSiteRole(@ActorUserId,a.SiteId,'SiteAdministrator')=0)
                THROW 53004,N'Bu ortak tanım başka yetkili site tarafından kullanılıyor.',1;
            IF @Action='Delete' DELETE dbo.ExpenseTypes WHERE ExpenseTypeId=@Id;
            ELSE IF @Id=0 INSERT dbo.ExpenseTypes(Name) VALUES(@Name);
            ELSE UPDATE dbo.ExpenseTypes SET Name=@Name WHERE ExpenseTypeId=@Id;
        END
        ELSE THROW 53005,N'Tanım türü geçersiz.',1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebSaveResident
    @ActorUserId int,@SiteId int,@ResidentId int,@FullName nvarchar(160),@Phone nvarchar(32)=NULL,
    @Email nvarchar(254)=NULL,@UnitId int=NULL,@RelationshipType varchar(6)=NULL,@StartDate date=NULL,@EndDate date=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Site işlemi için yönetici yetkisi gerekir.',1;
    IF NULLIF(LTRIM(RTRIM(@FullName)),N'') IS NULL THROW 53006,N'Sakin adı gereklidir.',1;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @ResidentId=0
        BEGIN
            IF @UnitId IS NULL OR NOT EXISTS(SELECT 1 FROM dbo.Units WHERE UnitId=@UnitId AND SiteId=@SiteId)
                THROW 53007,N'Yeni sakin için bu siteden bir bölüm seçin.',1;
            INSERT dbo.Residents(FullName,Phone,Email) VALUES(@FullName,@Phone,@Email);
            SET @ResidentId=CONVERT(int,SCOPE_IDENTITY());
            EXEC dbo.usp_AssignResidentToUnit @ActorUserId,@UnitId,@ResidentId,@RelationshipType,@StartDate,@EndDate;
        END
        ELSE
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.UnitResidents ur JOIN dbo.Units u ON u.UnitId=ur.UnitId
                WHERE ur.ResidentId=@ResidentId AND u.SiteId=@SiteId)
                OR EXISTS(SELECT 1 FROM dbo.UnitResidents ur JOIN dbo.Units u ON u.UnitId=ur.UnitId
                WHERE ur.ResidentId=@ResidentId AND dbo.fn_HasSiteRole(@ActorUserId,u.SiteId,'SiteAdministrator')=0)
                THROW 52001,N'Sakin bu yönetim kapsamına ait değil.',1;
            UPDATE dbo.Residents SET FullName=@FullName,Phone=@Phone,Email=@Email WHERE ResidentId=@ResidentId;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebEditRelation
    @ActorUserId int,@SiteId int,@Id int=0,@UnitId int=NULL,@ResidentId int=NULL,
    @RelationshipType varchar(6)=NULL,@StartDate date=NULL,@EndDate date=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Site işlemi için yönetici yetkisi gerekir.',1;
    IF @Id>0
    BEGIN
        UPDATE ur SET EndDate=@EndDate
        FROM dbo.UnitResidents ur JOIN dbo.Units u ON u.UnitId=ur.UnitId
        WHERE ur.UnitResidentId=@Id AND u.SiteId=@SiteId;
        IF @@ROWCOUNT<>1 THROW 53008,N'İkamet ilişkisi bulunamadı.',1;
        RETURN;
    END;
    IF NOT EXISTS(SELECT 1 FROM dbo.Units WHERE UnitId=@UnitId AND SiteId=@SiteId)
       OR NOT EXISTS(SELECT 1 FROM dbo.UnitResidents ur JOIN dbo.Units u ON u.UnitId=ur.UnitId
           WHERE ur.ResidentId=@ResidentId AND u.SiteId=@SiteId)
        THROW 53008,N'Bölüm veya sakin bu site kapsamında bulunamadı.',1;
    EXEC dbo.usp_AssignResidentToUnit @ActorUserId,@UnitId,@ResidentId,@RelationshipType,@StartDate,@EndDate;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebGenerateDues
    @ActorUserId int,@SiteId int,@BillingPeriod date,@UnitTypeId int=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Site işlemi için yönetici yetkisi gerekir.',1;
    IF @UnitTypeId IS NULL
    BEGIN
        EXEC dbo.usp_GenerateMonthlyDues @ActorUserId,@SiteId,@BillingPeriod;
        RETURN;
    END;
    DECLARE @UnitId int;
    DECLARE units CURSOR LOCAL FAST_FORWARD FOR
        SELECT UnitId FROM dbo.Units WHERE SiteId=@SiteId AND UnitTypeId=@UnitTypeId AND IsActive=1;
    BEGIN TRY
        BEGIN TRANSACTION;
        OPEN units;
        FETCH NEXT FROM units INTO @UnitId;
        WHILE @@FETCH_STATUS=0
        BEGIN
            EXEC dbo.usp_GenerateMonthlyDues @ActorUserId,@SiteId,@BillingPeriod,@UnitId;
            FETCH NEXT FROM units INTO @UnitId;
        END;
        CLOSE units;
        DEALLOCATE units;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
