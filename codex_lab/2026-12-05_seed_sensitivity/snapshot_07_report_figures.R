# Run from the project_b root:
# source("scripts/07_report_figures.R")
# Saves figure_01 through figure_11 as PNG files in results/plots.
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

    pooled_trial21 <- do.call(rbind, lapply(seq_len(nrow(folds)), function(i) {
      a <- assessment(folds$splits[[i]])
      stopifnot(isTRUE(all.equal(as.numeric(a$DPdev),
                                as.numeric(fits$DPdev_trial21$assess[[i]]$response))))
      data.frame(a, residual = a$DPdev - as.numeric(fits$DPdev_trial21$predictions[[i]]))
    }))
    stopifnot(nrow(pooled_trial21) == nrow(dat), !anyDuplicated(pooled_trial21$row_id))

    # Describe relationships among selected transformed predictors using all rows.
    predictor_sets <- list(Tdev = temperature, DPdev = trial30)
    correlations <- lapply(names(chosen), function(response) {
      cor(dat[, predictor_sets[[response]], drop = FALSE])
    })
    names(correlations) <- names(chosen)

    # Every draw function produces exactly one complete multi-panel figure.
    headings <- new.env(parent = emptyenv())
    setup <- function(nr, nc, title) {
      par(mfrow = c(nr, nc), mar = c(4.3, 4.6, 2.7, 1), oma = c(0.3, 0, 3, 0),
          cex = 1, cex.lab = 1.15, cex.axis = 1.1, mgp = c(2.7, 0.8, 0))
      headings$title <- title
    }
    smooth_residual <- function(x, y, xlab, main) {
      plot(x, y, xlab = paste(strwrap(xlab, width = 32), collapse = "\n"), ylab = "Observed - predicted",
           main = main, pch = 19, cex = 0.65)
      abline(h = 0, col = "red", lty = 2)
      lines(stats::lowess(x, y, f = 2/3, iter = 0), col = "blue", lwd = 2)
    }
    predictor_label <- function(p) switch(p, NDVI2 = "NDVI squared",
      rootalbedo = "Square root of albedo",
      rootBareafrac = "Square root of building fraction",
      rootwaterfrac = "Square root of water fraction",
      waterfrac2 = "Water fraction squared", elevation = "Elevation (m)",
      NDVI = "NDVI", albedo = "Albedo", Bareafrac = "Building fraction")
    comparison <- function(keys, labels, title) {
      setup(2, 1, title)
      par(mar = c(6.1, 4.6, 2.7, 1))
      for (metric in c("relative_avg_abs_err", "adj_r_sq")) {
        vals <- lapply(keys, function(k) fits[[k]]$fit_results[[metric]])
        means <- vapply(vals, mean, numeric(1))
        spreads <- vapply(vals, sd, numeric(1))
        metric_label <- if (metric == "relative_avg_abs_err") "Validation RMAE" else "Training adjusted R-squared"
        plot(seq_along(keys), rep(NA_real_, length(keys)),
             ylim = range(unlist(vals), means - spreads, means + spreads),
             xlim = c(0.5, length(keys) + 0.5), xaxt = "n", xlab = "", ylab = metric_label,
             main = if (metric == "relative_avg_abs_err") "Validation prediction error" else "Training fit")
        axis(1, seq_along(keys), labels = FALSE)
        for (j in seq_along(labels)) {
          label_lines <- strsplit(labels[j], "\n", fixed = TRUE)[[1]]
          for (k in seq_along(label_lines))
            mtext(label_lines[k], side = 1, at = j, line = 1.5 + (k - 1) * 1.2, cex = 1.1)
        }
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
        c("Tdiff\nRaw", "Tdev\nRaw", "Tdiff\nSelected", "Tdev\nSelected"), "Temperature model comparison"),
      function() comparison(c("RHdev_raw", "DPdev_raw", "RHdev_trial21", "DPdev_trial21", "RHdev_trial30", "DPdev_trial30"),
        c("RH\nRaw", "DP\nRaw", "RH\n5\npredictors", "DP\n5\npredictors", "RH\n4\npredictors", "DP\n4\npredictors"), "Humidity model comparison"),
      function() {
        setup(2, 1, "Observed versus validation predicted output")
        par(cex.lab = 1.25)
        for (response in names(pooled)) {
          d <- pooled[[response]]
          limits <- range(d$observed, d$prediction_lower, d$prediction_upper)
          plot(d$observed, d$predicted, xlim = limits, ylim = limits, asp = 1,
               xlab = "Observed output", ylab = "Validation predicted output",
               main = response, type = "n")
          segments(d$observed, d$prediction_lower, d$observed, d$prediction_upper,
                   col = grDevices::adjustcolor("grey50", alpha.f = 0.3))
          abline(a = 0, b = 1, col = "red", lty = 2)
          points(d$observed, d$predicted, pch = 19, cex = 0.7)
        }
      },
      function() {
        setup(2, 1, "Validation residuals versus predicted output")
        for (response in names(pooled)) smooth_residual(pooled[[response]]$predicted,
          pooled[[response]]$residual, "Validation predicted output", response)
      },
      function() {
        setup(5, 2, "Training residual Q-Q plots")
        par(mar = c(3.5, 3.5, 2.3, 0.7), cex.main = 0.9, cex.lab = 1.0, cex.axis = 1.0)
        for (i in 1:5) for (response in names(chosen)) {
          y <- residuals(chosen[[response]]$models[[i]])
          qqnorm(y, main = paste(response, "- fold", i), pch = 19, cex = 0.45,
                 xlab = "Normal quantile", ylab = "Residual")
          qqline(y, col = "red", lty = 2)
        }
      },
      function() {
        setup(3, 2, "Tdev validation residuals versus predictors")
        for (p in temperature) smooth_residual(pooled$Tdev[[p]], pooled$Tdev$residual, predictor_label(p), p)
      },
      function() {
        setup(2, 2, "DPdev 4 predictors validation residuals versus predictors")
        for (p in trial30) smooth_residual(pooled$DPdev[[p]], pooled$DPdev$residual, predictor_label(p), p)
      },
      function() {
        setup(2, 1, "Coefficient differences between validation and training fits")
        par(mar = c(4.3, 8.5, 2.7, 1))
        fold_colours <- c("#0072B2", "#D55E00", "#009E73", "#CC79A7", "#E69F00")
        for (response in names(chosen)) {
          d <- helpers$compare_model_parameters(chosen[[response]], by_fold = TRUE)
          terms <- unique(d$term)
          y <- rev(seq_along(terms))
          limit <- max(abs(d$difference), 0.01) * 1.1
          plot(NA_real_, NA_real_, xlim = c(-limit, limit), ylim = c(0.5, length(terms) + 1.8),
               yaxt = "n", xlab = "Validation coefficient - training coefficient",
               ylab = "", main = response)
          axis(2, at = y, labels = terms, las = 1, cex.axis = 1.0)
          abline(h = y, col = "grey90", lty = 3)
          abline(v = 0, lty = 2, col = "grey35")
          offsets <- seq(-0.18, 0.18, length.out = 5)
          points(d$difference, length(terms) + 1 - match(d$term, terms) + offsets[d$fold],
                 pch = 19, col = fold_colours[d$fold], cex = 0.95)
          means <- vapply(terms, function(term) mean(d$difference[d$term == term]), numeric(1))
          points(means, y, pch = 18, col = "black", cex = 1.2)
          legend("top", legend = c(paste("Fold", 1:5), "Mean"),
                 col = c(fold_colours, "black"), pch = c(rep(19, 5), 18),
                 ncol = 3, bty = "n", cex = 0.75)
        }
      },
      function() {
        setup(2, 1, "Training versus validation residual SD")
        for (response in names(chosen)) {
          d <- helpers$compare_residual_sd(chosen[[response]])
          plot(d$fold, d$training_sd, ylim = range(d$training_sd, d$validation_sd),
               type = "b", pch = 19, col = "#0072B2", xaxt = "n", main = response,
               xlab = "Fold", ylab = "Residual SD")
          axis(1, 1:5)
          lines(d$fold, d$validation_sd, type = "b", pch = 17, col = "#D55E00")
          legend("topright", legend = c("Training", "Validation"), col = c("#0072B2", "#D55E00"),
                 lty = 1, pch = c(19, 17), bty = "n", cex = 0.8)
        }
      },
      function() {
        setup(2, 1, "Predictor correlations in the selected models")
        par(mar = c(8, 8.5, 3, 1))
        palette <- grDevices::colorRampPalette(c("#2166AC", "white", "#B2182B"))(201)
        for (response in names(correlations)) {
          r <- correlations[[response]]
          n <- ncol(r)
          image(seq_len(n), seq_len(n), t(r[n:1, , drop = FALSE]),
                zlim = c(-1, 1), col = palette, axes = FALSE, xlab = "", ylab = "",
                xlim = c(0.5, n + 0.5), ylim = c(0.5, n + 0.5), asp = 1,
                main = response)
          axis(1, seq_len(n), colnames(r), las = 2, cex.axis = 1.0)
          axis(2, n:1, rownames(r), las = 1, cex.axis = 1.0)
          for (row in seq_len(n)) for (column in seq_len(n)) {
            text(column, n + 1 - row, sprintf("%.2f", r[row, column]),
                 col = if (abs(r[row, column]) > 0.6) "white" else "black", cex = 1.15)
          }
          box()
        }
      },
      function() {
        setup(3, 2, "DPdev 5 predictors validation residuals versus predictors")
        # Four equal-width columns center the last panel without enlarging it.
        layout(rbind(c(1, 1, 2, 2), c(3, 3, 4, 4), c(0, 5, 5, 0)))
        par(cex = 1)
        for (p in trial21) smooth_residual(pooled_trial21[[p]], pooled_trial21$residual, predictor_label(p), p)
      }
    )

    draw_figure <- function(draw) {
      draw()
      mtext(paste(strwrap(headings$title, width = 66), collapse = "\n"),
            side = 3, outer = TRUE, line = 0.8, font = 2, cex = 1)
    }
    output_dir <- "results/plots"
    checks_dir <- "codex_lab/2026-12-04_model_search/report_figure_checks"
    dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
    dir.create(checks_dir, recursive = TRUE, showWarnings = FALSE)
    names_out <- c("temperature_comparison", "humidity_comparison", "observed_vs_predicted",
      "residuals_vs_predicted", "training_qq", "Tdev_residuals_vs_predictors",
      "DPdev_residuals_vs_predictors", "coefficient_comparison", "residual_sd", "predictor_correlations", "DPdev_5_predictors_residuals_vs_predictors")
    # Portrait dimensions keep each panel large at report text width.
    figure_heights <- c(9.4, 9.4, 12, 9.4, 15, 11.4, 7.8, 10.5, 9.4, 13, 11.4)
    for (i in seq_along(drawings)) {
      png_path <- file.path(output_dir, sprintf("figure_%02d_%s.png", i, names_out[i]))
      grDevices::png(png_path, width = 7.2, height = figure_heights[i], units = "in", res = 300)
      tryCatch(draw_figure(drawings[[i]]), finally = dev.off())
    }

    # Companion table for Figure 8: summarize paired differences and standardized shifts.
    coefficient_table <- do.call(rbind, lapply(names(chosen), function(response) {
      d <- helpers$compare_model_parameters(chosen[[response]], by_fold = TRUE)
      do.call(rbind, lapply(unique(d$term), function(term) {
        rows <- d[d$term == term, ]
        delta <- rows$difference[match(1:5, rows$fold)]
        training_mean <- mean(rows$training_estimate)
        training_sd <- sd(rows$training_estimate)
        z <- if (training_sd > 0)
          (rows$validation_estimate - training_mean) / training_sd else rep(NA_real_, nrow(rows))
        data.frame(Model = response, Term = term, Mean_difference = mean(delta),
                   SD_difference = sd(delta), Mean_z = mean(z))
      }))
    }))
    write.csv(coefficient_table, file.path(output_dir, "figure_08_coefficient_table.csv"), row.names = FALSE)
    draw_coefficient_table <- function() {
      par(mfrow = c(1, 1), mar = c(0, 0, 3, 0), oma = c(0, 0, 0, 0))
      plot.new()
      plot.window(xlim = c(0, 1), ylim = c(0, nrow(coefficient_table) + 2))
      x <- c(0.02, 0.16, 0.44, 0.64, 0.84)
      headers <- c("Model", "Term", "Mean difference", "SD of differences", "Mean z-score")
      text(x, nrow(coefficient_table) + 1, headers, adj = c(0, 0.5), font = 2, cex = 0.8)
      for (i in seq_len(nrow(coefficient_table))) {
        y <- nrow(coefficient_table) + 1 - i
        if (i %% 2 == 0) rect(0, y - 0.45, 1, y + 0.45, col = "grey95", border = NA)
        values <- c(as.character(coefficient_table$Model[i]), as.character(coefficient_table$Term[i]),
                    sprintf("%+.3f", coefficient_table$Mean_difference[i]),
                    sprintf("%.3f", coefficient_table$SD_difference[i]),
                    sprintf("%+.3f", coefficient_table$Mean_z[i]))
        text(x, y, values, adj = c(0, 0.5), cex = 0.8)
      }
      title(main = "Coefficient differences: validation minus training", cex.main = 1)
    }
    grDevices::png(file.path(output_dir, "figure_08_coefficient_table.png"),
                   width = 10, height = 6, units = "in", res = 300)
    tryCatch(draw_coefficient_table(), finally = dev.off())

    # Keep supporting numerical checks in the separate experiment workspace.
    scores <- do.call(rbind, lapply(names(fits), function(k) data.frame(model = k, fits[[k]]$fit_results)))
    write.csv(scores, file.path(checks_dir, "fold_fit_metrics.csv"), row.names = FALSE)
    for (response in names(chosen)) {
      write.csv(correlations[[response]], file.path(checks_dir, paste0(response, "_predictor_correlations.csv")))
      write.csv(pooled[[response]], file.path(checks_dir, paste0(response, "_validation_observations.csv")), row.names = FALSE)
      write.csv(helpers$compare_model_parameters(chosen[[response]]),
                file.path(checks_dir, paste0(response, "_coefficient_comparison.csv")), row.names = FALSE)
      write.csv(helpers$compare_model_parameters(chosen[[response]], by_fold = TRUE),
                file.path(checks_dir, paste0(response, "_coefficient_comparison_by_fold.csv")), row.names = FALSE)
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
      "Figure 8: validation minus training coefficient per fold; black diamonds show mean signed differences.",
      "Companion table: mean and sample SD of paired coefficient differences across five folds.",
      "For each coefficient, z_i = (validation estimate_i - mean training estimate) / SD(training estimates).",
      "Training mean and sample SD are calculated across five folds; the table reports mean(z_i).",
      "Undefined z-scores from zero training SD are recorded as NA. These descriptive scores are not significance tests.",
      "Each validation model is a separate diagnostic fit using the same training-fold scaling; these fits do not produce the validation prediction scores.",
      "Distances from zero show disagreement, while variation across fold points reveals instability hidden by signed averages.",
      "Figure 9: both residual sets use predictions from the training model.",
      "Figure 11: DPdev trial 21 (5 predictors) validation residuals versus predictors.",
      "Figure 10: Pearson correlations among selected transformed predictors using all 160 observations.",
      "Correlation is descriptive; high correlation can complicate interpretation of individual coefficients.",
      "These figures supplement the text and tables; captions should explain the findings."
    ), file.path(checks_dir, "figure_notes.txt"))

    # In RStudio, also add all eleven figures to the Plots history in order.
    if (interactive()) {
      if (dev.cur() == 1L) dev.new(width = 7.2, height = 10)
      old_par <- par(no.readonly = TRUE)
      on.exit(par(old_par), add = TRUE)
      for (draw in drawings) draw_figure(draw)
    }
    message("Saved figures 1-11 as PNG files in: ", normalizePath(output_dir, winslash = "/"))
    invisible(normalizePath(output_dir, winslash = "/"))
  }
  make_report()
})
