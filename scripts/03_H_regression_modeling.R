#this is where the model fitting will be called and predictors can be changes etc.
#this file is like a workbench for using the functions
#also all diagnostic checking can happen here as well probably

#here you choose which predictors to include in the models
H_predictors <- c(
  "NDVI2", "rootalbedo", "elevation", "waterfrac2"
)

#this is the model being fit
RHdev_results <- model_fit(H_folds, "RHdev", H_predictors)
DPdev_results <- model_fit(H_folds, "DPdev", H_predictors)

# Compare mean training and validation coefficients across folds (method 1).
RHdev_parameter_comparison <- compare_model_parameters(RHdev_results)
DPdev_parameter_comparison <- compare_model_parameters(DPdev_results)

# Compare residuals from the training model on both sets (method 2).
RHdev_residual_comparison <- compare_residual_sd(RHdev_results)
DPdev_residual_comparison <- compare_residual_sd(DPdev_results)

print(RHdev_parameter_comparison)
print(DPdev_parameter_comparison)
print(RHdev_residual_comparison)
print(DPdev_residual_comparison)

#table which summarized average adj R^2 and mean average abs error in residuals
H_fit_summary <- data.frame(
  RH_mean_relative_avg_abs_err = mean(RHdev_results$fit_results$relative_avg_abs_err),
  RH_sd_relative_avg_abs_err = sd(RHdev_results$fit_results$relative_avg_abs_err),
  RH_mean_adj_r_sq = mean(RHdev_results$fit_results$adj_r_sq),
  RH_sd_adj_r_sq = sd(RHdev_results$fit_results$adj_r_sq),
  
  DP_mean_relative_avg_abs_err = mean(DPdev_results$fit_results$relative_avg_abs_err),
  DP_sd_relative_avg_abs_err = sd(DPdev_results$fit_results$relative_avg_abs_err),
  DP_mean_adj_r_sq = mean(DPdev_results$fit_results$adj_r_sq),
  DP_sd_adj_r_sq = sd(DPdev_results$fit_results$adj_r_sq)
) |> tidyr::pivot_longer(
  cols = everything(),
  names_to = c(".value", "metric"),
  names_pattern = "^(RH|DP)_(.*)$"
) |> tibble::column_to_rownames("metric")

#plot residuals vs fitted and qq residuals
plot_diagnostics(RHdev_results, "RHdev")
plot_diagnostics(DPdev_results, "DPdev")

#check cross correlations
cor(RHdev_results$model_data_frame[[1]][,H_predictors])
cor(DPdev_results$model_data_frame[[1]][,H_predictors])

# Attach the matching predictor values and show fit summary
RHdev_residual_check <- inspect_residuals(RHdev_results, H_predictors) |> print()
DPdev_residual_check <- inspect_residuals(DPdev_results, H_predictors)|> print()
H_fit_summary

H_avg_coefficients <- sapply(
  list(RH = RHdev_results, DP = DPdev_results),
  function(results) {
    rowMeans(sapply(results$models, coef))
  }
) |>
  as.data.frame() |>
  tibble::rownames_to_column("predictor")

print(H_avg_coefficients)


source("scripts/06_trial_notes.R")
record_trial(RHdev = RHdev_results, DPdev = DPdev_results)