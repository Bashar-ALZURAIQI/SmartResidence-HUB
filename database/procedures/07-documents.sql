-- Belge içeriği SQL dışında, erişim ve bütünlük bilgileri SQL içinde tutulur.
IF OBJECT_ID(N'dbo.Documents',N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Documents (
        DocumentId int IDENTITY(1,1) NOT NULL CONSTRAINT PK_Documents PRIMARY KEY,
        SiteId int NOT NULL,
        UnitId int NULL,
        UploadedByUserId int NOT NULL,
        DocumentType varchar(20) NOT NULL,
        OriginalName nvarchar(160) NOT NULL,
        StorageKey uniqueidentifier NOT NULL CONSTRAINT UQ_Documents_StorageKey UNIQUE,
        ByteLength int NOT NULL,
        Sha256 char(64) NOT NULL,
        UploadedAt datetime2(0) NOT NULL CONSTRAINT DF_Documents_UploadedAt DEFAULT SYSUTCDATETIME(),
        ArchivedAt datetime2(0) NULL,
        CONSTRAINT FK_Documents_Sites FOREIGN KEY (SiteId) REFERENCES dbo.Sites(SiteId),
        CONSTRAINT FK_Documents_Units FOREIGN KEY (SiteId,UnitId) REFERENCES dbo.Units(SiteId,UnitId),
        CONSTRAINT FK_Documents_Users FOREIGN KEY (UploadedByUserId) REFERENCES dbo.Users(UserId),
        CONSTRAINT CK_Documents_Length CHECK (ByteLength BETWEEN 16 AND 10485760),
        CONSTRAINT CK_Documents_Type CHECK (DocumentType IN ('Contract','Invoice','Expense','Management','Maintenance','Unit')),
        CONSTRAINT CK_Documents_Unit CHECK (DocumentType<>'Unit' OR UnitId IS NOT NULL),
        CONSTRAINT CK_Documents_Hash CHECK (LEN(Sha256)=64 AND Sha256 COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^A-F0-9]%')
    );
    CREATE INDEX IX_Documents_Site_List ON dbo.Documents(SiteId,ArchivedAt,DocumentId DESC);
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebDocuments
    @ActorUserId int, @SiteId int, @DocumentId int=NULL, @Page int=1
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    IF @DocumentId IS NOT NULL
    BEGIN
        INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode)
        SELECT SiteId,@ActorUserId,'Document',DocumentId,'DownloadRequested'
        FROM dbo.Documents WHERE SiteId=@SiteId AND DocumentId=@DocumentId AND ArchivedAt IS NULL;
        SELECT StorageKey,ByteLength,Sha256,OriginalName FROM dbo.Documents
        WHERE SiteId=@SiteId AND DocumentId=@DocumentId AND ArchivedAt IS NULL;
        RETURN;
    END;
    IF @Page IS NULL OR @Page NOT BETWEEN 1 AND 100000
        THROW 53001,N'Belge sayfası geçersiz.',1;
    SELECT DocumentId AS [Kimlik],OriginalName AS [Dosya],DocumentType AS [Tür],UnitId AS [Bölüm kimliği],
        UploadedAt AS [Yükleme tarihi],ByteLength AS [Boyut (bayt)],COUNT(*) OVER() AS [__Total]
    FROM dbo.Documents WHERE SiteId=@SiteId AND ArchivedAt IS NULL
    ORDER BY DocumentId DESC OFFSET (CONVERT(bigint,@Page)-1)*20 ROWS FETCH NEXT 20 ROWS ONLY;
    SELECT CONVERT(int,COALESCE((SELECT UploadLimitMb FROM dbo.Settings WHERE SiteId=@SiteId),10));
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebWriteDocument
    @ActorUserId int, @SiteId int, @Action varchar(12), @DocumentId int=NULL, @UnitId int=NULL,
    @Type varchar(20)=NULL, @OriginalName nvarchar(160)=NULL, @StorageKey uniqueidentifier=NULL,
    @Length int=NULL, @Hash char(64)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    IF @Action='Upload'
    BEGIN
        IF @Length>COALESCE((SELECT UploadLimitMb FROM dbo.Settings WITH(HOLDLOCK) WHERE SiteId=@SiteId),10)*1048576
            THROW 53047,N'Sitenin belge yükleme sınırı aşıldı.',1;
        IF @UnitId IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.Units WHERE UnitId=@UnitId AND SiteId=@SiteId)
            THROW 52001,N'Bağımsız bölüm seçilen site kapsamında değil.',1;
        INSERT dbo.Documents(SiteId,UnitId,UploadedByUserId,DocumentType,OriginalName,StorageKey,ByteLength,Sha256)
        VALUES(@SiteId,@UnitId,@ActorUserId,@Type,@OriginalName,@StorageKey,@Length,@Hash);
        SET @DocumentId=CONVERT(int,SCOPE_IDENTITY());
    END
    ELSE IF @Action='Archive'
    BEGIN
        UPDATE dbo.Documents SET ArchivedAt=SYSUTCDATETIME()
        WHERE DocumentId=@DocumentId AND SiteId=@SiteId AND ArchivedAt IS NULL;
        IF @@ROWCOUNT=0 THROW 52001,N'Belgeye erişilemedi.',1;
    END
    ELSE THROW 53001,N'Belge işlemi geçersiz.',1;
    INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode)
    VALUES(@SiteId,@ActorUserId,'Document',@DocumentId,@Action);
    COMMIT TRANSACTION;
END;
GO
