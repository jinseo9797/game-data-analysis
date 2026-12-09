"""복귀율·잔존율 통계 검정 (scipy 사용). 입력은 SQL 결과의 집계 값입니다."""
from scipy.stats import binomtest, chi2_contingency


def wilson_ci(k, n):
    """비율의 95% 신뢰구간(Wilson), % 단위."""
    ci = binomtest(k, n).proportion_ci(confidence_level=0.95, method="wilson")
    return 100 * ci.low, 100 * ci.high


def chi2_test(groups):
    """groups = [(대상 수, 성공 수), ...] 의 카이제곱 독립성 검정."""
    table = [[k, n - k] for n, k in groups]
    chi2, p, dof, _ = chi2_contingency(table)
    return chi2, dof, p


def two_prop_test(n1, k1, n2, k2):
    """두 비율의 차이 검정. 2x2 카이제곱(보정 없음)의 제곱근이 z값입니다."""
    chi2, p, _, _ = chi2_contingency([[k1, n1 - k1], [k2, n2 - k2]], correction=False)
    z = chi2 ** 0.5 * (1 if k1 / n1 >= k2 / n2 else -1)
    return z, p


# 출시일(2008-11-18) 그룹별 (대상 수, 28일 내 복귀 수)
launch = {"매주 보임": (1322, 1238), "1–3주 보임": (1312, 893), "4주 내내 안 보임": (1489, 334)}
print("== 1) 28일 내 복귀율, 95% 신뢰구간(Wilson)")
for g, (n, k) in launch.items():
    lo, hi = wilson_ci(k, n)
    print(f"{g}: {k}/{n} = {100*k/n:.2f}% [{lo:.2f}, {hi:.2f}]")
chi2, dof, p = chi2_test(launch.values())
print(f"카이제곱 {chi2:.1f} (자유도 {dof}), p = {p:.2e}")

print("\n== 2) 복귀 후 둘째 주(7–13일차) 잔존율")
week_two = {"매주 보임": (1238, 989), "1–3주 보임": (893, 548), "4주 내내 안 보임": (334, 174)}
for g, (n, k) in week_two.items():
    lo, hi = wilson_ci(k, n)
    print(f"{g}: {k}/{n} = {100*k/n:.2f}% [{lo:.2f}, {hi:.2f}]")
chi2, dof, p = chi2_test(week_two.values())
print(f"카이제곱 {chi2:.1f} (자유도 {dof}), p = {p:.2e}")

print("\n== 3) 4주 내내 안 보인 그룹: 기준일별 28일 내 복귀율 (대상 수, 복귀 수)")
gap = [("2008-11-18", 1489, 334), ("2008-10-21", 1460, 386), ("2008-09-23", 1437, 279),
       ("2008-08-26", 1225, 185), ("2008-07-29", 1083, 196), ("2008-07-01", 995, 188),
       ("2008-06-03", 783, 110), ("2008-05-06", 640, 135), ("2008-04-08", 463, 97),
       ("2008-03-11", 268, 64), ("2008-02-12", 77, 27)]
for d, n, k in gap:
    lo, hi = wilson_ci(k, n)
    print(f"{d}: {k}/{n} = {100*k/n:.2f}% [{lo:.2f}, {hi:.2f}]")


def pooled(rows):
    return sum(n for _, n, _ in rows), sum(k for _, _, k in rows)


launch_n, launch_k = gap[0][1], gap[0][2]
N, K = pooled(gap[1:])
lo, hi = wilson_ci(K, N)
print(f"기준일 10개 합산: {K}/{N} = {100*K/N:.2f}% [{lo:.2f}, {hi:.2f}]")
z, p = two_prop_test(launch_n, launch_k, N, K)
print(f"출시일 vs 기준일 합산: z = {z:.2f}, p = {p:.3f}")
N2, K2 = pooled(gap[2:])  # 10/21 제외
z, p = two_prop_test(launch_n, launch_k, N2, K2)
print(f"출시일 vs 기준일 합산(10/21 제외): {K2}/{N2} = {100*K2/N2:.2f}%, z = {z:.2f}, p = {p:.3f}")
z, p = two_prop_test(launch_n, launch_k, gap[1][1], gap[1][2])
print(f"출시일 vs 직전 구간(10/21): z = {z:.2f}, p = {p:.3f}")
