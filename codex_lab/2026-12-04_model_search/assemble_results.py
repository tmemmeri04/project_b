"""Collect already completed searches, verify predictions and write a concise report."""
from common import *
import benchmark_ml as ml
from sklearn.tree import DecisionTreeRegressor
OUT=ROOT/'review'
frames=[]
for directory in ['ols_search','gam_benchmark','flexible_benchmarks']:
    for pair in ['temperature','humidity']:
        p=pd.read_csv(ROOT/directory/f'{pair}_outer_predictions.csv')
        frames.append(p)
all_predictions=pd.concat(frames,ignore_index=True)
for (family,response),p in all_predictions.groupby(['family','response']):
    assert len(p)==len(DATA) and p.row_id.nunique()==len(DATA),(family,response)
    assert np.isfinite(p[['prediction','observed','training_sd']].to_numpy()).all()
    assert (p.training_sd>0).all()
fold_scores,summary=score_predictions(all_predictions)
fold_scores.to_csv(OUT/'all_nested_fold_scores.csv',index=False)
summary.to_csv(OUT/'all_nested_summary.csv',index=False)
all_predictions.to_csv(OUT/'all_nested_predictions.csv',index=False)

# Performance of the final flexible candidate on the original selection folds.
original_records=[]
rows=np.arange(len(DATA));original=fold_vector('original_folds.csv')
for pair,responses in [('temperature',['Tdiff','Tdev']),('humidity',['RHdev','DPdev'])]:
    chosen=json.loads((ROOT/'flexible_benchmarks'/f'{pair}_final_candidate.json').read_text())
    ci=ml.CANDIDATES.index(chosen)
    for fold in sorted(set(original)):
        rr,_=ml.predict_candidate(ci,rows[original!=fold],rows[original==fold],responses,'flexible_original_selected',fold)
        original_records+=rr
of,osummary=score_predictions(original_records)
osummary.to_csv(OUT/'flexible_original_selected_summary.csv',index=False)
pd.DataFrame(original_records).to_csv(OUT/'flexible_original_selected_predictions.csv',index=False)

# A fixed deliberately unregularized tree illustrates why training R2 alone is easy to game.
outer=fold_vector('outer_folds.csv');tree_records=[]
for fold in sorted(set(outer)):
    tr=rows[outer!=fold];te=rows[outer==fold]
    for response in ['Tdiff','Tdev']:
        y=DATA[response].to_numpy()
        model=DecisionTreeRegressor(random_state=481,min_samples_leaf=1).fit(ml.raw[tr],y[tr])
        pred=model.predict(ml.raw[te]);fitted=model.predict(ml.raw[tr])
        train_r2=1-((y[tr]-fitted)**2).sum()/((y[tr]-y[tr].mean())**2).sum()
        for k,row in enumerate(te):
            tree_records.append(dict(family='overfit_demonstration',response=response,fold=int(fold),row_id=int(DATA.row_id.iloc[row]),
                observed=float(y[row]),prediction=float(pred[k]),training_sd=float(y[tr].std(ddof=1)),
                training_adj_R2=np.nan,training_R2=float(train_r2),baseline_median=float(np.median(y[tr])),n_parameters=np.nan))
tf,ts=score_predictions(tree_records);ts.to_csv(OUT/'overfit_demonstration_summary.csv',index=False)
pd.DataFrame(tree_records).to_csv(OUT/'overfit_demonstration_predictions.csv',index=False)

# Geographic block composition, denominators and predictor support.
geo=pd.read_csv(OUT/'spatial_latitude_folds.csv').set_index('row_id').loc[DATA.row_id,'fold'].to_numpy()
composition=[]
for fold in range(1,6):
    tr=DATA[geo!=fold];te=DATA[geo==fold]
    outside=((te[VARIABLES]<tr[VARIABLES].min())|(te[VARIABLES]>tr[VARIABLES].max())).any(axis=1)
    for response in ['Tdiff','Tdev']:
        composition.append(dict(fold=fold,response=response,n_assessment=len(te),latitude_min=te.lat.min(),latitude_max=te.lat.max(),
            training_sd=tr[response].std(ddof=1),assessment_sd=te[response].std(ddof=1),
            median_baseline_MAE=np.abs(te[response]-tr[response].median()).mean(),fraction_outside_any_training_predictor_range=outside.mean()))
pd.DataFrame(composition).to_csv(OUT/'spatial_block_composition.csv',index=False)

# Independent cross-language check of the saved finalist implementation.
rsummary=pd.read_csv(ROOT/'finalists/original_fold_summary.csv')
for pair,label in [('temperature','temperature_exploratory'),('humidity','humidity_exploratory')]:
    expected=pd.read_csv(ROOT/'ols_search'/f'{pair}_final_selected_original_summary.csv')
    for _,e in expected.iterrows():
        actual=rsummary[(rsummary.specification==label)&(rsummary.response==e.response)].iloc[0]
        assert abs(actual.mean_rMAE-e.mean_rMAE)<1e-10
        assert abs(actual.mean_training_adj_R2-e.mean_training_adj_R2)<1e-10

def md_table(frame,columns):
    header='| '+' | '.join(columns)+' |\n| '+' | '.join(['---']*len(columns))+' |\n'
    rows=[]
    for _,r in frame.iterrows():
        row=[]
        for c in columns:
            v=r[c]
            row.append(f'{v:.3f}' if isinstance(v,(float,np.floating)) and np.isfinite(v) else ('n/a' if pd.isna(v) else str(v)))
        rows.append('| '+' | '.join(row)+' |')
    return header+'\n'.join(rows)

temp_selected=pd.read_csv(ROOT/'ols_search/temperature_final_selected_original_summary.csv')
user=pd.read_csv(ROOT/'ols_search/temperature_user_snapshot_original_summary.csv')
humid_selected=pd.read_csv(ROOT/'ols_search/humidity_final_selected_original_summary.csv')
userdev=user[user.response=='Tdev'].iloc[0];newdev=temp_selected[temp_selected.response=='Tdev'].iloc[0]
reference=pd.read_csv(OUT/'reference_outer_summary.csv')
comparison=reference[reference.family.isin(['user_snapshot','final_formula_locked']) & reference.response.isin(['Tdiff','Tdev'])].copy()
comparison=pd.concat([comparison,summary[summary.response.isin(['Tdiff','Tdev']) & summary.family.isin(['nested_OLS_search','nested_GAM','nested_flexible_selector','nested_random_forest','nested_ridge'])]],ignore_index=True)
comparison=comparison[['family','response','mean_rMAE','sd_rMAE','mean_training_adj_R2']].sort_values(['response','mean_rMAE'])
primary_table=pd.concat([user.assign(model='Your saved model'),temp_selected.assign(model='OLS exploratory finalist')])[['model','response','mean_rMAE','sd_rMAE','mean_training_adj_R2']]
repeats=pd.read_csv(OUT/'repeated_split_summary.csv')
repeat_rows=[]
for response in ['Tdiff','Tdev']:
    for name in ['user_snapshot','final_formula_locked']:
        r=repeats[(repeats.response==response)&(repeats.family==name)]
        repeat_rows.append(dict(response=response,formula=name,mean_across_repeats=r.mean_rMAE.mean(),SD_across_repeats=r.mean_rMAE.std(ddof=1),minimum=r.mean_rMAE.min(),maximum=r.mean_rMAE.max()))
repeat_table=pd.DataFrame(repeat_rows)
repeat_table.to_csv(OUT/'repeated_split_aggregate.csv',index=False)
spatial=pd.read_csv(OUT/'spatial_summary.csv')
olscount=0
for pair in ['temperature','humidity']:
    olscount+=sum(s['evaluated'] for s in json.loads((ROOT/'ols_search'/f'{pair}_selected_outer.json').read_text()))
    olscount+=json.loads((ROOT/'ols_search'/f'{pair}_final_model.json').read_text())['evaluated']
temp_features=json.loads((ROOT/'ols_search/temperature_final_model.json').read_text())['features']
humid_features=json.loads((ROOT/'ols_search/humidity_final_model.json').read_text())['features']
tree_tdev=ts[ts.response=='Tdev'].iloc[0]

report=f'''# Broad model exploration: what held up

## Main finding

Your saved temperature model was already close to the best simple regression found. The small OLS candidate worth keeping is to replace `Bareafrac` with `sqrt(Bareafrac)`, retain both NDVI and NDVI squared, and keep building height omitted. It improved the original-fold Tdev rMAE from **{userdev.mean_rMAE:.4f} to {newdev.mean_rMAE:.4f}** and mean training adjusted R-squared from **{userdev.mean_training_adj_R2:.4f} to {newdev.mean_training_adj_R2:.4f}**. That is a **{100*(1-newdev.MAE/userdev.MAE):.2f}% reduction in absolute MAE**, not a breakthrough.

The broad search did not produce a dependable tiny prediction error or a huge predictive R-squared. More extensive selection was less stable than a fixed simple model. Keeping your existing formula is a reasonable practical default; the square-root bare-fraction version is an exploratory alternative.

## Preservation and scope

Everything is inside this directory. Original scripts, results, data and the RStudio workspace were not edited. `snapshot/` contains the starting inputs; `original_manifest.json` records their hashes. Open `Experiment.Rproj` for a separate RStudio project. `run_finalists.R` reproduces the useful OLS comparisons without touching your original work.

The assignment rules were read from the copied project PDF, especially page 4 (extracted in `assignment.txt`). Only the six surface characteristics were used as predictors. Responses stayed unchanged. Shared predictor designs were used for the two temperature responses, and for RH/dewpoint. All rows were retained. Coordinates were used only to define a geographic assessment split, never to predict the response.

## Original-fold comparisons: useful for selection, optimistic for confirmation

These use your original seed 54195. The search looked at these folds, so winning scores are **exploratory**. SD is variation across five folds, not a standard error or confidence interval.

{md_table(primary_table,['model','response','mean_rMAE','sd_rMAE','mean_training_adj_R2'])}

Temperature OLS finalist: `{', '.join(temp_features)}`.

In R, create `NDVI2 = NDVI^2`, `sqrt_Bareafrac = sqrt(Bareafrac)` and `sqrt_waterfrac = sqrt(waterfrac)` before generating folds. Retain both NDVI and NDVI2. The resulting model has six non-intercept terms from five underlying surface characteristics.

Coefficient comparisons are in `finalists/parameter_comparisons.csv`. Their maximum is an auxiliary diagnostic: nonlinear terms and correlated predictors change coefficient scales, so that maximum was not used to select models.

## What happened on outer assessment folds

Five outer folds were frozen with seed 20261204. For each outer training set, transformations/subsets/hyperparameters were selected using four inner folds, then locked before predicting outer assessment rows. This tests the **selection procedure**, not just a fixed formula. Inner objectives used the average rMAE across the two responses, preserving a shared predictor design.

{md_table(comparison,['family','response','mean_rMAE','sd_rMAE','mean_training_adj_R2'])}

`user_snapshot` is a fixed operational reference. `final_formula_locked` applies the formula selected on all original-fold observations, so its outer-fold result is a sensitivity check and is **not independent confirmation**. `nested_OLS_search`, `nested_GAM` and `nested_flexible_selector` include selection inside the inner folds. Individual benchmark family rows tune within that family; comparing their outer results introduces another model-family selection step.

Blank/n/a adjusted R-squared values for ML models are deliberate: an ordinary OLS adjusted R-squared is not assigned to forests, kernels or median regression. GAM values use mgcv's adjusted R-squared and effective degrees of freedom. Full absolute MAE, RMSE, median-baseline improvement and pooled held-out R-squared are in `review/all_nested_summary.csv`.

The OLS search chose different transformations in different outer training sets (`ols_search/temperature_selected_outer.json`). This instability, and its lack of improvement over the fixed reference, argues against adopting complicated transformations merely because they win the original folds.

## Repeat-split and geographic sensitivity

Six additional random five-fold splits of the locked OLS formulas gave:

{md_table(repeat_table,['response','formula','mean_across_repeats','SD_across_repeats','minimum','maximum'])}

These repeats reuse the same observations and are sensitivity checks, not independent tests.

A stricter north-to-south latitude-block test reran the complete OLS selection inside each outer training set:

{md_table(spatial,['response','mean_rMAE','sd_rMAE','MAE_reduction_vs_median_pct'])}

Negative baseline improvement means worse than predicting the training median. This is a warning about transfer to withheld geographic bands under this split; it does not establish a universal error floor. All blocks had 32 assessment observations. Latitude ranges, response SDs, baseline errors and predictor-range extrapolation are in `review/spatial_block_composition.csv`. Random splits mainly test interpolation among the sampled street segments.

## Humidity task

Using deviation responses, dewpoint generally predicts better than relative humidity under the same predictor design. The exploratory shared OLS design is `{', '.join(humid_features)}`:

{md_table(humid_selected,['response','mean_rMAE','sd_rMAE','mean_training_adj_R2'])}

This is a candidate for the project's humidity comparison, not a reason to claim dewpoint is almost perfectly explained. Nested humidity results and flexible benchmarks are included in the full summary. The OLS nested procedure achieved rMAE about 0.614 for DPdev versus 0.737 for RHdev; one benchmark family, extra trees, was about 0.608 for DPdev. Choosing a family after inspecting those scores adds selection optimism.

## Why I did not manufacture a huge R-squared

An unpruned decision tree achieves training R-squared **1.000** on each training fold, yet its Tdev outer rMAE is **{tree_tdev.mean_rMAE:.3f}**. That is a concrete example of perfect memorization failing to deliver good held-out prediction. The useful goal is lower validation error with a stable, explainable model, rather than a flattering training statistic.

## What was tried and how to reproduce

- **OLS:** {olscount:,} distinct formula evaluations across the main nested and final searches, each evaluated over multiple folds and both responses. Grouped roots, squares, cubics, logs, inverse hyperbolic sine, omitted predictors, water-presence representations and up to two hierarchical interactions; maximum 12 coefficients including intercept.
- **Additive smooths:** 21 configurations of low-rank mgcv models, fitted by REML with shrinkage and inner selection of formula/gamma.
- **Flexible benchmarks:** 74 configurations covering ridge, median regression, Huber regression, support-vector regression, kernel ridge, random forests, extra trees and boosting. Scaling and spline knots were estimated on training rows only.
- **Checks:** complete row coverage, finite predictions, positive training SDs, paired fold maps, no response predictors, no row deletion, geographic sensitivity, and independent Python-versus-R agreement of finalist summary metrics.

Run the useful R comparison: open `Experiment.Rproj`, then `source("run_finalists.R")`. Outputs are in `finalists/`; the held-out prediction figure is `finalists/held_out_predictions.png`. This uses base R plus dplyr/readr/rsample already in your workflow.

Advanced reproduction from the original project root uses the exact Python interpreter specified in your AGENTS instructions, with `search_ols.py --pair temperature`, `search_ols.py --pair humidity`, `benchmark_ml.py --pair temperature`, `benchmark_ml.py --pair humidity`, `review_and_sensitivity.py`, and `assemble_results.py`. `gam_benchmark.R` runs the GAM comparison. Local extra Python packages are under `vendor/`; your global Python environment was not modified. The scripts read/write only this experiment folder.

## Practical next step

Keep your current temperature model unless the small square-root bare-fraction change is substantively useful to explain. Prefer Tdev over Tdiff on the normalized comparisons, with the caveat that the two are closely related (correlation about 0.978), not independent confirmations. For the next assignment step, the shared humidity model supports choosing DPdev over RHdev. Further large gains would need evidence of additional useful structure or better predictors; this search did not demonstrate that more transformations alone supply those gains.
'''
(ROOT/'REPORT.md').write_text(report,encoding='utf-8')
(ROOT/'RUN_LOG.md').write_text(f'''# Experiment log

1. Copied the starting data, scripts and trial notes. Recorded hashes before experimentation. Created a separate RStudio project.
2. Read the assignment. Locked original, nested and repeated fold maps before the broad search. Wrote `SEARCH_PROTOCOL.md`.
3. Ran a shared-design OLS search for Tdiff/Tdev and RHdev/DPdev: {olscount:,} distinct candidate evaluations across nested/final searches. Useful temperature result: square-root building-area fraction; no big reliable gain.
4. Benchmarked 21 GAM configurations and 74 flexible configurations with inner-fold selection. Neither a large original-fold training fit nor a complicated learner guaranteed lower outer error.
5. Ran repeat-split and geographic tests. Geographic block transfer was substantially harder than random interpolation.
6. Reproduced OLS finalists independently in R; checked metrics against Python to 1e-10. Saved the compact report, runnable R script and full numeric evidence.
7. Preservation verification is recorded in `preservation_check.json`. No candidate or fake thought was appended to your original trial notebook.

Read `REPORT.md` for decisions. The CSV leaderboards are available for audit; you do not need to inspect every trial.
''',encoding='utf-8')
print('Assembled all results; cross-language finalist metrics and row coverage passed.')
print(comparison.to_string(index=False))
