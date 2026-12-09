-- 1. 출시 후 28일 내 복귀율
SELECT activity_group, COUNT(*) AS cohort_size, COUNT(return_date) AS returned_count,
       CAST(100.0 * COUNT(return_date) / COUNT(*) AS decimal(5,2)) AS returned_pct
FROM #cohort
GROUP BY activity_group
ORDER BY returned_pct DESC;
