OSURI (ADB901)

Base de datos relacional en **Microsoft SQL Server** para **Osuri S.A. de C.V.**, orientada al control de inventario, facturación inmutable de compras, rutas de cobro, ventas al contado y al crédito, abonos, mora y liquidación diaria de caja, junto con su estrategia de respaldos, automatización y recuperación ante desastres.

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
