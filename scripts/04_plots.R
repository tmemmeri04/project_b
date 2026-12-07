#plot shit

plot_predictors <- T_predictors
H_plot_predictors <- H_predictors

old_par <- par(mfrow = c(2, 3))

for (response in c("Tdiff", "Tdev")) {
  for (predictor in plot_predictors) {
    plot(
      T_UHI_predictor_frame[[predictor]],
      T_UHI_predictor_frame[[response]],
      xlab = predictor,
      ylab = response,
      main = paste(response, "vs", predictor),
      pch = 19
    )
  }
}

par(old_par)

# Compare humidity responses against the humidity predictors.
H_plot_predictors <- H_predictors

old_par <- par(mfrow = c(2, 3))

for (response in c("RHdev", "DPdev")) {
  for (predictor in H_plot_predictors) {
    plot(
      H_UHI_predictor_frame[[predictor]],
      H_UHI_predictor_frame[[response]],
      xlab = predictor,
      ylab = response,
      main = paste(response, "vs", predictor),
      pch = 19
    )
  }
}

par(old_par)

# TRUE: pool held-out residuals from all folds. FALSE: show training fold below.
combine_folds <- TRUE

if (combine_folds) {
  Tdiff_pooled_residuals <- plot_pooled_residuals(
    Tdiff_results, T_folds, plot_predictors, "Tdiff"
  )
  Tdev_pooled_residuals <- plot_pooled_residuals(
    Tdev_results, T_folds, plot_predictors, "Tdev"
  )
  RHdev_pooled_residuals <- plot_pooled_residuals(
    RHdev_results, H_folds, H_plot_predictors, "RHdev"
  )
  DPdev_pooled_residuals <- plot_pooled_residuals(
    DPdev_results, H_folds, H_plot_predictors, "DPdev"
  )
} else {

fold <- 3


plot_results <- list(
  Tdiff = Tdiff_results,
  Tdev = Tdev_results
)

fold_data <- rsample::analysis(T_folds$splits[[fold]])

old_par <- par(mfrow = c(2, 3))

for (response in names(plot_results)) {
  model_residuals <- residuals(plot_results[[response]]$models[[fold]])
  
  for (predictor in plot_predictors) {
    plot(
      fold_data[[predictor]],
      model_residuals,
      xlab = predictor,
      ylab = "Residual",
      main = paste(response, "- fold", fold, "-", predictor),
      pch = 19
    )
    abline(h = 0, col = "red", lty = 2)
    # Smooth the local average residual; this is a visual guide, not a new model.
    lines(
      stats::lowess(fold_data[[predictor]], model_residuals, f = 2/3, iter = 0),
      col = "blue", lwd = 2
    )
  }
}

par(old_par)

# Compare humidity training residuals against predictors for the same fold.
H_plot_results <- list(
  RHdev = RHdev_results,
  DPdev = DPdev_results
)

H_fold_data <- rsample::analysis(H_folds$splits[[fold]])

old_par <- par(mfrow = c(2, 3))

for (response in names(H_plot_results)) {
  model_residuals <- residuals(H_plot_results[[response]]$models[[fold]])

  for (predictor in H_plot_predictors) {
    plot(
      H_fold_data[[predictor]],
      model_residuals,
      xlab = predictor,
      ylab = "Residual",
      main = paste(response, "- fold", fold, "-", predictor),
      pch = 19
    )
    abline(h = 0, col = "red", lty = 2)
    # Smooth the local average residual; this is a visual guide, not a new model.
    lines(
      stats::lowess(H_fold_data[[predictor]], model_residuals, f = 2/3, iter = 0),
      col = "blue", lwd = 2
    )
  }
}

par(old_par)
}
