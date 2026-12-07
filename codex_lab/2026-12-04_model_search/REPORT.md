# Broad model exploration: what held up

## Main finding

Your saved temperature model was already close to the best simple regression found. The small OLS candidate worth keeping is to replace `Bareafrac` with `sqrt(Bareafrac)`, retain both NDVI and NDVI squared, and keep building height omitted. It improved the original-fold Tdev rMAE from **0.6247 to 0.6224** and mean training adjusted R-squared from **0.4115 to 0.4244**. That is a **0.33% reduction in absolute MAE**, not a breakthrough.

The broad search did not produce a dependable tiny prediction error or a huge predictive R-squared. More extensive selection was less stable than a fixed simple model. Keeping your existing formula is a reasonable practical default; the square-root bare-fraction version is an exploratory alternative.

## Preservation and scope

Everything is inside this directory. Original scripts, results, data and the RStudio workspace were not edited. `snapshot/` contains the starting inputs; `original_manifest.json` records their hashes. Open `Experiment.Rproj` for a separate RStudio project. `run_finalists.R` reproduces the useful OLS comparisons without touching your original work.

The assignment rules were read from the copied project PDF, especially page 4 (extracted in `assignment.txt`). Only the six surface characteristics were used as predictors. Responses stayed unchanged. Shared predictor designs were used for the two temperature responses, and for RH/dewpoint. All rows were retained. Coordinates were used only to define a geographic assessment split, never to predict the response.

## Original-fold comparisons: useful for selection, optimistic for confirmation

These use your original seed 54195. The search looked at these folds, so winning scores are **exploratory**. SD is variation across five folds, not a standard error or confidence interval.

| model | response | mean_rMAE | sd_rMAE | mean_training_adj_R2 |
| --- | --- | --- | --- | --- |
| Your saved model | Tdev | 0.625 | 0.141 | 0.411 |
| Your saved model | Tdiff | 0.641 | 0.155 | 0.382 |
| OLS exploratory finalist | Tdev | 0.622 | 0.133 | 0.424 |
| OLS exploratory finalist | Tdiff | 0.639 | 0.148 | 0.393 |

Temperature OLS finalist: `NDVI, NDVI2, albedo, sqrt_Bareafrac, elevation, sqrt_waterfrac`.

In R, create `NDVI2 = NDVI^2`, `sqrt_Bareafrac = sqrt(Bareafrac)` and `sqrt_waterfrac = sqrt(waterfrac)` before generating folds. Retain both NDVI and NDVI2. The resulting model has six non-intercept terms from five underlying surface characteristics.

Coefficient comparisons are in `finalists/parameter_comparisons.csv`. Their maximum is an auxiliary diagnostic: nonlinear terms and correlated predictors change coefficient scales, so that maximum was not used to select models.

## What happened on outer assessment folds

Five outer folds were frozen with seed 20261204. For each outer training set, transformations/subsets/hyperparameters were selected using four inner folds, then locked before predicting outer assessment rows. This tests the **selection procedure**, not just a fixed formula. Inner objectives used the average rMAE across the two responses, preserving a shared predictor design.

| family | response | mean_rMAE | sd_rMAE | mean_training_adj_R2 |
| --- | --- | --- | --- | --- |
| final_formula_locked | Tdev | 0.640 | 0.140 | 0.418 |
| nested_random_forest | Tdev | 0.644 | 0.209 | n/a |
| user_snapshot | Tdev | 0.650 | 0.158 | 0.405 |
| nested_ridge | Tdev | 0.656 | 0.196 | n/a |
| nested_GAM | Tdev | 0.656 | 0.175 | 0.432 |
| nested_flexible_selector | Tdev | 0.659 | 0.206 | n/a |
| nested_OLS_search | Tdev | 0.683 | 0.179 | 0.438 |
| final_formula_locked | Tdiff | 0.659 | 0.142 | 0.386 |
| nested_ridge | Tdiff | 0.663 | 0.203 | n/a |
| user_snapshot | Tdiff | 0.666 | 0.148 | 0.376 |
| nested_GAM | Tdiff | 0.678 | 0.184 | 0.396 |
| nested_flexible_selector | Tdiff | 0.685 | 0.180 | n/a |
| nested_random_forest | Tdiff | 0.692 | 0.212 | n/a |
| nested_OLS_search | Tdiff | 0.699 | 0.179 | 0.402 |

`user_snapshot` is a fixed operational reference. `final_formula_locked` applies the formula selected on all original-fold observations, so its outer-fold result is a sensitivity check and is **not independent confirmation**. `nested_OLS_search`, `nested_GAM` and `nested_flexible_selector` include selection inside the inner folds. Individual benchmark family rows tune within that family; comparing their outer results introduces another model-family selection step.

Blank/n/a adjusted R-squared values for ML models are deliberate: an ordinary OLS adjusted R-squared is not assigned to forests, kernels or median regression. GAM values use mgcv's adjusted R-squared and effective degrees of freedom. Full absolute MAE, RMSE, median-baseline improvement and pooled held-out R-squared are in `review/all_nested_summary.csv`.

The OLS search chose different transformations in different outer training sets (`ols_search/temperature_selected_outer.json`). This instability, and its lack of improvement over the fixed reference, argues against adopting complicated transformations merely because they win the original folds.

## Repeat-split and geographic sensitivity

Six additional random five-fold splits of the locked OLS formulas gave:

| response | formula | mean_across_repeats | SD_across_repeats | minimum | maximum |
| --- | --- | --- | --- | --- | --- |
| Tdiff | user_snapshot | 0.642 | 0.010 | 0.631 | 0.660 |
| Tdiff | final_formula_locked | 0.639 | 0.009 | 0.629 | 0.654 |
| Tdev | user_snapshot | 0.627 | 0.011 | 0.617 | 0.649 |
| Tdev | final_formula_locked | 0.622 | 0.009 | 0.611 | 0.638 |

These repeats reuse the same observations and are sensitivity checks, not independent tests.

A stricter north-to-south latitude-block test reran the complete OLS selection inside each outer training set:

| response | mean_rMAE | sd_rMAE | MAE_reduction_vs_median_pct |
| --- | --- | --- | --- |
| Tdev | 0.935 | 0.313 | -10.846 |
| Tdiff | 0.969 | 0.293 | -23.925 |

Negative baseline improvement means worse than predicting the training median. This is a warning about transfer to withheld geographic bands under this split; it does not establish a universal error floor. All blocks had 32 assessment observations. Latitude ranges, response SDs, baseline errors and predictor-range extrapolation are in `review/spatial_block_composition.csv`. Random splits mainly test interpolation among the sampled street segments.

## Humidity task

Using deviation responses, dewpoint generally predicts better than relative humidity under the same predictor design. The exploratory shared OLS design is `NDVI2, albedo, albedo2, elevation, waterfrac2`:

| response | mean_rMAE | sd_rMAE | mean_training_adj_R2 |
| --- | --- | --- | --- |
| DPdev | 0.613 | 0.067 | 0.339 |
| RHdev | 0.676 | 0.146 | 0.206 |

This is a candidate for the project's humidity comparison, not a reason to claim dewpoint is almost perfectly explained. Nested humidity results and flexible benchmarks are included in the full summary. The OLS nested procedure achieved rMAE about 0.614 for DPdev versus 0.737 for RHdev; one benchmark family, extra trees, was about 0.608 for DPdev. Choosing a family after inspecting those scores adds selection optimism.

## Why I did not manufacture a huge R-squared

An unpruned decision tree achieves training R-squared **1.000** on each training fold, yet its Tdev outer rMAE is **0.845**. That is a concrete example of perfect memorization failing to deliver good held-out prediction. The useful goal is lower validation error with a stable, explainable model, rather than a flattering training statistic.

## What was tried and how to reproduce

- **OLS:** 18,833 distinct formula evaluations across the main nested and final searches, each evaluated over multiple folds and both responses. Grouped roots, squares, cubics, logs, inverse hyperbolic sine, omitted predictors, water-presence representations and up to two hierarchical interactions; maximum 12 coefficients including intercept.
- **Additive smooths:** 21 configurations of low-rank mgcv models, fitted by REML with shrinkage and inner selection of formula/gamma.
- **Flexible benchmarks:** 74 configurations covering ridge, median regression, Huber regression, support-vector regression, kernel ridge, random forests, extra trees and boosting. Scaling and spline knots were estimated on training rows only.
- **Checks:** complete row coverage, finite predictions, positive training SDs, paired fold maps, no response predictors, no row deletion, geographic sensitivity, and independent Python-versus-R agreement of finalist summary metrics.

Run the useful R comparison: open `Experiment.Rproj`, then `source("run_finalists.R")`. Outputs are in `finalists/`; the held-out prediction figure is `finalists/held_out_predictions.png`. This uses base R plus dplyr/readr/rsample already in your workflow.

Advanced reproduction from the original project root uses the exact Python interpreter specified in your AGENTS instructions, with `search_ols.py --pair temperature`, `search_ols.py --pair humidity`, `benchmark_ml.py --pair temperature`, `benchmark_ml.py --pair humidity`, `review_and_sensitivity.py`, and `assemble_results.py`. `gam_benchmark.R` runs the GAM comparison. Local extra Python packages are under `vendor/`; your global Python environment was not modified. The scripts read/write only this experiment folder.

## Practical next step

Keep your current temperature model unless the small square-root bare-fraction change is substantively useful to explain. Prefer Tdev over Tdiff on the normalized comparisons, with the caveat that the two are closely related (correlation about 0.978), not independent confirmations. For the next assignment step, the shared humidity model supports choosing DPdev over RHdev. Further large gains would need evidence of additional useful structure or better predictors; this search did not demonstrate that more transformations alone supply those gains.
