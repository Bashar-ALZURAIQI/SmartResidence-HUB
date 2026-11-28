-- Arıza eki yetkisi her çevrimiçi işlemde talep ve ikamet üzerinden doğrulanır.
IF OBJECT_ID(N'dbo.MaintenanceAttachments',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.MaintenanceAttachments(
        AttachmentId int IDENTITY(1,1) NOT NULL CONSTRAINT PK_MaintenanceAttachments PRIMARY KEY,
        RequestId int NOT NULL,
        StorageKey uniqueidentifier NOT NULL CONSTRAINT UQ_MaintenanceAttachments_Storage UNIQUE,
        UploadedByUserId int NOT NULL,
        ByteLength int NOT NULL,
        Sha256 char(64) NOT NULL,
        UploadedAt datetime2(0) NOT NULL CONSTRAINT DF_MaintenanceAttachments_Time DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_MaintenanceAttachments_Request FOREIGN KEY(RequestId) REFERENCES dbo.MaintenanceRequests(RequestId),
        CONSTRAINT FK_MaintenanceAttachments_User FOREIGN KEY(UploadedByUserId) REFERENCES dbo.Users(UserId),
        CONSTRAINT CK_MaintenanceAttachments_Length CHECK(ByteLength BETWEEN 32 AND 10485760),
        CONSTRAINT CK_MaintenanceAttachments_Hash CHECK (LEN(Sha256)=64 AND Sha256 COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^A-F0-9]%')
    );
    CREATE INDEX IX_MaintenanceAttachments_Request ON dbo.MaintenanceAttachments(RequestId,AttachmentId);
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_WebCanReadMaintenancePhotos(@Actor int,@Request int)
RETURNS bit
AS
BEGIN
    DECLARE @Today date=dbo.fn_BusinessDate();
    RETURN CONVERT(bit,CASE WHEN EXISTS(
        SELECT 1 FROM dbo.MaintenanceRequests m JOIN dbo.Units u ON u.UnitId=m.UnitId
        WHERE m.RequestId=@Request AND (
            dbo.fn_HasSiteRole(@Actor,m.SiteId,'SiteAdministrator')=1
            OR (m.CreatedByUserId=@Actor AND u.IsActive=1 AND dbo.fn_HasSiteRole(@Actor,m.SiteId,'Resident')=1
                AND EXISTS(SELECT 1 FROM dbo.Users usr JOIN dbo.UnitResidents ur ON ur.ResidentId=usr.ResidentId
                    WHERE usr.UserId=@Actor AND usr.IsActive=1 AND ur.UnitId=m.UnitId
                    AND ur.StartDate<=@Today AND (ur.EndDate IS NULL OR ur.EndDate>=@Today)))
        )
    ) THEN 1 ELSE 0 END);
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebMaintenancePhotos @ActorUserId int,@RequestId int,@AttachmentId int=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_WebCanReadMaintenancePhotos(@ActorUserId,@RequestId)=0
        THROW 52021,N'Talep fotoğraflarına erişim yok.',1;
    IF @AttachmentId IS NULL
    BEGIN
        SELECT AttachmentId,UploadedAt FROM dbo.MaintenanceAttachments WHERE RequestId=@RequestId ORDER BY AttachmentId;
        SELECT CONVERT(int,CASE WHEN a.UploadLimitMb<5 THEN a.UploadLimitMb ELSE 5 END)
        FROM dbo.MaintenanceRequests m LEFT JOIN dbo.Settings a ON a.SiteId=m.SiteId WHERE m.RequestId=@RequestId;
    END
    ELSE
        SELECT StorageKey,ByteLength,Sha256 FROM dbo.MaintenanceAttachments WHERE RequestId=@RequestId AND AttachmentId=@AttachmentId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebAddMaintenancePhoto
    @ActorUserId int,@RequestId int,@StorageKey uniqueidentifier,@Length int,@OriginalLength int,@Hash char(64)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    DECLARE @SiteId int=(SELECT SiteId FROM dbo.MaintenanceRequests WITH(UPDLOCK,HOLDLOCK) WHERE RequestId=@RequestId);
    IF @SiteId IS NULL OR dbo.fn_WebCanReadMaintenancePhotos(@ActorUserId,@RequestId)=0
        THROW 52021,N'Talep fotoğraflarına erişim yok.',1;
    DECLARE @UploadMb int=COALESCE((SELECT UploadLimitMb FROM dbo.Settings WITH(HOLDLOCK) WHERE SiteId=@SiteId),5);
    IF @OriginalLength IS NULL OR @OriginalLength<32 OR @OriginalLength>CASE WHEN @UploadMb<5 THEN @UploadMb ELSE 5 END*1048576
        THROW 53047,N'Sitenin fotoğraf yükleme sınırı aşıldı.',1;
    IF (SELECT COUNT(*) FROM dbo.MaintenanceAttachments WHERE RequestId=@RequestId)>=12
        THROW 53042,N'Bir talebe en fazla 12 fotoğraf eklenebilir.',1;
    INSERT dbo.MaintenanceAttachments(RequestId,StorageKey,UploadedByUserId,ByteLength,Sha256)
    VALUES(@RequestId,@StorageKey,@ActorUserId,@Length,@Hash);
    DECLARE @Attachment int=CONVERT(int,SCOPE_IDENTITY());
    INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode)
    VALUES(@SiteId,@ActorUserId,'MaintenancePhoto',@Attachment,'Upload');
    COMMIT TRANSACTION;
END;
GO
