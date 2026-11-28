-- İş günü UTC saatine göre İstanbul'un sabit UTC+3 farkıyla hesaplanır.
CREATE OR ALTER FUNCTION dbo.fn_BusinessDate()
RETURNS date
AS
BEGIN
    RETURN CONVERT(date, DATEADD(hour, 3, SYSUTCDATETIME()));
END;
GO

-- Aktör kimliği güvenilir uygulama oturumundan gelir.
CREATE OR ALTER FUNCTION dbo.fn_HasSiteRole(@UserId int, @SiteId int, @Role varchar(32))
RETURNS bit
AS
BEGIN
    RETURN CASE WHEN EXISTS (
        SELECT 1 FROM dbo.UserRoles ur
        JOIN dbo.Users u ON u.UserId=ur.UserId
        JOIN dbo.Roles r ON r.RoleId=ur.RoleId
        JOIN dbo.Sites s ON s.SiteId=ur.SiteId
        WHERE ur.UserId=@UserId AND ur.SiteId=@SiteId AND r.Code=@Role
          AND u.IsActive=1 AND s.IsActive=1
    ) THEN 1 ELSE 0 END;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_CalculateLateFee(@AccrualId int, @AsOf date)
RETURNS TABLE
AS RETURN (
    SELECT CONVERT(decimal(29,2), CASE
        WHEN a.ClosedOn IS NOT NULL AND a.ClosedOn<=@AsOf THEN a.FinalLateFee
        WHEN a.DueDate>=@AsOf THEN 0
        ELSE CONVERT(decimal(8,0), DATEDIFF(day,a.DueDate,@AsOf))*s.DailyLateFee
    END) AS CalculatedLateFee
    FROM dbo.DuesAccruals a JOIN dbo.Settings s ON s.SiteId=a.SiteId
    WHERE a.AccrualId=@AccrualId AND a.BillingPeriod<=@AsOf
);
GO

-- Hareket tarihleri itibarıyla ödenen anapara ve gecikme ayrı toplanır.
CREATE OR ALTER FUNCTION dbo.fn_GetAccrualBalances(@UnitId int, @AsOf date)
RETURNS TABLE
AS RETURN (
    SELECT a.AccrualId,a.UnitId,a.BillingPeriod,a.DueDate,a.ClosedOn,
           CONVERT(decimal(29,2),a.AccruedAmount-p.Principal) AS PrincipalDue,
           f.CalculatedLateFee, p.Fee AS PaidLateFee,
           CONVERT(decimal(29,2),CASE WHEN f.CalculatedLateFee>p.Fee
                THEN f.CalculatedLateFee-p.Fee ELSE 0 END) AS LateFeeDue,
           CONVERT(decimal(29,2),CASE WHEN p.Fee>f.CalculatedLateFee
                THEN p.Fee-f.CalculatedLateFee ELSE 0 END) AS LateFeeReviewAmount
    FROM dbo.DuesAccruals a
    CROSS APPLY dbo.fn_CalculateLateFee(a.AccrualId,@AsOf) f
    CROSS APPLY (
        SELECT CONVERT(decimal(29,2),COALESCE(SUM(pa.PrincipalAmount),0)) AS Principal,
               CONVERT(decimal(29,2),COALESCE(SUM(pa.LateFeeAmount),0)) AS Fee
        FROM dbo.PaymentAllocations pa JOIN dbo.Payments p ON p.PaymentId=pa.PaymentId
        WHERE pa.AccrualId=a.AccrualId AND p.PaymentDate<=@AsOf
    ) p
    WHERE a.UnitId=@UnitId
);
GO

CREATE OR ALTER FUNCTION dbo.fn_GetUnitOutstandingDebt(@UnitId int, @AsOf date)
RETURNS TABLE
AS RETURN (
    SELECT COALESCE(SUM(PrincipalDue+LateFeeDue),0) AS OutstandingDebt,
           COALESCE(SUM(LateFeeReviewAmount),0) AS LateFeeReviewAmount
    FROM dbo.fn_GetAccrualBalances(@UnitId,@AsOf)
);
GO

CREATE OR ALTER FUNCTION dbo.fn_GetOverdueDuesCount(@UnitId int, @AsOf date)
RETURNS TABLE
AS RETURN (
    SELECT COUNT(*) AS OverdueCount
    FROM dbo.fn_GetAccrualBalances(@UnitId,@AsOf)
    WHERE DueDate<@AsOf AND PrincipalDue+LateFeeDue>0
);
GO
