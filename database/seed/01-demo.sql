-- Yalnızca boş proje şemasına tek transaction içinde sentetik gösterim verisi eklenir.
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF DB_NAME()<>N'SmartResidenceDB' AND DB_NAME() NOT LIKE N'SmartResidenceDB[_]Isolated[_]%'
    THROW 52200,N'Gösterim verisi yalnızca proje veritabanına yüklenebilir.',1;
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @Lock int;
    EXEC @Lock=sys.sp_getapplock @Resource=N'SmartResidence.Finance',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=15000;
    IF @Lock<0 THROW 52000,N'Finans işlemi kilit bekleme süresini aştı.',1;
    IF EXISTS (SELECT 1 FROM dbo.Sites WHERE Code=N'DEMO-01')
    BEGIN
        IF (SELECT COUNT(*) FROM dbo.Sites WHERE Code LIKE N'DEMO-%')<>10
            THROW 52201,N'Gösterim site işareti eksik veya tutarsız.',1;
        COMMIT;
        PRINT N'Gösterim verisi zaten yüklü.';
        RETURN;
    END;
    IF EXISTS (SELECT 1 FROM dbo.Sites) OR EXISTS (SELECT 1 FROM dbo.Users)
       OR EXISTS (SELECT 1 FROM dbo.UnitTypes) OR EXISTS (SELECT 1 FROM dbo.Roles)
        THROW 52202,N'Gösterim verisi için boş proje şeması gerekir.',1;

    DECLARE @Today date=dbo.fn_BusinessDate();
    DECLARE @Month date=DATEFROMPARTS(YEAR(@Today),MONTH(@Today),1);
    DECLARE @First date=DATEADD(month,-5,@Month);
    DECLARE @Second date=DATEADD(month,1,@First);
    DECLARE @Third date=DATEADD(month,2,@First);
    DECLARE @Fourth date=DATEADD(month,3,@First);
    DECLARE @Target date=DATEADD(day,7,@Today);
    DECLARE @Expired date=DATEADD(day,-1,@Today);
    DECLARE @PastOpened datetime2(0)=CONVERT(datetime2(0),DATEADD(day,-10,@Today));
    DECLARE @RelationshipStart date=DATEADD(year,-1,@Today);
    DECLARE @Future date=DATEADD(day,15,@Today);

    INSERT dbo.Roles(Code) VALUES ('SiteAdministrator'),('Resident');
    DECLARE @AdminRole int=(SELECT RoleId FROM dbo.Roles WHERE Code='SiteAdministrator');
    DECLARE @ResidentRole int=(SELECT RoleId FROM dbo.Roles WHERE Code='Resident');
    INSERT dbo.UnitTypes(Name) VALUES (N'Stüdyo'),(N'Bahçe Katı'),(N'Çatı Dubleksi'),(N'1+1'),(N'2+1'),
        (N'3+1'),(N'4+1'),(N'Teraslı Daire'),(N'Ofis'),(N'Dükkan');
    INSERT dbo.ExpenseTypes(Name) VALUES (N'Temizlik'),(N'Elektrik'),(N'Su'),(N'Güvenlik'),(N'Peyzaj'),
        (N'Asansör'),(N'Sigorta'),(N'Onarım'),(N'İlaçlama'),(N'Demirbaş');
    INSERT dbo.MaintenanceCategories(Name) VALUES (N'Kapı'),(N'Asansör'),(N'Aydınlatma'),(N'Tesisat'),(N'Isıtma'),
        (N'İnternet'),(N'Güvenlik'),(N'Temizlik'),(N'Bahçe'),(N'Çatı');

    DECLARE @i int=1;
    WHILE @i<=10
    BEGIN
        DECLARE @Suffix varchar(2)=RIGHT('0'+CONVERT(varchar(2),@i),2);
        INSERT dbo.Sites(Code,Name,IsActive) VALUES (CONCAT('DEMO-',@Suffix),CONCAT(N'Örnek Ihlamur Sitesi ',@Suffix),1);
        DECLARE @SiteId int=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.Blocks(SiteId,Name) VALUES(@SiteId,N'A Blok');
        DECLARE @BlockId int=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.Settings(SiteId,DailyLateFee) VALUES(@SiteId,1.25);
        INSERT dbo.Accounts(SiteId,Name) VALUES(@SiteId,N'İşletme hesabı');
        DECLARE @AccountId int=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.Staff(SiteId,FullName) VALUES(@SiteId,CONCAT(N'Örnek Teknik Görevli ',@Suffix));
        DECLARE @StaffId int=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.Users(Username,PasswordHash,IsActive)
        VALUES(CONCAT('ornek-yonetici-',@Suffix),N'!Phase4-HesapHazirlanacak',1);
        DECLARE @Admin int=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.UserRoles VALUES(@Admin,@SiteId,@AdminRole);

        INSERT dbo.DuesTariffs(SiteId,UnitTypeId,TariffYear,MonthlyAmount,DueDay)
        SELECT @SiteId,t.UnitTypeId,y.TariffYear,100+10*ROW_NUMBER() OVER(ORDER BY t.UnitTypeId)+@i,5
        FROM dbo.UnitTypes t CROSS JOIN (SELECT YEAR(@First) AS TariffYear UNION SELECT YEAR(@Fourth)) y;

        DECLARE @j int=1;
        WHILE @j<=5
        BEGIN
            DECLARE @TypeId int=(SELECT UnitTypeId FROM dbo.UnitTypes ORDER BY UnitTypeId OFFSET @j-1 ROWS FETCH NEXT 1 ROWS ONLY);
            INSERT dbo.Units(SiteId,BlockId,UnitTypeId,UnitNumber,Floor,GrossArea,IsActive)
            VALUES(@SiteId,@BlockId,@TypeId,CONVERT(varchar(2),@j),@j,55+10*@j,CASE WHEN @j=5 THEN 0 ELSE 1 END);
            DECLARE @UnitId int=CONVERT(int,SCOPE_IDENTITY());
            INSERT dbo.Residents(FullName,Email) VALUES(
                CONCAT(N'Örnek Sakin ',@Suffix,N'-',@j),CONCAT('sakin-',@Suffix,'-',@j,'@example.invalid'));
            DECLARE @ResidentId int=CONVERT(int,SCOPE_IDENTITY());
            INSERT dbo.Users(ResidentId,Username,PasswordHash) VALUES(
                @ResidentId,CONCAT('ornek-sakin-',@Suffix,'-',@j),N'!Phase4-HesapHazirlanacak');
            DECLARE @ResidentUser int=CONVERT(int,SCOPE_IDENTITY());
            INSERT dbo.UserRoles VALUES(@ResidentUser,@SiteId,@ResidentRole);
            DECLARE @Relation varchar(6)=CASE WHEN @j%2=0 THEN 'Owner' ELSE 'Tenant' END;
            IF @j=5
            BEGIN
                EXEC dbo.usp_AssignResidentToUnit @Admin,@UnitId,@ResidentId,@Relation,@RelationshipStart,@Expired;
                EXEC dbo.usp_AssignResidentToUnit @Admin,@UnitId,@ResidentId,@Relation,@Future,NULL;
            END
            ELSE
                EXEC dbo.usp_AssignResidentToUnit @Admin,@UnitId,@ResidentId,@Relation,@RelationshipStart,NULL;

            IF @i<10 AND @j<5
            BEGIN
                DECLARE @CategoryId int=(SELECT CategoryId FROM dbo.MaintenanceCategories ORDER BY CategoryId OFFSET @i-1 ROWS FETCH NEXT 1 ROWS ONLY);
                DECLARE @RequestId int;
                EXEC dbo.usp_CreateMaintenanceRequest @ResidentUser,@UnitId,@CategoryId,N'Ortak alan kontrolü için örnek talep.',@Target,@RequestId OUTPUT;
                EXEC dbo.usp_UpdateMaintenanceRequest @Admin,@RequestId,'InProgress','Normal',@StaffId;
                IF @j=1
                    EXEC dbo.usp_UpdateMaintenanceRequest @Admin,@RequestId,'Closed','Normal',@StaffId,N'Kontrol tamamlandı.';
                IF @j=2
                BEGIN
                    -- Geçmiş açılış ve hedef, zamanın geçmiş olduğu gösterim senaryosudur.
                    UPDATE dbo.MaintenanceRequests SET OpenedAt=@PastOpened,TargetDate=@Expired WHERE RequestId=@RequestId;
                END;
            END;
            SET @j+=1;
        END;

        IF @i<10
        BEGIN
            EXEC dbo.usp_GenerateMonthlyDues @Admin,@SiteId,@First;
            EXEC dbo.usp_GenerateMonthlyDues @Admin,@SiteId,@Second;
            EXEC dbo.usp_GenerateMonthlyDues @Admin,@SiteId,@Third;
            EXEC dbo.usp_GenerateMonthlyDues @Admin,@SiteId,@Fourth;
            SET @j=1;
            WHILE @j<=4
            BEGIN
                SELECT @UnitId=UnitId FROM dbo.Units WHERE SiteId=@SiteId AND UnitNumber=CONVERT(varchar(2),@j);
                DECLARE @Amount decimal(19,2)=5;
                IF @i=1 AND @j=1
                    SELECT @Amount=PrincipalDue+LateFeeDue+1 FROM dbo.fn_GetAccrualBalances(@UnitId,@Today) WHERE BillingPeriod=@First;
                DECLARE @OperationId uniqueidentifier=NEWID();
                EXEC dbo.usp_RecordPaymentAndAllocate @Admin,@UnitId,@Amount,'Transfer',@OperationId;
                DECLARE @ExpenseTypeId int=(SELECT ExpenseTypeId FROM dbo.ExpenseTypes ORDER BY ExpenseTypeId OFFSET ((@i+@j)%10) ROWS FETCH NEXT 1 ROWS ONLY);
                DECLARE @Document nvarchar(80)=CONCAT('DEMO-',@Suffix,'-',@j);
                EXEC dbo.usp_RecordExpense @Admin,@AccountId,@ExpenseTypeId,@Today,N'Ortak alan işletme gideri.',75,@Document;
                INSERT dbo.Announcements(SiteId,Title,Body)
                VALUES(@SiteId,CONCAT(N'Örnek site duyurusu ',@j),N'Ortak alan bakım takvimine ilişkin örnek duyuru.');
                SET @j+=1;
            END;
            EXEC dbo.usp_RefreshOverdueAlerts @Admin,@SiteId;
        END
        ELSE
            UPDATE dbo.Sites SET IsActive=0 WHERE SiteId=@SiteId;
        SET @i+=1;
    END;
    COMMIT TRANSACTION;
    PRINT N'Sentetik gösterim verisi yüklendi.';
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
