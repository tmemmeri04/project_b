# Project B handoff — 2026-12-04

User is writing the report; prefers concise tutoring, authors code themselves. Edit only when requested; preserve comments and unsaved RStudio buffers. No new search pending.

**Critical current state:** `00_functions_B.R` and `01_dataset_creation.R` have corrected **unsaved** RStudio edits; disk copies still contain the broken final-fit attempt. Inspect buffers before sourcing/editing. Current buffer snapshots: `.Rproj.user/B6E1F4C8/sources/session-6e0e8913/{EA657DCB,0410F7BD}-contents` (00,01 respectively; rediscover if session changes).

Corrections in those buffers: `scale_predictors_noncross()` selects `all_of(predictors)`, min–max scales each column, returns `as.data.frame(scaled_vars)`. 01 defines `final_T_predictors` locally and combines `data.frame(Tdev = frame$Tdev, scale_predictors_noncross(...))`; no `+`. Response stays unscaled. Transform first, then scale each transformed column independently.

160 Manhattan observations. Assignment: compare Tdiff/Tdev, then RHdev/DPdev; same transformations within each comparison; only six surface characteristics; no response transformations. Five-fold CV seed 54195, 128/32 rows. Training-only min–max scaling. rMAE = validation MAE / training-response SD (not percentage error). Adjusted R² is training fit. No independent final test set.

Selected models (`results/trial_notes.md`):
- Tdev **trial 8**: NDVI, NDVI2, albedo, rootBareafrac, elevation, rootwaterfrac. rMAE .62238 (fold SD .13308); adjR² .42444.
- DPdev **trial 30**: NDVI2, rootalbedo, elevation, waterfrac2. rMAE .61219 (SD .065445); adjR² .34256. RH same design rMAE .68698.

User's final all-160 **scaled** Tdev fit: intercept 1.2155; NDVI -1.9395; NDVI2 +1.6643; albedo -.4058; rootBareafrac -.3901; elevation -1.2134; rootwaterfrac -.5505. Use these for final equation, not averaged CV coefficients (fold scales differ). Scaling subscript optional but must be defined; scaled square ≠ square of scaled NDVI. Display equations take sentence punctuation.

Scripts: 00 helpers → 01 data/folds/final fit → 02_T/03_H workbenches. Workbenches call 06 logger and prompt/append; avoid unintended log entries. Internal target column is `response`. `compare_model_parameters()` refits validation sets only for diagnostics, never scoring; default averages, `by_fold=TRUE` individual differences. `compare_residual_sd()` uses the same training model on both sets.

`source("scripts/07_report_figures.R")` independently refits selected models; ignores current trial objects, preserves RNG/globals, saves ten numbered PNGs to `results/plots`, no PDF. Titles have no figure numbers; vocabulary validation/output/combined. Figures: 1 temperature comparison; 2 humidity comparison (both ±1 fold SD, not CIs); 3 observed/predicted with approximate 95% pointwise prediction intervals from matching training models; 4 validation residual/predicted + LOWESS; 5 all-fold training Q-Q; 6 Tdev and 7 DP residual/predictors; 8 per-fold validation-minus-training coefficients, black mean diamonds, zero agreement; 9 training/validation residual SD; 10 predictor correlations on all160. Supporting CSVs: `codex_lab/2026-12-04_model_search/report_figure_checks/`.

DP lower tail compressed (predictions rarely below ~-.4, observed ~-1.1); averages don't capture extremes. Adding linear NDVI slightly worsened validation rMAE despite higher training R². Stop chasing transformations. Isolated broad search REPORT.md found no breakthrough. `codex_lab/2026-12-04_model_search/repeated_cv_trial30/REPORT.md`: fixed trial30 beats trial21/raw in 20/20 new DP splits; mean rMAE .61438/.62467/.65238. Sensitivity only, not independent confirmation. User explicitly excludes this assistant-led check from report figures.

Windows PowerShell, cwd `C:\Users\terra\project_b`. R: `C:\Program Files\R\R-4.6.1\bin\Rscript.exe` (multiline here-string piped to `--vanilla -`). All Python MUST use `C:\Users\terra\AppData\Local\Python\pythoncore-3.14-64\python.exe`. No subagents unless requested.
