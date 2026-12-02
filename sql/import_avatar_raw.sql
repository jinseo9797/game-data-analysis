-- 최초 적재용. 아래 FROM 경로를 SQL Server가 읽을 수 있는 CSV 경로로 변경
IF DB_ID(N'WoWAnalytics') IS NULL
    EXEC(N'CREATE DATABASE WoWAnalytics');
GO

USE WoWAnalytics;
SET XACT_ABORT ON;

IF OBJECT_ID(N'dbo.avatar_raw', N'U') IS NOT NULL
    THROW 50001, N'dbo.avatar_raw가 이미 있습니다. 기존 적재본을 사용할 때는 00_prepare.sql부터 실행하세요.', 1;

BEGIN TRY
    BEGIN TRANSACTION;

    CREATE TABLE dbo.avatar_raw (
        character_id    varchar(16),
        character_level varchar(8),
        race            varchar(32),
        character_class varchar(32),
        zone            varchar(128),
        guild_id        varchar(16),
        observed_at_raw varchar(32)
    );

    BULK INSERT dbo.avatar_raw
    FROM 'C:\WoWData\wowah_data.csv'
    WITH (
        FIRSTROW = 2,
        FIELDTERMINATOR = ',',
        ROWTERMINATOR = '0x0a',
        TABLOCK
    );

    DECLARE @loaded_rows bigint = (SELECT COUNT_BIG(*) FROM dbo.avatar_raw);
    IF @loaded_rows <> 10826734
        THROW 50002, N'Kaggle 2008년 CSV의 예상 행 수와 다릅니다. 파일과 적재 메시지를 확인하세요.', 1;

    COMMIT TRANSACTION;
    SELECT @loaded_rows AS loaded_rows;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
