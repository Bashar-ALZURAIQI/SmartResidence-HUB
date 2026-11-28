-- Bildirim içerikleri mevcut kaynaklardan okunur. Yalnızca kişisel okundu durumu saklanır.
IF OBJECT_ID(N'dbo.NotificationReadStates',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.NotificationReadStates(
        UserId int NOT NULL,SiteId int NOT NULL,Kind varchar(16) NOT NULL,
        SourceId int NOT NULL,Occurrence int NOT NULL,ReadAt datetime2(0) NOT NULL
            CONSTRAINT DF_NotificationReadStates_ReadAt DEFAULT SYSUTCDATETIME(),
        CONSTRAINT PK_NotificationReadStates PRIMARY KEY(UserId,SiteId,Kind,SourceId,Occurrence),
        CONSTRAINT FK_NotificationReadStates_User FOREIGN KEY(UserId) REFERENCES dbo.Users(UserId),
        CONSTRAINT FK_NotificationReadStates_Site FOREIGN KEY(SiteId) REFERENCES dbo.Sites(SiteId),
        CONSTRAINT CK_NotificationReadStates_Kind CHECK(Kind IN ('Alert','Overdue','Status','Contract','News'))
    );
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_WebNotifications(@Actor int,@Site int)
RETURNS TABLE
AS RETURN
(
    WITH Roles AS (
        SELECT dbo.fn_HasSiteRole(@Actor,@Site,'SiteAdministrator') AS IsAdmin,
            dbo.fn_HasSiteRole(@Actor,@Site,'Resident') AS IsResident,
            dbo.fn_BusinessDate() AS Today
    ),
    ResidentUnits AS (
        SELECT DISTINCT ur.UnitId FROM dbo.UnitResidents ur
        JOIN dbo.Users usr ON usr.ResidentId=ur.ResidentId
        JOIN dbo.Units u ON u.UnitId=ur.UnitId CROSS JOIN Roles r
        WHERE usr.UserId=@Actor AND usr.IsActive=1 AND u.IsActive=1 AND u.SiteId=@Site AND r.IsResident=1
          AND ur.StartDate<=r.Today AND (ur.EndDate IS NULL OR ur.EndDate>=r.Today)
    ),
    Requests AS (
        SELECT m.RequestId,m.Status,m.TargetDate,m.CreatedByUserId
        FROM dbo.MaintenanceRequests m CROSS JOIN Roles r
        WHERE m.SiteId=@Site AND COALESCE((SELECT MaintenanceNotices FROM dbo.Settings WHERE SiteId=@Site),1)=1
          AND (r.IsAdmin=1 OR (m.CreatedByUserId=@Actor AND m.UnitId IN (SELECT UnitId FROM ResidentUnits)))
    )
    SELECT CONVERT(varchar(16),'Alert') AS Kind, a.AlertId AS SourceId, 0 AS Occurrence,
        a.OpenedAt AS EventAt, CONVERT(nvarchar(180),N'Geciken aidat · K7') AS Title,
        CONVERT(nvarchar(4000),a.Description) AS Body
    FROM dbo.Alerts a JOIN dbo.Units u ON u.UnitId=a.UnitId CROSS JOIN Roles r
    WHERE u.SiteId=@Site AND a.ClosedAt IS NULL AND a.AlertType='OverdueDues'
      AND (r.IsAdmin=1 OR a.UnitId IN (SELECT UnitId FROM ResidentUnits))
    UNION ALL
    SELECT 'Overdue',m.RequestId,0,CONVERT(datetime2(0),m.TargetDate),N'Hizmet talebi gecikti',
        CONCAT(N'Talep ',m.RequestId,N' için hedef tarih geçti.')
    FROM Requests m CROSS JOIN Roles r
    WHERE m.Status IN ('Open','InProgress') AND m.TargetDate<r.Today
    UNION ALL
    SELECT 'Status',h.HistoryId,0,h.ChangedAt,N'Hizmet talebi güncellendi',
        CONCAT(N'Talep ',m.RequestId,N' · ',CASE h.NewStatus WHEN 'Open' THEN N'Açık' WHEN 'InProgress' THEN N'İşlemde'
            WHEN 'Closed' THEN N'Kapalı' ELSE N'İptal' END)
    FROM Requests m JOIN dbo.MaintenanceStatusHistory h ON h.RequestId=m.RequestId
    UNION ALL
    SELECT 'Contract',c.ContractId,DATEDIFF(day,CONVERT(date,'20000101'),c.EndDate),CONVERT(datetime2(0),c.EndDate),
        CASE WHEN c.EndDate<r.Today THEN N'Sözleşme süresi doldu' ELSE N'Sözleşme bitişi yaklaşıyor' END,
        CONCAT(N'Sözleşme ',c.ContractId,N' · Bitiş: ',CONVERT(nvarchar(10),c.EndDate,104))
    FROM dbo.Contracts c JOIN dbo.UnitResidents ur ON ur.UnitResidentId=c.UnitResidentId CROSS JOIN Roles r
    WHERE c.SiteId=@Site AND c.ContractStatus='Active' AND c.EndDate<=DATEADD(day,30,r.Today)
      AND (r.IsAdmin=1 OR (ur.UnitId IN (SELECT UnitId FROM ResidentUnits)
        AND EXISTS(SELECT 1 FROM dbo.Users usr WHERE usr.UserId=@Actor AND usr.ResidentId=ur.ResidentId)
        AND ur.StartDate<=r.Today AND (ur.EndDate IS NULL OR ur.EndDate>=r.Today)))
    UNION ALL
    SELECT 'News',n.AnnouncementId,0,n.PublishedAt,n.Title,n.Body
    FROM dbo.Announcements n CROSS JOIN Roles r
    WHERE n.SiteId=@Site AND n.PublishedAt<=SYSUTCDATETIME()
      AND (r.IsAdmin=1 OR (EXISTS(SELECT 1 FROM ResidentUnits)
            AND (n.UnitId IS NULL OR n.UnitId IN (SELECT UnitId FROM ResidentUnits))))
);
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebNotificationSites @ActorUserId int
AS
BEGIN
    SET NOCOUNT ON;
    SELECT SiteId,Name FROM dbo.Sites s WHERE
        dbo.fn_HasSiteRole(@ActorUserId,s.SiteId,'SiteAdministrator')=1
        OR (dbo.fn_HasSiteRole(@ActorUserId,s.SiteId,'Resident')=1 AND EXISTS(
            SELECT 1 FROM dbo.Users usr JOIN dbo.UnitResidents ur ON ur.ResidentId=usr.ResidentId
            JOIN dbo.Units u ON u.UnitId=ur.UnitId WHERE usr.UserId=@ActorUserId AND u.SiteId=s.SiteId AND u.IsActive=1
            AND ur.StartDate<=dbo.fn_BusinessDate() AND (ur.EndDate IS NULL OR ur.EndDate>=dbo.fn_BusinessDate())))
    ORDER BY Name,SiteId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebNotifications
    @ActorUserId int,@SiteId int,@Kind varchar(16)=NULL,@SourceId int=NULL,@Occurrence int=NULL,
    @Page int=1,@UnreadOnly bit=0
AS
BEGIN
    SET NOCOUNT ON;
    IF @Page IS NULL OR @Page NOT BETWEEN 1 AND 100000 THROW 53001,N'Bildirim sayfası geçersiz.',1;
    SELECT n.Kind,n.SourceId,n.Occurrence,n.EventAt,n.Title,n.Body,
        CONVERT(bit,CASE WHEN r.ReadAt IS NULL THEN 0 ELSE 1 END) AS IsRead,COUNT(*) OVER() AS [__Total]
    FROM dbo.fn_WebNotifications(@ActorUserId,@SiteId) n
    LEFT JOIN dbo.NotificationReadStates r ON r.SiteId=@SiteId AND r.UserId=@ActorUserId
        AND r.Kind=n.Kind AND r.SourceId=n.SourceId AND r.Occurrence=n.Occurrence
    WHERE (@Kind IS NULL OR (n.Kind=@Kind AND n.SourceId=@SourceId AND n.Occurrence=@Occurrence))
      AND (@UnreadOnly=0 OR r.ReadAt IS NULL)
    ORDER BY n.EventAt DESC,n.Kind,n.SourceId DESC,n.Occurrence DESC
    OFFSET (CONVERT(bigint,@Page)-1)*20 ROWS FETCH NEXT 20 ROWS ONLY;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebReadNotification
    @ActorUserId int,@SiteId int,@Kind varchar(16),@SourceId int,@Occurrence int
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    IF NOT EXISTS(SELECT 1 FROM dbo.fn_WebNotifications(@ActorUserId,@SiteId)
        WHERE Kind=@Kind AND SourceId=@SourceId AND Occurrence=@Occurrence)
        THROW 52001,N'Bildirim erişilebilir değil.',1;
    IF NOT EXISTS(SELECT 1 FROM dbo.NotificationReadStates WITH(UPDLOCK,HOLDLOCK)
        WHERE UserId=@ActorUserId AND SiteId=@SiteId AND Kind=@Kind AND SourceId=@SourceId AND Occurrence=@Occurrence)
        INSERT dbo.NotificationReadStates(UserId,SiteId,Kind,SourceId,Occurrence)
        VALUES(@ActorUserId,@SiteId,@Kind,@SourceId,@Occurrence);
    COMMIT TRANSACTION;
END;
GO
