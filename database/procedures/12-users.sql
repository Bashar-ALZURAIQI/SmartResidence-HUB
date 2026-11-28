-- Oturum sürümü hesap güvenliği değiştiğinde sunucuda yenilenir.
IF COL_LENGTH(N'dbo.Users',N'SecurityStamp') IS NULL
    ALTER TABLE dbo.Users ADD SecurityStamp uniqueidentifier NOT NULL CONSTRAINT DF_Users_SecurityStamp DEFAULT NEWID();
GO

CREATE OR ALTER TRIGGER dbo.trg_Users_RevokeWebSession ON dbo.Users AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(PasswordHash) OR UPDATE(IsActive) OR UPDATE(ResidentId) OR UPDATE(Username)) RETURN;
    UPDATE u SET SecurityStamp=NEWID()
    FROM dbo.Users u JOIN inserted i ON i.UserId=u.UserId JOIN deleted d ON d.UserId=u.UserId
    WHERE i.PasswordHash COLLATE Latin1_General_100_BIN2<>d.PasswordHash COLLATE Latin1_General_100_BIN2
       OR i.IsActive<>d.IsActive OR ISNULL(i.ResidentId,0)<>ISNULL(d.ResidentId,0)
       OR i.Username COLLATE Latin1_General_100_BIN2<>d.Username COLLATE Latin1_General_100_BIN2;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebSessionLogin @Username nvarchar(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT UserId,PasswordHash,SecurityStamp FROM dbo.Users WHERE Username=@Username AND IsActive=1;
    SELECT DISTINCT r.Code FROM dbo.Users u JOIN dbo.UserRoles ur ON ur.UserId=u.UserId
    JOIN dbo.Roles r ON r.RoleId=ur.RoleId JOIN dbo.Sites s ON s.SiteId=ur.SiteId
    WHERE u.Username=@Username AND u.IsActive=1 AND (s.IsActive=1 OR r.Code='SiteAdministrator');
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebSessionIdentity @ActorUserId int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Username,SecurityStamp FROM dbo.Users WHERE UserId=@ActorUserId AND IsActive=1;
    SELECT DISTINCT r.Code FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId JOIN dbo.Sites s ON s.SiteId=ur.SiteId
    WHERE ur.UserId=@ActorUserId AND (s.IsActive=1 OR r.Code='SiteAdministrator');
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebResidentAccounts @ActorUserId int,@SiteId int
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    DECLARE @ResidentRole int=(SELECT RoleId FROM dbo.Roles WHERE Code='Resident');
    SELECT u.UserId,u.Username,u.ResidentId,p.FullName,u.IsActive
    FROM dbo.Users u JOIN dbo.Residents p ON p.ResidentId=u.ResidentId
    JOIN dbo.UserRoles ur ON ur.UserId=u.UserId AND ur.RoleId=@ResidentRole AND ur.SiteId=@SiteId
    WHERE u.UserId<>@ActorUserId AND NOT EXISTS(
        SELECT 1 FROM dbo.UserRoles x WHERE x.UserId=u.UserId AND (x.SiteId<>@SiteId OR x.RoleId<>@ResidentRole))
    ORDER BY u.Username,u.UserId;
    SELECT DISTINCT p.ResidentId,p.FullName FROM dbo.Residents p
    JOIN dbo.UnitResidents r ON r.ResidentId=p.ResidentId JOIN dbo.Units u ON u.UnitId=r.UnitId
    WHERE u.SiteId=@SiteId ORDER BY p.FullName,p.ResidentId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebSaveResidentAccount
    @ActorUserId int,@SiteId int,@Id int=NULL,@Username nvarchar(100),@ResidentId int,@Active bit,@Hash nvarchar(512)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NULLIF(@Username,N'') IS NULL OR @ResidentId IS NULL OR @Active IS NULL
       OR (@Id IS NULL AND @Hash IS NULL) OR (@Hash IS NOT NULL AND LEN(@Hash)<32)
        THROW 53001,N'Hesap bilgileri geçersiz.',1;
    BEGIN TRANSACTION;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    DECLARE @Role int=(SELECT RoleId FROM dbo.Roles WHERE Code='Resident');
    IF @Id IS NOT NULL AND (@Id=@ActorUserId OR NOT EXISTS(SELECT 1 FROM dbo.UserRoles WITH(UPDLOCK,HOLDLOCK)
        WHERE UserId=@Id AND SiteId=@SiteId AND RoleId=@Role)
        OR EXISTS(SELECT 1 FROM dbo.UserRoles WITH(UPDLOCK,HOLDLOCK)
            WHERE UserId=@Id AND (SiteId<>@SiteId OR RoleId<>@Role)))
        THROW 52001,N'Hesap bu siteye özel sakin hesabı değil.',1;
    IF NOT EXISTS (SELECT 1 FROM dbo.UnitResidents r JOIN dbo.Units u ON u.UnitId=r.UnitId
        WHERE r.ResidentId=@ResidentId AND u.SiteId=@SiteId)
        THROW 52001,N'Sakin bu siteyle ilişkili değil.',1;
    IF EXISTS(SELECT 1 FROM dbo.Users WITH(UPDLOCK,HOLDLOCK) WHERE Username=@Username AND (@Id IS NULL OR UserId<>@Id))
        THROW 53043,N'Kullanıcı adı kullanımda.',1;

    DECLARE @Action varchar(32);
    IF @Id IS NULL
    BEGIN
        INSERT dbo.Users(ResidentId,Username,PasswordHash,IsActive) VALUES(@ResidentId,@Username,@Hash,@Active);
        SET @Id=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.UserRoles(UserId,SiteId,RoleId) VALUES(@Id,@SiteId,@Role);
        SET @Action='Create';
    END
    ELSE
    BEGIN
        UPDATE dbo.Users SET Username=@Username,ResidentId=@ResidentId,IsActive=@Active,PasswordHash=COALESCE(@Hash,PasswordHash)
        WHERE UserId=@Id;
        SET @Action=CASE WHEN @Hash IS NULL THEN 'Update' ELSE 'PasswordReset' END;
    END;
    INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode) VALUES(@SiteId,@ActorUserId,'User',@Id,@Action);
    COMMIT TRANSACTION;
    SELECT @Id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebChangeOwnPassword
    @ActorUserId int,@PreviousHash nvarchar(512),@NewHash nvarchar(512)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF LEN(@NewHash)<32 OR @NewHash IS NULL THROW 53001,N'Parola karması geçersiz.',1;
    BEGIN TRANSACTION;
    UPDATE dbo.Users SET PasswordHash=@NewHash WHERE UserId=@ActorUserId AND IsActive=1
        AND PasswordHash COLLATE Latin1_General_100_BIN2=@PreviousHash COLLATE Latin1_General_100_BIN2;
    IF @@ROWCOUNT<>1 THROW 53044,N'Hesap değişti. Tekrar giriş yapın.',1;
    INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode)
    SELECT DISTINCT SiteId,@ActorUserId,'User',@ActorUserId,'PasswordChange' FROM dbo.UserRoles WHERE UserId=@ActorUserId;
    COMMIT TRANSACTION;
END;
GO
