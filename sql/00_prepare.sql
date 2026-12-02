USE WoWAnalytics;
GO

DROP TABLE IF EXISTS #daily;
DROP TABLE IF EXISTS #cohort;
DROP TABLE IF EXISTS #growth;

DECLARE @launch date = '20081118';
DECLARE @start date = DATEADD(day, -28, @launch);
DECLARE @end date = DATEADD(day, 28, @launch);

-- ID별 하루 최고 레벨과 70레벨 관측 여부
SELECT r.character_id, d.seen_date, MAX(d.lvl) AS highest_level,
       MAX(CASE WHEN d.lvl = 70 THEN 1 ELSE 0 END) AS seen_at_70
INTO #daily
FROM dbo.avatar_raw AS r
CROSS APPLY (VALUES (
    CAST(TRY_CONVERT(datetime2(0), r.observed_at_raw, 1) AS date),
    TRY_CAST(r.character_level AS int)
)) AS d(seen_date, lvl)
WHERE r.character_id IS NOT NULL
  AND d.seen_date < DATEADD(day, 13, @end)
  AND (d.seen_date >= @start OR d.lvl = 70)
GROUP BY r.character_id, d.seen_date;

CREATE UNIQUE CLUSTERED INDEX ix_daily ON #daily(character_id, seen_date);

-- 출시 전 70레벨 ID의 활동 주 수와 첫 복귀일
WITH activity_summary AS (
    SELECT character_id,
           COUNT(DISTINCT CASE WHEN seen_date >= @start AND seen_date < @launch
               THEN DATEDIFF(day, @start, seen_date) / 7 END) AS weeks_seen,
           MIN(CASE WHEN seen_date >= @launch THEN seen_date END) AS return_date
    FROM #daily
    WHERE seen_date < @end
    GROUP BY character_id
    HAVING MAX(CASE WHEN seen_date < @launch THEN seen_at_70 END) = 1
)
SELECT character_id, return_date,
       CASE weeks_seen WHEN 4 THEN N'꾸준히 관측' WHEN 0 THEN N'4주 관측 공백'
            ELSE N'간헐적으로 관측' END AS activity_group
INTO #cohort
FROM activity_summary;

-- 복귀 0~13일차 최고 레벨과 7~13일차 활동
SELECT c.character_id, c.activity_group, MAX(d.highest_level) AS highest_level,
       MAX(CASE WHEN d.seen_date >= DATEADD(day, 7, c.return_date)
                THEN 1 ELSE 0 END) AS seen_week_two
INTO #growth
FROM #cohort AS c
JOIN #daily AS d ON d.character_id = c.character_id
    AND d.seen_date >= c.return_date AND d.seen_date < DATEADD(day, 14, c.return_date)
GROUP BY c.character_id, c.activity_group;

DROP TABLE #daily;
