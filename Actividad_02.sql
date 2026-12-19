USE BD_NovaMarket;
GO

-- Verificación de instancia, rutas y modo de recuperación
SELECT @@SERVERNAME AS Instancia,
       SERVERPROPERTY('ProductVersion') AS Version,
       SERVERPROPERTY('InstanceDefaultDataPath') AS RutaDatos,
       SERVERPROPERTY('InstanceDefaultBackupPath') AS RutaBackup;

SELECT name, recovery_model_desc, state_desc
FROM sys.databases
WHERE name = N'BD_NovaMarket';
GO

-- Confirmar ausencia de transacciones abiertas
SELECT @@TRANCOUNT AS TransaccionesAbiertas,
       CASE WHEN (@@OPTIONS & 2) = 2 THEN 'ON' ELSE 'OFF' END AS ImplicitTransaction;
GO

-- FULL BACKUP con CHECKSUM y nombre único
DECLARE @dir      nvarchar(4000) = CONVERT(nvarchar(4000), SERVERPROPERTY('InstanceDefaultBackupPath'));
IF @dir IS NULL THROW 51000, 'Ruta de backup no disponible.', 1;

DECLARE @sep      nvarchar(1)    = CASE WHEN RIGHT(@dir, 1) = '\' THEN '' ELSE '\' END;
DECLARE @fullFile nvarchar(4000) = CONCAT(@dir, @sep, N'BD_NovaMarket_FULL_', CONVERT(nvarchar(36), NEWID()), N'.bak');

BACKUP DATABASE [BD_NovaMarket]
TO DISK = @fullFile
WITH CHECKSUM, INIT, NAME = N'BD_NovaMarket_FULL', STATS = 10;

SELECT @fullFile AS ArchivoFullGenerado;
GO

-- DIFFERENTIAL BACKUP
DECLARE @dir      nvarchar(4000) = CONVERT(nvarchar(4000), SERVERPROPERTY('InstanceDefaultBackupPath'));
IF @dir IS NULL THROW 51000, 'Ruta de backup no disponible.', 1;

DECLARE @sep      nvarchar(1)    = CASE WHEN RIGHT(@dir, 1) = '\' THEN '' ELSE '\' END;
DECLARE @diffFile nvarchar(4000) = CONCAT(@dir, @sep, N'BD_NovaMarket_DIFF_', CONVERT(nvarchar(36), NEWID()), N'.bak');

BACKUP DATABASE [BD_NovaMarket]
TO DISK = @diffFile
WITH DIFFERENTIAL, CHECKSUM, NAME = N'BD_NovaMarket_DIFF', STATS = 10;

SELECT @diffFile AS ArchivoDiffGenerado;
GO

--  TRANSACTION LOG BACKUP (solo si está en FULL o BULK_LOGGED)
IF (SELECT recovery_model_desc FROM sys.databases WHERE name = N'BD_NovaMarket') IN (N'FULL', N'BULK_LOGGED')
BEGIN
    DECLARE @dir     nvarchar(4000) = CONVERT(nvarchar(4000), SERVERPROPERTY('InstanceDefaultBackupPath'));
    IF @dir IS NULL THROW 51000, 'Ruta de backup no disponible.', 1;

    DECLARE @sep     nvarchar(1)    = CASE WHEN RIGHT(@dir, 1) = '\' THEN '' ELSE '\' END;
    DECLARE @logFile nvarchar(4000) = CONCAT(@dir, @sep, N'BD_NovaMarket_LOG_', CONVERT(nvarchar(36), NEWID()), N'.trn');

    BACKUP LOG [BD_NovaMarket]
    TO DISK = @logFile
    WITH CHECKSUM, NAME = N'BD_NovaMarket_LOG', STATS = 10;

    SELECT @logFile AS ArchivoLogGenerado;
END
ELSE
BEGIN
    PRINT N'AVISO: BD_NovaMarket no está en FULL/BULK_LOGGED; omitido BACKUP LOG.';
END
GO

--  Trazabilidad LSN e historial en msdb
SELECT TOP 15
    b.name,
    b.type,
    b.is_copy_only,
    b.backup_start_date,
    b.backup_finish_date,
    b.checkpoint_lsn,
    b.database_backup_lsn,
    b.differential_base_lsn,
    b.first_lsn,
    b.last_lsn,
    m.physical_device_name
FROM msdb.dbo.backupset AS b
INNER JOIN msdb.dbo.backupmediafamily AS m
    ON b.media_set_id = m.media_set_id
WHERE b.database_name = N'BD_NovaMarket'
ORDER BY b.backup_set_id DESC;
GO