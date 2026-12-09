-- 기준일 비교: 출시일(2008-11-18)과 28일씩 앞당긴 10개 날짜(모두 화요일)에 같은 기준 적용
-- 공통 준비 없이 단독으로 실행합니다.
-- 20081118의 4주 내내 안 보임 줄은 01_return_rate.sql 결과(1,489 / 334 / 22.43)와 같아야 합니다.
-- 20081021 구간은 출시 직전이라 사전 패치 등의 영향이 섞였을 수 있습니다.
USE WoWAnalytics;
GO
DROP TABLE IF EXISTS #daily;

-- ID별 하루 최고 레벨 (행 수를 줄여 여러 기준일을 한 번에 계산)
SELECT character_id,
       CAST(TRY_CONVERT(datetime2(0), observed_at_raw, 1) AS date) AS seen_date,
       MAX(TRY_CAST(character_level AS int)) AS lvl
INTO #daily
FROM dbo.avatar_raw
WHERE character_id IS NOT NULL
GROUP BY character_id, CAST(TRY_CONVERT(datetime2(0), observed_at_raw, 1) AS date);

CREATE CLUSTERED INDEX ix_daily ON #daily(character_id, seen_date);
GO

WITH launches(launch) AS (
    SELECT CAST(v AS date)
    FROM (VALUES ('20081118'), ('20081021'), ('20080923'), ('20080826'), ('20080729'),
                 ('20080701'), ('20080603'), ('20080506'), ('20080408'),
                 ('20080311'), ('20080212')) AS t(v)
), per_char AS (
    SELECT l.launch, d.character_id,
           COUNT(DISTINCT CASE WHEN d.seen_date >= DATEADD(day, -28, l.launch) AND d.seen_date < l.launch
                               THEN DATEDIFF(day, DATEADD(day, -28, l.launch), d.seen_date) / 7 END) AS weeks_seen,
           MIN(CASE WHEN d.seen_date >= l.launch AND d.seen_date < DATEADD(day, 28, l.launch)
                    THEN d.seen_date END) AS return_date
    FROM launches AS l
    JOIN #daily AS d ON d.seen_date < DATEADD(day, 28, l.launch)
    GROUP BY l.launch, d.character_id
    HAVING MAX(CASE WHEN d.seen_date < l.launch AND d.lvl = 70 THEN 1 ELSE 0 END) = 1
)
SELECT p.launch, g.activity_group,
       COUNT(*) AS cohort_size,
       COUNT(p.return_date) AS returned_count,
       CAST(100.0 * COUNT(p.return_date) / COUNT(*) AS decimal(5,2)) AS returned_pct
FROM per_char AS p
CROSS APPLY (SELECT CASE p.weeks_seen WHEN 4 THEN N'매주 보임'
                                      WHEN 0 THEN N'4주 내내 안 보임'
                                      ELSE N'1–3주 보임' END) AS g(activity_group)
GROUP BY p.launch, g.activity_group
ORDER BY p.launch DESC, g.activity_group;
