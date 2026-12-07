# Exploratory spatial cluster bootstrap. Run from project root.
local({
  out <- "codex_lab/2026-12-05_seed_sensitivity/confidence_intervals"
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  dat <- read.csv("codex_lab/2026-12-05_seed_sensitivity/snapshot_Manhattan_UHI (1).csv")
  dat$NDVI2 <- dat$NDVI^2
  dat$rootBareafrac <- sqrt(dat$Bareafrac)
  dat$rootwaterfrac <- sqrt(dat$waterfrac)
  dat$rootalbedo <- sqrt(dat$albedo)
  dat$waterfrac2 <- dat$waterfrac^2
  specs <- list(Tdev = c("NDVI", "NDVI2", "albedo", "rootBareafrac", "elevation", "rootwaterfrac"),
                DPdev = c("NDVI2", "rootalbedo", "elevation", "waterfrac2"))
  designs <- lapply(specs, function(p) cbind(Intercept = 1, as.matrix(dat[, p])))
  # Linear predictor scaling does not change fitted values or R2/MAE.
  # Keeping the design unscaled accelerates refits; agreement is checked below.
  seeds <- c(54195L, 1:4)
  folds <- lapply(seeds, function(seed) {
    set.seed(seed)
    f <- rsample::vfold_cv(dat, v = 5)
    lapply(f$splits, function(s) s$in_id)
  })
  metrics <- c("training_R2", "training_adjusted_R2", "validation_RMAE")
  score <- function(w) {
    result <- matrix(NA_real_, length(specs), 3, dimnames = list(names(specs), metrics))
    for (model in names(specs)) {
      x <- designs[[model]]; y <- dat[[model]]
      values <- matrix(NA_real_, length(folds) * 5, 3)
      j <- 0L
      for (f in folds) for (train in f) {
        j <- j + 1L
        test <- setdiff(seq_len(nrow(dat)), train)
        train <- train[w[train] > 0]; test <- test[w[test] > 0]
        nt <- sum(w[train]); nv <- sum(w[test]); p <- ncol(x)
        if (nt <= p || nv < 2 || length(train) <= p) return(result * NA_real_)
        fit <- lm.wfit(x[train, , drop = FALSE], y[train], w[train])
        if (fit$rank != p) return(result * NA_real_)
        rss <- sum(w[train] * fit$residuals^2)
        center <- sum(w[train] * y[train]) / nt
        tss <- sum(w[train] * (y[train] - center)^2)
        if (tss <= 0) return(result * NA_real_)
        r2 <- 1 - rss / tss
        error <- y[test] - as.numeric(x[test, , drop = FALSE] %*% fit$coefficients)
        values[j, ] <- c(r2, 1 - (1 - r2) * (nt - 1) / (nt - p),
                          sum(w[test] * abs(error)) / nv / sqrt(tss / (nt - 1)))
      }
      result[model, ] <- colMeans(values)
    }
    result
  }
  estimate <- score(rep(1, nrow(dat)))
  # Match existing helper-based output for the same five seeds.
  prior <- read.csv("codex_lab/2026-12-05_seed_sensitivity/seed_means.csv")
  for (model in names(specs)) {
    key <- if (model == "Tdev") "Tdev_selected" else "DPdev_4_predictors"
    d <- prior[prior$model == key & prior$seed %in% seeds, ]
    stopifnot(max(abs(estimate[model, ] - colMeans(d[, c("training_R2", "adj_r_sq", "relative_avg_abs_err")]))) < 1e-10)
  }
  # Approximate local metric coordinates. No response information defines blocks.
  coords <- cbind(east_m = (dat$lon - mean(dat$lon)) * 111320 * cos(mean(dat$lat) * pi / 180),
                  north_m = (dat$lat - mean(dat$lat)) * 111320)
  B <- 1000L
  all_draws <- list(); summaries <- list(); block_rows <- list(); diagnostics <- list()
  for (k in c(8L, 16L, 24L)) {
    set.seed(20261205L + k)
    groups <- kmeans(coords, centers = k, nstart = 100)$cluster
    block_rows[[as.character(k)]] <- data.frame(n_blocks = k, row_id = seq_len(nrow(dat)),
                                               lat = dat$lat, lon = dat$lon, block = groups)
    set.seed(20262000L + k)
    draws <- array(NA_real_, c(B, length(specs), 3), dimnames = list(NULL, names(specs), metrics))
    for (b in seq_len(B)) {
      counts <- tabulate(sample.int(k, k, replace = TRUE), nbins = k)
      # Integer weights equal literal duplication. Every copy of a site stays
      # in its original fold, preventing identical-site train/test leakage.
      draws[b, , ] <- score(counts[groups])
      if (b %% 250 == 0) message(k, " blocks: ", b, "/", B)
    }
    valid <- apply(draws, 1, function(x) all(is.finite(x)))
    diagnostics[[as.character(k)]] <- data.frame(n_blocks = k, attempted = B, valid = sum(valid),
      min_sites_per_block = min(table(groups)), max_sites_per_block = max(table(groups)))
    for (model in names(specs)) for (metric in metrics) {
      x <- draws[valid, model, metric]
      summaries[[length(summaries) + 1L]] <- data.frame(n_blocks = k, model = model, metric = metric,
        estimate = estimate[model, metric], lower_95 = unname(quantile(x, .025)),
        upper_95 = unname(quantile(x, .975)), bootstrap_mean = mean(x), valid_replicates = length(x))
      all_draws[[length(all_draws) + 1L]] <- data.frame(n_blocks = k, replicate = which(valid),
        model = model, metric = metric, value = x)
    }
  }
  summary <- do.call(rbind, summaries)
  write.csv(summary, file.path(out, "intervals.csv"), row.names = FALSE)
  write.csv(do.call(rbind, all_draws), file.path(out, "bootstrap_draws.csv"), row.names = FALSE)
  write.csv(do.call(rbind, block_rows), file.path(out, "spatial_blocks.csv"), row.names = FALSE)
  write.csv(do.call(rbind, diagnostics), file.path(out, "diagnostics.csv"), row.names = FALSE)
  write.csv(data.frame(seed = seeds), file.path(out, "fixed_cv_seeds.csv"), row.names = FALSE)
  png(file.path(out, "confidence_intervals.png"), width = 2400, height = 1600, res = 220)
  par(mfrow = c(1, 3), mar = c(5, 4.5, 3, 1), oma = c(0, 0, 2, 0))
  for (metric in metrics) {
    d <- summary[summary$metric == metric, ]
    y <- rep(c(2, 1), 3) + rep(c(.18, 0, -.18), each = 2)
    plot(d$estimate, y, xlim = range(d$lower_95, d$upper_95), ylim = c(.6, 2.4), yaxt = "n",
         xlab = "Estimate and approximate 95% interval", ylab = "", pch = 19,
         main = switch(metric, training_R2 = "Training R-squared", training_adjusted_R2 = "Training adjusted R-squared", validation_RMAE = "Validation RMAE"))
    cols <- rep(c("#0072B2", "#009E73", "#D55E00"), each = 2)
    segments(d$lower_95, y, d$upper_95, y, col = cols, lwd = 3)
    points(d$estimate, y, pch = 19, col = cols)
    axis(2, at = c(1, 2), labels = c("DPdev", "Tdev"), las = 1)
    legend("bottomright", legend = c("8 blocks", "16 blocks", "24 blocks"),
           col = c("#0072B2", "#009E73", "#D55E00"), lwd = 3, bty = "n", cex = .85)
  }
  mtext("Spatial group bootstrap: 1,000 refits per grouping", outer = TRUE, font = 2)
  dev.off()
  capture.output(sessionInfo(), file = file.path(out, "session_info.txt"))
  print(summary, row.names = FALSE)
  print(do.call(rbind, diagnostics), row.names = FALSE)
})
