USE master;
SET NOCOUNT ON;
EXEC master.dbo.xp_create_subdir N'C:\Backups_Osuri';
SELECT '1.1' AS Paso,
       CAST(SYSDATETIME() AS DATETIME2(3)) AS [Fecha y hora],
       @@SERVERNAME AS Servidor,
       SUSER_SNAME() AS Usuario,
       CAST(SERVERPROPERTY('Edition') AS NVARCHAR(128)) AS [Edición],
       CAST(SERVERPROPERTY('ProductVersion') AS NVARCHAR(128)) AS [Versión],
       N'C:\Backups_Osuri\' AS [Ruta de respaldos];
SELECT name AS [Base de datos],
       state_desc AS Estado,
       user_access_desc AS Acceso,
       recovery_model_desc AS [Modelo de recuperación],
       collation_name AS [Intercalación],
       (SELECT COUNT(*) FROM OsuriDB.sys.tables WHERE is_ms_shipped = 0) AS Tablas
FROM sys.databases
WHERE name = N'OsuriDB';
GO

USE master;
SET NOCOUNT ON;
DECLARE @Inicio DATETIME2(3) = SYSDATETIME(), @Error INT;
PRINT CONCAT(N'PASO 1.2 | DBCC CHECKDB previo al respaldo | ', CONVERT(VARCHAR(23), @Inicio, 121));
DBCC CHECKDB (N'OsuriDB') WITH NO_INFOMSGS, ALL_ERRORMSGS;
SET @Error = @@ERROR;
PRINT CONCAT(N'Resultado: ', IIF(@Error = 0, N'OsuriDB sin errores de asignación ni de coherencia', CONCAT(N'se detectaron errores de integridad (código ', @Error, N')')));
PRINT CONCAT(N'Fin de la verificación | ', CONVERT(VARCHAR(23), SYSDATETIME(), 121));
GO

USE OsuriDB;
SET NOCOUNT ON;
DECLARE @Sql NVARCHAR(MAX);
DROP TABLE IF EXISTS tempdb.dbo.DRP_LineaBase, tempdb.dbo.DRP_Objetos, tempdb.dbo.DRP_Bitacora;
CREATE TABLE tempdb.dbo.DRP_LineaBase (
    Tabla SYSNAME NOT NULL PRIMARY KEY,
    Registros BIGINT NOT NULL,
    Huella VARBINARY(32) NOT NULL
);
CREATE TABLE tempdb.dbo.DRP_Objetos (
    Orden INT NOT NULL PRIMARY KEY,
    Objeto NVARCHAR(60) NOT NULL,
    Cantidad INT NOT NULL
);
CREATE TABLE tempdb.dbo.DRP_Bitacora (
    IdEvento INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Paso VARCHAR(5) NOT NULL,
    Fase NVARCHAR(100) NOT NULL,
    Inicio DATETIME2(3) NOT NULL,
    Fin DATETIME2(3) NOT NULL,
    Detalle NVARCHAR(400) NULL
);
SELECT @Sql = STRING_AGG(CONVERT(NVARCHAR(MAX), CONCAT(N'SELECT ', QUOTENAME(name, ''''), N', (SELECT COUNT_BIG(*) FROM dbo.', QUOTENAME(name), N'), HASHBYTES(''SHA2_256'', ISNULL((SELECT * FROM dbo.', QUOTENAME(name), N' ORDER BY 1 FOR JSON PATH), N''[]''))')), N' UNION ALL ')
FROM sys.tables
WHERE is_ms_shipped = 0;
INSERT INTO tempdb.dbo.DRP_LineaBase (Tabla, Registros, Huella)
EXEC sys.sp_executesql @Sql;
INSERT INTO tempdb.dbo.DRP_Objetos (Orden, Objeto, Cantidad)
SELECT 1, N'Tablas', COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0
UNION ALL SELECT 2, N'Llaves primarias', COUNT(*) FROM sys.key_constraints WHERE type = 'PK' AND is_ms_shipped = 0
UNION ALL SELECT 3, N'Restricciones UNIQUE', COUNT(*) FROM sys.key_constraints WHERE type = 'UQ' AND is_ms_shipped = 0
UNION ALL SELECT 4, N'Llaves foráneas', COUNT(*) FROM sys.foreign_keys WHERE is_ms_shipped = 0
UNION ALL SELECT 5, N'Restricciones CHECK', COUNT(*) FROM sys.check_constraints WHERE is_ms_shipped = 0
UNION ALL SELECT 6, N'Restricciones DEFAULT', COUNT(*) FROM sys.default_constraints WHERE is_ms_shipped = 0
UNION ALL SELECT 7, N'Índices no agrupados', COUNT(*) FROM sys.indexes AS i JOIN sys.tables AS t ON t.object_id = i.object_id WHERE t.is_ms_shipped = 0 AND i.type = 2 AND i.is_primary_key = 0 AND i.is_unique_constraint = 0
UNION ALL SELECT 8, N'Procedimientos almacenados', COUNT(*) FROM sys.procedures WHERE is_ms_shipped = 0
UNION ALL SELECT 9, N'Disparadores', COUNT(*) FROM sys.triggers WHERE is_ms_shipped = 0;
SELECT '1.3' AS Paso,
       CAST(SYSDATETIME() AS DATETIME2(3)) AS [Fecha y hora],
       (SELECT COUNT(*) FROM tempdb.dbo.DRP_LineaBase) AS Tablas,
       (SELECT SUM(Registros) FROM tempdb.dbo.DRP_LineaBase) AS Registros,
       (SELECT Cantidad FROM tempdb.dbo.DRP_Objetos WHERE Orden = 4) AS [Llaves foráneas],
       (SELECT Cantidad FROM tempdb.dbo.DRP_Objetos WHERE Orden = 5) AS [Restricciones CHECK],
       (SELECT Cantidad FROM tempdb.dbo.DRP_Objetos WHERE Orden = 8) AS Procedimientos,
       (SELECT Cantidad FROM tempdb.dbo.DRP_Objetos WHERE Orden = 9) AS Disparadores;
SELECT Tabla,
       Registros,
       CONVERT(VARCHAR(66), Huella, 1) AS [Huella SHA-256]
FROM tempdb.dbo.DRP_LineaBase
ORDER BY Tabla;
GO

USE master;
SET NOCOUNT ON;
DECLARE @Inicio DATETIME2(3) = SYSDATETIME(), @Fin DATETIME2(3), @Error INT;
PRINT CONCAT(N'PASO 1.4 | Respaldo completo previo al desastre | ', CONVERT(VARCHAR(23), @Inicio, 121));
BACKUP DATABASE OsuriDB
    TO DISK = N'C:\Backups_Osuri\OsuriDB_PreDesastre.bak'
    WITH COPY_ONLY, FORMAT, INIT, CHECKSUM, STATS = 10,
         NAME = N'OsuriDB - Respaldo completo previo al desastre',
         DESCRIPTION = N'Respaldo COPY_ONLY del Técnico 3 para la simulación de recuperación ante desastres';
SET @Error = @@ERROR;
SET @Fin = SYSDATETIME();
IF @Error <> 0
    THROW 50001, N'El respaldo no se completó. Revise los mensajes anteriores.', 1;
RESTORE VERIFYONLY
    FROM DISK = N'C:\Backups_Osuri\OsuriDB_PreDesastre.bak'
    WITH CHECKSUM;
IF @@ERROR <> 0
    THROW 50002, N'El respaldo no superó la verificación.', 1;
INSERT INTO tempdb.dbo.DRP_Bitacora (Paso, Fase, Inicio, Fin, Detalle)
VALUES ('1.4', N'Respaldo completo COPY_ONLY con CHECKSUM', @Inicio, @Fin, N'C:\Backups_Osuri\OsuriDB_PreDesastre.bak');
PRINT CONCAT(N'Duración del respaldo: ', DATEDIFF(MILLISECOND, @Inicio, @Fin), N' ms | Fin: ', CONVERT(VARCHAR(23), @Fin, 121));
GO

USE master;
SET NOCOUNT ON;
SELECT TOP (1) '1.5' AS Paso,
       CAST(SYSDATETIME() AS DATETIME2(3)) AS [Fecha y hora],
       bs.name AS Respaldo,
       IIF(bs.type = 'D', N'Completo', bs.type) AS Tipo,
       bs.is_copy_only AS [Solo copia],
       bs.has_backup_checksums AS [Con CHECKSUM],
       bs.backup_start_date AS Inicio,
       bs.backup_finish_date AS Fin,
       CAST(bs.backup_size / 1048576.0 AS DECIMAL(10,2)) AS [Tamaño (MB)],
       bmf.physical_device_name AS Archivo
FROM msdb.dbo.backupset AS bs
JOIN msdb.dbo.backupmediafamily AS bmf ON bmf.media_set_id = bs.media_set_id
WHERE bs.database_name = N'OsuriDB'
ORDER BY bs.backup_set_id DESC;
GO

USE OsuriDB;
SET NOCOUNT ON;
SELECT '2.1' AS Paso,
       CAST(SYSDATETIME() AS DATETIME2(3)) AS [Fecha y hora],
       (SELECT COUNT(*) FROM dbo.Creditos) AS [Créditos],
       (SELECT SUM(SaldoPendiente) FROM dbo.Creditos) AS [Saldo por cobrar],
       (SELECT COUNT(*) FROM dbo.Abonos) AS Abonos,
       (SELECT SUM(Monto) FROM dbo.Abonos) AS [Total abonado],
       (SELECT COUNT(*) FROM dbo.Mora) AS [Registros de mora];
SELECT c.IdCredito,
       cl.Nombre AS Cliente,
       p.Nombre AS Producto,
       c.MontoOriginal AS [Monto original],
       c.SaldoPendiente AS [Saldo pendiente],
       ec.NombreEstado AS Estado
FROM dbo.Creditos AS c
JOIN dbo.Clientes AS cl ON cl.IdCliente = c.IdCliente
JOIN dbo.Productos AS p ON p.IdProducto = c.IdProducto
JOIN dbo.Estados_Credito AS ec ON ec.IdEstadoCredito = c.IdEstadoCredito
ORDER BY c.IdCredito;
GO

USE OsuriDB;
SET NOCOUNT ON;
DECLARE @Momento DATETIME2(3) = SYSDATETIME();
PRINT CONCAT(N'PASO 2.2 | Simulación de desastre: pérdida de las tablas transaccionales | ', CONVERT(VARCHAR(23), @Momento, 121));
DROP TABLE dbo.Abonos, dbo.Mora, dbo.Creditos;
IF OBJECT_ID(N'tempdb.dbo.DRP_Bitacora', N'U') IS NOT NULL
    INSERT INTO tempdb.dbo.DRP_Bitacora (Paso, Fase, Inicio, Fin, Detalle)
    VALUES ('2.2', N'Desastre simulado', @Momento, SYSDATETIME(), N'DROP TABLE dbo.Abonos, dbo.Mora, dbo.Creditos');
PRINT CONCAT(N'Tablas eliminadas: dbo.Abonos, dbo.Mora, dbo.Creditos | ', CONVERT(VARCHAR(23), SYSDATETIME(), 121));
GO

USE OsuriDB;
SET NOCOUNT ON;
DECLARE @Sql NVARCHAR(MAX);
DECLARE @Actual TABLE (Tabla SYSNAME PRIMARY KEY, Registros BIGINT, Huella VARBINARY(32));
DECLARE @Objetos TABLE (Orden INT PRIMARY KEY, Cantidad INT);
DECLARE @Comparacion TABLE (Tabla SYSNAME, RegistrosAntes BIGINT, RegistrosActuales BIGINT, Estado VARCHAR(10));
SELECT @Sql = STRING_AGG(CONVERT(NVARCHAR(MAX), CONCAT(N'SELECT ', QUOTENAME(name, ''''), N', (SELECT COUNT_BIG(*) FROM dbo.', QUOTENAME(name), N'), HASHBYTES(''SHA2_256'', ISNULL((SELECT * FROM dbo.', QUOTENAME(name), N' ORDER BY 1 FOR JSON PATH), N''[]''))')), N' UNION ALL ')
FROM sys.tables
WHERE is_ms_shipped = 0;
INSERT INTO @Actual (Tabla, Registros, Huella)
EXEC sys.sp_executesql @Sql;
INSERT INTO @Objetos (Orden, Cantidad)
SELECT 1, COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0
UNION ALL SELECT 2, COUNT(*) FROM sys.key_constraints WHERE type = 'PK' AND is_ms_shipped = 0
UNION ALL SELECT 3, COUNT(*) FROM sys.key_constraints WHERE type = 'UQ' AND is_ms_shipped = 0
UNION ALL SELECT 4, COUNT(*) FROM sys.foreign_keys WHERE is_ms_shipped = 0
UNION ALL SELECT 5, COUNT(*) FROM sys.check_constraints WHERE is_ms_shipped = 0
UNION ALL SELECT 6, COUNT(*) FROM sys.default_constraints WHERE is_ms_shipped = 0
UNION ALL SELECT 7, COUNT(*) FROM sys.indexes AS i JOIN sys.tables AS t ON t.object_id = i.object_id WHERE t.is_ms_shipped = 0 AND i.type = 2 AND i.is_primary_key = 0 AND i.is_unique_constraint = 0
UNION ALL SELECT 8, COUNT(*) FROM sys.procedures WHERE is_ms_shipped = 0
UNION ALL SELECT 9, COUNT(*) FROM sys.triggers WHERE is_ms_shipped = 0;
INSERT INTO @Comparacion (Tabla, RegistrosAntes, RegistrosActuales, Estado)
SELECT b.Tabla,
       b.Registros,
       a.Registros,
       CASE WHEN a.Tabla IS NULL THEN 'ELIMINADA' WHEN a.Huella = b.Huella THEN 'INTACTA' ELSE 'MODIFICADA' END
FROM tempdb.dbo.DRP_LineaBase AS b
LEFT JOIN @Actual AS a ON a.Tabla = b.Tabla COLLATE DATABASE_DEFAULT;
SELECT '2.3' AS Paso,
       CAST(SYSDATETIME() AS DATETIME2(3)) AS [Fecha y hora],
       SUM(IIF(Estado = 'INTACTA', 1, 0)) AS [Tablas intactas],
       SUM(IIF(Estado = 'ELIMINADA', 1, 0)) AS [Tablas eliminadas],
       SUM(IIF(Estado = 'MODIFICADA', 1, 0)) AS [Tablas modificadas],
       SUM(IIF(Estado = 'ELIMINADA', RegistrosAntes, 0)) AS [Registros perdidos]
FROM @Comparacion;
SELECT Tabla,
       RegistrosAntes AS [Registros antes],
       ISNULL(RegistrosActuales, 0) AS [Registros actuales],
       Estado
FROM @Comparacion
WHERE Estado <> 'INTACTA'
ORDER BY Tabla;
SELECT o.Objeto,
       o.Cantidad AS [Antes del desastre],
       x.Cantidad AS Actual,
       x.Cantidad - o.Cantidad AS Diferencia
FROM tempdb.dbo.DRP_Objetos AS o
JOIN @Objetos AS x ON x.Orden = o.Orden
ORDER BY o.Orden;
GO

USE OsuriDB;
SET NOCOUNT ON;
DECLARE @Impacto TABLE (Orden INT PRIMARY KEY, Operacion NVARCHAR(100), Resultado NVARCHAR(500));
BEGIN TRY
    EXEC dbo.SP_RegistrarAbono @Monto = 5.00, @ResultadoVisita = 'Pago realizado', @Observacion = NULL, @IdCredito = 1, @IdUsuario = 2;
    INSERT INTO @Impacto VALUES (1, N'Registrar abono (SP_RegistrarAbono)', N'Operación completada');
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO @Impacto VALUES (1, N'Registrar abono (SP_RegistrarAbono)', CONCAT(N'Error ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()));
END CATCH;
BEGIN TRY
    EXEC dbo.SP_LiquidarCajaDiaria @EfectivoRecibido = 0.00, @IdUsuario = 2, @IdRuta = 1;
    INSERT INTO @Impacto VALUES (2, N'Liquidar caja diaria (SP_LiquidarCajaDiaria)', N'Operación completada');
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    INSERT INTO @Impacto VALUES (2, N'Liquidar caja diaria (SP_LiquidarCajaDiaria)', CONCAT(N'Error ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()));
END CATCH;
SELECT '2.4' AS Paso,
       CAST(SYSDATETIME() AS DATETIME2(3)) AS [Fecha y hora],
       Operacion AS [Operación del negocio],
       Resultado
FROM @Impacto
ORDER BY Orden;
GO

USE master;
SET NOCOUNT ON;
DECLARE @Inicio DATETIME2(3), @Fin DATETIME2(3), @Error INT, @Ms BIGINT;
PRINT CONCAT(N'PASO 3.1 | Recuperación de OsuriDB desde el respaldo | ', CONVERT(VARCHAR(23), SYSDATETIME(), 121));
RESTORE VERIFYONLY
    FROM DISK = N'C:\Backups_Osuri\OsuriDB_PreDesastre.bak'
    WITH CHECKSUM;
IF @@ERROR <> 0
    THROW 50003, N'El respaldo no es válido. La restauración se cancela.', 1;
SET @Inicio = SYSDATETIME();
PRINT CONCAT(N'Inicio de la restauración: ', CONVERT(VARCHAR(23), @Inicio, 121));
IF DB_ID(N'OsuriDB') IS NOT NULL
    ALTER DATABASE OsuriDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
RESTORE DATABASE OsuriDB
    FROM DISK = N'C:\Backups_Osuri\OsuriDB_PreDesastre.bak'
    WITH REPLACE, RECOVERY, CHECKSUM, STATS = 10;
SET @Error = @@ERROR;
IF DB_ID(N'OsuriDB') IS NOT NULL
    ALTER DATABASE OsuriDB SET MULTI_USER;
SET @Fin = SYSDATETIME();
IF @Error <> 0
    THROW 50004, N'La restauración falló. Revise los mensajes anteriores.', 1;
SET @Ms = DATEDIFF_BIG(MILLISECOND, @Inicio, @Fin);
PRINT CONCAT(N'Fin de la restauración:    ', CONVERT(VARCHAR(23), @Fin, 121));
PRINT CONCAT(N'Tiempo exacto de recuperación: ', @Ms, N' ms (', CAST(@Ms / 1000.0 AS DECIMAL(12,3)), N' s)');
IF OBJECT_ID(N'tempdb.dbo.DRP_Bitacora', N'U') IS NOT NULL
    INSERT INTO tempdb.dbo.DRP_Bitacora (Paso, Fase, Inicio, Fin, Detalle)
    VALUES ('3.1', N'Restauración WITH REPLACE, RECOVERY', @Inicio, @Fin, N'C:\Backups_Osuri\OsuriDB_PreDesastre.bak');
GO

USE master;
SET NOCOUNT ON;
SELECT '3.2' AS Paso,
       CAST(SYSDATETIME() AS DATETIME2(3)) AS [Fecha y hora],
       name AS [Base de datos],
       state_desc AS Estado,
       user_access_desc AS Acceso,
       (SELECT COUNT(*) FROM OsuriDB.sys.tables WHERE is_ms_shipped = 0) AS [Tablas presentes]
FROM sys.databases
WHERE name = N'OsuriDB';
SELECT TOP (1) rh.restore_date AS [Fecha de restauración],
       rh.destination_database_name AS [Base restaurada],
       rh.user_name AS Usuario,
       rh.[replace] AS [Con REPLACE],
       rh.[recovery] AS [Con RECOVERY],
       bs.backup_finish_date AS [Respaldo tomado],
       bmf.physical_device_name AS [Archivo de respaldo]
FROM msdb.dbo.restorehistory AS rh
JOIN msdb.dbo.backupset AS bs ON bs.backup_set_id = rh.backup_set_id
JOIN msdb.dbo.backupmediafamily AS bmf ON bmf.media_set_id = bs.media_set_id
WHERE rh.destination_database_name = N'OsuriDB'
ORDER BY rh.restore_history_id DESC;
GO

USE master;
SET NOCOUNT ON;
DECLARE @Inicio DATETIME2(3) = SYSDATETIME(), @Error INT;
PRINT CONCAT(N'PASO 4.1 | DBCC CHECKDB posterior a la restauración | ', CONVERT(VARCHAR(23), @Inicio, 121));
DBCC CHECKDB (N'OsuriDB') WITH ALL_ERRORMSGS;
SET @Error = @@ERROR;
INSERT INTO tempdb.dbo.DRP_Bitacora (Paso, Fase, Inicio, Fin, Detalle)
VALUES ('4.1', N'DBCC CHECKDB posterior a la restauración', @Inicio, SYSDATETIME(), IIF(@Error = 0, N'0 errores de asignación y 0 de coherencia', CONCAT(N'Errores detectados, código ', @Error)));
PRINT CONCAT(N'Resultado: ', IIF(@Error = 0, N'OsuriDB restaurada sin errores de asignación ni de coherencia', CONCAT(N'se detectaron errores de integridad (código ', @Error, N')')), N' | ', CONVERT(VARCHAR(23), SYSDATETIME(), 121));
GO

USE OsuriDB;
SET NOCOUNT ON;
DECLARE @Inicio DATETIME2(3) = SYSDATETIME(), @Sql NVARCHAR(MAX);
DECLARE @Actual TABLE (Tabla SYSNAME PRIMARY KEY, Registros BIGINT, Huella VARBINARY(32));
DECLARE @Comparacion TABLE (Tabla SYSNAME, RegistrosAntes BIGINT, RegistrosDespues BIGINT, HuellaAntes VARBINARY(32), HuellaDespues VARBINARY(32), Resultado VARCHAR(10));
SELECT @Sql = STRING_AGG(CONVERT(NVARCHAR(MAX), CONCAT(N'SELECT ', QUOTENAME(name, ''''), N', (SELECT COUNT_BIG(*) FROM dbo.', QUOTENAME(name), N'), HASHBYTES(''SHA2_256'', ISNULL((SELECT * FROM dbo.', QUOTENAME(name), N' ORDER BY 1 FOR JSON PATH), N''[]''))')), N' UNION ALL ')
FROM sys.tables
WHERE is_ms_shipped = 0;
INSERT INTO @Actual (Tabla, Registros, Huella)
EXEC sys.sp_executesql @Sql;
INSERT INTO @Comparacion (Tabla, RegistrosAntes, RegistrosDespues, HuellaAntes, HuellaDespues, Resultado)
SELECT b.Tabla,
       b.Registros,
       a.Registros,
       b.Huella,
       a.Huella,
       CASE WHEN a.Tabla IS NULL THEN 'FALTANTE' WHEN a.Registros = b.Registros AND a.Huella = b.Huella THEN 'OK' ELSE 'DIFERENTE' END
FROM tempdb.dbo.DRP_LineaBase AS b
LEFT JOIN @Actual AS a ON a.Tabla = b.Tabla COLLATE DATABASE_DEFAULT;
INSERT INTO tempdb.dbo.DRP_Bitacora (Paso, Fase, Inicio, Fin, Detalle)
SELECT '4.2', N'Comparación de datos contra la línea base', @Inicio, SYSDATETIME(), CONCAT(SUM(IIF(Resultado = 'OK', 1, 0)), N'/', COUNT(*), N' tablas idénticas (conteo y SHA-256)')
FROM @Comparacion;
SELECT '4.2' AS Paso,
       CAST(SYSDATETIME() AS DATETIME2(3)) AS [Fecha y hora],
       COUNT(*) AS [Tablas validadas],
       SUM(IIF(Resultado = 'OK', 1, 0)) AS [Tablas idénticas],
       SUM(RegistrosAntes) AS [Registros antes],
       SUM(RegistrosDespues) AS [Registros después],
       IIF(COUNT(*) = SUM(IIF(Resultado = 'OK', 1, 0)), N'INTEGRIDAD TOTAL VERIFICADA', N'SE DETECTARON DIFERENCIAS') AS Veredicto
FROM @Comparacion;
SELECT Tabla,
       RegistrosAntes AS [Registros antes],
       RegistrosDespues AS [Registros después],
       LEFT(CONVERT(VARCHAR(66), HuellaAntes, 1), 18) AS [SHA-256 antes],
       LEFT(CONVERT(VARCHAR(66), HuellaDespues, 1), 18) AS [SHA-256 después],
       Resultado
FROM @Comparacion
ORDER BY Tabla;
GO

USE OsuriDB;
SET NOCOUNT ON;
DECLARE @Inicio DATETIME2(3) = SYSDATETIME(), @Total INT, @Iguales INT, @Violaciones INT, @NoConfiables INT;
DECLARE @Objetos TABLE (Orden INT PRIMARY KEY, Cantidad INT);
DECLARE @DetalleViolaciones TABLE (Tabla NVARCHAR(400), Restriccion NVARCHAR(400), Condicion NVARCHAR(MAX));
INSERT INTO @Objetos (Orden, Cantidad)
SELECT 1, COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0
UNION ALL SELECT 2, COUNT(*) FROM sys.key_constraints WHERE type = 'PK' AND is_ms_shipped = 0
UNION ALL SELECT 3, COUNT(*) FROM sys.key_constraints WHERE type = 'UQ' AND is_ms_shipped = 0
UNION ALL SELECT 4, COUNT(*) FROM sys.foreign_keys WHERE is_ms_shipped = 0
UNION ALL SELECT 5, COUNT(*) FROM sys.check_constraints WHERE is_ms_shipped = 0
UNION ALL SELECT 6, COUNT(*) FROM sys.default_constraints WHERE is_ms_shipped = 0
UNION ALL SELECT 7, COUNT(*) FROM sys.indexes AS i JOIN sys.tables AS t ON t.object_id = i.object_id WHERE t.is_ms_shipped = 0 AND i.type = 2 AND i.is_primary_key = 0 AND i.is_unique_constraint = 0
UNION ALL SELECT 8, COUNT(*) FROM sys.procedures WHERE is_ms_shipped = 0
UNION ALL SELECT 9, COUNT(*) FROM sys.triggers WHERE is_ms_shipped = 0;
INSERT INTO @DetalleViolaciones (Tabla, Restriccion, Condicion)
EXEC (N'DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS, NO_INFOMSGS');
SELECT @Total = COUNT(*), @Iguales = SUM(IIF(o.Cantidad = x.Cantidad, 1, 0))
FROM tempdb.dbo.DRP_Objetos AS o
JOIN @Objetos AS x ON x.Orden = o.Orden;
SELECT @Violaciones = COUNT(*) FROM @DetalleViolaciones;
SELECT @NoConfiables = (SELECT COUNT(*) FROM sys.foreign_keys WHERE is_disabled = 1 OR is_not_trusted = 1)
                     + (SELECT COUNT(*) FROM sys.check_constraints WHERE is_disabled = 1 OR is_not_trusted = 1);
INSERT INTO tempdb.dbo.DRP_Bitacora (Paso, Fase, Inicio, Fin, Detalle)
VALUES ('4.3', N'Validación estructural y referencial', @Inicio, SYSDATETIME(), CONCAT(@Iguales, N'/', @Total, N' categorías de objetos idénticas; ', @Violaciones, N' violaciones de FK/CHECK'));
SELECT '4.3' AS Paso,
       CAST(SYSDATETIME() AS DATETIME2(3)) AS [Fecha y hora],
       CONCAT(@Iguales, N'/', @Total) AS [Categorías de objetos idénticas],
       @Violaciones AS [Violaciones de FK/CHECK],
       @NoConfiables AS [Restricciones deshabilitadas o no confiables],
       IIF(@Iguales = @Total AND @Violaciones = 0 AND @NoConfiables = 0, N'INTEGRIDAD ESTRUCTURAL Y REFERENCIAL VERIFICADA', N'REVISAR') AS Veredicto;
SELECT o.Objeto,
       o.Cantidad AS [Antes del desastre],
       x.Cantidad AS [Después de restaurar],
       IIF(o.Cantidad = x.Cantidad, 'OK', 'DIFERENTE') AS Resultado
FROM tempdb.dbo.DRP_Objetos AS o
JOIN @Objetos AS x ON x.Orden = o.Orden
ORDER BY o.Orden;
GO

USE OsuriDB;
SET NOCOUNT ON;
DECLARE @Inicio DATETIME2(3) = SYSDATETIME();
DECLARE @SaldoAntes DECIMAL(10,2), @SaldoDespues DECIMAL(10,2), @UltimoAbono INT, @NuevoAbono INT;
DECLARE @MontoAntes DECIMAL(10,2), @MontoDespues DECIMAL(10,2), @IdFactura INT, @Persisten INT;
DECLARE @Numero VARCHAR(50) = CONCAT('DRP-', FORMAT(SYSDATETIME(), 'yyyyMMddHHmmss'));
DECLARE @Pruebas TABLE (Orden INT PRIMARY KEY, Prueba NVARCHAR(150), Esperado NVARCHAR(100), Obtenido NVARCHAR(600), Estado VARCHAR(5));
INSERT INTO @Pruebas (Orden, Prueba, Esperado) VALUES
    (1, N'SP_RegistrarAbono: pago válido de 5.00 al crédito 1', N'Abono registrado y saldo reducido en 5.00'),
    (2, N'SP_RegistrarAbono: abono mayor al saldo pendiente', N'Rechazo con error 51108'),
    (3, N'TR_EvitarModificacionFactura: UPDATE de la factura 5', N'Bloqueo con error 51301 y monto intacto'),
    (4, N'TR_EvitarModificacionFactura: DELETE de una factura', N'Bloqueo con error 51301');

SELECT @SaldoAntes = SaldoPendiente FROM dbo.Creditos WHERE IdCredito = 1;
SELECT @UltimoAbono = MAX(IdAbono) FROM dbo.Abonos;
BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.SP_RegistrarAbono @Monto = 5.00, @ResultadoVisita = 'Pago realizado', @Observacion = 'Prueba post-restauración', @IdCredito = 1, @IdUsuario = 2;
    SELECT @SaldoDespues = SaldoPendiente FROM dbo.Creditos WHERE IdCredito = 1;
    SELECT @NuevoAbono = MAX(IdAbono) FROM dbo.Abonos;
    ROLLBACK TRANSACTION;
    UPDATE @Pruebas
    SET Obtenido = CONCAT(N'Saldo ', @SaldoAntes, N' -> ', @SaldoDespues, N'; abono ', @NuevoAbono, N' registrado (prueba revertida con ROLLBACK)'),
        Estado = IIF(@SaldoDespues = @SaldoAntes - 5.00 AND @NuevoAbono > @UltimoAbono, 'OK', 'FALLO')
    WHERE Orden = 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    UPDATE @Pruebas SET Obtenido = CONCAT(N'Error ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()), Estado = 'FALLO' WHERE Orden = 1;
END CATCH;

BEGIN TRY
    EXEC dbo.SP_RegistrarAbono @Monto = 99999.00, @ResultadoVisita = 'Pago realizado', @Observacion = NULL, @IdCredito = 1, @IdUsuario = 2;
    UPDATE @Pruebas SET Obtenido = N'El abono fue aceptado', Estado = 'FALLO' WHERE Orden = 2;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    UPDATE @Pruebas
    SET Obtenido = CONCAT(N'Error ', ERROR_NUMBER(), N': ', ERROR_MESSAGE()),
        Estado = IIF(ERROR_NUMBER() = 51108, 'OK', 'FALLO')
    WHERE Orden = 2;
END CATCH;

SELECT @MontoAntes = MontoTotal FROM dbo.Facturas WHERE IdFactura = 5;
BEGIN TRY
    BEGIN TRANSACTION;
    UPDATE dbo.Facturas SET MontoTotal = 1.00 WHERE IdFactura = 5;
    ROLLBACK TRANSACTION;
    UPDATE @Pruebas SET Obtenido = N'La factura fue modificada (cambio revertido)', Estado = 'FALLO' WHERE Orden = 3;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT @MontoDespues = MontoTotal FROM dbo.Facturas WHERE IdFactura = 5;
    UPDATE @Pruebas
    SET Obtenido = CONCAT(N'Error ', ERROR_NUMBER(), N': ', ERROR_MESSAGE(), N' | MontoTotal conservado: ', @MontoDespues),
        Estado = IIF(ERROR_NUMBER() = 51301 AND @MontoDespues = @MontoAntes, 'OK', 'FALLO')
    WHERE Orden = 3;
END CATCH;

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.Facturas (NumeroFactura, FechaEmision, MontoTotal, RutaArchivoPDF, HashDocumento)
    VALUES (@Numero, CAST(GETDATE() AS DATE), 10.00, CONCAT('/uploads/facturas/drp/', @Numero, '.pdf'), CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @Numero), 2));
    SET @IdFactura = SCOPE_IDENTITY();
    DELETE FROM dbo.Facturas WHERE IdFactura = @IdFactura;
    ROLLBACK TRANSACTION;
    UPDATE @Pruebas SET Obtenido = N'La factura fue eliminada (cambio revertido)', Estado = 'FALLO' WHERE Orden = 4;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT @Persisten = COUNT(*) FROM dbo.Facturas WHERE NumeroFactura = @Numero;
    UPDATE @Pruebas
    SET Obtenido = CONCAT(N'Error ', ERROR_NUMBER(), N': ', ERROR_MESSAGE(), N' | Factura de prueba revertida'),
        Estado = IIF(ERROR_NUMBER() = 51301 AND @Persisten = 0, 'OK', 'FALLO')
    WHERE Orden = 4;
END CATCH;

INSERT INTO tempdb.dbo.DRP_Bitacora (Paso, Fase, Inicio, Fin, Detalle)
SELECT '5.1', N'Pruebas funcionales post-restauración', @Inicio, SYSDATETIME(), CONCAT(SUM(IIF(Estado = 'OK', 1, 0)), N'/', COUNT(*), N' pruebas aprobadas')
FROM @Pruebas;
SELECT '5.1' AS Paso,
       CAST(SYSDATETIME() AS DATETIME2(3)) AS [Fecha y hora],
       COUNT(*) AS Pruebas,
       SUM(IIF(Estado = 'OK', 1, 0)) AS Aprobadas,
       IIF(SUM(IIF(Estado = 'OK', 1, 0)) = COUNT(*), N'SP Y DISPARADOR OPERATIVOS TRAS LA RESTAURACIÓN', N'REVISAR') AS Veredicto
FROM @Pruebas;
SELECT Orden AS [N.º],
       Prueba,
       Esperado AS [Resultado esperado],
       Obtenido AS [Resultado obtenido],
       Estado
FROM @Pruebas
ORDER BY Orden;
GO

USE master;
SET NOCOUNT ON;
DECLARE @FinRespaldo DATETIME2(3), @Desastre DATETIME2(3), @InicioRestauracion DATETIME2(3), @FinRestauracion DATETIME2(3), @FinPruebas DATETIME2(3);
SELECT TOP (1) @FinRespaldo = Fin FROM tempdb.dbo.DRP_Bitacora WHERE Paso = '1.4' ORDER BY IdEvento DESC;
SELECT TOP (1) @Desastre = Inicio FROM tempdb.dbo.DRP_Bitacora WHERE Paso = '2.2' ORDER BY IdEvento DESC;
SELECT TOP (1) @InicioRestauracion = Inicio, @FinRestauracion = Fin FROM tempdb.dbo.DRP_Bitacora WHERE Paso = '3.1' ORDER BY IdEvento DESC;
SELECT TOP (1) @FinPruebas = Fin FROM tempdb.dbo.DRP_Bitacora WHERE Paso = '5.1' ORDER BY IdEvento DESC;
SELECT '5.2' AS Paso,
       CAST(SYSDATETIME() AS DATETIME2(3)) AS [Fecha y hora],
       @FinRespaldo AS [Último respaldo válido],
       @Desastre AS [Momento del desastre],
       @FinRestauracion AS [Base restaurada],
       @FinPruebas AS [Servicio validado];
SELECT b.Paso,
       b.Fase,
       b.Inicio,
       b.Fin,
       d.Duracion AS [Duración],
       b.Detalle
FROM tempdb.dbo.DRP_Bitacora AS b
CROSS APPLY (SELECT DATEDIFF_BIG(MILLISECOND, b.Inicio, b.Fin) AS Ms) AS t
CROSS APPLY (SELECT CONCAT(FORMAT(t.Ms / 3600000, '00'), ':', FORMAT(t.Ms / 60000 % 60, '00'), ':', FORMAT(t.Ms / 1000 % 60, '00'), '.', FORMAT(t.Ms % 1000, '000')) AS Duracion) AS d
ORDER BY b.IdEvento;
SELECT m.Indicador,
       m.Desde,
       m.Hasta,
       IIF(t.Ms IS NULL, N'N/D', d.Duracion) AS [Duración]
FROM (VALUES
        (1, N'RPO real: datos expuestos desde el fin del respaldo hasta el desastre', @FinRespaldo, @Desastre),
        (2, N'Tiempo técnico de restauración (RESTORE WITH REPLACE, RECOVERY)', @InicioRestauracion, @FinRestauracion),
        (3, N'Tiempo fuera de servicio: desde el desastre hasta la base restaurada', @Desastre, @FinRestauracion),
        (4, N'RTO real: desde el desastre hasta la base validada y operativa', @Desastre, @FinPruebas)
     ) AS m (Orden, Indicador, Desde, Hasta)
CROSS APPLY (SELECT DATEDIFF_BIG(MILLISECOND, m.Desde, m.Hasta) AS Ms) AS t
CROSS APPLY (SELECT CONCAT(FORMAT(t.Ms / 3600000, '00'), ':', FORMAT(t.Ms / 60000 % 60, '00'), ':', FORMAT(t.Ms / 1000 % 60, '00'), '.', FORMAT(t.Ms % 1000, '000')) AS Duracion) AS d
ORDER BY m.Orden;
GO
