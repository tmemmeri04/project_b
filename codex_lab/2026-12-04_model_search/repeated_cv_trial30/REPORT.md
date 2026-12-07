# Repeated cross-validation check of humidity trial 30

Trial 30 remains the preferred DP specification among the three fixed candidates.
It beat trial 21 and the untransformed model on mean validation rMAE in all 20
new five-fold splits. The original seed does not appear unusually favorable.

## Fixed comparison

- Data: all 160 observations from the current project CSV, copied into this folder.
- Seeds: the 20 integers 20261205 through 20261224, fixed before evaluation.
- Original seed 54195: reproduced separately as a reference, excluded from repeat summaries.
- Both RHdev and DPdev use identical assessment rows and the same candidate designs.
- Untransformed: NDVI, albedo, Bareafrac, Bheight, elevation, waterfrac.
- Trial 21: NDVI2, rootalbedo, Bareafrac, elevation, waterfrac2.
- Trial 30: NDVI2, rootalbedo, elevation, waterfrac2.
- Same copied model_fit() and training-fold min-max scaling as the user's workflow.
- rMAE remains held-out MAE divided by the corresponding training response SD.
- No transformations, predictors, seeds or observations were selected during this check.

## DP results

| Model | Average validation rMAE | SD of repeat mean rMAE | Range of repeat mean rMAE | Average training adjusted R2 |
| --- | ---: | ---: | --- | ---: |
| Untransformed | 0.65238 | 0.01319 | 0.62731 to 0.68016 | 0.33555 |
| Trial 21 | 0.62467 | 0.01257 | 0.60211 to 0.64944 | 0.34036 |
| Trial 30 | 0.61438 | 0.00925 | 0.59741 to 0.63471 | 0.34280 |

The SD above is variation of the five-fold averages across 20 seeds. It is not
the SD across the five folds reported in the trial notebook, and it is not a
confidence interval or standard error.

Paired DP comparisons, with both models evaluated on the same folds:

- Trial 30 beat trial 21 in 20/20 repeats. Mean rMAE difference was -0.01029;
  the differences ranged from -0.02507 to -0.00109. Mean relative absolute-MAE
  reduction was approximately 1.63%.
- Trial 30 beat the untransformed model in 20/20 repeats. Mean rMAE difference
  was -0.03800; mean relative absolute-MAE reduction was approximately 5.80%.
- Trial 30 reduced absolute MAE by approximately 21.72% relative to the
  training-median predictor evaluated on the same assessment rows.
- Trial 30's original-seed rMAE was 0.6121949, versus 0.6143838 averaged over
  new seeds. Its original ranking was not merely a consequence of that one split.
- Its average pooled held-out R2 was 0.30856. This uses all 160 out-of-fold
  predictions per repeat and differs from the training adjusted R2 above.

## RH results

| Model | Average validation rMAE | SD of repeat mean rMAE | Average training adjusted R2 |
| --- | ---: | ---: | ---: |
| Untransformed | 0.72370 | 0.01966 | 0.13970 |
| Trial 21 | 0.70135 | 0.01926 | 0.19159 |
| Trial 30 | 0.69202 | 0.01707 | 0.19544 |

Trial 30 beat trial 21 in 19/20 repeats and the untransformed model in 20/20.
The same predictor design continues to give lower normalized error for DPdev
than RHdev; comparisons across different responses remain scale-normalized
descriptions, not a comparison in common physical response units.

## Interpretation and limits

This was useful: it supports the simpler trial 30 and shows that its advantage
survives the tested random fold assignments. No additional transformation search
is justified by this check alone.

All repeats reuse the same observations, and candidates were developed on these
data. The results describe sensitivity to random fold assignment; they are not
independent confirmation on new observations and do not remove model-selection
optimism. Repeats are dependent, so no independent-replicate significance test or
confidence interval is claimed. Random splits also do not establish transfer to
new geographic areas.

## Reproduction and preservation

From the project root, run:

```r
source("codex_lab/2026-12-04_model_search/repeated_cv_trial30/run_check.R")
```

All outputs remain in this folder. The functions and CSV actually used are
copied as functions_snapshot.R and data_snapshot.csv. The script verifies the
original notebook's rMAE values for all six model/response combinations to
rounding tolerance, finite scores, and exactly one assessment prediction per
observation per repeat. Original scripts, trial notes and CSV hashes were
unchanged; see preservation_check.csv. Workbench scripts and their note-taking
prompts were not sourced.

Detailed files: summary.csv, paired_comparisons.csv, repeat_scores.csv,
fold_scores.csv, assessment_memberships.csv, planned_seeds.csv,
repeat_rMAE.png, and session_info.txt.
