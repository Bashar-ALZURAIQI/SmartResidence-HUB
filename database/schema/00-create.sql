-- Aynı adlı mevcut veritabanında kurulum yapma.
USE [master];
GO
IF DB_ID(N'SmartResidenceDB') IS NOT NULL
    THROW 51000, N'SmartResidenceDB zaten var. Kurulum durduruldu.', 1;
CREATE DATABASE [SmartResidenceDB];
