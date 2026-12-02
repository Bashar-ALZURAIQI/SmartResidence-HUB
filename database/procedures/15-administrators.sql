-- Yönetici hesabı ve site yetkisi yönetimi yalnızca yetkili site kapsamında çalışır.
-- Aktör kimliği güvenilir sunucu oturumundan gelir; form alanından okunmaz.
CREATE OR ALTER PROCEDURE dbo.usp_WebAdministrators
    @ActorUserId int,@SiteId int=NULL,@Search nvarchar(100)=NULL,@Active bit=NULL,@Page int=1
AS
BEGIN
    SET NOCOUNT ON;
    IF @Page IS NULL OR @Page NOT BETWEEN 1 AND 100000
        THROW 53001,N'Sayfalama geçersiz.',1;
    IF NOT EXISTS (SELECT 1 FROM dbo.UserRoles ur
        WHERE ur.UserId=@ActorUserId
          AND dbo.fn_HasSiteRole(@ActorUserId,ur.SiteId,'SiteAdministrator')=1)
        THROW 52001,N'Bu işlem için yetkiniz yok.',1;
    IF @SiteId IS NOT NULL AND dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Bu işlem için yetkiniz yok.',1;

    DECLARE @Text nvarchar(100)=NULLIF(LTRIM(RTRIM(@Search)),N'');
    DECLARE @Offset int=(@Page-1)*20;
    DECLARE @Role int=(SELECT RoleId FROM dbo.Roles WHERE Code='SiteAdministrator');
    DECLARE @PageUsers TABLE(UserId int NOT NULL PRIMARY KEY);

    ;WITH Scoped AS (
        SELECT u.UserId,u.Username,u.IsActive
        FROM dbo.Users u
        WHERE EXISTS (SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Sites s ON s.SiteId=ur.SiteId
            WHERE ur.UserId=u.UserId AND ur.RoleId=@Role AND s.IsActive=1
              AND dbo.fn_HasSiteRole(@ActorUserId,ur.SiteId,'SiteAdministrator')=1)
          AND (@SiteId IS NULL OR EXISTS (SELECT 1 FROM dbo.UserRoles f
              WHERE f.UserId=u.UserId AND f.SiteId=@SiteId AND f.RoleId=@Role))
          AND (@Text IS NULL OR u.Username LIKE N'%'+@Text+N'%')
          AND (@Active IS NULL OR u.IsActive=@Active)
    )
    INSERT @PageUsers(UserId)
    SELECT UserId FROM Scoped ORDER BY Username,UserId
        OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;

    DECLARE @Total int=(
        SELECT COUNT(*) FROM dbo.Users u
        WHERE EXISTS (SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Sites s ON s.SiteId=ur.SiteId
            WHERE ur.UserId=u.UserId AND ur.RoleId=@Role AND s.IsActive=1
              AND dbo.fn_HasSiteRole(@ActorUserId,ur.SiteId,'SiteAdministrator')=1)
          AND (@SiteId IS NULL OR EXISTS (SELECT 1 FROM dbo.UserRoles f
              WHERE f.UserId=u.UserId AND f.SiteId=@SiteId AND f.RoleId=@Role))
          AND (@Text IS NULL OR u.Username LIKE N'%'+@Text+N'%')
          AND (@Active IS NULL OR u.IsActive=@Active));

    SELECT u.UserId AS [Kimlik],u.Username AS [Kullanıcı adı],u.IsActive AS [Durum],
        (SELECT COUNT(*) FROM dbo.UserRoles c
            WHERE c.UserId=u.UserId AND c.RoleId=@Role
              AND dbo.fn_HasSiteRole(@ActorUserId,c.SiteId,'SiteAdministrator')=1) AS [Site sayısı],
        CONVERT(bit,CASE WHEN u.UserId=@ActorUserId THEN 0
            WHEN EXISTS (SELECT 1 FROM dbo.UserRoles x
                WHERE x.UserId=u.UserId AND x.RoleId=@Role
                  AND dbo.fn_HasSiteRole(@ActorUserId,x.SiteId,'SiteAdministrator')=0) THEN 0
            ELSE 1 END) AS [Yönetilebilir],
        @Total AS [__Total]
    FROM dbo.Users u JOIN @PageUsers p ON p.UserId=u.UserId
    ORDER BY u.Username,u.UserId;

    SELECT ur.UserId AS [Kimlik],ur.SiteId AS [Site kimliği],s.Name AS [Site],s.IsActive AS [Etkin]
    FROM dbo.UserRoles ur JOIN @PageUsers p ON p.UserId=ur.UserId
    JOIN dbo.Sites s ON s.SiteId=ur.SiteId
    WHERE ur.RoleId=@Role
      AND dbo.fn_HasSiteRole(@ActorUserId,ur.SiteId,'SiteAdministrator')=1
    ORDER BY s.Name,s.SiteId;

    SELECT s.SiteId AS [Kimlik],s.Name AS [Site],s.IsActive AS [Etkin],
        (SELECT COUNT(*) FROM dbo.UserRoles ar JOIN dbo.Users au ON au.UserId=ar.UserId
            WHERE ar.SiteId=s.SiteId AND ar.RoleId=@Role AND au.IsActive=1) AS [Etkin yönetici]
    FROM dbo.Sites s
    WHERE dbo.fn_HasSiteRole(@ActorUserId,s.SiteId,'SiteAdministrator')=1
    ORDER BY s.Name,s.SiteId;

    SELECT TOP (20) DATEADD(hour,3,l.OccurredAt) AS [Tarih],COALESCE(a.Username,N'Sistem') AS [Yapan],
        COALESCE(t.Username,N'—') AS [Hesap],s.Name AS [Site],l.ActionCode AS [İşlem]
    FROM dbo.AuditLogs l
    JOIN dbo.Sites s ON s.SiteId=l.SiteId
    LEFT JOIN dbo.Users a ON a.UserId=l.ActorUserId
    LEFT JOIN dbo.Users t ON t.UserId=l.EntityId
    WHERE l.EntityType='Administrator'
      AND dbo.fn_HasSiteRole(@ActorUserId,l.SiteId,'SiteAdministrator')=1
    ORDER BY l.OccurredAt DESC,l.AuditLogId DESC;
END;
GO

-- Yeni hesap oluşturma ve kimlik, durum veya parola güncellemesi.
-- Çok siteli hesapta değişiklik tüm siteleri etkilediği için aktör her sitede yetkili olmalıdır.
CREATE OR ALTER PROCEDURE dbo.usp_WebSaveAdministrator
    @ActorUserId int,@Id int=NULL,@Username nvarchar(100),@Active bit,@Hash nvarchar(512)=NULL,
    @SiteIds nvarchar(4000)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NULLIF(LTRIM(RTRIM(@Username)),N'') IS NULL OR @Active IS NULL
       OR (@Id IS NULL AND @Hash IS NULL)
       OR (@Hash IS NOT NULL AND (LEN(@Hash)<32 OR LEN(@Hash)>512))
        THROW 53001,N'Hesap bilgileri geçersiz.',1;
    SET @Username=LTRIM(RTRIM(@Username));
    IF LEN(@Username)>100 OR CHARINDEX(N' ',@Username)>0
       OR CHARINDEX(CHAR(9),@Username)>0 OR CHARINDEX(CHAR(10),@Username)>0
       OR CHARINDEX(CHAR(13),@Username)>0
        THROW 53001,N'Hesap bilgileri geçersiz.',1;

    BEGIN TRANSACTION;
    DECLARE @Lock int;
    EXEC @Lock=sys.sp_getapplock @Resource=N'SmartResidence.Administrators',
        @LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=15000;
    IF @Lock<0 THROW 52003,N'Yönetici işlemi kilit bekleme süresini aştı.',1;
    DECLARE @Role int=(SELECT RoleId FROM dbo.Roles WHERE Code='SiteAdministrator');
    IF @Role IS NULL THROW 53001,N'Hesap bilgileri geçersiz.',1;
    IF NOT EXISTS (SELECT 1 FROM dbo.UserRoles ur
        WHERE ur.UserId=@ActorUserId AND ur.RoleId=@Role
          AND dbo.fn_HasSiteRole(@ActorUserId,ur.SiteId,'SiteAdministrator')=1)
        THROW 52001,N'Bu işlem için yetkiniz yok.',1;
    IF EXISTS (SELECT 1 FROM dbo.Users WITH(UPDLOCK,HOLDLOCK)
        WHERE Username=@Username AND (@Id IS NULL OR UserId<>@Id))
        THROW 53043,N'Kullanıcı adı kullanımda.',1;

    IF @Id IS NULL
    BEGIN
        DECLARE @Requested TABLE(SiteId int NOT NULL PRIMARY KEY);
        INSERT @Requested(SiteId)
        SELECT DISTINCT v.SiteId FROM (
            SELECT TRY_CONVERT(int,LTRIM(RTRIM(value))) AS SiteId
            FROM STRING_SPLIT(COALESCE(@SiteIds,N''),N',')
        ) v WHERE v.SiteId IS NOT NULL;
        IF NOT EXISTS (SELECT 1 FROM @Requested)
            THROW 53001,N'En az bir site seçin.',1;
        IF EXISTS (SELECT 1 FROM @Requested r WHERE NOT EXISTS (
            SELECT 1 FROM dbo.Sites s WHERE s.SiteId=r.SiteId AND s.IsActive=1))
            THROW 53001,N'Pasif siteye yönetici atanamaz.',1;
        IF EXISTS (SELECT 1 FROM @Requested r
            WHERE dbo.fn_HasSiteRole(@ActorUserId,r.SiteId,'SiteAdministrator')=0)
            THROW 52001,N'Bu işlem için yetkiniz yok.',1;

        INSERT dbo.Users(ResidentId,Username,PasswordHash,IsActive)
        VALUES(NULL,@Username,@Hash,@Active);
        SET @Id=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.UserRoles(UserId,SiteId,RoleId)
        SELECT @Id,r.SiteId,@Role FROM @Requested r;
        INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode)
        SELECT r.SiteId,@ActorUserId,'Administrator',@Id,'Create' FROM @Requested r;
    END
    ELSE
    BEGIN
        IF @Id=@ActorUserId
            THROW 52001,N'Kendi yönetici hesabınızı bu ekrandan değiştiremezsiniz.',1;
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WITH(UPDLOCK,HOLDLOCK) WHERE UserId=@Id)
            THROW 53001,N'Hesap bilgileri geçersiz.',1;
        IF NOT EXISTS (SELECT 1 FROM dbo.UserRoles WITH(UPDLOCK,HOLDLOCK)
            WHERE UserId=@Id AND RoleId=@Role)
            THROW 52001,N'Hesap yönetici hesabı değil.',1;
        IF EXISTS (SELECT 1 FROM dbo.UserRoles ur
            WHERE ur.UserId=@Id AND ur.RoleId=@Role
              AND dbo.fn_HasSiteRole(@ActorUserId,ur.SiteId,'SiteAdministrator')=0)
            THROW 52001,N'Hesap başka bir sitenin yöneticisi.',1;

        DECLARE @WasActive bit=(SELECT IsActive FROM dbo.Users WHERE UserId=@Id);
        IF @WasActive=1 AND @Active=0 AND EXISTS (
            SELECT 1 FROM dbo.UserRoles ur
            WHERE ur.UserId=@Id AND ur.RoleId=@Role
              AND NOT EXISTS (SELECT 1 FROM dbo.UserRoles x JOIN dbo.Users xu ON xu.UserId=x.UserId
                  WHERE x.SiteId=ur.SiteId AND x.RoleId=@Role AND xu.IsActive=1 AND x.UserId<>@Id))
            THROW 52002,N'Her sitede en az bir etkin yönetici kalmalıdır.',1;

        UPDATE dbo.Users
        SET Username=@Username,IsActive=@Active,
            PasswordHash=CASE WHEN @Hash IS NULL THEN PasswordHash ELSE @Hash END
        WHERE UserId=@Id;
        DECLARE @Action varchar(32)=CASE WHEN @Hash IS NOT NULL THEN 'PasswordReset'
            WHEN @WasActive=1 AND @Active=0 THEN 'Deactivate'
            WHEN @WasActive=0 AND @Active=1 THEN 'Activate' ELSE 'Update' END;
        INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode)
        SELECT DISTINCT ur.SiteId,@ActorUserId,'Administrator',@Id,@Action
        FROM dbo.UserRoles ur WHERE ur.UserId=@Id AND ur.RoleId=@Role;
    END;
    COMMIT TRANSACTION;
    SELECT @Id AS [Kimlik];
END;
GO

-- Tek site yetkisi ekleme veya kaldırma. Son etkin yönetici ve son site korunur.
CREATE OR ALTER PROCEDURE dbo.usp_WebSetAdministratorSite
    @ActorUserId int,@UserId int,@SiteId int,@Grant bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @Grant IS NULL OR @UserId IS NULL OR @SiteId IS NULL OR @UserId<=0 OR @SiteId<=0
        THROW 53001,N'Hesap bilgileri geçersiz.',1;

    BEGIN TRANSACTION;
    DECLARE @Lock int;
    EXEC @Lock=sys.sp_getapplock @Resource=N'SmartResidence.Administrators',
        @LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=15000;
    IF @Lock<0 THROW 52003,N'Yönetici işlemi kilit bekleme süresini aştı.',1;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Bu işlem için yetkiniz yok.',1;
    IF @UserId=@ActorUserId
        THROW 52001,N'Kendi yönetici hesabınızı bu ekrandan değiştiremezsiniz.',1;

    DECLARE @Role int=(SELECT RoleId FROM dbo.Roles WHERE Code='SiteAdministrator');
    IF @Role IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.Users WITH(UPDLOCK,HOLDLOCK) WHERE UserId=@UserId)
        THROW 53001,N'Hesap bilgileri geçersiz.',1;
    IF NOT EXISTS (SELECT 1 FROM dbo.UserRoles WHERE UserId=@UserId AND RoleId=@Role)
        THROW 52001,N'Hesap yönetici hesabı değil.',1;

    IF @Grant=1
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@UserId AND IsActive=1)
            THROW 53001,N'Pasif hesaba site yetkisi verilemez.',1;
        IF EXISTS (SELECT 1 FROM dbo.UserRoles WHERE UserId=@UserId AND SiteId=@SiteId AND RoleId=@Role)
            THROW 53001,N'Hesap bu sitenin zaten yöneticisi.',1;
        INSERT dbo.UserRoles(UserId,SiteId,RoleId) VALUES(@UserId,@SiteId,@Role);
        INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode)
        VALUES(@SiteId,@ActorUserId,'Administrator',@UserId,'SiteGrant');
    END
    ELSE
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.UserRoles WITH(UPDLOCK,HOLDLOCK)
            WHERE UserId=@UserId AND SiteId=@SiteId AND RoleId=@Role)
            THROW 53001,N'Hesap bu sitenin yöneticisi değil.',1;
        IF EXISTS (SELECT 1 FROM dbo.Users WHERE UserId=@UserId AND IsActive=1)
           AND (SELECT COUNT(*) FROM dbo.UserRoles x JOIN dbo.Users xu ON xu.UserId=x.UserId
                WHERE x.SiteId=@SiteId AND x.RoleId=@Role AND xu.IsActive=1 AND x.UserId<>@UserId)=0
            THROW 52002,N'Sitenin son etkin yöneticisi kaldırılamaz.',1;
        IF (SELECT COUNT(*) FROM dbo.UserRoles WHERE UserId=@UserId AND RoleId=@Role)=1
            THROW 52002,N'Hesabın son site yetkisi kaldırılamaz; hesabı pasife alın.',1;
        DELETE dbo.UserRoles WHERE UserId=@UserId AND SiteId=@SiteId AND RoleId=@Role;
        INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode)
        VALUES(@SiteId,@ActorUserId,'Administrator',@UserId,'SiteRevoke');
    END;
    COMMIT TRANSACTION;
END;
GO

-- Rol ataması değişen hesabın eski oturumu bir sonraki istekte reddedilir.
CREATE OR ALTER TRIGGER dbo.trg_UserRoles_RevokeWebSession ON dbo.UserRoles
AFTER INSERT,UPDATE,DELETE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE u SET SecurityStamp=NEWID()
    FROM dbo.Users u
    WHERE u.UserId IN (SELECT UserId FROM inserted UNION SELECT UserId FROM deleted);
END;
GO
