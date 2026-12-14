# Loan-Default-Risk-Analysis
Credit risk analysis of 601 personal loans, default drivers, and underwriting thresholds

## Underwriting recommendation

The portfolio holds 601 loans with a default rate of 24.29% (146 defaults). We recommend screening on three factors.

1. **Credit score: minimum 520, with tighter review for 520-599.** This band defaults at 49.14%, compared with 11.69% for borrowers at 750 and above.
2. **DTI: maximum below 40 for scores under 700.** At a DTI of 40 or above, borrowers scoring under 700 default at 47.1%, while those scoring 700 or higher default at 15.1% and can still be approved.
3. **Employment: flag under 2 years for manual review.** These borrowers default at 34.52%, compared with 22.63% for everyone else.

## Backtest

Applied to the 601 historical loans, the DTI rule would have approved 412 of them. Defaults among those 412 total 57, a rate of 13.8%, down from 24.29% across the full book but still above the 12% target.

To hit 12% at 412 approvals, the portfolio could carry no more than 49 defaults. The rule leaves 57, so 8 defaults above target.

- **Removing 8 defaults without replacing them is not enough.** That leaves 49 defaults out of 404 loans, or 12.1%.
- **Removing 9 gets there.** That leaves 48 defaults out of 403 loans, about 11.9%.

**Caveat:** the DTI limit was chosen using these same 601 loans and then tested on them, so the result is likely optimistic. Performance on new applicants should be expected to be somewhat worse.

## Tools
Mysql, Tableau
