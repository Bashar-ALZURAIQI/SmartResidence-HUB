-- Site seçimi, tarayıcıdaki kimlikten bağımsız olarak SQL'de yeniden doğrulanır.
CREATE OR ALTER PROCEDURE dbo.usp_WebAdminOptions @ActorUserId int,@SiteId int
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    SELECT BlockId,Name FROM dbo.Blocks WHERE SiteId=@SiteId ORDER BY Name;
    SELECT u.UnitId,CONCAT(b.Name,N' / ',u.UnitNumber) FROM dbo.Units u JOIN dbo.Blocks b ON b.BlockId=u.BlockId
        WHERE u.SiteId=@SiteId ORDER BY b.Name,u.UnitNumber;
    SELECT UnitTypeId,Name FROM dbo.UnitTypes ORDER BY Name;
    SELECT ExpenseTypeId,Name FROM dbo.ExpenseTypes ORDER BY Name;
    SELECT AccountId,Name FROM dbo.Accounts WHERE SiteId=@SiteId AND IsActive=1 ORDER BY Name;
    SELECT StaffId,FullName FROM dbo.Staff WHERE SiteId=@SiteId AND IsActive=1 ORDER BY FullName;
    SELECT r.ResidentId,r.FullName FROM dbo.Residents r WHERE EXISTS(SELECT 1 FROM dbo.UnitResidents ur JOIN dbo.Units u ON u.UnitId=ur.UnitId
        WHERE ur.ResidentId=r.ResidentId AND u.SiteId=@SiteId) ORDER BY r.FullName;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebAdminRead
    @ActorUserId int,@SiteId int,@Area varchar(24),@UnitId int=NULL,@Id int=NULL,
    @Search nvarchar(100)=NULL,@FromDate date=NULL,@ToDate date=NULL,@TypeId int=NULL,@Page int=1
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Today date=dbo.fn_BusinessDate();
    DECLARE @Offset int=(CASE WHEN @Page BETWEEN 1 AND 10000 THEN @Page ELSE 1 END-1)*20;
    IF @Area='Site'
    BEGIN
        SELECT s.SiteId AS [Kimlik],s.Code AS [Kod],s.Name AS [Ad],s.IsActive AS [Etkin],COUNT(*) OVER() AS [__Total]
        FROM dbo.Sites s JOIN dbo.Users u ON u.UserId=@ActorUserId AND u.IsActive=1
        WHERE EXISTS (SELECT 1 FROM dbo.UserRoles ur JOIN dbo.Roles r ON r.RoleId=ur.RoleId
            WHERE ur.SiteId=s.SiteId AND ur.UserId=u.UserId AND r.Code='SiteAdministrator')
          AND (@Search IS NULL OR s.Name LIKE N'%'+@Search+N'%')
        ORDER BY s.Name,s.SiteId OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
        RETURN;
    END;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;

    IF @Area='Block'
        SELECT BlockId AS [Kimlik],Name AS [Ad],IsActive AS [Etkin],COUNT(*) OVER() AS [__Total] FROM dbo.Blocks
        WHERE SiteId=@SiteId AND (@Search IS NULL OR Name LIKE N'%'+@Search+N'%')
        ORDER BY Name,BlockId OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
    ELSE IF @Area='Unit'
        SELECT u.UnitId AS [Kimlik],u.UnitNumber AS [Numara],u.BlockId AS [Blok kimliği],b.Name AS [Blok],u.UnitTypeId AS [Tür kimliği],
            t.Name AS [Tür],u.Floor AS [Kat],u.GrossArea AS [Brüt alan],u.IsActive AS [Etkin],COUNT(*) OVER() AS [__Total]
        FROM dbo.Units u JOIN dbo.Blocks b ON b.BlockId=u.BlockId JOIN dbo.UnitTypes t ON t.UnitTypeId=u.UnitTypeId
        WHERE u.SiteId=@SiteId AND (@Search IS NULL OR u.UnitNumber LIKE N'%'+@Search+N'%' OR b.Name LIKE N'%'+@Search+N'%')
        ORDER BY b.Name,u.UnitNumber,u.UnitId OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
    ELSE IF @Area='UnitType'
        SELECT UnitTypeId AS [Kimlik],Name AS [Ad],COUNT(*) OVER() AS [__Total] FROM dbo.UnitTypes WHERE @Search IS NULL OR Name LIKE N'%'+@Search+N'%'
        ORDER BY Name,UnitTypeId OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
    ELSE IF @Area='ExpenseType'
        SELECT ExpenseTypeId AS [Kimlik],Name AS [Ad],COUNT(*) OVER() AS [__Total] FROM dbo.ExpenseTypes WHERE @Search IS NULL OR Name LIKE N'%'+@Search+N'%'
        ORDER BY Name,ExpenseTypeId OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
    ELSE IF @Area='Tariff'
        SELECT t.TariffId AS [Kimlik],t.UnitTypeId AS [Tür kimliği],u.Name AS [Tür],t.TariffYear AS [Yıl],
            t.MonthlyAmount AS [Aylık tutar],t.DueDay AS [Vade günü],COUNT(*) OVER() AS [__Total]
        FROM dbo.DuesTariffs t JOIN dbo.UnitTypes u ON u.UnitTypeId=t.UnitTypeId
        WHERE t.SiteId=@SiteId AND (@TypeId IS NULL OR t.UnitTypeId=@TypeId) AND (@Search IS NULL OR u.Name LIKE N'%'+@Search+N'%')
        ORDER BY t.TariffYear DESC,u.Name,t.TariffId OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
    ELSE IF @Area='Residents'
    BEGIN
        SELECT r.ResidentId AS [Kimlik],r.FullName AS [Ad soyad],r.Phone AS [Telefon],r.Email AS [E-posta],COUNT(*) OVER() AS [__Total]
        FROM dbo.Residents r WHERE (@Search IS NULL OR r.FullName LIKE N'%'+@Search+N'%')
          AND EXISTS (SELECT 1 FROM dbo.UnitResidents ur JOIN dbo.Units u ON u.UnitId=ur.UnitId
            WHERE ur.ResidentId=r.ResidentId AND u.SiteId=@SiteId AND (@UnitId IS NULL OR u.UnitId=@UnitId))
        ORDER BY r.FullName,r.ResidentId OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
        SELECT ur.UnitResidentId AS [Kimlik],r.FullName AS [Sakin],CONCAT(b.Name,N' / ',u.UnitNumber) AS [Bölüm],
            CASE ur.RelationshipType WHEN 'Owner' THEN N'Malik' ELSE N'Kiracı' END AS [İlişki],
            ur.StartDate AS [Başlangıç],ur.EndDate AS [Bitiş],
            CASE WHEN ur.StartDate>@Today THEN N'Gelecek' WHEN ur.EndDate<@Today THEN N'Geçmiş' ELSE N'Etkin' END AS [Durum],COUNT(*) OVER() AS [__Total]
        FROM dbo.UnitResidents ur JOIN dbo.Units u ON u.UnitId=ur.UnitId JOIN dbo.Blocks b ON b.BlockId=u.BlockId
        JOIN dbo.Residents r ON r.ResidentId=ur.ResidentId
        WHERE u.SiteId=@SiteId AND (@UnitId IS NULL OR ur.UnitId=@UnitId) AND (@Search IS NULL OR r.FullName LIKE N'%'+@Search+N'%')
        ORDER BY r.FullName,ur.StartDate DESC,ur.UnitResidentId OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
    END
    ELSE IF @Area='Dues'
    BEGIN
        SELECT a.AccrualId AS [Kimlik],u.UnitNumber AS [Bölüm],a.BillingPeriod AS [Dönem],a.DueDate AS [Vade],
            a.AccruedAmount AS [Tahakkuk],t.MonthlyAmount AS [Güncel tarife],
            CASE WHEN a.ClosedOn IS NOT NULL THEN N'Ödendi' WHEN EXISTS(SELECT 1 FROM dbo.PaymentAllocations pa WHERE pa.AccrualId=a.AccrualId)
                THEN N'Kısmi ödeme' ELSE N'Ödenmedi' END AS [Durum],COUNT(*) OVER() AS [__Total]
        FROM dbo.DuesAccruals a JOIN dbo.Units u ON u.UnitId=a.UnitId JOIN dbo.DuesTariffs t ON t.TariffId=a.TariffId
        WHERE a.SiteId=@SiteId AND (@TypeId IS NULL OR u.UnitTypeId=@TypeId)
          AND (@FromDate IS NULL OR a.BillingPeriod>=@FromDate) AND (@ToDate IS NULL OR a.BillingPeriod<=@ToDate)
        ORDER BY a.BillingPeriod DESC,a.AccrualId OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
        SELECT t.TariffYear AS [Yıl],u.Name AS [Bölüm türü],t.MonthlyAmount AS [Aylık tutar],t.DueDay AS [Vade günü],COUNT(*) OVER() AS [__Total]
        FROM dbo.DuesTariffs t JOIN dbo.UnitTypes u ON u.UnitTypeId=t.UnitTypeId
        WHERE t.SiteId=@SiteId AND (@TypeId IS NULL OR u.UnitTypeId=@TypeId)
          AND (@FromDate IS NULL OR t.TariffYear=YEAR(@FromDate)) ORDER BY t.TariffYear DESC,u.Name;
    END
    ELSE IF @Area='Expenses'
        SELECT e.ExpenseDate AS [Tarih],t.Name AS [Tür],e.Description AS [Açıklama],e.Amount AS [Tutar],
            e.DocumentNumber AS [Belge],a.Name AS [Hesap],COUNT(*) OVER() AS [__Total]
        FROM dbo.Expenses e JOIN dbo.Accounts a ON a.AccountId=e.AccountId JOIN dbo.ExpenseTypes t ON t.ExpenseTypeId=e.ExpenseTypeId
        WHERE a.SiteId=@SiteId AND (@TypeId IS NULL OR e.ExpenseTypeId=@TypeId)
          AND (@FromDate IS NULL OR e.ExpenseDate>=@FromDate) AND (@ToDate IS NULL OR e.ExpenseDate<=@ToDate)
        ORDER BY e.ExpenseDate DESC,e.ExpenseId DESC OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
    ELSE IF @Area='Debt'
    BEGIN
        IF @UnitId IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.Units WHERE UnitId=@UnitId AND SiteId=@SiteId)
            THROW 52001,N'Bağımsız bölüm bu site kapsamında değil.',1;
        SELECT u.UnitNumber AS [Bölüm],b.Name AS [Blok],d.OutstandingDebt AS [Kalan borç],d.LateFeeReviewAmount AS [İnceleme farkı],COUNT(*) OVER() AS [__Total]
        FROM dbo.Units u JOIN dbo.Blocks b ON b.BlockId=u.BlockId CROSS APPLY dbo.fn_GetUnitOutstandingDebt(u.UnitId,@Today) d
        WHERE u.SiteId=@SiteId AND (@UnitId IS NULL OR u.UnitId=@UnitId)
        ORDER BY b.Name,u.UnitNumber,u.UnitId OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
        SELECT f.BillingPeriod AS [Dönem],f.DueDate AS [Vade],f.PrincipalDue AS [Kalan anapara],f.LateFeeDue AS [Kalan gecikme],
            f.PrincipalDue+f.LateFeeDue AS [Kalan borç],f.CalculatedLateFee AS [Hesaplanan gecikme],
            f.PaidLateFee AS [Ödenen gecikme],f.LateFeeReviewAmount AS [İnceleme farkı],
            CASE WHEN f.ClosedOn IS NOT NULL THEN N'Ödendi'
            WHEN EXISTS(SELECT 1 FROM dbo.PaymentAllocations pa WHERE pa.AccrualId=f.AccrualId) THEN N'Kısmi ödeme' ELSE N'Ödenmedi' END AS [Durum]
        FROM dbo.fn_GetAccrualBalances(@UnitId,@Today) f ORDER BY f.BillingPeriod DESC,f.AccrualId;
        SELECT p.PaymentId AS [Kimlik],p.PaymentDate AS [Tarih],p.Amount AS [Tutar],
            CASE p.PaymentMethod WHEN 'Cash' THEN N'Nakit' WHEN 'Transfer' THEN N'Havale' WHEN 'Card' THEN N'Kart' ELSE N'Diğer' END AS [Yöntem]
        FROM dbo.Payments p WHERE p.UnitId=@UnitId ORDER BY p.PaymentDate DESC,p.PaymentId DESC;
        SELECT p.PaymentId AS [Ödeme kimliği],a.BillingPeriod AS [Dönem],pa.PrincipalAmount AS [Anapara],pa.LateFeeAmount AS [Gecikme]
        FROM dbo.PaymentAllocations pa JOIN dbo.Payments p ON p.PaymentId=pa.PaymentId
        JOIN dbo.DuesAccruals a ON a.AccrualId=pa.AccrualId
        WHERE p.UnitId=@UnitId AND (@Id IS NULL OR p.PaymentId=@Id) ORDER BY p.PaymentId DESC,a.BillingPeriod;
        SELECT COALESCE(SUM(PrincipalDue),0) AS [Kalan anapara],COALESCE(SUM(LateFeeDue),0) AS [Kalan gecikme],
               COALESCE(SUM(PrincipalDue+LateFeeDue),0) AS [Güncel borç],
               COALESCE(SUM(LateFeeReviewAmount),0) AS [İnceleme farkı]
        FROM dbo.fn_GetAccrualBalances(@UnitId,@Today);
    END
    ELSE IF @Area='Maintenance'
    BEGIN
        SELECT r.RequestId AS [Kimlik],u.UnitNumber AS [Bölüm],c.Name AS [Kategori],r.Description AS [Açıklama],
            r.Priority AS [Öncelik],r.Status AS [Durum],r.AssignedStaffId AS [Görevli kimliği],s.FullName AS [Görevli],
            r.OpenedAt AS [Açılış],r.TargetDate AS [Hedef],r.ResolutionNote AS [Çözüm],
            CONVERT(bit,CASE WHEN r.Status IN ('Open','InProgress') AND r.TargetDate<@Today THEN 1 ELSE 0 END) AS [Gecikmiş],COUNT(*) OVER() AS [__Total]
        FROM dbo.MaintenanceRequests r JOIN dbo.Units u ON u.UnitId=r.UnitId
        JOIN dbo.MaintenanceCategories c ON c.CategoryId=r.CategoryId LEFT JOIN dbo.Staff s ON s.StaffId=r.AssignedStaffId
        WHERE r.SiteId=@SiteId AND (@Id IS NULL OR r.RequestId=@Id) AND (@UnitId IS NULL OR r.UnitId=@UnitId)
          AND (@Search IS NULL OR r.Description LIKE N'%'+@Search+N'%')
        ORDER BY r.OpenedAt DESC,r.RequestId DESC OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
        SELECT h.RequestId AS [Talep kimliği],h.PreviousStatus AS [Önceki durum],h.NewStatus AS [Yeni durum],
            h.ChangedAt AS [Değişim],h.Description AS [Açıklama]
        FROM dbo.MaintenanceStatusHistory h JOIN dbo.MaintenanceRequests r ON r.RequestId=h.RequestId
        WHERE r.SiteId=@SiteId AND r.RequestId=@Id ORDER BY h.ChangedAt DESC,h.HistoryId DESC;
    END
    ELSE IF @Area='Announcements'
        SELECT a.Title AS [Başlık],a.Body AS [Duyuru],COALESCE(u.UnitNumber,N'Tüm site') AS [Kapsam],a.PublishedAt AS [Tarih],COUNT(*) OVER() AS [__Total]
        FROM dbo.Announcements a LEFT JOIN dbo.Units u ON u.UnitId=a.UnitId
        WHERE a.SiteId=@SiteId AND (@Search IS NULL OR a.Title LIKE N'%'+@Search+N'%')
        ORDER BY a.PublishedAt DESC,a.AnnouncementId DESC OFFSET @Offset ROWS FETCH NEXT 20 ROWS ONLY;
    ELSE THROW 53009,N'Görünüm seçimi geçersiz.',1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_WebDashboard @ActorUserId int,@SiteId int
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_HasSiteRole(@ActorUserId,@SiteId,'SiteAdministrator')=0
        THROW 52001,N'Etkin site ve yönetici yetkisi gerekir.',1;
    DECLARE @Today date=dbo.fn_BusinessDate();
    DECLARE @Active int=(SELECT COUNT(*) FROM dbo.Units WHERE SiteId=@SiteId AND IsActive=1);
    DECLARE @Occupied int=(SELECT COUNT(*) FROM dbo.Units u WHERE u.SiteId=@SiteId AND u.IsActive=1
        AND EXISTS(SELECT 1 FROM dbo.UnitResidents ur WHERE ur.UnitId=u.UnitId AND ur.StartDate<=@Today AND (ur.EndDate IS NULL OR ur.EndDate>=@Today)));
    DECLARE @Accrued decimal(29,2)=(SELECT COALESCE(SUM(AccruedAmount),0) FROM dbo.DuesAccruals WHERE SiteId=@SiteId);
    DECLARE @Principal decimal(29,2)=(SELECT COALESCE(SUM(p.PrincipalAmount),0) FROM dbo.PaymentAllocations p JOIN dbo.Units u ON u.UnitId=p.UnitId WHERE u.SiteId=@SiteId);
    SELECT Label AS [Gösterge], Value AS [Değer], Format AS [Biçim]
    FROM (VALUES
        (N'Toplam site',CONVERT(decimal(29,2),(SELECT COUNT(*) FROM dbo.Sites s WHERE dbo.fn_HasSiteRole(@ActorUserId,s.SiteId,'SiteAdministrator')=1)),N'count'),
        (N'Blok',(SELECT COUNT(*) FROM dbo.Blocks WHERE SiteId=@SiteId),N'count'),
        (N'Bağımsız bölüm',(SELECT COUNT(*) FROM dbo.Units WHERE SiteId=@SiteId),N'count'),
        (N'Etkin bölüm',@Active,N'count'),(N'Dolu bölüm',@Occupied,N'count'),(N'Boş bölüm',@Active-@Occupied,N'count'),
        (N'Sakin',(SELECT COUNT(DISTINCT ur.ResidentId) FROM dbo.UnitResidents ur JOIN dbo.Units u ON u.UnitId=ur.UnitId
            WHERE u.SiteId=@SiteId AND ur.StartDate<=@Today AND (ur.EndDate IS NULL OR ur.EndDate>=@Today)),N'count'),
        (N'Tahakkuk',@Accrued,N'money'),
        (N'Tahsilat',(SELECT COALESCE(SUM(p.Amount),0) FROM dbo.Payments p JOIN dbo.Units u ON u.UnitId=p.UnitId WHERE u.SiteId=@SiteId),N'money'),
        (N'Kalan borç',(SELECT COALESCE(SUM(OutstandingDebt),0) FROM dbo.vw_UnitDebtSummary WHERE SiteId=@SiteId),N'money'),
        (N'Gider',(SELECT COALESCE(SUM(TotalAmount),0) FROM dbo.vw_ExpenseCategorySummary WHERE SiteId=@SiteId),N'money'),
        (N'Tahsilat oranı',COALESCE(CONVERT(decimal(29,2),100*@Principal/NULLIF(@Accrued,0)),0),N'percent'),
        (N'Açık talep',(SELECT COUNT(*) FROM dbo.vw_OpenAndOverdueMaintenance WHERE SiteId=@SiteId),N'count'),
        (N'Geciken talep',(SELECT COUNT(*) FROM dbo.vw_OpenAndOverdueMaintenance WHERE SiteId=@SiteId AND IsOverdue=1),N'count'),
        (N'Aktif uyarı',(SELECT COUNT(*) FROM dbo.Alerts a JOIN dbo.Units u ON u.UnitId=a.UnitId WHERE u.SiteId=@SiteId AND a.ClosedAt IS NULL),N'count')
    ) x(Label,Value,Format);
    SELECT CONVERT(char(7),ReportMonth,126) AS [Ay],SUM(AccruedAmount) AS [Tahakkuk],SUM(CollectedAmount) AS [Tahsilat]
    FROM dbo.vw_MonthlyAccrualAndCollection WHERE SiteId=@SiteId GROUP BY ReportMonth ORDER BY ReportMonth;
    SELECT ExpenseType AS [Gider türü],SUM(TotalAmount) AS [Tutar]
    FROM dbo.vw_ExpenseCategorySummary WHERE SiteId=@SiteId GROUP BY ExpenseType ORDER BY ExpenseType;
    SELECT Status AS [Durum],COUNT(*) AS [Talep] FROM dbo.MaintenanceRequests WHERE SiteId=@SiteId GROUP BY Status ORDER BY Status;
    SELECT u.UnitNumber AS [Bölüm],a.Description AS [Uyarı],a.OpenedAt AS [Tarih]
    FROM dbo.Alerts a JOIN dbo.Units u ON u.UnitId=a.UnitId WHERE u.SiteId=@SiteId AND a.ClosedAt IS NULL ORDER BY a.OpenedAt DESC;
END;
GO

-- Sakin görünümü hareket kimliklerini oturumun geçerli ikamet kapsamına bağlar.
CREATE OR ALTER PROCEDURE dbo.usp_WebResidentRead @ActorUserId int,@UnitId int=NULL,@RequestId int=NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Today date=dbo.fn_BusinessDate();
    DECLARE @ResidentId int=(SELECT ResidentId FROM dbo.Users WHERE UserId=@ActorUserId AND IsActive=1);
    SELECT DISTINCT u.UnitId,u.SiteId,u.UnitNumber,CONCAT(s.Name,N' / ',b.Name,N' / ',u.UnitNumber) AS Label
    INTO #Authorized FROM dbo.Units u JOIN dbo.Blocks b ON b.BlockId=u.BlockId JOIN dbo.Sites s ON s.SiteId=u.SiteId
    JOIN dbo.UnitResidents ur ON ur.UnitId=u.UnitId
    WHERE u.IsActive=1 AND ur.ResidentId=@ResidentId AND ur.StartDate<=@Today AND (ur.EndDate IS NULL OR ur.EndDate>=@Today)
      AND dbo.fn_HasSiteRole(@ActorUserId,u.SiteId,'Resident')=1;
    IF @UnitId IS NOT NULL AND NOT EXISTS(SELECT 1 FROM #Authorized WHERE UnitId=@UnitId)
        THROW 52021,N'Bu bölüm için geçerli sakin ilişkiniz veya yetkiniz yok.',1;
    SELECT UnitId,Label FROM #Authorized ORDER BY Label;
    SET @UnitId=COALESCE(@UnitId,(SELECT MIN(UnitId) FROM #Authorized));
    IF @RequestId IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.MaintenanceRequests
        WHERE RequestId=@RequestId AND UnitId=@UnitId AND CreatedByUserId=@ActorUserId)
        THROW 52021,N'Bu talep için erişim yetkiniz yok.',1;
    SELECT au.Label AS [Bağımsız bölüm],d.OutstandingDebt AS [Güncel borç],
        COALESCE((SELECT SUM(LateFeeDue) FROM dbo.fn_GetAccrualBalances(au.UnitId,@Today)),0) AS [Güncel gecikme]
    FROM #Authorized au CROSS APPLY dbo.fn_GetUnitOutstandingDebt(au.UnitId,@Today) d WHERE au.UnitId=@UnitId;
    SELECT f.BillingPeriod AS [Dönem],f.DueDate AS [Vade],f.PrincipalDue AS [Kalan anapara],f.LateFeeDue AS [Kalan gecikme]
    FROM dbo.fn_GetAccrualBalances(@UnitId,@Today) f
    WHERE EXISTS(SELECT 1 FROM dbo.UnitResidents ur WHERE ur.UnitId=@UnitId AND ur.ResidentId=@ResidentId
        AND ur.StartDate<=@Today AND (ur.EndDate IS NULL OR ur.EndDate>=@Today) AND f.BillingPeriod>=ur.StartDate)
    ORDER BY f.BillingPeriod DESC;
    SELECT p.PaymentId AS [Ödeme kimliği],p.PaymentDate AS [Tarih],p.Amount AS [Tutar],
        CASE p.PaymentMethod WHEN 'Cash' THEN N'Nakit' WHEN 'Transfer' THEN N'Havale' WHEN 'Card' THEN N'Kart' ELSE N'Diğer' END AS [Yöntem]
    FROM dbo.Payments p WHERE p.UnitId=@UnitId AND EXISTS(SELECT 1 FROM dbo.UnitResidents ur
        WHERE ur.UnitId=@UnitId AND ur.ResidentId=@ResidentId AND ur.StartDate<=@Today AND (ur.EndDate IS NULL OR ur.EndDate>=@Today)
          AND p.PaymentDate BETWEEN ur.StartDate AND @Today) ORDER BY p.PaymentDate DESC,p.PaymentId DESC;
    SELECT p.PaymentId AS [Ödeme kimliği],a.BillingPeriod AS [Dönem],pa.PrincipalAmount AS [Anapara],pa.LateFeeAmount AS [Gecikme]
    FROM dbo.PaymentAllocations pa JOIN dbo.Payments p ON p.PaymentId=pa.PaymentId JOIN dbo.DuesAccruals a ON a.AccrualId=pa.AccrualId
    WHERE p.UnitId=@UnitId AND EXISTS(SELECT 1 FROM dbo.UnitResidents ur
        WHERE ur.UnitId=@UnitId AND ur.ResidentId=@ResidentId AND ur.StartDate<=@Today AND (ur.EndDate IS NULL OR ur.EndDate>=@Today)
          AND p.PaymentDate BETWEEN ur.StartDate AND @Today AND a.BillingPeriod>=ur.StartDate) ORDER BY p.PaymentId DESC,a.BillingPeriod;
    SELECT r.RequestId AS [Talep kimliği],c.Name AS [Kategori],r.Description AS [Açıklama],r.Status AS [Durum],
        r.TargetDate AS [Hedef],r.ResolutionNote AS [Çözüm]
    FROM dbo.MaintenanceRequests r JOIN dbo.MaintenanceCategories c ON c.CategoryId=r.CategoryId
    WHERE r.UnitId=@UnitId AND r.CreatedByUserId=@ActorUserId AND (@RequestId IS NULL OR r.RequestId=@RequestId)
    ORDER BY r.OpenedAt DESC,r.RequestId DESC;
    SELECT h.PreviousStatus AS [Önceki durum],h.NewStatus AS [Yeni durum],h.ChangedAt AS [Tarih],h.Description AS [Açıklama]
    FROM dbo.MaintenanceStatusHistory h JOIN dbo.MaintenanceRequests r ON r.RequestId=h.RequestId
    WHERE r.UnitId=@UnitId AND r.CreatedByUserId=@ActorUserId AND r.RequestId=@RequestId ORDER BY h.ChangedAt DESC;
    SELECT a.Title AS [Başlık],a.Body AS [Duyuru],a.PublishedAt AS [Tarih] FROM dbo.Announcements a
    JOIN #Authorized au ON au.UnitId=@UnitId AND au.SiteId=a.SiteId
    WHERE (a.UnitId IS NULL OR a.UnitId=au.UnitId) AND a.PublishedAt<=SYSUTCDATETIME() ORDER BY a.PublishedAt DESC;
    SELECT Description AS [Bildirim],OpenedAt AS [Tarih] FROM dbo.Alerts WHERE UnitId=@UnitId AND ClosedAt IS NULL ORDER BY OpenedAt DESC;
    SELECT CategoryId,Name FROM dbo.MaintenanceCategories ORDER BY Name;
END;
GO
