-- Raporlama işlemlerindeki dönem, tahakkuk ve ödeme için ayrı tarih sütunlarına uygulanır.
CREATE OR ALTER PROCEDURE dbo.usp_WebDashboardAnalytics
    @ActorUserId int,@SiteId int,@BlockId int=NULL,@FromDate date=NULL,@ToDate date=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    IF @BlockId IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Blocks WHERE BlockId=@BlockId AND SiteId=@SiteId)
        THROW 52001,N'Blok seçilen siteye ait değil.',1;
    IF @FromDate>@ToDate THROW 52026,N'Rapor tarih aralığı geçersiz.',1;
    DECLARE @Today date=dbo.fn_BusinessDate();
    SELECT UnitId,UnitNumber,BlockId,IsActive INTO #Units
    FROM dbo.Units WHERE SiteId=@SiteId AND (@BlockId IS NULL OR BlockId=@BlockId);
    CREATE UNIQUE CLUSTERED INDEX IX_Unit ON #Units(UnitId);

    SELECT a.AccrualId,a.UnitId,a.AccruedAmount,a.BillingPeriod INTO #Charges
    FROM dbo.DuesAccruals a JOIN #Units u ON u.UnitId=a.UnitId
    WHERE (@FromDate IS NULL OR a.BillingPeriod>=DATEFROMPARTS(YEAR(@FromDate),MONTH(@FromDate),1))
      AND (@ToDate IS NULL OR a.BillingPeriod<=@ToDate);

    SELECT p.PaymentDate,p.Amount INTO #Payments
    FROM dbo.Payments p JOIN #Units u ON u.UnitId=p.UnitId
    WHERE (@FromDate IS NULL OR p.PaymentDate>=@FromDate) AND (@ToDate IS NULL OR p.PaymentDate<=@ToDate);

    -- Giderin blok bilgisi yoktur. Blok seçildiğinde gider kapsamı site olarak kalır.
    SELECT t.Name,e.ExpenseDate,e.Amount INTO #Costs
    FROM dbo.Expenses e JOIN dbo.Accounts a ON a.AccountId=e.AccountId
    JOIN dbo.ExpenseTypes t ON t.ExpenseTypeId=e.ExpenseTypeId
    WHERE a.SiteId=@SiteId AND (@FromDate IS NULL OR e.ExpenseDate>=@FromDate) AND (@ToDate IS NULL OR e.ExpenseDate<=@ToDate);

    SELECT a.AccrualId,a.UnitId,a.DueDate,a.PrincipalDue,a.LateFeeDue INTO #Debt
    FROM #Units u CROSS APPLY dbo.fn_GetAccrualBalances(u.UnitId,@Today) a;
    SELECT r.Status,r.Priority,r.TargetDate INTO #Work
    FROM dbo.MaintenanceRequests r JOIN #Units u ON u.UnitId=r.UnitId;

    DECLARE @Accrued decimal(29,2)=(SELECT COALESCE(SUM(AccruedAmount),0) FROM #Charges);
    DECLARE @Principal decimal(29,2)=(SELECT COALESCE(SUM(p.PrincipalAmount),0)
        FROM #Charges c JOIN dbo.PaymentAllocations p ON p.AccrualId=c.AccrualId
        JOIN dbo.Payments py ON py.PaymentId=p.PaymentId
        WHERE py.PaymentDate<=COALESCE(@ToDate,@Today));
    DECLARE @Active int=(SELECT COUNT(*) FROM #Units WHERE IsActive=1);
    DECLARE @Occupied int=(SELECT COUNT(*) FROM #Units u WHERE IsActive=1 AND EXISTS(
        SELECT 1 FROM dbo.UnitResidents ur WHERE ur.UnitId=u.UnitId AND ur.StartDate<=@Today AND (ur.EndDate IS NULL OR ur.EndDate>=@Today)));

    SELECT Label AS [Gösterge],Value AS [Değer],Format AS [Biçim],Destination AS [Sayfa]
    FROM (VALUES
        (N'Tahakkuk',@Accrued,N'money',N'dues'),
        (N'Tahsilat',(SELECT COALESCE(SUM(Amount),0) FROM #Payments),N'money',N'payments'),
        (N'Kalan borç',(SELECT COALESCE(SUM(PrincipalDue+LateFeeDue),0) FROM #Debt),N'money',N'payments'),
        (N'Gider',(SELECT COALESCE(SUM(Amount),0) FROM #Costs),N'money',N'expenses'),
        (N'Tahsilat oranı',COALESCE(CONVERT(decimal(29,2),100*@Principal/NULLIF(@Accrued,0)),0),N'percent',N'reports'),
        (N'Gecikmiş aidat',(SELECT COUNT(*) FROM #Debt WHERE DueDate<@Today AND PrincipalDue+LateFeeDue>0),N'count',N'payments'),
        (N'Açık talep',(SELECT COUNT(*) FROM #Work WHERE Status IN ('Open','InProgress')),N'count',N'maintenance'),
        (N'Geciken talep',(SELECT COUNT(*) FROM #Work WHERE Status IN ('Open','InProgress') AND TargetDate<@Today),N'count',N'maintenance'),
        (N'Toplam site',(SELECT COUNT(*) FROM dbo.Sites WHERE dbo.fn_HasSiteRole(@ActorUserId,SiteId,'SiteAdministrator')=1),N'count',N'sites'),
        (N'Blok',(SELECT COUNT(*) FROM dbo.Blocks WHERE SiteId=@SiteId AND (@BlockId IS NULL OR BlockId=@BlockId)),N'count',N'blocks'),
        (N'Bağımsız bölüm',(SELECT COUNT(*) FROM #Units),N'count',N'units'),
        (N'Etkin bölüm',@Active,N'count',N'units'),(N'Dolu bölüm',@Occupied,N'count',N'units'),(N'Boş bölüm',@Active-@Occupied,N'count',N'units'),
        (N'Sakin',(SELECT COUNT(DISTINCT ur.ResidentId) FROM dbo.UnitResidents ur JOIN #Units u ON u.UnitId=ur.UnitId
            WHERE ur.StartDate<=@Today AND (ur.EndDate IS NULL OR ur.EndDate>=@Today)),N'count',N'residents'),
        (N'Aktif uyarı',(SELECT COUNT(*) FROM dbo.Alerts a JOIN #Units u ON u.UnitId=a.UnitId WHERE a.ClosedAt IS NULL),N'count',N'alerts')
    ) x(Label,Value,Format,Destination);

    WITH Events AS (
        SELECT BillingPeriod AS Month,AccruedAmount AS Charged,CONVERT(decimal(19,2),0) AS Paid FROM #Charges
        UNION ALL SELECT DATEFROMPARTS(YEAR(PaymentDate),MONTH(PaymentDate),1),0,Amount FROM #Payments
    )
    SELECT CONVERT(char(7),Month,126) AS [Ay],SUM(Charged) AS [Tahakkuk],SUM(Paid) AS [Tahsilat]
    FROM Events GROUP BY Month ORDER BY Month;
    SELECT Name AS [Gider türü],SUM(Amount) AS [Tutar] FROM #Costs GROUP BY Name ORDER BY Name;
    SELECT Status AS [Durum],COUNT(*) AS [Talep] FROM #Work GROUP BY Status ORDER BY Status;
    SELECT u.UnitNumber AS [Bölüm],a.Description AS [Uyarı],a.OpenedAt AS [Tarih]
    FROM dbo.Alerts a JOIN #Units u ON u.UnitId=a.UnitId WHERE a.ClosedAt IS NULL ORDER BY a.OpenedAt DESC,a.AlertId DESC;
    WITH CashFlow AS (
        SELECT DATEFROMPARTS(YEAR(PaymentDate),MONTH(PaymentDate),1) AS Month,Amount AS Income,CONVERT(decimal(19,2),0) AS Expense FROM #Payments
        UNION ALL SELECT DATEFROMPARTS(YEAR(ExpenseDate),MONTH(ExpenseDate),1),0,Amount FROM #Costs
    )
    SELECT CONVERT(char(7),Month,126) AS [Ay],SUM(Income) AS [Gelir],SUM(Expense) AS [Gider]
    FROM CashFlow GROUP BY Month ORDER BY Month;
    SELECT Label AS [Bileşen],SUM(Amount) AS [Tutar] FROM #Debt
    CROSS APPLY (VALUES(N'Anapara',PrincipalDue),(N'Gecikme',LateFeeDue)) d(Label,Amount) GROUP BY Label;
    SELECT Priority AS [Öncelik],COUNT(*) AS [Talep] FROM #Work GROUP BY Priority ORDER BY Priority;
    SELECT Label AS [Doluluk],Quantity AS [Bölüm] FROM (VALUES(N'Dolu',@Occupied),(N'Boş',@Active-@Occupied)) o(Label,Quantity);
    SELECT CONVERT(char(7),c.BillingPeriod,126) AS [Ay],
        COALESCE(CONVERT(decimal(19,2),100*SUM(CONVERT(decimal(29,2),p.Principal))/NULLIF(SUM(CONVERT(decimal(29,2),c.AccruedAmount)),0)),0) AS [Oran]
    FROM #Charges c CROSS APPLY (SELECT COALESCE(SUM(pa.PrincipalAmount),0) Principal
        FROM dbo.PaymentAllocations pa JOIN dbo.Payments py ON py.PaymentId=pa.PaymentId
        WHERE pa.AccrualId=c.AccrualId AND py.PaymentDate<=COALESCE(@ToDate,@Today)) p
    GROUP BY c.BillingPeriod ORDER BY c.BillingPeriod;
END;
GO
