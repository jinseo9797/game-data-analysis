"""복귀 안내 A/B 테스트 설계: 그룹당 필요한 표본 크기와 최소 검출 효과(MDE) 계산 (scipy 사용).

이 프로젝트에서 실험을 수행하지는 않았습니다. 기준 복귀율은 retention_stats.py의
4주 내내 안 보인 그룹, 기준일 10개 합산 값(1,667 / 8,431)입니다.
양측 검정, 두 그룹 같은 인원, 정규근사(두 비율 z검정)를 가정합니다.
"""
from math import sqrt
from scipy.stats import norm


def sample_size_per_group(p1, p2, alpha=0.05, power=0.8):
    """기준 비율 p1과 기대 비율 p2의 차이를 잡아내는 데 필요한 그룹당 인원."""
    z_a = norm.ppf(1 - alpha / 2)
    z_b = norm.ppf(power)
    p_bar = (p1 + p2) / 2
    num = z_a * sqrt(2 * p_bar * (1 - p_bar)) + z_b * sqrt(p1 * (1 - p1) + p2 * (1 - p2))
    return num ** 2 / (p2 - p1) ** 2


def minimum_detectable_effect(p1, n_per_group, alpha=0.05, power=0.8):
    """그룹당 n명일 때 잡아낼 수 있는 가장 작은 상승 폭(비율 차이). 이분 탐색으로 구합니다."""
    lo, hi = 1e-6, 1 - p1 - 1e-6
    for _ in range(100):
        mid = (lo + hi) / 2
        if sample_size_per_group(p1, p1 + mid, alpha, power) > n_per_group:
            lo = mid
        else:
            hi = mid
    return hi


baseline = 1667 / 8431  # 기준일 10개 합산 28일 내 복귀율
print(f"기준 복귀율: {100 * baseline:.2f}% (양측 alpha = 0.05, 검정력 80%)")

print("\n== 1) 상승 폭별 그룹당 필요 인원")
for lift in (0.02, 0.03, 0.05):
    n = sample_size_per_group(baseline, baseline + lift)
    print(f"+{100 * lift:.0f}%p ({100 * baseline:.2f}% -> {100 * (baseline + lift):.2f}%): 그룹당 약 {n:,.0f}명")

print("\n== 2) 이 데이터의 4주 내내 안 보인 그룹(1,489개 ID)을 반으로 나눈다면")
n_half = 1489 // 2
mde = minimum_detectable_effect(baseline, n_half)
print(f"그룹당 {n_half}명 -> 잡아낼 수 있는 최소 상승 폭: 약 {100 * mde:.1f}%p")
observed = 334 / 1489 - baseline
print(f"참고: 출시일 복귀율은 기준일 합산보다 {100 * observed:.1f}%p 높았습니다.")
n_obs = sample_size_per_group(baseline, baseline + observed)
print(f"이 정도 차이를 잡아내려면 그룹당 약 {n_obs:,.0f}명이 필요합니다.")
