USE WoWAnalytics;
GO
-- 준비: 같은 쿼리 창에서 이 블록을 먼저 실행
DROP TABLE IF EXISTS #activity;
DROP TABLE IF EXISTS #cohort;
DROP TABLE IF EXISTS #growth;

SELECT character_id, TRY_CAST(character_level AS int) AS lvl,
       TRY_CONVERT(datetime2(0), observed_at_raw, 1) AS seen_at,
       character_class
INTO #activity
FROM dbo.avatar_raw
WHERE character_id IS NOT NULL;

CREATE INDEX ix_activity ON #activity(character_id, seen_at);

WITH activity_summary AS (
    SELECT character_id,
           COUNT(DISTINCT CASE WHEN seen_at >= '20081021' AND seen_at < '20081118'
               THEN DATEDIFF(day, '20081021', seen_at) / 7 END) AS weeks_seen,
           MIN(CASE WHEN seen_at >= '20081118' AND seen_at < '20081216'
               THEN CAST(seen_at AS date) END) AS return_date
    FROM #activity
    GROUP BY character_id
    HAVING MAX(CASE WHEN seen_at < '20081118' AND lvl = 70 THEN 1 ELSE 0 END) = 1
)
SELECT character_id, return_date,
       CASE weeks_seen WHEN 4 THEN N'꾸준히 관측' WHEN 0 THEN N'4주 관측 공백'
            ELSE N'간헐적으로 관측' END AS activity_group
INTO #cohort
FROM activity_summary;

SELECT c.character_id, c.activity_group, MAX(a.lvl) AS highest_level,
       MAX(CASE WHEN a.seen_at >= DATEADD(day, 7, c.return_date)
           THEN 1 ELSE 0 END) AS seen_week_two
INTO #growth
FROM #cohort AS c
JOIN #activity AS a ON a.character_id = c.character_id
    AND a.seen_at >= c.return_date AND a.seen_at < DATEADD(day, 14, c.return_date)
GROUP BY c.character_id, c.activity_group;
GO

-- 1. 출시 후 28일 내 재관측
SELECT activity_group, COUNT(*) AS cohort_size, COUNT(return_date) AS returned_count,
       CAST(100.0 * COUNT(return_date) / COUNT(*) AS decimal(5,2)) AS returned_pct
FROM #cohort
GROUP BY activity_group
ORDER BY returned_pct DESC;

-- 2. 복귀 둘째 주 재관측
SELECT activity_group, COUNT(*) AS returned_count, SUM(seen_week_two) AS week_two_count,
       CAST(100.0 * SUM(seen_week_two) / COUNT(*) AS decimal(5,2)) AS week_two_pct
FROM #growth
GROUP BY activity_group
ORDER BY week_two_pct DESC;

-- 3. 복귀 후 14일간 최고 관측 레벨
WITH bands AS (
    SELECT activity_group,
           CASE WHEN highest_level < 70 THEN N'70 미만'
                WHEN highest_level = 70 THEN N'70'
                WHEN highest_level BETWEEN 71 AND 74 THEN N'71~74'
                WHEN highest_level BETWEEN 75 AND 79 THEN N'75~79'
                WHEN highest_level = 80 THEN N'80'
                ELSE N'확인 필요' END AS level_band
    FROM #growth
)
SELECT activity_group, level_band, COUNT(*) AS character_count,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY activity_group)
            AS decimal(5,2)) AS share_pct
FROM bands
GROUP BY activity_group, level_band
ORDER BY activity_group, level_band;

-- 4. 70 미만으로만 관측된 ID의 출시 전후 직업
SELECT g.character_id, b.seen_at AS before_at, b.lvl AS before_level,
       b.character_class AS before_class, a.seen_at AS after_at,
       a.lvl AS after_level, a.character_class AS after_class
FROM #growth AS g
CROSS APPLY (
    SELECT TOP (1) seen_at, lvl, character_class FROM #activity
    WHERE character_id = g.character_id AND seen_at < '20081118'
    ORDER BY seen_at DESC, lvl DESC, character_class
) AS b
CROSS APPLY (
    SELECT TOP (1) seen_at, lvl, character_class FROM #activity
    WHERE character_id = g.character_id AND seen_at >= '20081118'
    ORDER BY seen_at, lvl, character_class
) AS a
WHERE g.highest_level < 70
ORDER BY g.character_id;
