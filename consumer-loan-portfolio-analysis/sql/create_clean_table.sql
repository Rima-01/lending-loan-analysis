--Step 7 — Create an analytics-ready CLEAN table
--Step 7A — Create an analytics schema
CREATE SCHEMA IF NOT EXISTS analytics;
--Step 7B — Create the clean loans table
DROP TABLE IF EXISTS analytics.loans_clean;

CREATE TABLE analytics.loans_clean AS
SELECT
  row_id,
  -- loan details (NA -> NULL -> numeric)
  NULLIF(loan_amount, 'NA')::numeric(12,2)    AS loan_amount,
  NULLIF(interest_rate, 'NA')::numeric(5,2)   AS interest_rate,
  NULLIF(installment, 'NA')::numeric(12,2)    AS installment,
  CASE
    WHEN term = '36 months' THEN 36
    WHEN term = '60 months' THEN 60
    ELSE NULL
  END                                         AS term_months,

  -- borrower profile
  NULLIF(annual_income, 'NA')::numeric(14,2)  AS annual_income,
  NULLIF(debt_to_income, 'NA')::numeric(5,2)  AS debt_to_income,
  NULLIF(emp_length, 'NA')                    AS employment_length,
  NULLIF(homeownership, 'NA')                 AS homeownership,

  -- risk segmentation
  NULLIF(grade, 'NA')                         AS grade,
  NULLIF(sub_grade, 'NA')                     AS sub_grade,

  -- timing & outcome
  to_date(issue_month, 'Mon-YYYY')            AS issue_date,
  NULLIF(loan_status, 'NA')                   AS loan_status

FROM staging.loans_raw;

--Step 7C — Clean-table health check (post-cleaning)
--=> Check row count & NULLs in key fields
SELECT
  COUNT(*) AS total_rows, - 10000

  COUNT(*) FILTER (WHERE loan_amount IS NULL)     AS null_loan_amount,
  COUNT(*) FILTER (WHERE interest_rate IS NULL)   AS null_interest_rate,
  COUNT(*) FILTER (WHERE installment IS NULL)     AS null_installment,
  COUNT(*) FILTER (WHERE annual_income IS NULL)   AS null_annual_income,
  COUNT(*) FILTER (WHERE debt_to_income IS NULL)  AS null_debt_to_income, - 24
  COUNT(*) FILTER (WHERE issue_date IS NULL)      AS null_issue_date,
  COUNT(*) FILTER (WHERE loan_status IS NULL)     AS null_loan_status
FROM analytics.loans_clean;
--=> Check for invalid numeric values (business sanity)
SELECT
  COUNT(*) FILTER (WHERE loan_amount <= 0)                    AS bad_loan_amount,
  COUNT(*) FILTER (WHERE interest_rate <= 0 OR interest_rate > 50) AS bad_interest_rate,
  COUNT(*) FILTER (WHERE annual_income <= 0)                  AS bad_annual_income, - 23
  COUNT(*) FILTER (WHERE debt_to_income < 0 OR debt_to_income > 100) AS bad_dti - 33
FROM analytics.loans_clean;
--=> Check term & loan status consistency
SELECT term_months, COUNT(*) - NULL, 10000
FROM analytics.loans_clean
GROUP BY term_months
ORDER BY term_months;
--——x———
SELECT loan_status, COUNT(*)
FROM analytics.loans_clean
GROUP BY loan_status
ORDER BY COUNT(*) DESC;
--ans::-
--Current	9375
--Fully Paid	447
--In Grace Period	67
--Late (31-120 days)	66
--Late (16-30 days)	38
--Charged Off	7
--=> Date range check (very important for EDA)
SELECT
  MIN(issue_date) AS earliest_issue,
  MAX(issue_date) AS latest_issue
FROM analytics.loans_clean;
--ans:-2018-01-01	2018-03-01