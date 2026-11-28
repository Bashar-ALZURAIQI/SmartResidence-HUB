-- Parola karması yalnızca güvenilir uygulamanın giriş sorgusunda döner.
CREATE OR ALTER PROCEDURE dbo.usp_WebLogin @Username nvarchar(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT UserId,PasswordHash FROM dbo.Users WHERE Username=@Username AND IsActive=1;
    SELECT DISTINCT r.Code FROM dbo.Users u JOIN dbo.UserRoles ur ON ur.UserId=u.UserId
    JOIN dbo.Roles r ON r.RoleId=ur.RoleId JOIN dbo.Sites s ON s.SiteId=ur.SiteId
    WHERE u.Username=@Username AND u.IsActive=1 AND (s.IsActive=1 OR r.Code='SiteAdministrator');
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_WebIdentity @ActorUserId int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Username FROM dbo.Users WHERE UserId=@ActorUserId AND IsActive=1;
    SELECT DISTINCT r.Code FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId
    JOIN dbo.Sites s ON s.SiteId=ur.SiteId
    WHERE ur.UserId=@ActorUserId AND (s.IsActive=1 OR r.Code='SiteAdministrator');
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_WebAdminSites @ActorUserId int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.SiteId,s.Name,s.IsActive FROM dbo.Sites s
    WHERE EXISTS (SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId
                  JOIN dbo.Users u ON u.UserId=ur.UserId
                  WHERE ur.SiteId=s.SiteId AND ur.UserId=@ActorUserId AND u.IsActive=1 AND r.Code='SiteAdministrator')
    ORDER BY s.IsActive DESC,s.Name;
END;
GO
CREATE OR ALTER PROCEDURE dbo.usp_WebAlertSites
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.SiteId,MIN(ur.UserId) AS ActorUserId FROM dbo.Sites s
    JOIN dbo.Settings st ON st.SiteId=s.SiteId JOIN dbo.UserRoles ur ON ur.SiteId=s.SiteId
    JOIN dbo.Roles r ON r.RoleId=ur.RoleId JOIN dbo.Users u ON u.UserId=ur.UserId
    WHERE s.IsActive=1 AND u.IsActive=1 AND r.Code='SiteAdministrator'
    GROUP BY s.SiteId;
END;
GO
