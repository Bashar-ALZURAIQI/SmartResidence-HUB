-- Denetim ekranı yalnızca site kapsamındaki okunabilir, güvenli alanları döndürür.
CREATE OR ALTER PROCEDURE dbo.usp_WebAuditLog
    @ActorUserId int,@SiteId int,@Entity varchar(50)=NULL,@Search nvarchar(100)=NULL,
    @From date=NULL,@To date=NULL,@Page int=1,@Sort varchar(8)='Newest'
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    IF @Page IS NULL OR @Page NOT BETWEEN 1 AND 100000 OR @From>@To
       OR @Sort IS NULL OR @Sort NOT IN ('Newest','Oldest')
        THROW 53001,N'Denetim filtresi geçersiz.',1;
    DECLARE @FromUtc datetime2(0)=DATEADD(hour,-3,CONVERT(datetime2(0),NULLIF(@From,'00010101')));
    DECLARE @ToUtc datetime2(0)=DATEADD(hour,-3,DATEADD(day,1,CONVERT(datetime2(0),NULLIF(@To,'99991231'))));
    SELECT DATEADD(hour,3,l.OccurredAt) AS [Tarih],COALESCE(usr.Username,N'Sistem') AS [Yapan],
        l.EntityType AS [Kayıt türü],l.EntityId AS [Kayıt kimliği],l.ActionCode AS [İşlem],
        CASE WHEN l.EntityType IN ('Contract','SiteSettings') THEN l.Description END AS [Özet],
        COUNT(*) OVER() AS [__Total]
    FROM dbo.AuditLogs l LEFT JOIN dbo.Users usr ON usr.UserId=l.ActorUserId
    WHERE l.SiteId=@SiteId AND (@Entity IS NULL OR l.EntityType=@Entity)
      AND (@FromUtc IS NULL OR l.OccurredAt>=@FromUtc) AND (@ToUtc IS NULL OR l.OccurredAt<@ToUtc)
      AND (@Search IS NULL OR CHARINDEX(@Search,usr.Username)>0 OR CHARINDEX(@Search,l.ActionCode)>0
            OR TRY_CONVERT(int,@Search)=l.EntityId)
    ORDER BY CASE WHEN @Sort='Oldest' THEN l.OccurredAt END ASC,
        CASE WHEN @Sort='Oldest' THEN l.AuditLogId END ASC,
        CASE WHEN @Sort='Newest' THEN l.OccurredAt END DESC,
        CASE WHEN @Sort='Newest' THEN l.AuditLogId END DESC
    OFFSET (CONVERT(bigint,@Page)-1)*20 ROWS FETCH NEXT 20 ROWS ONLY
    OPTION(RECOMPILE);
END;
GO

-- Akademik gider prosedürü korunur ve uygulama yazımı aynı transaction içinde denetlenir.
CREATE OR ALTER PROCEDURE dbo.usp_WebRecordAuditedExpense
    @ActorUserId int,@AccountId int,@ExpenseTypeId int,@ExpenseDate date,
    @Description nvarchar(1000),@Amount decimal(19,2),@DocumentNumber nvarchar(80)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
    DECLARE @Result TABLE(ExpenseId int NOT NULL);
    INSERT @Result EXEC dbo.usp_RecordExpense @ActorUserId,@AccountId,@ExpenseTypeId,@ExpenseDate,
        @Description,@Amount,@DocumentNumber;
    INSERT dbo.AuditLogs(SiteId,ActorUserId,EntityType,EntityId,ActionCode)
    SELECT a.SiteId,@ActorUserId,'Expense',r.ExpenseId,'Insert'
    FROM @Result r JOIN dbo.Expenses e ON e.ExpenseId=r.ExpenseId JOIN dbo.Accounts a ON a.AccountId=e.AccountId;
    COMMIT TRANSACTION;
    SELECT ExpenseId FROM @Result;
END;
GO
