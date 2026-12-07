# Run from the project_b root:
# source("scripts/07_report_figures.R")
# Saves figure_01 through figure_10 as PNG files in results/plots.
# Recreates the selected specifications locally; existing trial objects are untouched.
local({
  make_report <- function() {
    if (!requireNamespace("rsample", quietly = TRUE)) stop("Install rsample first.")
    seed_existed <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
    if (seed_existed) saved_seed <- get(".Random.seed", envir = .GlobalEnv)
    on.exit({
      if (seed_existed) assign(".Random.seed", saved_seed, envir = .GlobalEnv)
      else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE))
        rm(".Random.seed", envir = .GlobalEnv)
    }, add = TRUE)

    # Supply the unqualified analysis()/assessment() calls used by model_fit().
    analysis <- rsample::analysis
    assessment <- rsample::assessment
    helpers <- new.env(parent = environment())
    sys.source("scripts/00_functions_B.R", envir = helpers)
    dat <- read.csv("data/Manhattan_UHI (1).csv", check.names = FALSE)
    dat$row_id <- seq_len(nrow(dat))
    dat$NDVI2 <- dat$NDVI^2
    dat$rootwaterfrac <- sqrt(dat$waterfrac)
    dat$rootBareafrac <- sqrt(dat$Bareafrac)
    dat$rootalbedo <- sqrt(dat$albedo)
    dat$waterfrac2 <- dat$waterfrac^2
    raw <- c("NDVI", "albedo", "Bareafrac", "Bheight", "elevation", "waterfrac")
    temperature <- c("NDVI", "NDVI2", "albedo", "rootBareafrac", "elevation", "rootwaterfrac")
    trial21 <- c("NDVI2", "rootalbedo", "Bareafrac", "elevation", "waterfrac2")
    trial30 <- c("NDVI2", "rootalbedo", "elevation", "waterfrac2")
    required <- unique(c("Tdiff", "Tdev", "RHdev", "DPdev", raw, temperature, trial21, trial30))
    stopifnot(all(required %in% names(dat)), all(is.finite(as.matrix(dat[, required]))))
    set.seed(54195)
    folds <- rsample::vfold_cv(dat, v = 5)
    specs <- list(Tdiff_raw = list("Tdiff", raw), Tdev_raw = list("Tdev", raw),
                  Tdiff_selected = list("Tdiff", temperature), Tdev_selected = list("Tdev", temperature),
                  RHdev_raw = list("RHdev", raw), DPdev_raw = list("DPdev", raw),
                  RHdev_trial21 = list("RHdev", trial21), DPdev_trial21 = list("DPdev", trial21),
                  RHdev_trial30 = list("RHdev", trial30), DPdev_trial30 = list("DPdev", trial30))
    fits <- lapply(specs, function(s) helpers$model_fit(folds, s[[1]], s[[2]]))
    stopifnot(abs(mean(fits$Tdev_selected$fit_results$relative_avg_abs_err) - 0.6223816883) < 1e-8,
              abs(mean(fits$DPdev_trial30$fit_results$relative_avg_abs_err) - 0.6121948868) < 1e-8)
    chosen <- list(Tdev = fits$Tdev_selected, DPdev = fits$DPdev_trial30)
    pooled <- lapply(names(chosen), function(response) {
      r <- chosen[[response]]
      d <- do.call(rbind, lapply(seq_len(nrow(folds)), function(i) {
        a <- assessment(folds$splits[[i]])
        stopifnot(isTRUE(all.equal(as.numeric(a[[response]]), as.numeric(r$assess[[i]]$response))))
        # Use the matching training model and training-scaled validation predictors.
        intervals <- stats::predict(r$models[[i]], newdata = r$assess[[i]],
                                    interval = "prediction", level = 0.95)
        stopifnot(all(is.finite(intervals)),
                  isTRUE(all.equal(as.numeric(intervals[, "fit"]), as.numeric(r$predictions[[i]]))))
        data.frame(a, fold = i, observed = a[[response]], predicted = as.numeric(r$predictions[[i]]),
                   prediction_lower = intervals[, "lwr"], prediction_upper = intervals[, "upr"])
      }))
      d$residual <- d$observed - d$predicted
      stopifnot(nrow(d) == nrow(dat), !anyDuplicated(d$row_id))
      d
    })
    names(pooled) <- names(chosen)

    # Match the user's existing cor(...model_data_frame[[1]]...) checks.
    predictor_sets <- list(Tdev = temperature, DPdev = trial30)
    correlations <- lapply(names(chosen), function(response) {
      cor(chosen[[response]]$model_data_frame[[1]][, predictor_sets[[response]], drop = FALSE])
    })
    names(correlations) <- names(chosen)

    # Every draw function produces exactly one complete multi-panel figure.
    headings <- new.env(parent = emptyenv())
    setup <- function(nr, nc, title, footer = "") {
      par(mfrow = c(nr, nc), mar = c(4.3, 4.6, 2.7, 1), oma = c(2.7, 0, 3, 0),
          cex = 0.9, mgp = c(2.7, 0.8, 0))
      headings$title <- title
      headings$footer <- footer
    }
    smooth_residual <- function(x, y, xlab, main) {
      plot(x, y, xlab = xlab, ylab = "Observed - predicted ",
           main = main, pch = 19, cex = 0.65)
      abline(h = 0, col = "red", lty = 2)
      lines(stats::lowess(x, y, f = 2/3, iter = 0), col = "blue", lwd = 2)
    }
    predictor_label <- function(p) switch(p, NDVI2 = "NDVI squared ",
      rootalbedo = "Square root of albedo ",
      rootBareafrac = "Square root of building fraction ",
      rootwaterfrac = "Square root of water fraction ",
      waterfrac2 = "Water fraction squared ", elevation = "Elevation (m)",
      NDVI = "NDVI ", albedo = "Albedo ")
    comparison <- function(keys, labels, title) {
      setup(1, 2, title, "Each point shows the rMAE of one fold; thick bar is the mean; whiskers show +/-1 σ across folds (not confidence intervals).")
      for (metric in c("relative_avg_abs_err", "adj_r_sq")) {
        vals <- lapply(keys, function(k) fits[[k]]$fit_results[[metric]])
        means <- vapply(vals, mean, numeric(1))
        spreads <- vapply(vals, sd, numeric(1))
        metric_label <- if (metric == "relative_avg_abs_err") "Validation rMAE " else "Training adjusted R-squared"
        plot(seq_along(keys), rep(NA_real_, length(keys)),
             ylim = range(unlist(vals), means - spreads, means + spreads),
             xlim = c(0.5, length(keys) + 0.5), xaxt = "n", xlab = "", ylab = metric_label,
             main = if (metric == "relative_avg_abs_err") "Validation prediction error" else "Training fit")
        axis(1, seq_along(keys), labels = labels, cex.axis = 0.75)
        for (j in seq_along(keys)) {
          lower <- means[j] - spreads[j]
          upper <- means[j] + spreads[j]
          segments(j, lower, j, upper, col = "grey35", lwd = 1.5)
          segments(j - 0.08, lower, j + 0.08, lower, col = "grey35", lwd = 1.5)
          segments(j - 0.08, upper, j + 0.08, upper, col = "grey35", lwd = 1.5)
          points(j + seq(-0.10, 0.10, length.out = length(vals[[j]])), vals[[j]], pch = 19,
                 col = if (grepl("Tdev|DPdev", keys[j])) "#0072B2" else "#D55E00")
          segments(j - 0.2, means[j], j + 0.2, means[j], lwd = 3)
        }
      }
    }
    drawings <- list(
      function() comparison(c("Tdiff_raw", "Tdev_raw", "Tdiff_selected", "Tdev_selected"),
        c("Tdiff\nRaw", "Tdev\nRaw", "Tdiff\nSelected", "Tdev\nSelected"), "Figure 1. Temperature model comparison"),
      function() comparison(c("RHdev_raw", "DPdev_raw", "RHdev_trial21", "DPdev_trial21", "RHdev_trial30", "DPdev_trial30"),
        c("RH\nRaw", "DP\nRaw", "RH\nTrial 21", "DP\nTrial 21", "RH\nTrial 30", "DP\nTrial 30"), "Figure 2. Humidity model comparison"),
      function() {
        setup(1, 2, "Figure 3. Observed versus validation predicted output", "Grey bars are approximate 95% prediction intervals from each training fold.")
        for (response in names(pooled)) {
          d <- pooled[[response]]
          limits <- range(d$observed, d$prediction_lower, d$prediction_upper)
          plot(d$observed, d$predicted, xlim = limits, ylim = limits, asp = 1,
               xlab = "Observed output ", ylab = "Validation predicted output ",
               main = response, type = "n")
          segments(d$observed, d$prediction_lower, d$observed, d$prediction_upper,
                   col = grDevices::adjustcolor("grey50", alpha.f = 0.3))
          abline(a = 0, b = 1, col = "red", lty = 2)
          points(d$observed, d$predicted, pch = 19, cex = 0.7)
        }
      },
      function() {
        setup(1, 2, "Figure 4. Validation residuals versus predicted output", "Red: zero residual; blue: LOWESS local mean.")
        for (response in names(pooled)) smooth_residual(pooled[[response]]$predicted,
          pooled[[response]]$residual, "Validation predicted output ", response)
      },
      function() {
        setup(2, 5, "Figure 5. Training residual Q-Q plots", "Top: Tdev; bottom: DPdev trial 30. Training folds overlap; these are descriptive normality checks.")
        par(mar = c(3.5, 3.5, 2.3, 0.7), cex.main = 0.9, cex.lab = 0.8, cex.axis = 0.8)
        for (response in names(chosen)) for (i in 1:5) {
          y <- residuals(chosen[[response]]$models[[i]])
          qqnorm(y, main = paste(response, "- fold", i), pch = 19, cex = 0.45,
                 xlab = "Normal quantile", ylab = "Residual ")
          qqline(y, col = "red", lty = 2)
        }
      },
      function() {
        setup(2, 3, "Figure 6. Tdev validation residuals versus predictors", "Predictors shown before scaling. Red: zero residual; blue: LOWESS local mean.")
        for (p in temperature) smooth_residual(pooled$Tdev[[p]], pooled$Tdev$residual, predictor_label(p), p)
      },
      function() {
        setup(2, 2, "Figure 7. DPdev trial 30 validation residuals versus predictors", "Predictors shown before scaling. Red: zero residual; blue: LOWESS local mean.")
        for (p in trial30) smooth_residual(pooled$DPdev[[p]], pooled$DPdev$residual, predictor_label(p), p)
      },
      function() {
        setup(1, 2, "Figure 8. Mean training versus validation coefficients", "Separate fits on each set, averaged over folds; training-based scaling for both. Descriptive comparisons.")
        par(mar = c(4.3, 8.5, 2.7, 1))
        for (response in names(chosen)) {
          d <- helpers$compare_model_parameters(chosen[[response]])
          y <- seq_len(nrow(d))
          plot(d$mean_training_estimate, y, xlim = range(d$mean_training_estimate, d$mean_validation_estimate),
               ylim = c(0.5, nrow(d) + 1), yaxt = "n", xlab = "Mean coefficient (scaled predictor units)",
               ylab = "", main = response, pch = 19, col = "#0072B2")
          axis(2, at = y, labels = d$term, las = 1, cex.axis = 0.8)
          segments(d$mean_training_estimate, y, d$mean_validation_estimate, y, col = "grey60")
          points(d$mean_validation_estimate, y, pch = 17, col = "#D55E00")
          abline(v = 0, lty = 3, col = "grey70")
          legend("top", legend = c("Training", "Validation"), col = c("#0072B2", "#D55E00"),
                 pch = c(19, 17), horiz = TRUE, bty = "n", cex = 0.75)
        }
      },
      function() {
        setup(1, 2, "Figure 9. Training versus validation residual SD")
        for (response in names(chosen)) {
          d <- helpers$compare_residual_sd(chosen[[response]])
          plot(d$fold, d$training_sd, ylim = range(d$training_sd, d$validation_sd),
               type = "b", pch = 19, col = "#0072B2", xaxt = "n", main = response,
               xlab = "Fold", ylab = "Residual SD ")
          axis(1, 1:5)
          lines(d$fold, d$validation_sd, type = "b", pch = 17, col = "#D55E00")
          legend("topright", legend = c("Training", "Validation"), col = c("#0072B2", "#D55E00"),
                 lty = 1, pch = c(19, 17), bty = "n", cex = 0.8)
        }
      },
      function() {
        setup(1, 2, "Figure 10. Predictor correlations in the selected models", "Training fold 1, matching the cor() checks. Pearson r: blue = negative; white = zero; red = positive.")
        par(mar = c(8, 8.5, 3, 1))
        palette <- grDevices::colorRampPalette(c("#2166AC", "white", "#B2182B"))(201)
        for (response in names(correlations)) {
          r <- correlations[[response]]
          n <- ncol(r)
          image(seq_len(n), seq_len(n), t(r[n:1, , drop = FALSE]),
                zlim = c(-1, 1), col = palette, axes = FALSE, xlab = "", ylab = "",
                xlim = c(0.5, n + 0.5), ylim = c(0.5, n + 0.5), asp = 1,
                main = response)
          axis(1, seq_len(n), colnames(r), las = 2, cex.axis = 0.8)
          axis(2, n:1, rownames(r), las = 1, cex.axis = 0.8)
          for (row in seq_len(n)) for (column in seq_len(n)) {
            text(column, n + 1 - row, sprintf("%.2f", r[row, column]),
                 col = if (abs(r[row, column]) > 0.6) "white" else "black", cex = 0.9)
          }
          box()
        }
      }
    )

    draw_figure <- function(draw) {
      draw()
      mtext(headings$title, side = 3, outer = TRUE, line = 1, font = 2, cex = 1.1)
      mtext(headings$footer, side = 1, outer = TRUE, line = 1, cex = 0.8)
    }
    output_dir <- "results/plots"
    checks_dir <- "codex_lab/2026-12-04_model_search/report_figure_checks"
    dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
    dir.create(checks_dir, recursive = TRUE, showWarnings = FALSE)
    names_out <- c("temperature_comparison", "humidity_comparison", "observed_vs_predicted",
      "residuals_vs_predicted", "training_qq", "Tdev_residuals_vs_predictors",
      "DPdev_residuals_vs_predictors", "coefficient_comparison", "residual_sd", "predictor_correlations")
    for (i in seq_along(drawings)) {
      png_path <- file.path(output_dir, sprintf("figure_%02d_%s.png", i, names_out[i]))
      grDevices::png(png_path, width = 2600, height = 1600, res = 200)
      tryCatch(draw_figure(drawings[[i]]), finally = dev.off())
    }

    # Keep supporting numerical checks in the separate experiment workspace.
    scores <- do.call(rbind, lapply(names(fits), function(k) data.frame(model = k, fits[[k]]$fit_results)))
    write.csv(scores, file.path(checks_dir, "fold_fit_metrics.csv"), row.names = FALSE)
    for (response in names(chosen)) {
      write.csv(correlations[[response]], file.path(checks_dir, paste0(response, "_predictor_correlations.csv")))
      write.csv(pooled[[response]], file.path(checks_dir, paste0(response, "_validation_observations.csv")), row.names = FALSE)
      write.csv(helpers$compare_model_parameters(chosen[[response]]),
                file.path(checks_dir, paste0(response, "_coefficient_comparison.csv")), row.names = FALSE)
      write.csv(helpers$compare_residual_sd(chosen[[response]]),
                file.path(checks_dir, paste0(response, "_residual_sd.csv")), row.names = FALSE)
    }
    writeLines(c(
      "Report figures, in order, generated with original five-fold seed 54195.",
      "Selected temperature specification: NDVI, NDVI2, albedo, rootBareafrac, elevation, rootwaterfrac.",
      "Selected humidity specification (trial 30): NDVI2, rootalbedo, elevation, waterfrac2.",
      "Raw means untransformed surface predictors; training-based scaling is still applied.",
      "Figures 1-2: five individual fold scores, means, and mean +/-1 SD whiskers across folds.",
      "Whiskers describe fold-to-fold variation, not confidence intervals; adjusted R2 is training fit.",
      "Figures 3-4 and 6-7: combined validation predictions, one per observation.",
      "Figure 3: approximate pointwise 95% prediction intervals from predict.lm(interval = 'prediction').",
      "Intervals use each observation's training-fold model and scaled validation predictors.",
      "Prediction intervals assume independent, normally distributed errors with constant variance and a correct mean model.",
      "They include residual variation and coefficient uncertainty conditional on the chosen formula; model selection uncertainty is excluded.",
      "Tdev and DPdev are dimensionless averages of standardized daily deviations.",
      "Figure 5: training residuals, all five folds per output; folds overlap.",
      "Figure 8: separate training and validation fits, with the same training-fold scaling.",
      "Figure 9: both residual sets use predictions from the training model.",
      "Figure 10: Pearson predictor correlations in training fold 1, matching existing cor() checks.",
      "Correlation is descriptive; high correlation can complicate interpretation of individual coefficients.",
      "These figures supplement the text and tables; captions should explain the findings."
    ), file.path(checks_dir, "figure_notes.txt"))

    # In RStudio, also add all ten figures to the Plots history in order.
    if (interactive()) {
      if (dev.cur() == 1L) dev.new(width = 13, height = 8)
      old_par <- par(no.readonly = TRUE)
      on.exit(par(old_par), add = TRUE)
      for (draw in drawings) draw_figure(draw)
    }
    message("Saved figures 1-10 as PNG files in: ", normalizePath(output_dir, winslash = "/"))
    invisible(normalizePath(output_dir, winslash = "/"))
  }
  make_report()
})
