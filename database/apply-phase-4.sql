-- Depo kökünde sqlcmd ile çalıştırın. -d ile açıkça proje veritabanını seçin.
:On Error exit
IF DB_NAME() NOT IN (N'SmartResidenceDB',N'SmartResidenceDB_Phase3Test')
   AND DB_NAME() NOT LIKE N'SmartResidenceDB[_]Isolated[_]%'
    THROW 53000,N'Web SQL nesneleri için proje veritabanını seçin.',1;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;
GO
:r database/procedures/02-web-identity.sql
:r database/procedures/03-web-operations.sql
:r database/procedures/04-web-reads.sql
:r database/procedures/05-dashboard.sql
:r database/permissions/02-web-role.sql
COMMIT TRANSACTION;
GO
