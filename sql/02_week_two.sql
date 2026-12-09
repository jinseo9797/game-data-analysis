-- 2. 복귀 후 둘째 주(7–13일차) 잔존율
SELECT activity_group, COUNT(*) AS returned_count, SUM(seen_week_two) AS week_two_count,
       CAST(100.0 * SUM(seen_week_two) / COUNT(*) AS decimal(5,2)) AS week_two_pct
FROM #growth
GROUP BY activity_group
ORDER BY week_two_pct DESC;
