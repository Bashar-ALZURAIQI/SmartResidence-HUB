-- Personel kimlik doğrulama rolü değildir. İstatistikler mevcut atama ve gerçek kapanış olaylarına dayanır.
IF COL_LENGTH(N'dbo.Staff',N'Specialization') IS NULL
    ALTER TABLE dbo.Staff ADD Specialization nvarchar(120) NULL;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebStaff
    @ActorUserId int,@SiteId int,@StaffId int=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    DECLARE @Today date=dbo.fn_BusinessDate();

    WITH Work AS (
        SELECT m.AssignedStaffId,
            SUM(CASE WHEN m.Status IN ('Open','InProgress') THEN 1 ELSE 0 END) AS OpenCount,
            SUM(CASE WHEN m.Status IN ('Open','InProgress') AND m.TargetDate<@Today THEN 1 ELSE 0 END) AS OverdueCount,
            SUM(CASE WHEN m.Status='Closed' THEN 1 ELSE 0 END) AS ClosedCount,
            COUNT(CASE WHEN m.Status='Closed' AND h.ClosedAt>=m.OpenedAt THEN 1 END) AS Measured,
            AVG(CASE WHEN m.Status='Closed' AND h.ClosedAt>=m.OpenedAt
                     THEN CONVERT(decimal(19,2),DATEDIFF_BIG(minute,m.OpenedAt,h.ClosedAt)) END) AS AverageMinutes
        FROM dbo.MaintenanceRequests m
        OUTER APPLY (SELECT MAX(ChangedAt) AS ClosedAt FROM dbo.MaintenanceStatusHistory
                     WHERE RequestId=m.RequestId AND NewStatus='Closed') h
        WHERE m.SiteId=@SiteId AND m.AssignedStaffId IS NOT NULL
        GROUP BY m.AssignedStaffId
    )
    SELECT s.StaffId,s.FullName,s.Specialization,s.IsActive,
        COALESCE(w.OpenCount,0),COALESCE(w.OverdueCount,0),COALESCE(w.ClosedCount,0),COALESCE(w.Measured,0),w.AverageMinutes
    FROM dbo.Staff s LEFT JOIN Work w ON w.AssignedStaffId=s.StaffId
    WHERE s.SiteId=@SiteId ORDER BY s.IsActive DESC,s.FullName,s.StaffId;

    SELECT RequestId AS [Talep kimliği],Status AS [Durum],TargetDate AS [Hedef],Priority AS [Öncelik],
        CONVERT(bit,CASE WHEN Status IN ('Open','InProgress') AND TargetDate<@Today THEN 1 ELSE 0 END) AS [Gecikmiş]
    FROM dbo.MaintenanceRequests WHERE SiteId=@SiteId AND AssignedStaffId=@StaffId
    ORDER BY TargetDate,RequestId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebSaveStaff
    @ActorUserId int,@SiteId int,@StaffId int=NULL,@Name nvarchar(160),@Specialization nvarchar(120)=NULL,@Active bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NULLIF(LTRIM(RTRIM(@Name)),N'') IS NULL OR @Active IS NULL
        THROW 53001,N'Personel adı ve durumu gereklidir.',1;
    BEGIN TRANSACTION;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    DECLARE @Action varchar(32);
    IF @StaffId IS NULL
    BEGIN
        INSERT dbo.Staff(SiteId,FullName,Specialization,IsActive) VALUES(@SiteId,@Name,@Specialization,@Active);
        SET @StaffId=CONVERT(int,SCOPE_IDENTITY());
        SET @Action='Create';
    END
    ELSE
    BEGIN
        UPDATE dbo.Staff SET FullName=@Name,Specialization=@Specialization,IsActive=@Active
        WHERE SiteId=@SiteId AND StaffId=@StaffId;
        IF @@ROWCOUNT=0 THROW 52001,N'Personel seçilen site kapsamında değil.',1;
        SET @Action='Update';
    END;
    INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode)
    VALUES(@SiteId,@ActorUserId,'Staff',@StaffId,@Action);
    COMMIT TRANSACTION;
    SELECT @StaffId;
END;
GO
