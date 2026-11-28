-- Ticari ayarlar akademik gecikme eşiğini değiştirmez.
IF COL_LENGTH(N'dbo.Settings',N'UploadLimitMb') IS NULL
    ALTER TABLE dbo.Settings ADD UploadLimitMb tinyint NOT NULL CONSTRAINT DF_Settings_UploadLimitMb DEFAULT 10
        CONSTRAINT CK_Settings_UploadLimitMb CHECK(UploadLimitMb BETWEEN 1 AND 10);
IF COL_LENGTH(N'dbo.Settings',N'MaintenanceNotices') IS NULL
    ALTER TABLE dbo.Settings ADD MaintenanceNotices bit NOT NULL CONSTRAINT DF_Settings_MaintenanceNotices DEFAULT 1;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebSiteSettings @ActorUserId int,@SiteId int
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    SELECT s.Name,a.DailyLateFee,a.OverdueAlertThreshold,CONVERT(int,a.UploadLimitMb),a.MaintenanceNotices
    FROM dbo.Sites s JOIN dbo.Settings a ON a.SiteId=s.SiteId WHERE s.SiteId=@SiteId;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebSaveSiteSettings
    @ActorUserId int,@SiteId int,@Name nvarchar(160),@DailyFee decimal(19,2),@UploadMb int,@MaintenanceNotices bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF NULLIF(LTRIM(RTRIM(@Name)),N'') IS NULL OR @DailyFee IS NULL OR @DailyFee<0
      OR @UploadMb IS NULL OR @UploadMb NOT BETWEEN 1 AND 10 OR @MaintenanceNotices IS NULL
        THROW 53001,N'Site ayarları geçersiz.',1;
    BEGIN TRANSACTION;
    DECLARE @Lock int;
    EXEC @Lock=sys.sp_getapplock @Resource=N'SmartResidence.Finance',@LockMode='Exclusive',
        @LockOwner='Transaction',@LockTimeout=15000;
    IF @Lock<0 THROW 52030,N'Finans kilidi alınamadı.',1;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    DECLARE @OldFee decimal(19,2)=(SELECT DailyLateFee FROM dbo.Settings WHERE SiteId=@SiteId);
    IF @OldFee IS NULL THROW 53001,N'Site ayarı bulunamadı.',1;
    UPDATE dbo.Settings SET DailyLateFee=@DailyFee,UploadLimitMb=@UploadMb,MaintenanceNotices=@MaintenanceNotices
    WHERE SiteId=@SiteId;
    UPDATE dbo.Sites SET Name=@Name WHERE SiteId=@SiteId;
    INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode,Description)
    VALUES(@SiteId,@ActorUserId,'SiteSettings',@SiteId,'Update',
       CONCAT(N'Günlük bedel: ',@OldFee,N' → ',@DailyFee,N' TRY · Yükleme: ',@UploadMb,N' MB · Bakım bildirimleri: ',
            CASE WHEN @MaintenanceNotices=1 THEN N'Açık' ELSE N'Kapalı' END));
    COMMIT TRANSACTION;
END;
GO
