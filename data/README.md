# Data

이 디렉토리는 의도적으로 비어 있습니다. 대회 데이터는 주최측 규정에 따라 본 리포지토리에 포함하지 않습니다.

## 필요한 파일

노트북 실행을 위해 아래 파일들을 이 디렉토리에 배치해야 합니다.

```
data/
├── train_customer_info.csv         (Train: 고객 기본 정보, 7 변수)
├── train_transaction_history.csv   (Train: 리테일 구매 이력, 6 변수)
├── train_finance_profile.csv       (Train: 금융 자산 스냅샷, 8 변수)
├── train_targets.csv               (Train: target_churn, target_ltv)
├── test_customer_info.csv          (Test: 고객 기본 정보)
├── test_transaction_history.csv    (Test: 리테일 구매 이력)
├── test_finance_profile.csv        (Test: 금융 자산 스냅샷)
└── sample_submission.csv           (제출 형식 샘플)
```

## 데이터셋 규모

- **Train**: 가상 고객 6만 명 (정답 포함)
- **Test**: 가상 고객 4만 명 (정답 비공개)
  - Public 리더보드: 2만 명
  - Private 최종 순위: 2만 명

## 데이터 출처

한국데이터정보과학회 & SAS KOREA 제2회 데이터 분석 경진대회 공식 배포 자료
