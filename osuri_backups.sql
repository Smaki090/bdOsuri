USE master;
GO

ALTER DATABASE OsuriDB SET RECOVERY SIMPLE;
GO

SELECT name, state_desc, recovery_model_desc
FROM sys.databases
WHERE name = 'OsuriDB';
GO

USE OsuriDB;
GO

DBCC CHECKDB ('OsuriDB') WITH NO_INFOMSGS;
GO

SELECT 'Roles' AS Tabla, COUNT(*) AS Registros FROM dbo.Roles
UNION ALL SELECT 'Estados_Ruta_Cliente', COUNT(*) FROM dbo.Estados_Ruta_Cliente
UNION ALL SELECT 'Tipos_Movimiento', COUNT(*) FROM dbo.Tipos_Movimiento
UNION ALL SELECT 'Estados_Credito', COUNT(*) FROM dbo.Estados_Credito
UNION ALL SELECT 'Estados_Mora', COUNT(*) FROM dbo.Estados_Mora
UNION ALL SELECT 'Estados_Caja', COUNT(*) FROM dbo.Estados_Caja
UNION ALL SELECT 'Categorias', COUNT(*) FROM dbo.Categorias
UNION ALL SELECT 'Usuarios', COUNT(*) FROM dbo.Usuarios
UNION ALL SELECT 'Clientes', COUNT(*) FROM dbo.Clientes
UNION ALL SELECT 'Rutas', COUNT(*) FROM dbo.Rutas
UNION ALL SELECT 'Ruta_Clientes', COUNT(*) FROM dbo.Ruta_Clientes
UNION ALL SELECT 'Productos', COUNT(*) FROM dbo.Productos
UNION ALL SELECT 'Inventario', COUNT(*) FROM dbo.Inventario
UNION ALL SELECT 'Facturas', COUNT(*) FROM dbo.Facturas
UNION ALL SELECT 'Movimientos_Inventario', COUNT(*) FROM dbo.Movimientos_Inventario
UNION ALL SELECT 'Creditos', COUNT(*) FROM dbo.Creditos
UNION ALL SELECT 'Abonos', COUNT(*) FROM dbo.Abonos
UNION ALL SELECT 'Mora', COUNT(*) FROM dbo.Mora
UNION ALL SELECT 'Movimientos_Caja', COUNT(*) FROM dbo.Movimientos_Caja;
GO

USE master;
GO

EXEC master.dbo.xp_create_subdir N'C:\Backups_Osuri';
GO

BACKUP DATABASE OsuriDB
TO DISK = 'C:\Backups_Osuri\OsuriDB_Full.bak'
WITH INIT, CHECKSUM, STATS = 10;
GO

RESTORE VERIFYONLY
FROM DISK = 'C:\Backups_Osuri\OsuriDB_Full.bak'
WITH CHECKSUM;
GO

USE OsuriDB;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.Categorias WHERE Nombre = 'Accesorios')
BEGIN
    INSERT INTO dbo.Categorias (Nombre, Descripcion)
    VALUES ('Accesorios', 'Artículos varios para el hogar');
END;
GO

EXEC dbo.SP_RegistrarAbono
    @Monto = 5.00,
    @ResultadoVisita = 'Pago realizado',
    @Observacion = 'Abono de prueba',
    @IdCredito = 1,
    @IdUsuario = 2;
GO

SELECT IdCategoria, Nombre FROM dbo.Categorias WHERE Nombre = 'Accesorios';
SELECT TOP 1 IdAbono, Monto, Fecha, Observacion, IdCredito FROM dbo.Abonos ORDER BY IdAbono DESC;
GO

USE master;
GO

BACKUP DATABASE OsuriDB
TO DISK = 'C:\Backups_Osuri\OsuriDB_Diff.bak'
WITH DIFFERENTIAL, INIT, CHECKSUM, STATS = 10;
GO

RESTORE VERIFYONLY
FROM DISK = 'C:\Backups_Osuri\OsuriDB_Diff.bak'
WITH CHECKSUM;
GO

SELECT TOP 2
    b.database_name,
    b.type,
    b.backup_start_date,
    b.backup_finish_date,
    m.physical_device_name
FROM msdb.dbo.backupset b
INNER JOIN msdb.dbo.backupmediafamily m ON b.media_set_id = m.media_set_id
WHERE b.database_name = 'OsuriDB'
ORDER BY b.backup_finish_date DESC;
GO
