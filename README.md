# 고객 이탈 & LTV 예측 — 데이터 분석 경진대회

> 한국데이터정보과학회 & SAS KOREA 제2회 데이터 분석 경진대회 참가 코드
> **팀명: 통통**

고객 데모그래픽 · 거래 이력 · 금융 자산 스냅샷 데이터를 결합하여 두 가지 목표를 동시에 예측한 프로젝트입니다.

1. **Churn** — 향후 1개월 내 이탈 확률
2. **LTV** — 향후 1년 가상 LTV 금액

---

## 🎯 평가 지표

이 대회는 두 타겟의 가중 평균으로 점수가 산출됩니다.

```
Score = 0.5 × AUC(Churn) + 0.5 / (1 + log10(RMSE(LTV)))
```

| Task   | Metric    | 의미                          |
|--------|-----------|-------------------------------|
| Churn  | ROC-AUC   | 이탈 확률 정렬 성능 (불균형) |
| LTV    | RMSE      | LTV 금액 예측 오차            |

따라서 **AUC 1‰ 변화 ≈ Score 0.5‰ 변화** — RMSE보다 AUC가 결정타였습니다.

---

## 📁 디렉토리 구조

```
.
├── README.md
├── .gitignore
├── data/
│   └── README.md                       ← 데이터 다운로드 방법
├── notebooks/
│   ├── week2_eda.sas                   ← 2주차: SAS EDA
│   ├── week4_baseline_modeling.ipynb   ← 4주차: 피처 엔지니어링 + 베이스 모델
│   ├── week4_seed_ensemble.ipynb       ← 4주차: LTV Seed 앙상블 + 크로스 블렌딩
│   ├── week5_stacking.ipynb            ← 5주차: 통합 스택킹 + Pseudo-labeling
│   ├── week5_extras_patch.ipynb        ← 5주차: 7주차 패치 초안
│   └── week7_final_metastacking.ipynb  ← 7주차: 메타스택 + 자동 의사결정
└── submissions/
    ├── submission_week5.xls            ← 5주차 제출본
    └── submission_final_v7.xls         ← 최종 제출본
```

> ⚠️ 데이터 원본은 대회 규정상 리포지토리에 포함하지 않았습니다. 노트북 실행을 위해서는 `data/README.md` 안내를 참고하세요.

---

## 🧭 주차별 진행 흐름

### 📍 Week 2 — EDA (SAS)
- 변수 분포·결측·이상치 탐색, 이탈/LTV 타겟의 기본 통계 확인

### 📍 Week 4 — 베이스 파이프라인 구축
- **피처 엔지니어링**: 거래 이력으로부터 시계열 신호 24개 생성 (월별 합계 / 변동성 / 추세 등)
- **Churn**: LightGBM + XGBoost Seed 앙상블 → **Rank Averaging** 으로 결합
- **LTV**: Optuna 튜닝 (LGB Tweedie · Quantile · Direct RMSE · CatBoost · LGB Log-target)
- **크로스 블렌딩**: Churn 예측값을 LTV 모델 피처로 추가 (`pred_churn_feat`)
- 가중치 자유 탐색(0~1.5) + Scale Factor 미세 튜닝

### 📍 Week 5 — 스택킹 + Pseudo-labeling
- **STEP 1**: LTV 베이스 모델 (Optuna 50 trials × 3모델)
- **STEP 2**: 다양성 확보 (Logistic Regression + MLP × 2)
- **STEP 3**: LTV 강화 — Churn OOF 6개 + Cross Features
- **STEP 4**: 적극적 Pseudo-labeling
- **STEP 5**: XGB 15 seeds 확장
- **STEP 6**: 통합 Stacking — 10개 OOF Logistic Regression 메타
- **STEP 7**: 정확한 점수 공식으로 모든 조합 재계산
- 최종: Aggressive / Safe / Balanced 3종 후보 생성

### 📍 Week 7 — 최종 메타스택
- **Adversarial Validation** 시도 → AV AUC 0.4993 (train/test 분포 동일) **→ 폐기**
- **HistGradientBoosting** 추가 (비-GBDT family 다양성)
- **XGB 100 trials Optuna** 재탐색 + Pseudo-labeling 재설계
- **신규 시계열 피처 9개** + **MLP base 모델** (TabNet 대체) 추가
- 최종 메타스택: v4 + v6 + day1 + day2 OOF 통합
- 자동 의사결정 로직으로 최선 제출안 선택

---

## 🛠️ 사용 라이브러리

```
numpy · pandas · scipy
scikit-learn
lightgbm · xgboost · catboost
optuna
```

설치:

```bash
pip install -U numpy pandas scipy scikit-learn lightgbm xgboost catboost optuna
```

---

## ▶️ 재현 방법

```bash
# 1. 의존성 설치
pip install -U numpy pandas scipy scikit-learn lightgbm xgboost catboost optuna

# 2. 데이터 배치 (data/README.md 참고)
#    train_customer_info.csv, train_transaction_history.csv, train_finance_profile.csv,
#    train_targets.csv, test_*.csv, sample_submission.csv 를 data/ 에 둡니다.

# 3. 노트북 순서대로 실행
jupyter lab notebooks/
```

> 노트북 안의 `BASE_PATH` 변수를 본인 환경에 맞게 수정해야 합니다.

---

## 💡 회고 및 배운 점

- **CV-LB gap이 진짜 적**: CV 0.80085 → LB 0.7974 (gap ≈ 0.00345). 천장을 올리는 것보다 일반화를 잡는 게 더 중요했음.
- **다양성이 답**: Tweedie, Quantile, Log-target 등 **목적함수 다양화**가 단일 모델 튜닝보다 효과적.
- **Adversarial Validation은 만능이 아니다**: 분포가 비슷하면 AV는 무용지물. 무리하게 적용했다가 정보 손실 발생.
- **Pseudo-labeling**은 신중하게: 잘 쓰면 메타 LR에서 가장 큰 가중치를 받지만, 잘못 쓰면 일반화 망가짐.
- **점수 공식을 정확히 이해**: AUC 1‰ ≈ Score 0.5‰, RMSE 100만 변화는 거의 영향 없음. 어디에 시간을 투자할지 결정 기준.

---

## 📜 라이선스

코드: MIT License

> ⚠️ 대회 데이터·결과 PDF·대회 안내문은 주최측 자료로, 본 리포지토리에 포함되어 있지 않습니다.
