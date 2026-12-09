-- 같은 쿼리 창에서 전체 실행. FROM 경로는 SQL Server가 읽을 수 있는 위치로 변경
USE WoWAnalytics;
SET NOCOUNT ON;

DROP TABLE IF EXISTS #csv_reference;
DROP TABLE IF EXISTS #row_diff;

CREATE TABLE #csv_reference (
    character_id    varchar(16)  COLLATE DATABASE_DEFAULT,
    character_level varchar(8)   COLLATE DATABASE_DEFAULT,
    race            varchar(32)  COLLATE DATABASE_DEFAULT,
    character_class varchar(32)  COLLATE DATABASE_DEFAULT,
    zone            varchar(128) COLLATE DATABASE_DEFAULT,
    guild_id        varchar(16)  COLLATE DATABASE_DEFAULT,
    observed_at_raw varchar(32)  COLLATE DATABASE_DEFAULT
);

BULK INSERT #csv_reference
FROM 'C:\WoWData\wowah_data.csv'
WITH (FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0a', TABLOCK);

DECLARE @csv_rows bigint = (SELECT COUNT_BIG(*) FROM #csv_reference);
IF @csv_rows <> 10826734
    THROW 50001, N'비교용 CSV 행 수가 10,826,734와 다릅니다. 원본 파일을 확인하세요.', 1;

-- 같은 행이 여러 번 나온 경우도 횟수까지 대조
WITH observations AS (
    SELECT character_id, character_level, race, character_class, zone,
           guild_id, observed_at_raw, 1 AS from_csv
    FROM #csv_reference
    UNION ALL
    SELECT CONVERT(varchar(64), character_id), CONVERT(varchar(64), character_level),
           race, character_class, zone, CONVERT(varchar(64), guild_id),
           observed_at_raw, 0
    FROM dbo.avatar_raw
)
SELECT character_id, character_level, race, character_class, zone, guild_id,
       observed_at_raw, SUM(from_csv) AS csv_count,
       COUNT(*) - SUM(from_csv) AS loaded_count
INTO #row_diff
FROM observations
GROUP BY character_id, character_level, race, character_class, zone, guild_id, observed_at_raw
HAVING SUM(from_csv) <> COUNT(*) - SUM(from_csv);

-- CSV에만 더 있는 행 수와 적재본에만 더 있는 행 수
SELECT @csv_rows AS csv_rows,
       (SELECT COUNT_BIG(*) FROM dbo.avatar_raw) AS loaded_rows,
       COALESCE(SUM(CASE WHEN csv_count > loaded_count
                         THEN csv_count - loaded_count ELSE 0 END), 0) AS csv_surplus_rows,
       COALESCE(SUM(CASE WHEN loaded_count > csv_count
                         THEN loaded_count - csv_count ELSE 0 END), 0) AS loaded_surplus_rows
FROM #row_diff;

SELECT *, csv_count - loaded_count AS csv_minus_loaded
FROM #row_diff
ORDER BY TRY_CONVERT(datetime2(0), observed_at_raw, 1), character_id, character_level;
