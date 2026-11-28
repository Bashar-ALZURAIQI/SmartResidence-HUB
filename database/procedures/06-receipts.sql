-- Makbuz kaydı ödeme ve dağıtımlarından salt okunur üretilir.
CREATE OR ALTER PROCEDURE dbo.usp_WebPaymentReceipt
    @ActorUserId int, @PaymentId int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Today date=dbo.fn_BusinessDate();
    DECLARE @Receipt TABLE(PaymentId int PRIMARY KEY, SiteName nvarchar(200),
        UnitLabel nvarchar(260), PaymentDate date, Amount decimal(19,2), Method nvarchar(20),
        RecordedByUserId int);

    INSERT @Receipt
    SELECT p.PaymentId,s.Name,CONCAT(b.Name,N' / ',u.UnitNumber),p.PaymentDate,p.Amount,
        CASE p.PaymentMethod WHEN 'Cash' THEN N'Nakit' WHEN 'Transfer' THEN N'Havale' WHEN 'Card' THEN N'Kart' ELSE N'Diğer' END,
        p.RecordedByUserId
    FROM dbo.Payments p
    JOIN dbo.Units u ON u.UnitId=p.UnitId
    JOIN dbo.Blocks b ON b.BlockId=u.BlockId
    JOIN dbo.Sites s ON s.SiteId=u.SiteId
    WHERE p.PaymentId=@PaymentId AND (
        dbo.fn_HasSiteRole(@ActorUserId,s.SiteId,'SiteAdministrator')=1 OR (
            u.IsActive=1 AND dbo.fn_HasSiteRole(@ActorUserId,s.SiteId,'Resident')=1
            AND EXISTS(SELECT 1 FROM dbo.Users usr
                JOIN dbo.UnitResidents ur ON ur.ResidentId=usr.ResidentId
                WHERE usr.UserId=@ActorUserId AND usr.IsActive=1 AND ur.UnitId=u.UnitId
                    AND ur.StartDate<=p.PaymentDate AND p.PaymentDate<=@Today
                    AND (ur.EndDate IS NULL OR ur.EndDate>=@Today)
                    AND NOT EXISTS(SELECT 1 FROM dbo.PaymentAllocations pa
                        JOIN dbo.DuesAccruals a ON a.AccrualId=pa.AccrualId
                        WHERE pa.PaymentId=p.PaymentId AND a.BillingPeriod<ur.StartDate))
        )
    );

    SELECT CONCAT(N'SRH-',PaymentId) AS [Makbuz numarası],SiteName AS [Site],
           UnitLabel AS [Bağımsız bölüm],PaymentDate AS [Ödeme tarihi],Amount AS [Tutar],
           Method AS [Yöntem],RecordedByUserId AS [Kaydeden kullanıcı kimliği]
    FROM @Receipt;
    SELECT a.AccrualId AS [Tahakkuk kimliği],a.BillingPeriod AS [Dönem],
           pa.PrincipalAmount AS [Anapara],pa.LateFeeAmount AS [Gecikme bedeli]
    FROM @Receipt r JOIN dbo.PaymentAllocations pa ON pa.PaymentId=r.PaymentId
    JOIN dbo.DuesAccruals a ON a.AccrualId=pa.AccrualId
    ORDER BY a.BillingPeriod,a.AccrualId;
END;
GO
