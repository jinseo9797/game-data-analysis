-- 3. 복귀 후 14일간 최고 레벨 분포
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
