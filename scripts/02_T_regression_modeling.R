#this is where the model fitting will be called and predictors can be changes etc.
#this file is like a workbench for using the functions
#also all diagnostic checking can happen here as well probably

#here you choose which predictors to include in the models
T_predictors <- c( "NDVI", "NDVI2", "albedo", "rootBareafrac",
             "elevation", "rootwaterfrac")

#this is the model being fit
Tdiff_results <- model_fit(T_folds, "Tdiff", T_predictors)
Tdev_results <- model_fit(T_folds, "Tdev", T_predictors)

# Compare mean training and validation coefficients across folds (method 1).
Tdiff_parameter_comparison <- compare_model_parameters(Tdiff_results)
Tdev_parameter_comparison <- compare_model_parameters(Tdev_results)

# Compare residuals from the training model on both sets (method 2).
Tdiff_residual_comparison <- compare_residual_sd(Tdiff_results)
Tdev_residual_comparison <- compare_residual_sd(Tdev_results)

print(Tdiff_parameter_comparison)
print(Tdev_parameter_comparison)
print(Tdiff_residual_comparison)
print(Tdev_residual_comparison)

#table which summarized average adj R^2 and mean average abs error in residuals
T_fit_summary <- data.frame(
  diff_mean_relative_avg_abs_err = mean(Tdiff_results$fit_results$relative_avg_abs_err),
  diff_sd_relative_avg_abs_err = sd(Tdiff_results$fit_results$relative_avg_abs_err),
  diff_mean_adj_r_sq = mean(Tdiff_results$fit_results$adj_r_sq),
  diff_sd_adj_r_sq = sd(Tdiff_results$fit_results$adj_r_sq),
  
  dev_mean_relative_avg_abs_err = mean(Tdev_results$fit_results$relative_avg_abs_err),
  dev_sd_relative_avg_abs_err = sd(Tdev_results$fit_results$relative_avg_abs_err),
  dev_mean_adj_r_sq = mean(Tdev_results$fit_results$adj_r_sq),
  dev_sd_adj_r_sq = sd(Tdev_results$fit_results$adj_r_sq)
) |> tidyr::pivot_longer(
  cols = everything(),
  names_to = c(".value", "metric"),
  names_pattern = "^(diff|dev)_(.*)$"
) |> tibble::column_to_rownames("metric")

#plot residuals vs fitted and qq residuals
plot_diagnostics(Tdiff_results, "Tdiff")
plot_diagnostics(Tdev_results, "Tdev")

#check cross correlations
cor(Tdiff_results$model_data_frame[[1]][,T_predictors])
cor(Tdev_results$model_data_frame[[1]][,T_predictors])

# Attach the matching predictor values and show fit summary
Tdiff_residual_check <- inspect_residuals(Tdiff_results, T_predictors) |> print()
Tdev_residual_check <- inspect_residuals(Tdev_results, T_predictors)|> print()
T_fit_summary

avg_T_coefficients <- sapply(
  list(diff = Tdiff_results, dev = Tdev_results),
  function(results) {
    rowMeans(sapply(results$models, coef))
  }
) |>
  as.data.frame() |>
  tibble::rownames_to_column("predictor")

print(avg_coefficients)


source("scripts/06_trial_notes.R")
record_trial(Tdiff = Tdiff_results, Tdev = Tdev_results)


