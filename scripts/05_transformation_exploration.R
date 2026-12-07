# Bounded predictor-transformation comparison; the active workbench is unchanged.
# Run from the project root. Responses are never transformed.
local({
  source("scripts/00_functions_B.R", local = TRUE)
  source("scripts/01_dataset_creation.R", local = TRUE)

  output_dir <- "tmp/transformation_exploration"
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  original_folds <- T_folds

  # Fixed transformations: no parameters are learned from assessment outcomes.
  T_UHI_predictor_frame <- T_UHI_predictor_frame |>
    mutate(
      sqrt_Bheight = sqrt(Bheight),
      log1p_Bheight = log1p(Bheight),
      log1p_elevation = log1p(elevation),
      sqrt_waterfrac = sqrt(waterfrac),
      waterfrac2 = waterfrac^2,
      sqrt_Bareafrac = sqrt(Bareafrac),
      Bareafrac2 = Bareafrac^2
    )
  stopifnot(all(is.finite(as.matrix(T_UHI_predictor_frame))))

  set.seed(54195)
  T_folds <- vfold_cv(T_UHI_predictor_frame, v = 5)
  for (i in seq_len(nrow(T_folds))) {
    old_assessment <- assessment(original_folds$splits[[i]])
    new_assessment <- assessment(T_folds$splits[[i]])
    stopifnot(identical(old_assessment, new_assessment[, names(old_assessment)]))
  }

  original <- c("NDVI", "albedo", "Bareafrac", "Bheight", "elevation", "waterfrac")
  reference <- c("NDVI2", "albedo", "Bareafrac", "Bheight", "elevation", "waterfrac")
  replace_reference <- function(old, new) {
    predictors <- reference
    predictors[predictors == old] <- new
    predictors
  }

  # Twelve initial specifications, with all six underlying predictors retained.
  # Two focused follow-ups combine NDVI curvature with water or height changes.
  # These follow-ups were selected after inspecting the first twelve CV results.
  candidates <- list(
    original_six = original,
    NDVI2_reference = reference,
    NDVI_linear_plus_square = c(original, "NDVI2"),
    saved_albedo_quadratic = c(reference, "albedo2"),
    albedo_square_only = replace_reference("albedo", "albedo2"),
    sqrt_height = replace_reference("Bheight", "sqrt_Bheight"),
    log1p_height = replace_reference("Bheight", "log1p_Bheight"),
    log1p_elevation = replace_reference("elevation", "log1p_elevation"),
    sqrt_water = replace_reference("waterfrac", "sqrt_waterfrac"),
    water_square = replace_reference("waterfrac", "waterfrac2"),
    sqrt_bare = replace_reference("Bareafrac", "sqrt_Bareafrac"),
    bare_square = replace_reference("Bareafrac", "Bareafrac2"),
    NDVI_quadratic_sqrt_water = c(replace_reference("waterfrac", "sqrt_waterfrac"), "NDVI"),
    NDVI_quadratic_log_height = c(replace_reference("Bheight", "log1p_Bheight"), "NDVI")
  )

  baseline_rows <- list()
  score_rows <- list()
  fitted_results <- list()
  for (response in c("Tdiff", "Tdev")) {
    baseline_folds <- lapply(seq_len(nrow(T_folds)), function(i) {
      training_y <- analysis(T_folds$splits[[i]])[[response]]
      validation_y <- assessment(T_folds$splits[[i]])[[response]]
      baseline_mae <- mean(abs(validation_y - median(training_y)))
      data.frame(
        response = response,
        fold = i,
        baseline_MAE = baseline_mae,
        baseline_relative_MAE = baseline_mae / sd(training_y)
      )
    })
    baseline <- do.call(rbind, baseline_folds)
    baseline_rows[[response]] <- baseline

    for (candidate in names(candidates)) {
      predictors <- candidates[[candidate]]
      results <- model_fit(T_folds, response, predictors)
      stopifnot(all(vapply(results$models, function(model) {
        all(is.finite(coef(model)))
      }, logical(1))))
      residual_comparison <- compare_residual_sd(results)
      folds <- results$fit_results
      folds$response <- response
      folds$candidate <- candidate
      folds$n_predictors <- length(predictors)
      folds$baseline_MAE <- baseline$baseline_MAE
      folds$baseline_relative_MAE <- baseline$baseline_relative_MAE
      folds$residual_sd_ratio <- residual_comparison$sd_ratio
      folds$validation_mean_residual <- residual_comparison$validation_mean_residual
      folds$validation_RMSE <- vapply(seq_along(results$models), function(i) {
        sqrt(mean((results$assess[[i]]$response - results$predictions[[i]])^2))
      }, numeric(1))
      score_rows[[paste(response, candidate, sep = ":")]] <- folds
      fitted_results[[paste(response, candidate, sep = ":")]] <- results
    }
  }

  fold_scores <- do.call(rbind, score_rows)
  baseline_scores <- do.call(rbind, baseline_rows)
  summary_rows <- lapply(score_rows, function(scores) {
    data.frame(
      response = scores$response[1],
      candidate = scores$candidate[1],
      n_predictors = scores$n_predictors[1],
      training_adjusted_R2 = mean(scores$adj_r_sq),
      validation_MAE = mean(scores$avg_abs_err),
      validation_relative_MAE = mean(scores$relative_avg_abs_err),
      relative_MAE_fold_SD = sd(scores$relative_avg_abs_err),
      validation_RMSE = sqrt(mean(scores$validation_RMSE^2)),
      mean_residual_sd_ratio = mean(scores$residual_sd_ratio),
      MAE_reduction_vs_median_pct = 100 *
        (1 - mean(scores$avg_abs_err) / mean(scores$baseline_MAE))
    )
  })
  summaries <- do.call(rbind, summary_rows)
  summaries <- summaries[order(summaries$response, summaries$validation_relative_MAE), ]
  rownames(summaries) <- NULL

  # Paired fold changes relative to the user's NDVI-squared six-predictor model.
  paired_changes <- do.call(rbind, lapply(score_rows, function(scores) {
    reference_scores <- score_rows[[paste(scores$response[1], "NDVI2_reference", sep = ":")]]
    changes <- scores$relative_avg_abs_err - reference_scores$relative_avg_abs_err
    data.frame(
      response = scores$response[1],
      candidate = scores$candidate[1],
      fold = scores$fold,
      relative_MAE_change = changes,
      adjusted_R2_change = scores$adj_r_sq - reference_scores$adj_r_sq
    )
  }))

  specifications <- data.frame(
    candidate = names(candidates),
    predictors = vapply(candidates, paste, character(1), collapse = ", ")
  )
  parameter_comparisons <- do.call(rbind, lapply(names(fitted_results), function(key) {
    labels <- strsplit(key, ":", fixed = TRUE)[[1]]
    data.frame(response = labels[1], candidate = labels[2],
               compare_model_parameters(fitted_results[[key]]), row.names = NULL)
  }))
  write.csv(summaries, file.path(output_dir, "summary.csv"), row.names = FALSE)
  write.csv(fold_scores, file.path(output_dir, "fold_scores.csv"), row.names = FALSE)
  write.csv(paired_changes, file.path(output_dir, "paired_changes.csv"), row.names = FALSE)
  write.csv(baseline_scores, file.path(output_dir, "median_baseline.csv"), row.names = FALSE)
  write.csv(specifications, file.path(output_dir, "specifications.csv"), row.names = FALSE)
  write.csv(parameter_comparisons, file.path(output_dir, "parameter_comparisons.csv"), row.names = FALSE)
  saveRDS(list(candidates = candidates, fitted_results = fitted_results,
               summaries = summaries, fold_scores = fold_scores),
          file.path(output_dir, "exploration.rds"))

  print(summaries, row.names = FALSE, digits = 5)
  cat("\nDescriptive model-selection results on the existing folds; not a final independent test.\n")
  cat("Output:", output_dir, "\n")
})
