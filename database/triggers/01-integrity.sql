-- Tahakkuk girişinde aktif bölüm, doğru tarife, tutar ve vade korunur.
CREATE OR ALTER TRIGGER dbo.trg_ValidateDuesAccrual ON dbo.DuesAccruals
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.AccrualId=d.AccrualId
        WHERE i.AccrualId IS NULL OR i.SiteId<>d.SiteId OR i.UnitId<>d.UnitId OR i.TariffId<>d.TariffId
          OR i.BillingPeriod<>d.BillingPeriod OR i.AccruedAmount<>d.AccruedAmount OR i.DueDate<>d.DueDate
          OR (d.ClosedOn IS NOT NULL AND (i.ClosedOn IS NULL OR i.ClosedOn<>d.ClosedOn OR i.FinalLateFee<>d.FinalLateFee))
    ) THROW 52100,N'Tahakkukun finansal geçmişi değiştirilemez.',1;
    IF EXISTS (
        SELECT 1 FROM inserted i LEFT JOIN deleted d ON d.AccrualId=i.AccrualId
        JOIN dbo.Units u ON u.UnitId=i.UnitId
        JOIN dbo.DuesTariffs t ON t.TariffId=i.TariffId
        WHERE d.AccrualId IS NULL AND (u.IsActive=0 OR t.UnitTypeId<>u.UnitTypeId OR t.TariffYear<>YEAR(i.BillingPeriod)
          OR i.AccruedAmount<>t.MonthlyAmount OR i.ClosedOn IS NOT NULL
          OR i.DueDate<>DATEADD(day,CASE WHEN t.DueDay>DAY(EOMONTH(i.BillingPeriod)) THEN DAY(EOMONTH(i.BillingPeriod)) ELSE t.DueDay END-1,i.BillingPeriod))
    ) THROW 52101,N'Tahakkuk etkin bölümün dönem tarifesine ve vadesine uymalıdır.',1;
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN deleted d ON d.AccrualId=i.AccrualId
        CROSS APPLY (SELECT COALESCE(SUM(pa.PrincipalAmount),0) Principal,
                            COALESCE(SUM(pa.LateFeeAmount),0) Fee
                     FROM dbo.PaymentAllocations pa WHERE pa.AccrualId=i.AccrualId) p
        WHERE d.ClosedOn IS NULL AND i.ClosedOn IS NOT NULL
          AND (p.Principal<>i.AccruedAmount OR p.Fee<i.FinalLateFee)
    ) THROW 52102,N'Borç tamamen ödenmeden tahakkuk kapatılamaz.',1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_DuesAuditLog ON dbo.DuesAccruals
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.AuditLogs(SiteId,EntityType,EntityId,ActionCode)
    SELECT SiteId,'DuesAccrual',AccrualId,'Insert' FROM inserted;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_ProtectPayments ON dbo.Payments
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 52103,N'Kaydedilmiş ödeme değiştirilemez veya silinemez.',1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_ValidateAllocations ON dbo.PaymentAllocations
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 52104,N'Kaydedilmiş ödeme dağıtımı değiştirilemez veya silinemez.',1;
    IF EXISTS (
        SELECT 1 FROM (SELECT DISTINCT PaymentId FROM inserted) i
        JOIN dbo.Payments p ON p.PaymentId=i.PaymentId
        CROSS APPLY (SELECT SUM(a.PrincipalAmount+a.LateFeeAmount) Total
                     FROM dbo.PaymentAllocations a WHERE a.PaymentId=i.PaymentId) s
        WHERE s.Total>p.Amount
    ) OR EXISTS (
        SELECT 1 FROM (SELECT DISTINCT AccrualId FROM inserted) i
        JOIN dbo.DuesAccruals a ON a.AccrualId=i.AccrualId
        CROSS APPLY (SELECT SUM(p.PrincipalAmount) Principal
                     FROM dbo.PaymentAllocations p WHERE p.AccrualId=i.AccrualId) s
        WHERE s.Principal>a.AccruedAmount OR a.ClosedOn IS NOT NULL
    ) THROW 52105,N'Dağıtım ödeme veya tahakkuk sınırını aşıyor.',1;
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_MaintenanceStatusHistory ON dbo.MaintenanceRequests
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Actor int=TRY_CONVERT(int,SESSION_CONTEXT(N'SmartResidence.Actor'));
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN deleted d ON d.RequestId=i.RequestId
        WHERE i.Status<>d.Status AND dbo.fn_HasSiteRole(@Actor,i.SiteId,'SiteAdministrator')=0
    ) THROW 52106,N'Durum geçmişi için yetkili yönetici gereklidir.',1;
    INSERT dbo.MaintenanceStatusHistory(RequestId,ChangedByUserId,PreviousStatus,NewStatus,Description)
    SELECT i.RequestId,@Actor,d.Status,i.Status,LEFT(i.ResolutionNote,1000)
    FROM inserted i JOIN deleted d ON d.RequestId=i.RequestId
    WHERE i.Status<>d.Status;
END;
GO
