-- 70레벨로 처음 보인 날부터 71레벨 이상으로 처음 보인 날까지 걸린 일수
-- README "분석의 출발점"의 중앙값 확인용입니다. 공통 준비 없이 단독으로 실행합니다.
USE WoWAnalytics;
GO

DROP TABLE IF EXISTS #gap;
DECLARE @launch date = '20081118';

-- first_71plus >= first_70 조건이 두 날짜가 모두 있는 ID만 남김
SELECT character_id, first_70, first_71plus,
       DATEDIFF(day, first_70, first_71plus) AS gap_days
INTO #gap
FROM (
    SELECT r.character_id,
           MIN(CASE WHEN d.lvl = 70 THEN d.seen_date END) AS first_70,
           MIN(CASE WHEN d.lvl >= 71 THEN d.seen_date END) AS first_71plus
    FROM dbo.avatar_raw AS r
    CROSS APPLY (VALUES (
        CAST(TRY_CONVERT(datetime2(0), r.observed_at_raw, 1) AS date),
        TRY_CAST(r.character_level AS int)
    )) AS d(seen_date, lvl)
    WHERE r.character_id IS NOT NULL
    GROUP BY r.character_id
) AS f
WHERE first_71plus >= first_70;

-- 1) 대상 ID 수와 중앙값(일)
SELECT DISTINCT
       COUNT(*) OVER () AS ids,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY gap_days) OVER () AS median_gap_days
FROM #gap;

-- 2) 71레벨 이상으로 처음 보인 날이 출시일 이후인 비율 (확장팩을 기다린 기간이 섞였는지 확인)
SELECT COUNT(*) AS ids,
       SUM(CASE WHEN first_71plus >= @launch THEN 1 ELSE 0 END) AS first_71plus_after_launch,
       CAST(100.0 * SUM(CASE WHEN first_71plus >= @launch THEN 1 ELSE 0 END) / COUNT(*)
            AS decimal(5,2)) AS pct_after_launch
FROM #gap;
GO
