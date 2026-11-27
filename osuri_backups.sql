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
