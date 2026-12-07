#plot shit

plot_predictors <- c(
  "NDVI2", "albedo", "Bareafrac",
  "Bheight", "elevation", "rootwaterfrac"
)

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

fold <- 5

plot_predictors <- c(
  "NDVI2", "albedo", "Bareafrac",
  "Bheight", "elevation", "rootwaterfrac"
)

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
  }
}

par(old_par)