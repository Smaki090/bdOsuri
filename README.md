# bdOsuri — Sistema de Gestión Operativa y Plan de Recuperación ante Desastres (ADB901)

Base de datos relacional en **Microsoft SQL Server** para **Osuri S.A. de C.V.**, orientada al control de inventario, facturación inmutable de compras, rutas de cobro, ventas al contado y al crédito, abonos, mora y liquidación diaria de caja, junto con su estrategia de respaldos, automatización y recuperación ante desastres (DRP).

- **Asignatura:** Análisis y Diseño de Sistemas y Base de Datos (`ADB901`)
- **Universidad:** Universidad Don Bosco · Ciclo II – 2026 · Grupo 04

---

## Estructura del repositorio

| Script | Propósito principal | Criterio cubierto |
| :--- | :--- | :--- |
| `Osuri.sql` | Creación de `OsuriDB` (`Modern_Spanish_CI_AS`), 19 tablas, 22 llaves foráneas, 31 restricciones `CHECK`, 10 índices no agrupados, carga semilla, 3 procedimientos almacenados (`SP_RegistrarMovimientoInventario`, `SP_RegistrarAbono`, `SP_LiquidarCajaDiaria`), disparador `TR_EvitarModificacionFactura` y suite de pruebas. | Base operativa y reglas de negocio |
| `osuri_backups.sql` | Configuración del modelo de recuperación `SIMPLE`, verificación `DBCC CHECKDB`, generación manual de respaldos `FULL` y `DIFFERENTIAL` con `CHECKSUM`, validación con `RESTORE VERIFYONLY` y auditoría en `msdb`. | Configuración de copias de seguridad (Backup) |
| `osuri_jobs.sql` | Creación del trabajo `Job_Respaldos_OsuriDB` en **SQL Server Agent** con nombres dinámicos por fecha/hora, política de reintentos, registro de fallos en el Visor de Eventos de Windows y programaciones periódicas. | Automatización de tareas (Jobs) |
| `osuri_recuperacion.sql` | Flujo completo DRP: línea base de conteos y huellas `SHA-256`, respaldo predesastre `COPY_ONLY` con `CHECKSUM`, simulación destructiva (`DROP TABLE dbo.Abonos, dbo.Mora, dbo.Creditos`), restauración `WITH REPLACE, RECOVERY`, validación física/estructural/funcional y cálculo de `RPO` y `RTO`. | Simulación de recuperación ante desastres |

---

## Requisitos previos

1. Instancia de laboratorio de **Microsoft SQL Server** (Developer / Enterprise / Standard con **SQL Server Agent** habilitado para `osuri_jobs.sql`).
2. Directorio local `C:\Backups_Osuri\` con permisos de lectura/escritura para la cuenta de servicio de SQL Server (`osuri_recuperacion.sql` lo crea automáticamente mediante `xp_create_subdir` si no existe).

---

## Orden de ejecución recomendado

1. **`Osuri.sql`**: Despliega desde cero el esquema, objetos transaccionales y datos iniciales de `OsuriDB`.
2. **`osuri_backups.sql`**: Ejecuta y verifica la estrategia de respaldo `FULL` + `DIFFERENTIAL` en `C:\Backups_Osuri\`.
3. **`osuri_jobs.sql`**: Registra el Job automatizado y sus programaciones en `msdb` asignando dinámicamente el propietario al inicio de sesión actual (`SUSER_SNAME()`).
4. **`osuri_recuperacion.sql`**: Ejecuta en una misma sesión de SSMS los bloques `1.1` a `5.2` para obtener la línea base en `tempdb`, simular la pérdida de tablas transaccionales, restaurar `OsuriDB` y verificar integridad, lógica de negocio y métricas `RPO`/`RTO`.
