# 고객 이탈 & LTV 예측 — 데이터 분석 경진대회

고객 데모그래픽 · 거래 이력 · 금융 자산 스냅샷 데이터를 결합하여 두 가지 목표를 동시에 예측한 프로젝트

1. **Churn** — 향후 1개월 내 이탈 확률
2. **LTV** — 향후 1년 가상 LTV 금액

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

