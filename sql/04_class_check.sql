-- 4. 최고 관측 레벨이 70 미만인 ID의 직업 대조
DROP TABLE IF EXISTS #class_history;

SELECT r.character_id, TRY_CONVERT(datetime2(0), r.observed_at_raw, 1) AS seen_at,
       TRY_CAST(r.character_level AS int) AS lvl, r.character_class
INTO #class_history
FROM dbo.avatar_raw AS r
JOIN #growth AS g ON g.character_id = r.character_id
WHERE g.highest_level < 70;

SELECT g.character_id, b.seen_at AS before_at, b.lvl AS before_level,
       b.character_class AS before_class, a.seen_at AS after_at,
       a.lvl AS after_level, a.character_class AS after_class
FROM #growth AS g
CROSS APPLY (
    SELECT TOP (1) seen_at, lvl, character_class FROM #class_history
    WHERE character_id = g.character_id AND seen_at < '20081118'
    ORDER BY seen_at DESC, lvl DESC, character_class
) AS b
CROSS APPLY (
    SELECT TOP (1) seen_at, lvl, character_class FROM #class_history
    WHERE character_id = g.character_id AND seen_at >= '20081118'
    ORDER BY seen_at, lvl, character_class
) AS a
WHERE g.highest_level < 70
ORDER BY g.character_id;
