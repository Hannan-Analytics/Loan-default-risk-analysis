SELECT * 
FROM loan_applications;

SELECT * 
FROM borrower_profiles;


SELECT * 
FROM loan_applications        
WHERE loan_status  IS NULL;

SELECT * 
FROM loan_applications        
WHERE loan_status  = '';

SELECT * 
FROM borrower_profiles       
WHERE loan_status  IS NULL;

SELECT * 
FROM borrower_profiles     
WHERE loan_status  = '';


-- check if htere is no duplicates
SELECT *
FROM (
SELECT
    loan_id,
    borrower_id,
    ROW_NUMBER() OVER (PARTITION BY borrower_id ORDER BY loan_id) AS row_num
FROM loan_applications) AS Row_Table
WHERE row_num > 1
;

SELECT
    borrower_id,
    COUNT(borrower_id) AS loan_count,
    COUNT(DISTINCT loan_purpose) AS purpose_count
FROM loan_applications
GROUP BY borrower_id
HAVING COUNT(borrower_id) > 1;

SELECT
    borrower_id,
    COUNT(borrower_id),
    MIN(application_date),
    MAX(application_date),
    COUNT(DISTINCT loan_purpose) 
FROM loan_applications
GROUP BY borrower_id
HAVING COUNT(borrower_id) > 1;


-- To know if the distinct borrowers into those with one loan and those with more than one, and check that the two groups add up to 501.
SELECT
    COUNT(borrower_id) AS total_borrowers,
    SUM(CASE WHEN loan_count = 1 THEN 1 ELSE 0 END) AS single_borrowers,
    SUM(CASE WHEN loan_count > 1 THEN 1 ELSE 0 END) AS multi_borrowers
FROM (
    SELECT borrower_id, COUNT(borrower_id) as loan_count
    FROM loan_applications
    WHERE borrower_id IS NOT NULL
    GROUP BY borrower_id
) AS per_borrower;


-- Segment Analysis-- 

SELECT COUNT(*)
FROM loan_applications
WHERE loan_status = 'Default';

SELECT COUNT(*) AS total_loans,
       SUM(loan_status = 'Default') AS default_count,
       ROUND(AVG(loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications;


-- Create credit score buckets and calculate default rates for each.

SELECT BP.borrower_id,
LA.loan_status,
BP.credit_score,
LA.interest_rate
FROM loan_applications LA
JOIN borrower_profiles BP
   ON LA.borrower_id = BP.borrower_id
   WHERE loan_status = 'Default'
;

SELECT LA.loan_status,
  CASE 
  WHEN credit_score BETWEEN 520 AND 599 THEN '520–599'
  WHEN credit_score BETWEEN 600 AND 649 THEN '600–649'
  WHEN credit_score BETWEEN 650 AND 699 THEN '650–699'
  WHEN credit_score BETWEEN 700 AND 749 THEN '700–749'
  WHEN credit_score>=750 THEN '750+'
  ELSE 'Unknown'
  END AS Score_band
FROM loan_applications LA
JOIN borrower_profiles BP
   ON LA.borrower_id = BP.borrower_id
      WHERE loan_status = 'Default'
;



SELECT
  CASE
    WHEN BP.credit_score BETWEEN 520 AND 599 THEN '520–599'
    WHEN BP.credit_score BETWEEN 600 AND 649 THEN '600–649'
    WHEN BP.credit_score BETWEEN 650 AND 699 THEN '650–699'
    WHEN BP.credit_score BETWEEN 700 AND 749 THEN '700–749'
    WHEN BP.credit_score >= 750 THEN '750+'
    ELSE 'Unknown'
  END AS Score_band,
  COUNT(*) AS total_loans,
  SUM(LA.loan_status = 'Default') AS defaults,
  ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications LA
JOIN borrower_profiles BP
  ON LA.borrower_id = BP.borrower_id
GROUP BY Score_band
ORDER BY default_rate DESC
;


SELECT MAX(default_rate)
from (
SELECT
  CASE
    WHEN BP.credit_score BETWEEN 520 AND 599 THEN '520–599'
    WHEN BP.credit_score BETWEEN 600 AND 649 THEN '600–649'
    WHEN BP.credit_score BETWEEN 650 AND 699 THEN '650–699'
    WHEN BP.credit_score BETWEEN 700 AND 749 THEN '700–749'
    WHEN BP.credit_score >= 750 THEN '750+'
    ELSE 'Unknown'
  END AS Score_band,
  COUNT(*) AS total_loans,
  SUM(LA.loan_status = 'Default') AS defaults,
  ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications LA
JOIN borrower_profiles BP
  ON LA.borrower_id = BP.borrower_id
GROUP BY Score_band
ORDER BY default_rate DESC) Highest_Default_rates;
;


#2 Is there a relationship between a borrower’s debt-to-income (DTI) ratio and the likelihood of defaulting? What DTI threshold would you recommend as a cutoff for loan approval?
-- Do the same for DTI ranges, employment status, and loan purpose.
-- credit score and DTI are tied to default risk


SELECT
  CASE
      WHEN dti_ratio < 10 THEN 'under 10'
           WHEN dti_ratio < 20 THEN '10-19.9'
           WHEN dti_ratio < 30 THEN '20-29.9'
           WHEN dti_ratio < 40 THEN '30-39.9'
           WHEN dti_ratio < 50 THEN '40-49.9'
           WHEN dti_ratio < 60 THEN '50-59.9'
           WHEN dti_ratio < 70 THEN '60-69.9'
           WHEN dti_ratio < 80 THEN '70-79.9'
           WHEN dti_ratio < 90 THEN '80-89.9'
           WHEN dti_ratio < 100 THEN '90-99.9'
           ELSE '100 and over'
  END AS dti_band,
  COUNT(*) AS total_loans,
  SUM(LA.loan_status = 'Default') AS defaults,
  ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications AS LA
JOIN borrower_profiles AS BP
  ON LA.borrower_id = BP.borrower_id
GROUP BY dti_band
ORDER BY MIN(dti_ratio);



SELECT
  CASE
     WHEN LA.dti_ratio IS NULL THEN 'Unknown'
  WHEN LA.dti_ratio < 35 THEN 'Under 35'
  WHEN LA.dti_ratio BETWEEN 35 AND 39.9 THEN '35 to 39.9'
  ELSE '40 and over'
END AS dti_group,
  COUNT(*) AS total_loans,
  SUM(LA.loan_status = 'Default') AS defaults,
  ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications AS LA
JOIN borrower_profiles AS BP
  ON LA.borrower_id = BP.borrower_id
GROUP BY dti_group
ORDER BY MIN(dti_ratio);


# NOTE 
-- 40 is the better cutoff. The  35 to 39.9  slice comes in at 15.09%, only a few points above  Below 35  (12.22%), while  40 and over  jumps to 31.52%. So the real step change is at 40, not 35. Splitting at 35 would reject 53 loans that default at a fairly ordinary rate.
-- Want to move on to the employment status and years employed breakdown next?


# How do employment status and years employed affect default risk? Are borrowers with less than 2 years of employment significantly more likely to default?
SELECT
    BP.employment_status,
    COUNT(*) AS total_loans,
    SUM(LA.loan_status = 'Default') AS defaults,
    ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications AS LA
JOIN borrower_profiles AS BP
  ON LA.borrower_id = BP.borrower_id
GROUP BY BP.employment_status
ORDER BY default_rate DESC;
-- NOTE--

-- Employment status: not much there. The range is 22.73% to 27.69%, a 5-point spread, versus the 17-point spread you got from tenure. And there's no  Unemployed  group at all, so my earlier hypothesis was wrong, the categories are Part-Time, Self-Employed, Full-Time, Retired, Contract. Part-Time tops the list, but it also has the lowest average credit score (696) and the smallest loans, so that's probably credit risk showing through, not the part-time status itself. With n=60 to 65 in the small groups, a 5-point gap is well inside noise. I'd write this up as "employment status is not a useful underwriting variable on its own."

SELECT
  CASE
    WHEN years_employed IS NULL THEN 'Unknown'
    WHEN years_employed < 2 THEN 'Under 2'
    WHEN years_employed < 5 THEN '2 to 4.9'
    WHEN years_employed < 10 THEN '5 to 9.9'
    ELSE '10 and over'
  END AS tenure_band,
  COUNT(*) AS total_loans,
  SUM(LA.loan_status = 'Default') AS defaults,
  ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications AS LA
JOIN borrower_profiles AS BP
  ON LA.borrower_id = BP.borrower_id
GROUP BY tenure_band
ORDER BY MIN(years_employed);

SELECT
  CASE
    WHEN years_employed IS NULL THEN 'Unknown'
    WHEN years_employed < 2 THEN 'Under 2'
    WHEN years_employed < 5 THEN '2 to 4.9'
    WHEN years_employed < 10 THEN '5 to 9.9'
    ELSE '10 and over'
  END AS tenure_band,
  COUNT(*) AS total_loans,
  ROUND(AVG(credit_score), 0) AS avg_credit_score,
  ROUND(AVG(dti_ratio), 1) AS avg_dti,
  ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications AS LA
JOIN borrower_profiles AS BP
  ON LA.borrower_id = BP.borrower_id
GROUP BY tenure_band
ORDER BY MIN(years_employed);

SELECT
    BP.employment_status,
    COUNT(*) AS total_loans,
    SUM(LA.loan_status = 'Default') AS defaults,
    ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate_pct,
    ROUND(AVG(BP.credit_score), 0) AS avg_credit_score,
    ROUND(AVG(LA.dti_ratio), 1) AS avg_dti,
    ROUND(AVG(LA.loan_amount), 0) AS avg_loan_amount
FROM loan_applications AS LA
JOIN borrower_profiles AS BP
  ON LA.borrower_id = BP.borrower_id
GROUP BY BP.employment_status
ORDER BY default_rate_pct DESC;




-- NOTE --
-- The answer to question 4 is yes, but with a twist.  Under 2  is clearly the riskiest at 34.52%, well above the 24.3% overall rate. Roll the other three together and you get 517 loans, 117 defaults, 22.63%. So under-2 borrowers default at about 1.5x the rate of everyone else, on a solid 84-loan sample. That's a real finding, not noise.
-- The twist: the pattern isn't a clean downward line.  2 to 4.9  is the safest group at 17.54%, then it climbs back to 26.19% for  5 to 9.9  and 23.10% for  10 and over . So it's not "less tenure, more risk" all the way up. Only the under-2 group really stands out.

SELECT
    loan_purpose,
    COUNT(*) AS total_loans,
    SUM(loan_status = 'Default') AS defaults,
    ROUND(AVG(loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications
GROUP BY loan_purpose
ORDER BY default_rate DESC;

-- The top three are close. Wedding is 3.6 points above Home Improvement and 5 points above Auto Loan. With 56 to 70 loans each, one or two defaults would change the order.
-- The bottom seven are nearly flat. They run from 20.59% to 24.14%, a spread of 3.5 points. Treat them as one group.
-- The full spread is 11.6 points. That is from 20.59% to 32.14%. With 10 groups of this size, a spread like that can appear by chance when all purposes carry the same underlying risk. Picking the highest of ten also exaggerates it.

-- The portfolio rate from these rows is 146 defaults in 601 loans, 24.29%. Only Wedding, Home Improvement and Auto Loan sit clearly above it. Even Wedding is about 8 points above.

#3 Which loan purposes have the highest default rates, and does the average loan amount differ significantly between defaulted and non-defaulted loans?

SELECT
    CASE WHEN loan_status = 'Default' THEN 'Default' ELSE 'Not default' END AS outcome,
    COUNT(*) AS total_loans,
    COUNT(loan_amount) AS loans_with_amount,
    ROUND(AVG(loan_amount), 2) AS avg_loan_amount
FROM loan_applications
GROUP BY outcome;

-- The loan count and the average loan amount for defaulted loans and for all other loans. Compare the two averages.

-- This shows whether the averages differ. It does not show whether the difference is significant. For that, we need to add the standard deviation-- 


SELECT
    CASE WHEN loan_status = 'Default' THEN 'Default' ELSE 'Not default' END AS outcome,
    COUNT(*) AS loans,
    ROUND(AVG(loan_amount), 2) AS avg_loan_amount,
    ROUND(STDDEV_SAMP(loan_amount), 2) AS sd_loan_amount
FROM loan_applications
GROUP BY outcome;


-- p-value below 0.05 counts as significant -- 

SELECT
    CASE WHEN loan_status = 'Default' THEN 'Default' ELSE 'Not default' END AS outcome,
    COUNT(*) AS loans,
    MIN(loan_amount) AS min_amount,
    MAX(loan_amount) AS max_amount
FROM loan_applications
GROUP BY outcome;


SELECT
    FLOOR(dti_ratio / 10) * 10 AS dti_start,
    COUNT(*) AS total_loans,
    SUM(loan_status = 'Default') AS defaults,
    ROUND(AVG(loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications
WHERE dti_ratio IS NOT NULL
GROUP BY dti_start
ORDER BY dti_start;
SELECT
    ROUND(AVG(CASE WHEN loan_status = 'Default' THEN loan_amount END), 2) AS avg_default,
    ROUND(AVG(CASE WHEN loan_status <> 'Default' THEN loan_amount END), 2) AS avg_not_default,
    ROUND(AVG(CASE WHEN loan_status = 'Default' THEN loan_amount END)
        - AVG(CASE WHEN loan_status <> 'Default' THEN loan_amount END), 2) AS difference,
    ROUND(100 * (AVG(CASE WHEN loan_status = 'Default' THEN loan_amount END)
        - AVG(CASE WHEN loan_status <> 'Default' THEN loan_amount END))
        / AVG(CASE WHEN loan_status <> 'Default' THEN loan_amount END), 2) AS pct_difference
FROM loan_applications;





-- Seeing if borrower’s debt-to-income (DTI) ratio has correlation to the likelihood of defaulting


-- Loan_purpose__
SELECT
    LA.loan_purpose,
    COUNT(*) AS total_loans,
    SUM(LA.loan_status = 'Default') AS defaults,
    ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate_pct,
    ROUND(AVG(LA.loan_amount), 0) AS avg_loan_amount,
    ROUND(AVG(CASE WHEN LA.loan_status = 'Default' THEN LA.loan_amount END), 0) AS avg_amount_defaulted,
    ROUND(AVG(CASE WHEN LA.loan_status <> 'Default' THEN LA.loan_amount END), 0) AS avg_amount_not_defaulted
FROM loan_applications AS LA
JOIN borrower_profiles AS BP
  ON LA.borrower_id = BP.borrower_id
GROUP BY LA.loan_purpose
ORDER BY default_rate_pct DESC;

SELECT
    LA.loan_status,
    COUNT(*) AS total_loans,
    ROUND(AVG(LA.loan_amount), 0) AS avg_loan_amount
FROM loan_applications AS LA
GROUP BY LA.loan_status
ORDER BY total_loans DESC;


-- Identify which numeric variables (credit score, DTI, income, loan amount, interest rate) have the strongest correlation with defaults.
SELECT
  CASE
    WHEN BP.credit_score BETWEEN 520 AND 599 THEN '520-599'
    WHEN BP.credit_score BETWEEN 600 AND 649 THEN '600-649'
    WHEN BP.credit_score BETWEEN 650 AND 699 THEN '650-699'
    WHEN BP.credit_score BETWEEN 700 AND 749 THEN '700-749'
    WHEN BP.credit_score >= 750 THEN '750+'
    ELSE 'Unknown'
    END AS Score_band,
  CASE
  WHEN LA.dti_ratio IS NULL THEN 'Unknown'
  WHEN LA.dti_ratio < 35 THEN 'Under 35'
  WHEN LA.dti_ratio BETWEEN 35 AND 39.9 THEN '35 to 39.9'
  ELSE '40 and over'
END AS dti_group,
  COUNT(*) AS total_loans,
  SUM(LA.loan_status = 'Default') AS defaults,
  ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications AS LA
JOIN borrower_profiles AS BP
  ON LA.borrower_id = BP.borrower_id
GROUP BY Score_band, dti_group
ORDER BY
  CASE
    WHEN MIN(LA.dti_ratio) IS NULL THEN 4
    WHEN MIN(LA.dti_ratio) < 35 THEN 1
    WHEN MIN(LA.dti_ratio) BETWEEN 35 AND 39.9 THEN 2
    ELSE 3
  END,
  Score_band;
    
    

  
  
  SELECT
  CASE
    WHEN BP.credit_score BETWEEN 520 AND 599 THEN '520-599'
    WHEN BP.credit_score BETWEEN 600 AND 649 THEN '600-649'
    WHEN BP.credit_score BETWEEN 650 AND 699 THEN '650-699'
    WHEN BP.credit_score BETWEEN 700 AND 749 THEN '700-749'
    WHEN BP.credit_score >= 750 THEN '750+'
    ELSE 'Unknown'
  END AS Score_band,
  CASE
    WHEN LA.dti_ratio IS NULL THEN 'Unknown'
    WHEN LA.dti_ratio < 35 THEN 'Under 35'
    WHEN LA.dti_ratio BETWEEN 35 AND 39.9 THEN '35 to 39.9'
    ELSE '40 and over'
  END AS dti_group,
  COUNT(*) AS total_loans,
  SUM(LA.loan_status = 'Default') AS defaults,
  ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate,
  ROUND(AVG(BP.annual_income), 0) AS avg_income,
  ROUND(AVG(LA.loan_amount), 0) AS avg_loan_amount,
  ROUND(AVG(LA.interest_rate), 2) AS avg_interest_rate
FROM loan_applications AS LA
JOIN borrower_profiles AS BP
  ON LA.borrower_id = BP.borrower_id
GROUP BY Score_band, dti_group
  ORDER BY
  CASE
    WHEN MIN(LA.dti_ratio) IS NULL THEN 4
    WHEN MIN(LA.dti_ratio) < 35 THEN 1
    WHEN MIN(LA.dti_ratio) < 40 THEN 2
    ELSE 3
  END,
  Score_band;

  SELECT
  COUNT(*) AS approved_loans,
  SUM(LA.loan_status = 'Default') AS defaults,
  ROUND(AVG(LA.loan_status = 'Default') * 100, 2) AS default_rate
FROM loan_applications AS LA
JOIN borrower_profiles AS BP
  ON LA.borrower_id = BP.borrower_id
WHERE LA.dti_ratio < 40 OR BP.credit_score >= 700;


SELECT
  ROUND((AVG(credit_score * is_default) - AVG(credit_score) * AVG(is_default))
    / (STDDEV_POP(credit_score) * STDDEV_POP(is_default)), 3) AS corr_credit_score,
  ROUND((AVG(dti_ratio * is_default) - AVG(dti_ratio) * AVG(is_default))
    / (STDDEV_POP(dti_ratio) * STDDEV_POP(is_default)), 3) AS corr_dti,
  ROUND((AVG(annual_income * is_default) - AVG(annual_income) * AVG(is_default))
    / (STDDEV_POP(annual_income) * STDDEV_POP(is_default)), 3) AS corr_income,
  ROUND((AVG(loan_amount * is_default) - AVG(loan_amount) * AVG(is_default))
    / (STDDEV_POP(loan_amount) * STDDEV_POP(is_default)), 3) AS corr_loan_amount,
  ROUND((AVG(interest_rate * is_default) - AVG(interest_rate) * AVG(is_default))
    / (STDDEV_POP(interest_rate) * STDDEV_POP(is_default)), 3) AS corr_interest_rate
FROM (
  SELECT
    BP.credit_score,
    LA.dti_ratio,
    BP.annual_income,
    LA.loan_amount,
    LA.interest_rate,
    (LA.loan_status = 'Default') AS is_default
  FROM loan_applications AS LA
  JOIN borrower_profiles AS BP
    ON LA.borrower_id = BP.borrower_id
) AS base;
  
  
# 4. Visualization:

-- Build charts showing default rate by credit score range, a scatter plot of DTI vs. default status, and a bar chart comparing loan purposes.
  

SELECT
  CASE
    WHEN dti_ratio IS NULL THEN 'Unknown'
    WHEN dti_ratio < 35 THEN 'Under 35'
    WHEN dti_ratio < 40 THEN '35 to 39.9'
    ELSE '40 and over'
  END AS dti_group,
  COUNT(*) AS loans,
  SUM(CASE WHEN defaulted = 1 THEN 1 ELSE 0 END) AS defaults,
  SUM(CASE WHEN defaulted = 0 THEN 1 ELSE 0 END) AS non_defaults
FROM loan_applications
GROUP BY dti_group
ORDER BY MIN(dti_ratio);


-- The actual finding, and it's an honest one: both bands run across the whole DTI range, from about 8 up to 180. Defaulters and non-defaulters are mixed together at every DTI level. There's no clean line where one group stops and the other starts.
