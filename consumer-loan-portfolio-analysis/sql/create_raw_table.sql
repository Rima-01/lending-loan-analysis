
--1.Create a raw table (keep raw columns untouched) :- 
--Firstly need to ingest exactly as received (no accidental type coercion), then you create a clean typed table.
CREATE SCHEMA IF NOT EXISTS staging;

DROP TABLE IF EXISTS staging.loans_raw;

CREATE TABLE staging.loans_raw (
  row_id BIGSERIAL PRIMARY KEY,
  emp_title TEXT,
  emp_length TEXT,
  state TEXT,
  homeownership TEXT,
  annual_income TEXT,
  verified_income TEXT,
  debt_to_income TEXT,
  annual_income_joint TEXT,
  verification_income_joint TEXT,
  debt_to_income_joint TEXT,
  delinq_2y TEXT,
  months_since_last_delinq TEXT,
  earliest_credit_line TEXT,
  inquiries_last_12m TEXT,
  total_credit_lines TEXT,
  open_credit_lines TEXT,
  total_credit_limit TEXT,
  total_credit_utilized TEXT,
  num_collections_last_12m TEXT,
  num_historical_failed_to_pay TEXT,
  months_since_90d_late TEXT,
  current_accounts_delinq TEXT,
  total_collection_amount TEXT,
  current_installment_accounts TEXT,
  accounts_opened_24m TEXT,
  months_since_last_credit_inquiry TEXT,
  num_satisfactory_accounts TEXT,
  num_accounts_120d_past_due TEXT,
  num_accounts_30d_past_due TEXT,
  num_active_debit_accounts TEXT,
  total_debit_limit TEXT,
  num_total_cc_accounts TEXT,
  num_open_cc_accounts TEXT,
  num_cc_carrying_balance TEXT,
  num_mort_accounts TEXT,
  account_never_delinq_percent TEXT,
  tax_liens TEXT,
  public_record_bankrupt TEXT,
  loan_purpose TEXT,
  application_type TEXT,
  loan_amount TEXT,
  term TEXT,
  interest_rate TEXT,
  installment TEXT,
  grade TEXT,
  sub_grade TEXT,
  issue_month TEXT,
  loan_status TEXT,
  initial_listing_status TEXT,
  disbursement_method TEXT,
  balance TEXT,
  paid_total TEXT,
  paid_principal TEXT,
  paid_interest TEXT,
  paid_late_fees TEXT
);

--2. Loading the CSV into the raw table
\copy staging.loans_raw(
  emp_title, emp_length, state, homeownership, annual_income, verified_income, debt_to_income,
  annual_income_joint, verification_income_joint, debt_to_income_joint, delinq_2y, months_since_last_delinq,
  earliest_credit_line, inquiries_last_12m, total_credit_lines, open_credit_lines, total_credit_limit,
  total_credit_utilized, num_collections_last_12m, num_historical_failed_to_pay, months_since_90d_late,
  current_accounts_delinq, total_collection_amount, current_installment_accounts, accounts_opened_24m,
  months_since_last_credit_inquiry, num_satisfactory_accounts, num_accounts_120d_past_due,
  num_accounts_30d_past_due, num_active_debit_accounts, total_debit_limit, num_total_cc_accounts,
  num_open_cc_accounts, num_cc_carrying_balance, num_mort_accounts, account_never_delinq_percent,
  tax_liens, public_record_bankrupt, loan_purpose, application_type, loan_amount, term,
  interest_rate, installment, grade, sub_grade, issue_month, loan_status,
  initial_listing_status, disbursement_method, balance, paid_total, paid_principal,
  paid_interest, paid_late_fees
)
FROM '/Users/rimachakravarty/Desktop/Loans-Data cleaning and EDA/EDA/loans_full_schema .csv'
WITH (FORMAT csv, HEADER true);

--3. Run a “health check” (to verify if cleaning is required)
--a) Row count - 
SELECT COUNT(*) AS rows FROM staging.loans_raw;
--b) Check if you have duplicates - 
SELECT COUNT(*) - COUNT(DISTINCT (emp_title, emp_length, state, loan_amount, issue_month, loan_status)) AS possible_dupes
FROM staging.loans_raw; ——> 148
--c) Null/blank check for key columns - 
SELECT
  SUM(CASE WHEN annual_income IS NULL OR btrim(annual_income) = '' THEN 1 ELSE 0 END) AS annual_income_missing,
  SUM(CASE WHEN loan_amount  IS NULL OR btrim(loan_amount)  = '' THEN 1 ELSE 0 END) AS loan_amount_missing,
  SUM(CASE WHEN interest_rate IS NULL OR btrim(interest_rate) = '' THEN 1 ELSE 0 END) AS interest_rate_missing,
  SUM(CASE WHEN issue_month IS NULL OR btrim(issue_month) = '' THEN 1 ELSE 0 END) AS issue_month_missing,
  SUM(CASE WHEN loan_status IS NULL OR btrim(loan_status) = '' THEN 1 ELSE 0 END) AS loan_status_missing
FROM staging.loans_raw; —> 0
--d) Check to verify numeric fields, bad data or bad numeric data detection - 
SELECT
  SUM(CASE WHEN loan_amount !~ '^\d+(\.\d+)?$' THEN 1 ELSE 0 END) AS bad_loan_amount,
  SUM(CASE WHEN annual_income !~ '^\d+(\.\d+)?$' THEN 1 ELSE 0 END) AS bad_annual_income,
  SUM(CASE WHEN interest_rate !~ '^\d+(\.\d+)?$' THEN 1 ELSE 0 END) AS bad_interest_rate
FROM staging.loans_raw; —> 0

--4. Decide essential columns for required analysis(before writing any cleaning SQL)

--—>Keep (core finance fields)
--These answer risk, pricing, outcome:
--* loan_amount, interest_rate, term, installment, issue_month, loan_status, annual_income, debt_to_income, employment_length, homeownership, grade / sub_grade
--—> Drop for now
--* detailed credit line counts, niche delinquency counters, joint-income fields, technical disbursement metadata
--inspect the columns we’ll keep:-
SELECT
  loan_amount,
  interest_rate,
  term,
  installment,
  issue_month,
  loan_status,
  annual_income,
  debt_to_income,
  emp_length,
  homeownership,
  grade,
  sub_grade
FROM staging.loans_raw
LIMIT 10;
