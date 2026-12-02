-- Nur ve Selam siteleri için sentetik çoklu yönetici doğrulama verisi.
-- Parola karmaları yerel hazırlık adımında üretilir; bu betik düz metin parola içermez.
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF DB_NAME() NOT LIKE N'SmartResidenceDB[_]Isolated[_]%'
    THROW 52200,N'Çoklu yönetici verisi yalnızca yalıtılmış proje veritabanına yüklenebilir.',1;
IF OBJECT_ID(N'dbo.Documents',N'U') IS NULL OR OBJECT_ID(N'dbo.Contracts',N'U') IS NULL
    THROW 52200,N'Çoklu yönetici verisi için önce Phase 6 şeması uygulanmalıdır.',1;
BEGIN TRY
    BEGIN TRANSACTION;
    IF EXISTS (SELECT 1 FROM dbo.Sites WHERE Code IN (N'NUR-01',N'SELAM-01'))
    BEGIN
        IF (SELECT COUNT(*) FROM dbo.Sites WHERE Code IN (N'NUR-01',N'SELAM-01'))<>2
            THROW 52201,N'Çoklu yönetici site işareti eksik veya tutarsız.',1;
        COMMIT;
        PRINT N'Çoklu yönetici verisi zaten yüklü.';
        RETURN;
    END;
    DECLARE @AdminRole int=(SELECT RoleId FROM dbo.Roles WHERE Code='SiteAdministrator');
    DECLARE @ResidentRole int=(SELECT RoleId FROM dbo.Roles WHERE Code='Resident');
    IF @AdminRole IS NULL OR @ResidentRole IS NULL
        THROW 52202,N'Önce temel sentetik veri yüklenmelidir.',1;

    DECLARE @Today date=dbo.fn_BusinessDate();
    DECLARE @Month date=DATEFROMPARTS(YEAR(@Today),MONTH(@Today),1);
    DECLARE @First date=DATEADD(month,-2,@Month);
    DECLARE @Second date=DATEADD(month,-1,@Month);
    DECLARE @Third date=@Month;
    DECLARE @Start date=DATEADD(year,-1,@Today);
    DECLARE @Target date=DATEADD(day,7,@Today);

    CREATE TABLE #Def(
        Code varchar(12) NOT NULL PRIMARY KEY,
        SiteName nvarchar(80) NOT NULL,
        KeyName varchar(12) NOT NULL,
        LateFee decimal(19,2) NOT NULL,
        Block1 nvarchar(80) NOT NULL,
        Block2 nvarchar(80) NOT NULL,
        SiteId int NULL,
        Admin1 int NULL,
        Admin2 int NULL,
        AccountId int NULL,
        StaffId int NULL
    );
    INSERT #Def(Code,SiteName,KeyName,LateFee,Block1,Block2) VALUES
        ('NUR-01',N'Nur Sitesi','nur',1.10,N'Lale Blok',N'Menekşe Blok'),
        ('SELAM-01',N'Selam Sitesi','selam',2.00,N'Gül Blok',N'Yasemin Blok');

    DECLARE @Code varchar(12),@SiteName nvarchar(80),@Key varchar(12),@LateFee decimal(19,2),
        @Block1 nvarchar(80),@Block2 nvarchar(80),@Site int,@A1 int,@A2 int,@Account int,@Staff int,
        @BlockA int,@BlockB int,@Unit int,@Unit1 int,@Unit2 int,@Resident int,@Resident1 int,
        @ResidentUser int,@ResidentUser1 int,@Type int,@Category int,@ExpenseType int,
        @RelationType varchar(6),@Document int,@Request int,@j int,@Amount decimal(19,2),@Operation uniqueidentifier,
        @Description nvarchar(1000),@DocumentNo nvarchar(80);
    DECLARE defs CURSOR LOCAL FAST_FORWARD FOR
        SELECT Code,SiteName,KeyName,LateFee,Block1,Block2 FROM #Def ORDER BY Code;
    OPEN defs;
    FETCH NEXT FROM defs INTO @Code,@SiteName,@Key,@LateFee,@Block1,@Block2;
    WHILE @@FETCH_STATUS=0
    BEGIN
        INSERT dbo.Sites(Code,Name) VALUES(@Code,@SiteName);
        SET @Site=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.Settings(SiteId,DailyLateFee,OverdueAlertThreshold) VALUES(@Site,@LateFee,2);
        INSERT dbo.Accounts(SiteId,Name) VALUES(@Site,CONCAT(@SiteName,N' İşletme Hesabı'));
        SET @Account=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.Staff(SiteId,FullName) VALUES(@Site,CONCAT(@SiteName,N' Teknik Görevlisi'));
        SET @Staff=CONVERT(int,SCOPE_IDENTITY());

        INSERT dbo.Users(Username,PasswordHash,IsActive)
        VALUES(CONCAT(@Key,N'-yonetici-01'),N'!MultiAdmin-HesapHazirlanacak',1);
        SET @A1=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.Users(Username,PasswordHash,IsActive)
        VALUES(CONCAT(@Key,N'-yonetici-02'),N'!MultiAdmin-HesapHazirlanacak',1);
        SET @A2=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.UserRoles(UserId,SiteId,RoleId) VALUES(@A1,@Site,@AdminRole),(@A2,@Site,@AdminRole);

        INSERT dbo.Blocks(SiteId,Name) VALUES(@Site,@Block1);
        SET @BlockA=CONVERT(int,SCOPE_IDENTITY());
        INSERT dbo.Blocks(SiteId,Name) VALUES(@Site,@Block2);
        SET @BlockB=CONVERT(int,SCOPE_IDENTITY());

        INSERT dbo.DuesTariffs(SiteId,UnitTypeId,TariffYear,MonthlyAmount,DueDay)
        SELECT @Site,UnitTypeId,YEAR(@First),CONVERT(decimal(19,2),300+UnitTypeId*25+ABS(CHECKSUM(@Key))%50),5
        FROM dbo.UnitTypes;
        IF YEAR(@Third)<>YEAR(@First)
            INSERT dbo.DuesTariffs(SiteId,UnitTypeId,TariffYear,MonthlyAmount,DueDay)
            SELECT @Site,UnitTypeId,YEAR(@Third),CONVERT(decimal(19,2),300+UnitTypeId*25+ABS(CHECKSUM(@Key))%50),5
            FROM dbo.UnitTypes;

        SET @j=1;
        WHILE @j<=4
        BEGIN
            SELECT @Type=UnitTypeId FROM dbo.UnitTypes
            ORDER BY UnitTypeId OFFSET (@j-1) ROWS FETCH NEXT 1 ROWS ONLY;
            INSERT dbo.Units(SiteId,BlockId,UnitTypeId,UnitNumber,Floor,GrossArea,IsActive)
            VALUES(@Site,CASE WHEN @j<=2 THEN @BlockA ELSE @BlockB END,@Type,
                CONVERT(varchar(2),@j),@j,60+@j*12,1);
            SET @Unit=CONVERT(int,SCOPE_IDENTITY());
            INSERT dbo.Residents(FullName,Phone,Email)
            VALUES(CONCAT(@SiteName,N' Sakini ',@j),CONCAT('+90000000',RIGHT('00'+CONVERT(varchar(2),@j),2)),
                CONCAT(@Key,N'-sakin-',@j,'@example.invalid'));
            SET @Resident=CONVERT(int,SCOPE_IDENTITY());
            INSERT dbo.Users(ResidentId,Username,PasswordHash,IsActive)
            VALUES(@Resident,CONCAT(@Key,N'-sakin-01-',@j),N'!MultiAdmin-HesapHazirlanacak',1);
            SET @ResidentUser=CONVERT(int,SCOPE_IDENTITY());
            INSERT dbo.UserRoles(UserId,SiteId,RoleId) VALUES(@ResidentUser,@Site,@ResidentRole);
            SET @RelationType=CASE WHEN @j%2=0 THEN 'Owner' ELSE 'Tenant' END;
            EXEC dbo.usp_AssignResidentToUnit @A1,@Unit,@Resident,@RelationType,@Start,NULL;
            IF @j=1
            BEGIN
                SET @Unit1=@Unit;
                SET @Resident1=@Resident;
                SET @ResidentUser1=@ResidentUser;
            END;
            IF @j=2 SET @Unit2=@Unit;
            SET @j+=1;
        END;

        EXEC dbo.usp_GenerateMonthlyDues @A1,@Site,@First;
        EXEC dbo.usp_GenerateMonthlyDues @A1,@Site,@Second;
        EXEC dbo.usp_GenerateMonthlyDues @A1,@Site,@Third;

        SET @Amount=100;
        SET @Operation=NEWID();
        EXEC dbo.usp_RecordPaymentAndAllocate @A1,@Unit1,@Amount,'Transfer',@Operation;
        SET @Operation=NEWID();
        EXEC dbo.usp_RecordPaymentAndAllocate @A2,@Unit2,50,'Cash',@Operation;

        SELECT @ExpenseType=MIN(ExpenseTypeId) FROM dbo.ExpenseTypes;
        SET @Description=CONCAT(@SiteName,N' ortak alan gideri');
        SET @DocumentNo=CONCAT(@Key,N'-G-01');
        EXEC dbo.usp_RecordExpense @A1,@Account,@ExpenseType,@Today,@Description,250,@DocumentNo;

        SELECT @Category=MIN(CategoryId) FROM dbo.MaintenanceCategories;
        SET @Request=0;
        SET @Description=CONCAT(@SiteName,N' asansör kontrol talebi');
        EXEC dbo.usp_CreateMaintenanceRequest @ResidentUser1,@Unit1,@Category,@Description,@Target,@Request OUTPUT;
        EXEC dbo.usp_UpdateMaintenanceRequest @A2,@Request,'InProgress','Normal',@Staff;

        INSERT dbo.Announcements(SiteId,Title,Body)
        VALUES(@Site,@SiteName,N'Sentetik çoklu yönetici doğrulama duyurusu.');

        INSERT dbo.Documents(SiteId,UnitId,UploadedByUserId,DocumentType,OriginalName,StorageKey,ByteLength,Sha256)
        VALUES(@Site,@Unit1,@A1,'Management',CONCAT(@Key,N'-yonetim-belgesi.txt'),NEWID(),64,REPLICATE('A',64));
        SET @Document=CONVERT(int,SCOPE_IDENTITY());

        INSERT dbo.Contracts(SiteId,UnitResidentId,DocumentId,ContractType,StartDate,EndDate,ContractStatus,Notes)
        VALUES(@Site,
            (SELECT ur.UnitResidentId FROM dbo.UnitResidents ur
             WHERE ur.UnitId=@Unit1 AND ur.ResidentId=@Resident1),
            @Document,'Lease',@Start,DATEADD(year,1,@Start),'Active',N'Sentetik sözleşme.');

        EXEC dbo.usp_RefreshOverdueAlerts @A1,@Site;

        UPDATE #Def SET SiteId=@Site,Admin1=@A1,Admin2=@A2,AccountId=@Account,StaffId=@Staff
        WHERE Code=@Code;
        FETCH NEXT FROM defs INTO @Code,@SiteName,@Key,@LateFee,@Block1,@Block2;
    END;
    CLOSE defs;
    DEALLOCATE defs;
    DROP TABLE #Def;
    COMMIT TRANSACTION;
    PRINT N'Çoklu yönetici sentetik verisi yüklendi.';
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
