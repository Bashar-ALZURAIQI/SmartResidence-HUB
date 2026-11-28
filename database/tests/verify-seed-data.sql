-- Sentetik satır sayıları ve finansal toplamlar.
SET NOCOUNT ON;
SELECT t.name AS Tablo,SUM(p.rows) AS Satir
INTO #Counts FROM sys.tables t JOIN sys.partitions p ON p.object_id=t.object_id AND p.index_id IN (0,1)
WHERE t.schema_id=SCHEMA_ID(N'dbo') AND t.name<>N'sysdiagrams'
GROUP BY t.name;
SELECT Tablo,Satir FROM #Counts ORDER BY Tablo;
IF (SELECT COUNT(*) FROM #Counts)<>24 OR EXISTS (
    SELECT 1 FROM #Counts WHERE
        (Tablo IN ('Sites','Blocks','Units','UnitTypes','Residents','Users','DuesTariffs','ExpenseTypes','Accounts','MaintenanceCategories','Staff') AND Satir<10)
        OR (Tablo IN ('UnitResidents','Payments','PaymentAllocations','DuesAccruals','Expenses','MaintenanceRequests',
                     'MaintenanceStatusHistory','Announcements','Alerts','AuditLogs') AND Satir<30))
    THROW 52400,N'Gösterim satır sayısı hedefleri karşılanmadı.',1;
IF EXISTS (
    SELECT 1 FROM dbo.Payments p
    OUTER APPLY(SELECT SUM(a.PrincipalAmount+a.LateFeeAmount) AS Total FROM dbo.PaymentAllocations a WHERE a.PaymentId=p.PaymentId) d
    WHERE p.Amount<>COALESCE(d.Total,0))
    THROW 52401,N'Ödeme toplamı dağıtımla eşleşmiyor.',1;
IF NOT EXISTS (SELECT 1 FROM dbo.DuesAccruals WHERE ClosedOn IS NOT NULL)
   OR NOT EXISTS (SELECT 1 FROM dbo.PaymentAllocations GROUP BY PaymentId HAVING COUNT(*)>1)
   OR NOT EXISTS (SELECT 1 FROM dbo.vw_OpenAndOverdueMaintenance WHERE IsOverdue=1)
    THROW 52402,N'Gösterim senaryoları eksik.',1;
PRINT N'PASS: Gösterim kayıt sayıları ve finansal tutarlılık.';
