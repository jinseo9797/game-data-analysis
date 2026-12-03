"""재관측률 통계 검정 (표준 라이브러리만 사용). 입력은 SQL 결과의 집계 값입니다."""
import math

def wilson(k, n, z=1.96):
    p = k / n
    d = 1 + z * z / n
    c = (p + z * z / (2 * n)) / d
    h = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / d
    return c - h, c + h

def chi2_independence(rows):
    """rows = [(성공, 실패), ...]; 자유도 (r-1)(2-1). 자유도 2일 때 p = exp(-x/2)."""
    tot = sum(a + b for a, b in rows)
    col = [sum(r[0] for r in rows), sum(r[1] for r in rows)]
    x = 0.0
    for a, b in rows:
        n = a + b
        for obs, c in ((a, col[0]), (b, col[1])):
            e = n * c / tot
            x += (obs - e) ** 2 / e
    df = len(rows) - 1
    assert df == 2
    return x, df, math.exp(-x / 2)

def two_prop_z(k1, n1, k2, n2):
    p = (k1 + k2) / (n1 + n2)
    se = math.sqrt(p * (1 - p) * (1 / n1 + 1 / n2))
    z = (k1 / n1 - k2 / n2) / se
    return z, math.erfc(abs(z) / math.sqrt(2))

# 출시일(2008-11-18) 그룹별 (대상 수, 28일 내 재관측 수)
launch = {"매주 관측": (1322, 1238), "1-3주 관측": (1312, 893), "4주 공백": (1489, 334)}
print("== 1) 28일 내 재관측률, 95% 신뢰구간(Wilson)")
for g, (n, k) in launch.items():
    lo, hi = wilson(k, n)
    print(f"{g}: {k}/{n} = {100*k/n:.2f}% [{100*lo:.2f}, {100*hi:.2f}]")
x, df, p = chi2_independence([(k, n - k) for n, k in launch.values()])
print(f"카이제곱 {x:.1f} (자유도 {df}), p = {p:.2e}")
names = list(launch)
for i in range(3):
    for j in range(i + 1, 3):
        (n1, k1), (n2, k2) = launch[names[i]], launch[names[j]]
        z, pv = two_prop_z(k1, n1, k2, n2)
        print(f"  {names[i]} vs {names[j]}: z = {z:.1f}, p = {pv:.2e}")

print("\n== 2) 복귀 후 7-13일차 재관측률")
wk = {"매주 관측": (1238, 989), "1-3주 관측": (893, 548), "4주 공백": (334, 174)}
for g, (n, k) in wk.items():
    lo, hi = wilson(k, n)
    print(f"{g}: {k}/{n} = {100*k/n:.2f}% [{100*lo:.2f}, {100*hi:.2f}]")
x, df, p = chi2_independence([(k, n - k) for n, k in wk.values()])
print(f"카이제곱 {x:.1f} (자유도 {df}), p = {p:.2e}")

print("\n== 3) 4주 공백 그룹: 기준일별 28일 내 재관측률 (95% 신뢰구간)")
gap = [("2008-11-18", 1489, 334), ("2008-10-21", 1460, 386), ("2008-09-23", 1437, 279),
       ("2008-08-26", 1225, 185), ("2008-07-29", 1083, 196), ("2008-07-01", 995, 188),
       ("2008-06-03", 783, 110), ("2008-05-06", 640, 135), ("2008-04-08", 463, 97),
       ("2008-03-11", 268, 64), ("2008-02-12", 77, 27)]
for d, n, k in gap:
    lo, hi = wilson(k, n)
    print(f"{d}: {k}/{n} = {100*k/n:.2f}% [{100*lo:.2f}, {100*hi:.2f}]")
base = [(n, k) for d, n, k in gap[1:]]
N = sum(n for n, k in base); K = sum(k for n, k in base)
lo, hi = wilson(K, N)
print(f"기준일 10개 합산: {K}/{N} = {100*K/N:.2f}% [{100*lo:.2f}, {100*hi:.2f}]")
z, pv = two_prop_z(334, 1489, K, N)
print(f"출시일 vs 기준일 합산: z = {z:.2f}, p = {pv:.3f}")
base2 = [(n, k) for d, n, k in gap[2:]]  # 10/21 제외
N2 = sum(n for n, k in base2); K2 = sum(k for n, k in base2)
z, pv = two_prop_z(334, 1489, K2, N2)
print(f"출시일 vs 기준일 합산(10/21 제외): {K2}/{N2} = {100*K2/N2:.2f}%, z = {z:.2f}, p = {pv:.3f}")
z, pv = two_prop_z(334, 1489, 386, 1460)
print(f"출시일 vs 직전 구간(10/21): z = {z:.2f}, p = {pv:.3f}")
