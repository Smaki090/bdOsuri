USE [msdb]
GO

/****** Objeto: Job [Job_Respaldos_OsuriDB] Fecha de script: 27/11/2026 09:27:49 ******/
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'Job_Respaldos_OsuriDB')
BEGIN
    EXEC msdb.dbo.sp_delete_job @job_name = N'Job_Respaldos_OsuriDB', @delete_unused_schedule = 1;
END
GO

BEGIN TRANSACTION
DECLARE @ReturnCode INT
SELECT @ReturnCode = 0
/****** Objeto: JobCategory [[Uncategorized (Local)]] Fecha de script: 27/11/2026 09:27:49 ******/
IF NOT EXISTS (SELECT name FROM msdb.dbo.syscategories WHERE name=N'[Uncategorized (Local)]' AND category_class=1)
BEGIN
EXEC @ReturnCode = msdb.dbo.sp_add_category @class=N'JOB', @type=N'LOCAL', @name=N'[Uncategorized (Local)]'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback

END

DECLARE @OwnerLogin SYSNAME = SUSER_SNAME();
DECLARE @jobId BINARY(16)
EXEC @ReturnCode =  msdb.dbo.sp_add_job @job_name=N'Job_Respaldos_OsuriDB', 
		@enabled=1, 
		@notify_level_eventlog=2, 
		@notify_level_email=0, 
		@notify_level_netsend=0, 
		@notify_level_page=0, 
		@delete_level=0, 
		@description=N'Automatización de respaldos Full (semanal) y Diferencial (diario) para OsuriDB.', 
		@category_name=N'[Uncategorized (Local)]', 
		@owner_login_name=@OwnerLogin, @job_id = @jobId OUTPUT
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Objeto: Step [Paso_1_Backup_Completo] Fecha de script: 27/11/2026 09:27:50 ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Paso_1_Backup_Completo', 
		@step_id=1, 
		@cmdexec_success_code=0, 
		@on_success_action=3, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=2, 
		@retry_interval=5, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'
        EXEC master.dbo.xp_create_subdir N''C:\Backups_Osuri'';
        DECLARE @Fecha VARCHAR(20) = FORMAT(GETDATE(), ''yyyyMMdd_HHmm'');
        DECLARE @Ruta NVARCHAR(255) = N''C:\Backups_Osuri\OsuriDB_FULL_'' + @Fecha + N''.bak'';
        BACKUP DATABASE [OsuriDB] TO DISK = @Ruta WITH FORMAT, INIT, NAME = N''OsuriDB-Full Database Backup'', STATS = 10;
    ', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
/****** Objeto: Step [Paso_2_Backup_Diferencial] Fecha de script: 27/11/2026 09:27:50 ******/
EXEC @ReturnCode = msdb.dbo.sp_add_jobstep @job_id=@jobId, @step_name=N'Paso_2_Backup_Diferencial', 
		@step_id=2, 
		@cmdexec_success_code=0, 
		@on_success_action=1, 
		@on_success_step_id=0, 
		@on_fail_action=2, 
		@on_fail_step_id=0, 
		@retry_attempts=2, 
		@retry_interval=5, 
		@os_run_priority=0, @subsystem=N'TSQL', 
		@command=N'
        EXEC master.dbo.xp_create_subdir N''C:\Backups_Osuri'';
        DECLARE @Fecha VARCHAR(20) = FORMAT(GETDATE(), ''yyyyMMdd_HHmm'');
        DECLARE @Ruta NVARCHAR(255) = N''C:\Backups_Osuri\OsuriDB_DIFF_'' + @Fecha + N''.bak'';
        BACKUP DATABASE [OsuriDB] TO DISK = @Ruta WITH DIFFERENTIAL, INIT, NAME = N''OsuriDB-Differential Database Backup'', STATS = 10;
    ', 
		@database_name=N'master', 
		@flags=0
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_update_job @job_id = @jobId, @start_step_id = 1
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'Horario_Diario_LunSab_11PM', 
		@enabled=1, 
		@freq_type=8, 
		@freq_interval=126, 
		@freq_subday_type=1, 
		@freq_subday_interval=0, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=1, 
		@active_start_date=20261127, 
		@active_end_date=99991231, 
		@active_start_time=230000, 
		@active_end_time=235959, 
		@schedule_uid=N'58059308-b706-497f-b8e1-2e042d6187c5'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobschedule @job_id=@jobId, @name=N'Horario_Semanal_Domingo_2AM', 
		@enabled=1, 
		@freq_type=8, 
		@freq_interval=1, 
		@freq_subday_type=1, 
		@freq_subday_interval=0, 
		@freq_relative_interval=0, 
		@freq_recurrence_factor=1, 
		@active_start_date=20261127, 
		@active_end_date=99991231, 
		@active_start_time=20000, 
		@active_end_time=235959, 
		@schedule_uid=N'652841bc-720f-4dee-892e-d1d35aa18561'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
EXEC @ReturnCode = msdb.dbo.sp_add_jobserver @job_id = @jobId, @server_name = N'(local)'
IF (@@ERROR <> 0 OR @ReturnCode <> 0) GOTO QuitWithRollback
COMMIT TRANSACTION
GOTO EndSave
QuitWithRollback:
    IF (@@TRANCOUNT > 0) ROLLBACK TRANSACTION
EndSave:
GO

