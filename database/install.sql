-- Depo kökünden sqlcmd ile çalıştırın.
:On Error exit
:r database/schema/00-create.sql
GO
USE [SmartResidenceDB];
GO
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
BEGIN TRANSACTION;
:r database/schema/01-tables.sql
:r database/constraints/02-relationships.sql
:r database/indexes/03-indexes.sql
COMMIT TRANSACTION;
GO
