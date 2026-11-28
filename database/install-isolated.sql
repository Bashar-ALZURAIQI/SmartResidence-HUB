-- Yalnızca boş ve ayrı bir sentetik test veritabanına şema yükler.
:On Error exit
IF DB_NAME() NOT LIKE N'SmartResidenceDB[_]Isolated[_]%'
    OR EXISTS (SELECT 1 FROM sys.tables WHERE is_ms_shipped=0)
    THROW 51000,N'Kurulum için boş bir SmartResidenceDB_Isolated_ veritabanı gerekir.',1;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
BEGIN TRANSACTION;
GO
:r database/schema/01-tables.sql
:r database/constraints/02-relationships.sql
:r database/indexes/03-indexes.sql
GO
:r database/functions/01-balances.sql
:r database/procedures/01-operations.sql
:r database/triggers/01-integrity.sql
:r database/views/01-reports.sql
:r database/permissions/01-app-role.sql
COMMIT TRANSACTION;
GO
:r database/seed/01-demo.sql
