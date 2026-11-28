-- Depo kökünden sqlcmd ile çalıştırın. Önce yedek alın.
:On Error exit
USE [SmartResidenceDB];
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET XACT_ABORT ON;
BEGIN TRANSACTION;
GO
:r database/functions/01-balances.sql
:r database/procedures/01-operations.sql
:r database/triggers/01-integrity.sql
:r database/views/01-reports.sql
:r database/permissions/01-app-role.sql
COMMIT TRANSACTION;
GO
