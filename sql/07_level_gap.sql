-- 70레벨 최초 관측일부터 71레벨 이상 최초 관측일까지 걸린 일수
-- README "분석의 출발점"의 중앙값 확인용입니다. 공통 준비(00_prepare.sql) 없이 단독으로 실행합니다.
USE WoWAnalytics;
GO

DROP TABLE IF EXISTS #gap;
DECLARE @launch date = '20081118';

WITH obs AS (
    SELECT r.character_id,
           CAST(TRY_CONVERT(datetime2(0), r.observed_at_raw, 1) AS date) AS seen_date,
           TRY_CAST(r.character_level AS int) AS lvl
    FROM dbo.avatar_raw AS r
    WHERE r.character_id IS NOT NULL
),
first_seen AS (
    SELECT character_id,
           MIN(CASE WHEN lvl = 70 THEN seen_date END)  AS first_70,
           MIN(CASE WHEN lvl >= 71 THEN seen_date END) AS first_71plus
    FROM obs
    GROUP BY character_id
),
gap AS (
    SELECT character_id, first_70, first_71plus,
           DATEDIFF(day, first_70, first_71plus) AS gap_days
    FROM first_seen
    WHERE first_70 IS NOT NULL
      AND first_71plus IS NOT NULL
      AND first_71plus >= first_70
)
SELECT * INTO #gap FROM gap;   -- CTE는 바로 다음 문장에서만 쓸 수 있어 임시 테이블에 저장

-- 1) 대상 ID 수와 중앙값(일)
SELECT DISTINCT
       COUNT(*) OVER () AS ids,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY gap_days) OVER () AS median_gap_days
FROM #gap;

-- 2) 71 이상 최초 관측이 출시일 이후인 비율 (확장팩 대기 기간이 간격에 섞였는지 확인)
SELECT COUNT(*) AS ids,
       SUM(CASE WHEN first_71plus >= @launch THEN 1 ELSE 0 END) AS first_71plus_after_launch,
       CAST(100.0 * SUM(CASE WHEN first_71plus >= @launch THEN 1 ELSE 0 END) / COUNT(*) AS decimal(5,2)) AS pct_after_launch
FROM #gap;
GO
