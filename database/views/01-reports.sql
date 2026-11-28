-- Raporlar kaynak kayıtları doğru düzeyde toplar.
CREATE OR ALTER VIEW dbo.vw_UnitDebtSummary AS
    SELECT u.SiteId,u.BlockId,u.UnitId,u.UnitNumber,d.OutstandingDebt,d.LateFeeReviewAmount
    FROM dbo.Units u CROSS APPLY dbo.fn_GetUnitOutstandingDebt(u.UnitId,dbo.fn_BusinessDate()) d
    WHERE d.OutstandingDebt>0 OR d.LateFeeReviewAmount>0;
GO

CREATE OR ALTER VIEW dbo.vw_MonthlyAccrualAndCollection AS
    WITH Events AS (
        SELECT UnitId,BillingPeriod AS ReportMonth,AccruedAmount,CONVERT(decimal(19,2),0) AS CollectedAmount FROM dbo.DuesAccruals
        UNION ALL
        SELECT UnitId,DATEFROMPARTS(YEAR(PaymentDate),MONTH(PaymentDate),1),0,Amount FROM dbo.Payments
    )
    SELECT u.SiteId,u.BlockId,e.UnitId,e.ReportMonth,SUM(e.AccruedAmount) AS AccruedAmount,SUM(e.CollectedAmount) AS CollectedAmount
    FROM Events e JOIN dbo.Units u ON u.UnitId=e.UnitId
    GROUP BY u.SiteId,u.BlockId,e.UnitId,e.ReportMonth;
GO

CREATE OR ALTER VIEW dbo.vw_ExpenseCategorySummary AS
    SELECT a.SiteId,e.ExpenseTypeId,t.Name AS ExpenseType,e.ExpenseDate,SUM(e.Amount) AS TotalAmount
    FROM dbo.Expenses e JOIN dbo.Accounts a ON a.AccountId=e.AccountId
    JOIN dbo.ExpenseTypes t ON t.ExpenseTypeId=e.ExpenseTypeId
    GROUP BY a.SiteId,e.ExpenseTypeId,t.Name,e.ExpenseDate;
GO

CREATE OR ALTER VIEW dbo.vw_OpenAndOverdueMaintenance AS
    SELECT r.RequestId,r.SiteId,u.BlockId,r.UnitId,r.CategoryId,r.AssignedStaffId,r.Priority,r.Status,r.OpenedAt,r.TargetDate,
           CONVERT(bit,CASE WHEN r.TargetDate<dbo.fn_BusinessDate() THEN 1 ELSE 0 END) AS IsOverdue
    FROM dbo.MaintenanceRequests r JOIN dbo.Units u ON u.UnitId=r.UnitId
    WHERE r.Status IN ('Open','InProgress');
GO

-- Yönetici raporları doğrulanmış site kapsamından döner.
CREATE OR ALTER PROCEDURE dbo.usp_GetSiteReport
    @ActorUserId int,@SiteId int,@Report varchar(20),@FromDate date=NULL,@ToDate date=NULL,
    @BlockId int=NULL,@UnitId int=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Site işlemi için yönetici yetkisi gerekir.',1;
    IF @FromDate>@ToDate THROW 52026,N'Rapor tarih aralığı geçersiz.',1;
    IF @Report='Debt'
        SELECT * FROM dbo.vw_UnitDebtSummary WHERE SiteId=@SiteId
          AND (@BlockId IS NULL OR BlockId=@BlockId) AND (@UnitId IS NULL OR UnitId=@UnitId);
    ELSE IF @Report='Monthly'
        SELECT * FROM dbo.vw_MonthlyAccrualAndCollection WHERE SiteId=@SiteId
          AND (@BlockId IS NULL OR BlockId=@BlockId) AND (@UnitId IS NULL OR UnitId=@UnitId)
          AND (@FromDate IS NULL OR ReportMonth>=DATEFROMPARTS(YEAR(@FromDate),MONTH(@FromDate),1))
          AND (@ToDate IS NULL OR ReportMonth<=@ToDate);
    ELSE IF @Report='Expenses'
        SELECT ExpenseTypeId,ExpenseType,SUM(TotalAmount) AS TotalAmount FROM dbo.vw_ExpenseCategorySummary
        WHERE SiteId=@SiteId AND (@FromDate IS NULL OR ExpenseDate>=@FromDate) AND (@ToDate IS NULL OR ExpenseDate<=@ToDate)
        GROUP BY ExpenseTypeId,ExpenseType;
    ELSE IF @Report='Maintenance'
        SELECT * FROM dbo.vw_OpenAndOverdueMaintenance WHERE SiteId=@SiteId
          AND (@BlockId IS NULL OR BlockId=@BlockId) AND (@UnitId IS NULL OR UnitId=@UnitId)
          AND (@FromDate IS NULL OR TargetDate>=@FromDate) AND (@ToDate IS NULL OR TargetDate<=@ToDate);
    ELSE THROW 52027,N'Rapor türü geçersiz.',1;
END;
GO
