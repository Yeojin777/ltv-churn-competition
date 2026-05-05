/* =========================================================
   Step 1: 데이터 불러오기
   ========================================================= */

/* 본인 환경에 맞게 수정해서 사용 */
%let base_path = /path/to/your/project_data;

PROC IMPORT DATAFILE="&base_path./train_customer_info.csv"
            OUT=work.train_customer_info DBMS=CSV REPLACE; GETNAMES=YES; RUN;
PROC IMPORT DATAFILE="&base_path./train_finance_profile.csv"
            OUT=work.train_finance_profile DBMS=CSV REPLACE; GETNAMES=YES; RUN;
PROC IMPORT DATAFILE="&base_path./train_transaction_history.csv"
            OUT=work.train_transaction_history DBMS=CSV REPLACE; GETNAMES=YES; RUN;
PROC IMPORT DATAFILE="&base_path./train_targets.csv"
            OUT=work.train_targets DBMS=CSV REPLACE; GETNAMES=YES; RUN;

PROC IMPORT DATAFILE="&base_path./test_customer_info.csv"
            OUT=work.test_customer_info DBMS=CSV REPLACE; GETNAMES=YES; RUN;
PROC IMPORT DATAFILE="&base_path./test_finance_profile.csv"
            OUT=work.test_finance_profile DBMS=CSV REPLACE; GETNAMES=YES; RUN;
PROC IMPORT DATAFILE="&base_path./test_transaction_history.csv"
            OUT=work.test_transaction_history DBMS=CSV REPLACE; GETNAMES=YES; RUN;

PROC IMPORT DATAFILE="&base_path./sample_submission.csv"
            OUT=work.sample_submission DBMS=CSV REPLACE; GETNAMES=YES; RUN;


/* =========================================================
   Step 2-1: 거래 이력 집계 (월별 + 카테고리 동시)
   ========================================================= */

%MACRO trans_agg(indata=, outdata=);
PROC SQL;
    CREATE TABLE &outdata AS
    SELECT customer_id,
           /* 기본 RFM */
           COUNT(trans_id)                                                            AS total_buy_cnt,
           SUM(trans_amount)                                                          AS total_buy_amt,
           AVG(trans_amount)                                                          AS avg_buy_amt,
           MAX(trans_amount)                                                          AS max_buy_amt,
           MIN(trans_amount)                                                          AS min_buy_amt,
           STD(trans_amount)                                                          AS std_buy_amt,
           '31DEC2023'd - MAX(trans_date)                                             AS recency_days,
           MAX(trans_date) - MIN(trans_date)                                          AS active_span_days,
           COUNT(DISTINCT item_category)                                              AS category_diversity,
           COUNT(DISTINCT month(trans_date))                                          AS active_months,
           MEAN(CASE WHEN biz_type='Online' THEN 1 ELSE 0 END)                       AS online_ratio,
           SUM(CASE WHEN is_installment=1   THEN 1 ELSE 0 END)                       AS install_cnt,
           /* 월별 구매금액 (7~12월) */
           SUM(CASE WHEN month(trans_date)=7  THEN trans_amount ELSE 0 END)          AS amt_m7,
           SUM(CASE WHEN month(trans_date)=8  THEN trans_amount ELSE 0 END)          AS amt_m8,
           SUM(CASE WHEN month(trans_date)=9  THEN trans_amount ELSE 0 END)          AS amt_m9,
           SUM(CASE WHEN month(trans_date)=10 THEN trans_amount ELSE 0 END)          AS amt_m10,
           SUM(CASE WHEN month(trans_date)=11 THEN trans_amount ELSE 0 END)          AS amt_m11,
           SUM(CASE WHEN month(trans_date)=12 THEN trans_amount ELSE 0 END)          AS amt_m12,
           /* 월별 구매횟수 */
           SUM(CASE WHEN month(trans_date)=7  THEN 1 ELSE 0 END)                    AS cnt_m7,
           SUM(CASE WHEN month(trans_date)=8  THEN 1 ELSE 0 END)                    AS cnt_m8,
           SUM(CASE WHEN month(trans_date)=9  THEN 1 ELSE 0 END)                    AS cnt_m9,
           SUM(CASE WHEN month(trans_date)=10 THEN 1 ELSE 0 END)                    AS cnt_m10,
           SUM(CASE WHEN month(trans_date)=11 THEN 1 ELSE 0 END)                    AS cnt_m11,
           SUM(CASE WHEN month(trans_date)=12 THEN 1 ELSE 0 END)                    AS cnt_m12,
           /* 월별 온라인 비율 */
           MEAN(CASE WHEN month(trans_date)=7  AND biz_type='Online' THEN 1
                     WHEN month(trans_date)=7  THEN 0 ELSE . END)                   AS online_m7,
           MEAN(CASE WHEN month(trans_date)=8  AND biz_type='Online' THEN 1
                     WHEN month(trans_date)=8  THEN 0 ELSE . END)                   AS online_m8,
           MEAN(CASE WHEN month(trans_date)=9  AND biz_type='Online' THEN 1
                     WHEN month(trans_date)=9  THEN 0 ELSE . END)                   AS online_m9,
           MEAN(CASE WHEN month(trans_date)=10 AND biz_type='Online' THEN 1
                     WHEN month(trans_date)=10 THEN 0 ELSE . END)                   AS online_m10,
           MEAN(CASE WHEN month(trans_date)=11 AND biz_type='Online' THEN 1
                     WHEN month(trans_date)=11 THEN 0 ELSE . END)                   AS online_m11,
           MEAN(CASE WHEN month(trans_date)=12 AND biz_type='Online' THEN 1
                     WHEN month(trans_date)=12 THEN 0 ELSE . END)                   AS online_m12,
           /* 반기 비교 */
           SUM(CASE WHEN month(trans_date) IN (7,8,9)    THEN trans_amount ELSE 0 END) AS amt_first_half,
           SUM(CASE WHEN month(trans_date) IN (10,11,12) THEN trans_amount ELSE 0 END) AS amt_second_half,
           SUM(CASE WHEN month(trans_date) IN (7,8,9)    THEN 1 ELSE 0 END)            AS cnt_first_half,
           SUM(CASE WHEN month(trans_date) IN (10,11,12) THEN 1 ELSE 0 END)            AS cnt_second_half,
           SUM(CASE WHEN month(trans_date) IN (11,12)    THEN trans_amount ELSE 0 END) AS recent2m_amt,
           SUM(CASE WHEN month(trans_date) IN (7,8)      THEN trans_amount ELSE 0 END) AS old2m_amt,
           /* 카테고리별 구매금액 */
           SUM(CASE WHEN item_category='Fashion'     THEN trans_amount ELSE 0 END)  AS cat_amt_fashion,
           SUM(CASE WHEN item_category='Electronics' THEN trans_amount ELSE 0 END)  AS cat_amt_elec,
           SUM(CASE WHEN item_category='Grocery'     THEN trans_amount ELSE 0 END)  AS cat_amt_grocery,
           SUM(CASE WHEN item_category='Home'        THEN trans_amount ELSE 0 END)  AS cat_amt_home,
           SUM(CASE WHEN item_category='Sports'      THEN trans_amount ELSE 0 END)  AS cat_amt_sports,
           SUM(CASE WHEN item_category='Beauty'      THEN trans_amount ELSE 0 END)  AS cat_amt_beauty,
           /* 카테고리별 구매횟수 */
           SUM(CASE WHEN item_category='Fashion'     THEN 1 ELSE 0 END)             AS cat_cnt_fashion,
           SUM(CASE WHEN item_category='Electronics' THEN 1 ELSE 0 END)             AS cat_cnt_elec,
           SUM(CASE WHEN item_category='Grocery'     THEN 1 ELSE 0 END)             AS cat_cnt_grocery,
           SUM(CASE WHEN item_category='Home'        THEN 1 ELSE 0 END)             AS cat_cnt_home,
           SUM(CASE WHEN item_category='Sports'      THEN 1 ELSE 0 END)             AS cat_cnt_sports,
           SUM(CASE WHEN item_category='Beauty'      THEN 1 ELSE 0 END)             AS cat_cnt_beauty,
           /* ===== 추가 피처 ===== */

           /* 거래 간격 통계 (PROC SQL에서는 직접 계산 불가 → 대리지표 사용) */
           CALCULATED total_buy_cnt / (CALCULATED active_span_days + 1)     AS txn_frequency,
           CALCULATED active_span_days / (CALCULATED total_buy_cnt + 1)     AS avg_txn_gap,

           /* 주말 거래 비율 */
           MEAN(CASE WHEN WEEKDAY(trans_date) IN (1,7) THEN 1 ELSE 0 END)  AS weekend_ratio,

           /* 할부 금액 합계 */
           SUM(CASE WHEN is_installment=1 THEN trans_amount ELSE 0 END)     AS install_amt,

           /* 거래 금액 분위수 */
           MEDIAN(trans_amount)                                              AS median_buy_amt,

           /* 12월 집중도 */
           CASE WHEN SUM(trans_amount) > 0 
                THEN SUM(CASE WHEN month(trans_date)=12 THEN trans_amount ELSE 0 END) 
                     / SUM(trans_amount)
                ELSE 0 END                                                   AS dec_concentration,

           /* 최근 3개월 vs 초기 3개월 건수 비율 */
           CASE WHEN SUM(CASE WHEN month(trans_date) IN (7,8,9) THEN 1 ELSE 0 END) > 0
                THEN SUM(CASE WHEN month(trans_date) IN (10,11,12) THEN 1 ELSE 0 END)
                     / SUM(CASE WHEN month(trans_date) IN (7,8,9) THEN 1 ELSE 0 END)
                ELSE 0 END                                                   AS cnt_trend_ratio,

           /* 카테고리별 온라인 구매금액 */
           SUM(CASE WHEN item_category='Fashion'     AND biz_type='Online' THEN trans_amount ELSE 0 END) AS cat_online_fashion,
           SUM(CASE WHEN item_category='Electronics' AND biz_type='Online' THEN trans_amount ELSE 0 END) AS cat_online_elec,
           SUM(CASE WHEN item_category='Grocery'     AND biz_type='Online' THEN trans_amount ELSE 0 END) AS cat_online_grocery,

           /* 할부 비율 (카테고리별) */
           SUM(CASE WHEN item_category='Electronics' AND is_installment=1 THEN 1 ELSE 0 END) AS install_cnt_elec,
           SUM(CASE WHEN item_category='Fashion'     AND is_installment=1 THEN 1 ELSE 0 END) AS install_cnt_fashion,

           /* 월별 구매 가속도 (연속 월 차이) */
           SUM(CASE WHEN month(trans_date)=8  THEN trans_amount ELSE 0 END)
             - SUM(CASE WHEN month(trans_date)=7  THEN trans_amount ELSE 0 END) AS amt_accel_m8,
           SUM(CASE WHEN month(trans_date)=9  THEN trans_amount ELSE 0 END)
             - SUM(CASE WHEN month(trans_date)=8  THEN trans_amount ELSE 0 END) AS amt_accel_m9,
           SUM(CASE WHEN month(trans_date)=10 THEN trans_amount ELSE 0 END)
             - SUM(CASE WHEN month(trans_date)=9  THEN trans_amount ELSE 0 END) AS amt_accel_m10,
           SUM(CASE WHEN month(trans_date)=11 THEN trans_amount ELSE 0 END)
             - SUM(CASE WHEN month(trans_date)=10 THEN trans_amount ELSE 0 END) AS amt_accel_m11
    FROM &indata
    GROUP BY customer_id;
QUIT;
%MEND;

%trans_agg(indata=work.train_transaction_history, outdata=work.train_trans_agg);
%trans_agg(indata=work.test_transaction_history,  outdata=work.test_trans_agg);


/* =========================================================
   Step 2-2: 마스터 테이블 생성
   ========================================================= */

%MACRO make_master(ci=, ta=, fp=, tg=, out=, has_target=Y);
PROC SQL;
    CREATE TABLE &out AS
    SELECT a.customer_id, a.join_date, a.age, a.gender,
           a.region_code, a.is_married, a.prefer_category, a.income_group,
           COALESCE(b.total_buy_cnt,     0) AS total_buy_cnt,
           COALESCE(b.total_buy_amt,     0) AS total_buy_amt,
           COALESCE(b.avg_buy_amt,       0) AS avg_buy_amt,
           COALESCE(b.max_buy_amt,       0) AS max_buy_amt,
           COALESCE(b.min_buy_amt,       0) AS min_buy_amt,
           COALESCE(b.std_buy_amt,       0) AS std_buy_amt,
           COALESCE(b.recency_days,    999) AS recency_days,
           COALESCE(b.active_span_days,  0) AS active_span_days,
           COALESCE(b.category_diversity,0) AS category_diversity,
           COALESCE(b.active_months,     0) AS active_months,
           COALESCE(b.online_ratio,      0) AS online_ratio,
           COALESCE(b.install_cnt,       0) AS install_cnt,
           COALESCE(b.amt_m7,  0) AS amt_m7,  COALESCE(b.amt_m8,  0) AS amt_m8,
           COALESCE(b.amt_m9,  0) AS amt_m9,  COALESCE(b.amt_m10, 0) AS amt_m10,
           COALESCE(b.amt_m11, 0) AS amt_m11, COALESCE(b.amt_m12, 0) AS amt_m12,
           COALESCE(b.cnt_m7,  0) AS cnt_m7,  COALESCE(b.cnt_m8,  0) AS cnt_m8,
           COALESCE(b.cnt_m9,  0) AS cnt_m9,  COALESCE(b.cnt_m10, 0) AS cnt_m10,
           COALESCE(b.cnt_m11, 0) AS cnt_m11, COALESCE(b.cnt_m12, 0) AS cnt_m12,
           COALESCE(b.online_m7,  0) AS online_m7,  COALESCE(b.online_m8,  0) AS online_m8,
           COALESCE(b.online_m9,  0) AS online_m9,  COALESCE(b.online_m10, 0) AS online_m10,
           COALESCE(b.online_m11, 0) AS online_m11, COALESCE(b.online_m12, 0) AS online_m12,
           COALESCE(b.amt_first_half,  0) AS amt_first_half,
           COALESCE(b.amt_second_half, 0) AS amt_second_half,
           COALESCE(b.cnt_first_half,  0) AS cnt_first_half,
           COALESCE(b.cnt_second_half, 0) AS cnt_second_half,
           COALESCE(b.recent2m_amt,    0) AS recent2m_amt,
           COALESCE(b.old2m_amt,       0) AS old2m_amt,
           COALESCE(b.cat_amt_fashion, 0) AS cat_amt_fashion,
           COALESCE(b.cat_amt_elec,    0) AS cat_amt_elec,
           COALESCE(b.cat_amt_grocery, 0) AS cat_amt_grocery,
           COALESCE(b.cat_amt_home,    0) AS cat_amt_home,
           COALESCE(b.cat_amt_sports,  0) AS cat_amt_sports,
           COALESCE(b.cat_amt_beauty,  0) AS cat_amt_beauty,
           COALESCE(b.cat_cnt_fashion, 0) AS cat_cnt_fashion,
           COALESCE(b.cat_cnt_elec,    0) AS cat_cnt_elec,
           COALESCE(b.cat_cnt_grocery, 0) AS cat_cnt_grocery,
           COALESCE(b.cat_cnt_home,    0) AS cat_cnt_home,
           COALESCE(b.cat_cnt_sports,  0) AS cat_cnt_sports,
           COALESCE(b.cat_cnt_beauty,  0) AS cat_cnt_beauty,
           COALESCE(b.txn_frequency,      0) AS txn_frequency,
           COALESCE(b.avg_txn_gap,        0) AS avg_txn_gap,
           COALESCE(b.weekend_ratio,      0) AS weekend_ratio,
           COALESCE(b.install_amt,        0) AS install_amt,
           COALESCE(b.median_buy_amt,     0) AS median_buy_amt,
           COALESCE(b.dec_concentration,  0) AS dec_concentration,
           COALESCE(b.cnt_trend_ratio,    0) AS cnt_trend_ratio,
           COALESCE(b.cat_online_fashion, 0) AS cat_online_fashion,
           COALESCE(b.cat_online_elec,    0) AS cat_online_elec,
           COALESCE(b.cat_online_grocery, 0) AS cat_online_grocery,
           COALESCE(b.install_cnt_elec,   0) AS install_cnt_elec,
           COALESCE(b.install_cnt_fashion,0) AS install_cnt_fashion,
           COALESCE(b.amt_accel_m8,       0) AS amt_accel_m8,
           COALESCE(b.amt_accel_m9,       0) AS amt_accel_m9,
           COALESCE(b.amt_accel_m10,      0) AS amt_accel_m10,
           COALESCE(b.amt_accel_m11,      0) AS amt_accel_m11,
           c.credit_score, c.num_active_cards,
           c.total_deposit_balance, c.total_loan_balance,
           c.card_cash_service_amt, c.card_loan_amt,
           c.fin_overdue_days, c.fin_asset_trend_score
           %IF &has_target=Y %THEN %DO;
           , d.target_churn, d.target_ltv
           %END;
    FROM &ci a
    LEFT JOIN &ta b ON a.customer_id = b.customer_id
    LEFT JOIN &fp c ON a.customer_id = c.customer_id
    %IF &has_target=Y %THEN %DO;
    LEFT JOIN &tg d ON a.customer_id = d.customer_id
    %END;
    ;
QUIT;
%MEND;

%make_master(ci=work.train_customer_info, ta=work.train_trans_agg,
             fp=work.train_finance_profile, tg=work.train_targets,
             out=work.train_master, has_target=Y);

%make_master(ci=work.test_customer_info, ta=work.test_trans_agg,
             fp=work.test_finance_profile, tg=.,
             out=work.test_master, has_target=N);


/* =========================================================
   Step 3: 파생 변수 생성
   ========================================================= */

%MACRO make_features(ds=);
DATA &ds;
    SET &ds;

    tenure_days = '31DEC2023'd - join_date;

    IF total_buy_cnt > 0 THEN install_ratio = install_cnt / total_buy_cnt;
    ELSE install_ratio = 0;
    IF total_buy_cnt > 0 THEN ltv_per_txn = total_buy_amt / total_buy_cnt;
    ELSE ltv_per_txn = 0;
    IF old2m_amt > 0     THEN buy_trend_ratio = recent2m_amt / old2m_amt;
    ELSE IF recent2m_amt > 0 THEN buy_trend_ratio = 2;
    ELSE buy_trend_ratio = 0;
    IF total_deposit_balance > 0 THEN debt_ratio = total_loan_balance / total_deposit_balance;
    ELSE debt_ratio = .;

    high_risk_fin_amt = card_cash_service_amt + card_loan_amt;
    risk_score        = fin_overdue_days * 0.5 - fin_asset_trend_score;
    net_asset         = total_deposit_balance - total_loan_balance;

    /* 월별 트렌드 */
    amt_trend_half = amt_second_half - amt_first_half;
    cnt_trend_half = cnt_second_half - cnt_first_half;
    IF amt_first_half > 0 THEN amt_trend_ratio = amt_second_half / amt_first_half;
    ELSE IF amt_second_half > 0 THEN amt_trend_ratio = 2;
    ELSE amt_trend_ratio = 1;

    last_month_accel = amt_m12 - amt_m11;
    last_cnt_accel   = cnt_m12 - cnt_m11;
    amt_std_monthly  = STD(amt_m7, amt_m8, amt_m9, amt_m10, amt_m11, amt_m12);

    /* 카테고리 비율 */
    IF total_buy_amt > 0 THEN DO;
        cat_ratio_fashion = cat_amt_fashion / total_buy_amt;
        cat_ratio_elec    = cat_amt_elec    / total_buy_amt;
        cat_ratio_grocery = cat_amt_grocery / total_buy_amt;
        cat_ratio_home    = cat_amt_home    / total_buy_amt;
        cat_ratio_sports  = cat_amt_sports  / total_buy_amt;
        cat_ratio_beauty  = cat_amt_beauty  / total_buy_amt;
    END;
    ELSE DO;
        cat_ratio_fashion=0; cat_ratio_elec=0; cat_ratio_grocery=0;
        cat_ratio_home=0;    cat_ratio_sports=0; cat_ratio_beauty=0;
    END;

    /* 금융 복합 피처 */
    loan_per_credit       = total_loan_balance    / (credit_score + 1);
    card_risk_ratio       = high_risk_fin_amt      / (total_deposit_balance + 1);
    overdue_severity      = fin_overdue_days       / (credit_score + 1);
    cash_per_card         = card_cash_service_amt  / (num_active_cards + 1);
    amt_per_tenure        = total_buy_amt          / (tenure_days + 1);
    buy_intensity         = total_buy_cnt          / (active_span_days + 1);
    combined_risk         = install_ratio          * card_risk_ratio;
    credit_x_trend        = credit_score           * fin_asset_trend_score;
    buy_amt_x_recency     = total_buy_amt          / (recency_days + 1);
    diversity_x_intensity = category_diversity     * buy_intensity;
    amt_cv                = avg_buy_amt            / (total_buy_amt + 1);
    recent_concentration  = recent2m_amt           / (total_buy_amt + 1);
    deposit_per_age       = total_deposit_balance  / (age + 1);

    /* ===== 추가 파생 변수 ===== */

    /* 할부 금액 비율 */
    IF total_buy_amt > 0 THEN install_amt_ratio = install_amt / total_buy_amt;
    ELSE install_amt_ratio = 0;

    /* 주말 지출 강도 */
    weekend_intensity = weekend_ratio * total_buy_amt;

    /* 12월 vs 11월 지출 변화율 */
    IF amt_m11 > 0 THEN dec_vs_nov_ratio = amt_m12 / amt_m11;
    ELSE IF amt_m12 > 0 THEN dec_vs_nov_ratio = 2;
    ELSE dec_vs_nov_ratio = 1;

    /* 카테고리 온라인 비율 */
    IF cat_amt_fashion > 0 THEN cat_online_ratio_fashion = cat_online_fashion / cat_amt_fashion;
    ELSE cat_online_ratio_fashion = 0;
    IF cat_amt_elec > 0 THEN cat_online_ratio_elec = cat_online_elec / cat_amt_elec;
    ELSE cat_online_ratio_elec = 0;

    /* 금융 교호작용 추가 */
    credit_x_buy       = credit_score * total_buy_amt / 1000000;
    credit_x_recency   = credit_score / (recency_days + 1);
    deposit_x_buyamt   = total_deposit_balance * total_buy_amt / 1000000000;
    loan_x_overdue     = total_loan_balance * fin_overdue_days / 1000000;
    cards_x_install    = num_active_cards * install_ratio;
    asset_trend_x_buy  = fin_asset_trend_score * total_buy_amt / 1000000;

    /* 월별 가속도 평균/표준편차 */
    avg_monthly_accel = MEAN(amt_accel_m8, amt_accel_m9, amt_accel_m10, amt_accel_m11, last_month_accel);
    std_monthly_accel = STD(amt_accel_m8, amt_accel_m9, amt_accel_m10, amt_accel_m11, last_month_accel);

    /* 구매 금액 변동 계수 */
    IF avg_buy_amt > 0 THEN buy_cv = std_buy_amt / avg_buy_amt;
    ELSE buy_cv = 0;

    /* 고위험 금융 비율 */
    IF total_loan_balance > 0 THEN cash_service_loan_ratio = card_cash_service_amt / total_loan_balance;
    ELSE cash_service_loan_ratio = 0;

    /* 활동 밀도 */
    IF tenure_days > 0 THEN active_month_density = active_months / (tenure_days / 30);
    ELSE active_month_density = 0;

    /* 거래 다양성 x 금액 */
    diversity_x_amt = category_diversity * avg_buy_amt;

    DROP join_date;
RUN;
%MEND;

%make_features(ds=work.train_master);
%make_features(ds=work.test_master);


/* =========================================================
   Step 4: 결측치 처리
   ========================================================= */

/* 4-1: 수치형 결측 → 중앙값 대체 */
PROC STDIZE DATA=work.train_master OUT=work.train_master REPONLY METHOD=MEDIAN;
    VAR /* 원본 금융 변수 */
        credit_score num_active_cards total_deposit_balance total_loan_balance
        card_cash_service_amt card_loan_amt fin_overdue_days fin_asset_trend_score
        /* 거래 기반 (거래 없는 고객 → 결측 가능) */
        debt_ratio recency_days active_span_days amt_std_monthly
        online_m7 online_m8 online_m9 online_m10 online_m11 online_m12
        /* 금융 복합 피처 (원본이 결측이면 연쇄 결측) */
        loan_per_credit card_risk_ratio overdue_severity cash_per_card
        combined_risk credit_x_trend buy_amt_x_recency
        risk_score net_asset high_risk_fin_amt deposit_per_age
        /* 추가 금융 교호작용 */
        credit_x_buy credit_x_recency deposit_x_buyamt
        loan_x_overdue cards_x_install asset_trend_x_buy
        /* 가속도 통계 */
        avg_monthly_accel std_monthly_accel;
RUN;

PROC STDIZE DATA=work.test_master OUT=work.test_master REPONLY METHOD=MEDIAN;
    VAR credit_score num_active_cards total_deposit_balance total_loan_balance
        card_cash_service_amt card_loan_amt fin_overdue_days fin_asset_trend_score
        debt_ratio recency_days active_span_days amt_std_monthly
        online_m7 online_m8 online_m9 online_m10 online_m11 online_m12
        loan_per_credit card_risk_ratio overdue_severity cash_per_card
        combined_risk credit_x_trend buy_amt_x_recency
        risk_score net_asset high_risk_fin_amt deposit_per_age
        credit_x_buy credit_x_recency deposit_x_buyamt
        loan_x_overdue cards_x_install asset_trend_x_buy
        avg_monthly_accel std_monthly_accel;
RUN;

/* 4-2: 범주형 결측 → 'Unknown' 대체 */
DATA work.train_master;
    SET work.train_master;
    IF gender          = '' THEN gender          = 'Unknown';
    IF region_code     = '' THEN region_code     = 'Unknown';
    IF prefer_category = '' THEN prefer_category = 'Unknown';
    IF income_group    = '' THEN income_group    = 'Unknown';
RUN;

DATA work.test_master;
    SET work.test_master;
    IF gender          = '' THEN gender          = 'Unknown';
    IF region_code     = '' THEN region_code     = 'Unknown';
    IF prefer_category = '' THEN prefer_category = 'Unknown';
    IF income_group    = '' THEN income_group    = 'Unknown';
RUN;


/* =========================================================
   Step 5: SAS Viya 모델링
   ========================================================= */

/* ─────────────────────────────────────────────
   5-1: Churn - Logistic Regression
   ───────────────────────────────────────────── */
PROC LOGISTIC DATA=work.train_master OUTMODEL=work.churn_model;
    CLASS gender region_code prefer_category income_group is_married / PARAM=GLM;
    MODEL target_churn(EVENT='1') =
        /* 인구통계 */
        age tenure_days is_married
        /* 기본 거래 통계 */
        total_buy_cnt total_buy_amt avg_buy_amt max_buy_amt min_buy_amt std_buy_amt
        recency_days active_span_days category_diversity active_months
        online_ratio install_cnt install_ratio
        /* 월별 금액/건수 */
        amt_m7 amt_m8 amt_m9 amt_m10 amt_m11 amt_m12
        cnt_m7 cnt_m8 cnt_m9 cnt_m10 cnt_m11 cnt_m12
        /* 월별 온라인 비율 */
        online_m7 online_m8 online_m9 online_m10 online_m11 online_m12
        /* 반기 비교 */
        amt_first_half amt_second_half cnt_first_half cnt_second_half
        recent2m_amt old2m_amt
        /* 카테고리별 금액/건수 */
        cat_amt_fashion cat_amt_elec cat_amt_grocery cat_amt_home cat_amt_sports cat_amt_beauty
        cat_cnt_fashion cat_cnt_elec cat_cnt_grocery cat_cnt_home cat_cnt_sports cat_cnt_beauty
        /* 트렌드 */
        buy_trend_ratio amt_trend_half cnt_trend_half amt_trend_ratio
        last_month_accel last_cnt_accel amt_std_monthly
        ltv_per_txn buy_intensity
        /* 카테고리 비율 */
        cat_ratio_fashion cat_ratio_elec cat_ratio_grocery
        cat_ratio_home cat_ratio_sports cat_ratio_beauty
        /* 금융 원본 */
        credit_score num_active_cards
        total_deposit_balance total_loan_balance
        card_cash_service_amt card_loan_amt
        fin_overdue_days fin_asset_trend_score
        /* 금융 파생 */
        debt_ratio high_risk_fin_amt risk_score net_asset
        loan_per_credit card_risk_ratio overdue_severity cash_per_card
        amt_per_tenure combined_risk credit_x_trend
        buy_amt_x_recency diversity_x_intensity amt_cv
        recent_concentration deposit_per_age
        /* ===== 새로 추가한 피처 ===== */
        txn_frequency avg_txn_gap weekend_ratio install_amt median_buy_amt
        dec_concentration cnt_trend_ratio
        cat_online_fashion cat_online_elec cat_online_grocery
        install_cnt_elec install_cnt_fashion
        amt_accel_m8 amt_accel_m9 amt_accel_m10 amt_accel_m11
        install_amt_ratio weekend_intensity dec_vs_nov_ratio
        cat_online_ratio_fashion cat_online_ratio_elec
        credit_x_buy credit_x_recency deposit_x_buyamt
        loan_x_overdue cards_x_install asset_trend_x_buy
        avg_monthly_accel std_monthly_accel buy_cv
        cash_service_loan_ratio active_month_density diversity_x_amt
        / SELECTION=STEPWISE SLENTRY=0.15 SLSTAY=0.10;
RUN;

PROC LOGISTIC INMODEL=work.churn_model;
    SCORE DATA=work.test_master OUT=work.test_churn_pred;
RUN;

DATA work.test_churn_pred;
    SET work.test_churn_pred;
    pred_churn = P_1;
    KEEP customer_id pred_churn;
RUN;


/* ─────────────────────────────────────────────
   5-2: LTV - GLMSELECT (로그 변환)
   ───────────────────────────────────────────── */
DATA work.train_for_ltv;
    SET work.train_master;
    log_target_ltv = LOG(target_ltv + 1);
RUN;

PROC GLMSELECT DATA=work.train_for_ltv;
    CLASS gender region_code prefer_category income_group is_married;
    MODEL log_target_ltv =
        /* 인구통계 */
        age tenure_days is_married gender region_code prefer_category income_group
        /* 기본 거래 통계 */
        total_buy_cnt total_buy_amt avg_buy_amt max_buy_amt min_buy_amt std_buy_amt
        recency_days active_span_days category_diversity active_months
        online_ratio install_cnt install_ratio
        /* 월별 금액/건수 */
        amt_m7 amt_m8 amt_m9 amt_m10 amt_m11 amt_m12
        cnt_m7 cnt_m8 cnt_m9 cnt_m10 cnt_m11 cnt_m12
        /* 월별 온라인 비율 */
        online_m7 online_m8 online_m9 online_m10 online_m11 online_m12
        /* 반기 비교 */
        amt_first_half amt_second_half cnt_first_half cnt_second_half
        recent2m_amt old2m_amt
        /* 카테고리별 금액/건수 */
        cat_amt_fashion cat_amt_elec cat_amt_grocery cat_amt_home cat_amt_sports cat_amt_beauty
        cat_cnt_fashion cat_cnt_elec cat_cnt_grocery cat_cnt_home cat_cnt_sports cat_cnt_beauty
        /* 트렌드 */
        buy_trend_ratio amt_trend_half cnt_trend_half amt_trend_ratio
        last_month_accel last_cnt_accel amt_std_monthly
        ltv_per_txn buy_intensity
        /* 카테고리 비율 */
        cat_ratio_fashion cat_ratio_elec cat_ratio_grocery
        cat_ratio_home cat_ratio_sports cat_ratio_beauty
        /* 금융 원본 */
        credit_score num_active_cards
        total_deposit_balance total_loan_balance
        card_cash_service_amt card_loan_amt
        fin_overdue_days fin_asset_trend_score
        /* 금융 파생 */
        debt_ratio high_risk_fin_amt risk_score net_asset
        loan_per_credit card_risk_ratio overdue_severity cash_per_card
        amt_per_tenure combined_risk credit_x_trend
        buy_amt_x_recency diversity_x_intensity amt_cv
        recent_concentration deposit_per_age
        /* ===== 새로 추가한 피처 ===== */
        txn_frequency avg_txn_gap weekend_ratio install_amt median_buy_amt
        dec_concentration cnt_trend_ratio
        cat_online_fashion cat_online_elec cat_online_grocery
        install_cnt_elec install_cnt_fashion
        amt_accel_m8 amt_accel_m9 amt_accel_m10 amt_accel_m11
        install_amt_ratio weekend_intensity dec_vs_nov_ratio
        cat_online_ratio_fashion cat_online_ratio_elec
        credit_x_buy credit_x_recency deposit_x_buyamt
        loan_x_overdue cards_x_install asset_trend_x_buy
        avg_monthly_accel std_monthly_accel buy_cv
        cash_service_loan_ratio active_month_density diversity_x_amt
        / SELECTION=STEPWISE(SELECT=SL SLE=0.15 SLS=0.10);
    SCORE DATA=work.test_master OUT=work.test_ltv_scored PREDICTED;
RUN;

DATA work.test_ltv_pred;
    SET work.test_ltv_scored;
    pred_ltv = EXP(P_log_target_ltv) - 1;
    IF pred_ltv < 0 THEN pred_ltv = 0;
    KEEP customer_id pred_ltv;
RUN;


/* =========================================================
   Step 6: 제출 파일 생성
   ========================================================= */

PROC SQL;
    CREATE TABLE work.submission AS
    SELECT a.customer_id,
           COALESCE(b.pred_churn, 0.5) AS target_churn,
           COALESCE(c.pred_ltv,   0)   AS target_ltv
    FROM work.sample_submission a
    LEFT JOIN work.test_churn_pred b ON a.customer_id = b.customer_id
    LEFT JOIN work.test_ltv_pred   c ON a.customer_id = c.customer_id;
QUIT;

PROC EXPORT DATA=work.submission
            OUTFILE="&base_path./submission_sas_v4.csv"
            DBMS=CSV REPLACE;
RUN;


/* =========================================================
   Step 7: Python용 마스터 테이블 추출
   ========================================================= */

PROC EXPORT DATA=work.train_master
            OUTFILE="&base_path./train_master_v4.csv"
            DBMS=CSV REPLACE;
RUN;

PROC EXPORT DATA=work.test_master
            OUTFILE="&base_path./test_master_v4.csv"
            DBMS=CSV REPLACE;
RUN;