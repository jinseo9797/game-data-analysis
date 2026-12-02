-- 최초 적재용. 아래 FROM 경로를 SQL Server가 읽을 수 있는 CSV 경로로 변경
-- CSV는 UTF-8입니다. CODEPAGE = '65001' 없이 읽으면 'Dalaran競技場'(143행)의 열이 밀려
-- 행이 깨지고 총 행 수가 138행 줄어듭니다. 그래서 zone은 nvarchar로 두고 적재 후 검사합니다.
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
        zone            nvarchar(128),
        guild_id        varchar(16),
        observed_at_raw varchar(32)
    );

    BULK INSERT dbo.avatar_raw
    FROM 'C:\WoWData\wowah_data.csv'
    WITH (
        FIRSTROW = 2,
        FIELDTERMINATOR = ',',
        ROWTERMINATOR = '0x0a',
        CODEPAGE = '65001',
        TABLOCK
    );

    DECLARE @loaded_rows bigint = (SELECT COUNT_BIG(*) FROM dbo.avatar_raw);
    IF @loaded_rows <> 10826734
        THROW 50002, N'Kaggle 2008년 CSV의 예상 행 수와 다릅니다. 파일과 적재 메시지를 확인하세요.', 1;

    -- 행 수가 맞아도 열이 밀린 행이 있을 수 있으므로 날짜와 숫자 열을 함께 검사
    DECLARE @bad_rows bigint = (
        SELECT COUNT_BIG(*)
        FROM dbo.avatar_raw
        WHERE TRY_CONVERT(datetime, observed_at_raw, 1) IS NULL
           OR TRY_CONVERT(int, character_id)    IS NULL
           OR TRY_CONVERT(int, character_level) IS NULL
           OR TRY_CONVERT(int, guild_id)        IS NULL
    );
    IF @bad_rows <> 0
        THROW 50003, N'날짜나 숫자로 변환되지 않는 행이 있습니다. CSV 인코딩(UTF-8)과 CODEPAGE 설정을 확인하세요.', 1;

    COMMIT TRANSACTION;
    SELECT @loaded_rows AS loaded_rows;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
