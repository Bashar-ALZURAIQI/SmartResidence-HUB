-- Sözleşmeler mevcut ikamet ilişkilerine dayanır, ikamet veya aidat kaydı değiştirmez.
IF OBJECT_ID(N'dbo.Contracts',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Contracts (
        ContractId int IDENTITY(1,1) NOT NULL CONSTRAINT PK_Contracts PRIMARY KEY,
        SiteId int NOT NULL,
        UnitResidentId int NOT NULL,
        DocumentId int NULL,
        ContractType varchar(16) NOT NULL,
        StartDate date NOT NULL,
        EndDate date NOT NULL,
        ContractStatus varchar(16) NOT NULL,
        Notes nvarchar(1000) NULL,
        Revision rowversion NOT NULL,
        CONSTRAINT FK_Contracts_Site FOREIGN KEY (SiteId) REFERENCES dbo.Sites(SiteId),
        CONSTRAINT FK_Contracts_Relation FOREIGN KEY (UnitResidentId) REFERENCES dbo.UnitResidents(UnitResidentId),
        CONSTRAINT FK_Contracts_Document FOREIGN KEY (DocumentId) REFERENCES dbo.Documents(DocumentId),
        CONSTRAINT CK_Contracts_Type CHECK(ContractType IN ('Lease','Occupancy','Other')),
        CONSTRAINT CK_Contracts_Status CHECK(ContractStatus IN ('Draft','Active','Ended','Cancelled')),
        CONSTRAINT CK_Contracts_Dates CHECK(EndDate>=StartDate)
    );
    CREATE INDEX IX_Contracts_Site_Expiry ON dbo.Contracts(SiteId,ContractStatus,EndDate,ContractId);
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebContracts
    @ActorUserId int, @SiteId int, @Id int=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    DECLARE @Today date=dbo.fn_BusinessDate();
    SELECT c.ContractId AS [Kimlik],r.FullName AS [Taraf],CONCAT(b.Name,N' / ',u.UnitNumber) AS [Bağımsız bölüm],
        c.ContractType AS [Tür],c.StartDate AS [Başlangıç],c.EndDate AS [Bitiş],c.ContractStatus AS [Durum],
        CASE WHEN c.ContractStatus='Active' AND c.EndDate<@Today THEN N'Süresi doldu'
             WHEN c.ContractStatus='Active' AND c.EndDate<=DATEADD(day,30,@Today) THEN N'Bitiş yaklaşıyor' END AS [Bildirim]
    FROM dbo.Contracts c JOIN dbo.UnitResidents ur ON ur.UnitResidentId=c.UnitResidentId
    JOIN dbo.Units u ON u.UnitId=ur.UnitId AND u.SiteId=c.SiteId
    JOIN dbo.Blocks b ON b.BlockId=u.BlockId JOIN dbo.Residents r ON r.ResidentId=ur.ResidentId
    WHERE c.SiteId=@SiteId ORDER BY c.EndDate,c.ContractId;
    SELECT ur.UnitResidentId,CONCAT(r.FullName,N' / ',b.Name,N' / ',u.UnitNumber,N' / ',CONVERT(nvarchar(10),ur.StartDate,104))
    FROM dbo.UnitResidents ur JOIN dbo.Units u ON u.UnitId=ur.UnitId
    JOIN dbo.Blocks b ON b.BlockId=u.BlockId JOIN dbo.Residents r ON r.ResidentId=ur.ResidentId
    WHERE u.SiteId=@SiteId ORDER BY r.FullName,ur.UnitResidentId;
    SELECT DocumentId,OriginalName FROM dbo.Documents
    WHERE SiteId=@SiteId AND ArchivedAt IS NULL AND DocumentType='Contract' ORDER BY DocumentId DESC;
    SELECT UnitResidentId,DocumentId,ContractType,StartDate,EndDate,ContractStatus,Notes,
        CONVERT(varchar(18),CONVERT(binary(8),Revision),1)
    FROM dbo.Contracts WHERE ContractId=@Id AND SiteId=@SiteId;
    SELECT OccurredAt AS [Tarih],ActorUserId AS [Kullanıcı kimliği],ActionCode AS [İşlem],Description AS [Özet]
    FROM dbo.AuditLogs WHERE SiteId=@SiteId AND EntityType='Contract' AND EntityId=@Id ORDER BY AuditLogId DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebWriteContract
    @ActorUserId int,@SiteId int,@Id int=NULL,@UnitResidentId int,@DocumentId int=NULL,
    @Type varchar(16),@Start date,@End date,@Status varchar(16),@Notes nvarchar(1000)=NULL,
    @Revision varchar(18)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    IF @Start IS NULL OR @End IS NULL OR @End<@Start
       OR @Type IS NULL OR @Type NOT IN ('Lease','Occupancy','Other')
       OR @Status IS NULL OR @Status NOT IN ('Draft','Active','Ended','Cancelled')
        THROW 53001,N'Sözleşme bilgileri geçersiz.',1;
    BEGIN TRANSACTION;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    DECLARE @Unit int=(SELECT ur.UnitId FROM dbo.UnitResidents ur JOIN dbo.Units u ON u.UnitId=ur.UnitId
        WHERE ur.UnitResidentId=@UnitResidentId AND u.SiteId=@SiteId);
    IF @Unit IS NULL OR (@DocumentId IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM dbo.Documents WITH(UPDLOCK,HOLDLOCK) WHERE DocumentId=@DocumentId AND SiteId=@SiteId
          AND DocumentType='Contract' AND ArchivedAt IS NULL AND (UnitId IS NULL OR UnitId=@Unit)))
        THROW 52001,N'İkamet veya belge seçilen kapsamda değil.',1;

    DECLARE @Action varchar(32);
    IF @Id IS NULL
    BEGIN
        INSERT dbo.Contracts(SiteId,UnitResidentId,DocumentId,ContractType,StartDate,EndDate,ContractStatus,Notes)
        VALUES(@SiteId,@UnitResidentId,@DocumentId,@Type,@Start,@End,@Status,@Notes);
        SET @Id=CONVERT(int,SCOPE_IDENTITY());
        SET @Action='Create';
    END
    ELSE
    BEGIN
        UPDATE dbo.Contracts SET UnitResidentId=@UnitResidentId,DocumentId=@DocumentId,ContractType=@Type,
            StartDate=@Start,EndDate=@End,ContractStatus=@Status,Notes=@Notes
        WHERE SiteId=@SiteId AND ContractId=@Id AND Revision=TRY_CONVERT(binary(8),@Revision,1);
        IF @@ROWCOUNT=0 THROW 53041,N'Sözleşme değişti veya artık erişilebilir değil.',1;
        SET @Action='Update';
    END;
    INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode,Description)
    VALUES(@SiteId,@ActorUserId,'Contract',@Id,@Action,CONCAT(
        CASE @Status WHEN 'Draft' THEN N'Taslak' WHEN 'Active' THEN N'Etkin' WHEN 'Ended' THEN N'Sona erdi' ELSE N'İptal' END,
        N' · ',CONVERT(nvarchar(10),@Start,104),N' / ',CONVERT(nvarchar(10),@End,104)));
    COMMIT TRANSACTION;
    SELECT @Id;
END;
GO
