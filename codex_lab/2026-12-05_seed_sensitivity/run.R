# Run from project root with Rscript --vanilla.
local({
  out <- "codex_lab/2026-12-05_seed_sensitivity"
  analysis <- rsample::analysis
  assessment <- rsample::assessment
  helpers <- new.env(parent = environment())
  sys.source("scripts/00_functions_B.R", helpers)
  dat <- read.csv("data/Manhattan_UHI (1).csv", check.names = FALSE)
  dat$row_id <- seq_len(nrow(dat))
  dat$NDVI2 <- dat$NDVI^2
  dat$rootBareafrac <- sqrt(dat$Bareafrac)
  dat$rootwaterfrac <- sqrt(dat$waterfrac)
  dat$rootalbedo <- sqrt(dat$albedo)
  dat$waterfrac2 <- dat$waterfrac^2
  raw <- c("NDVI", "albedo", "Bareafrac", "Bheight", "elevation", "waterfrac")
  specs <- list(
    Tdev_raw = list("Tdev", raw),
    Tdev_selected = list("Tdev", c("NDVI", "NDVI2", "albedo", "rootBareafrac", "elevation", "rootwaterfrac")),
    DPdev_raw = list("DPdev", raw),
    DPdev_5_predictors = list("DPdev", c("NDVI2", "rootalbedo", "Bareafrac", "elevation", "waterfrac2")),
    DPdev_4_predictors = list("DPdev", c("NDVI2", "rootalbedo", "elevation", "waterfrac2")))
  stopifnot(nrow(dat) == 160, all(is.finite(as.matrix(dat[, unique(unlist(specs))]))))
  seeds <- c(54195L, 1:100)
  write.csv(data.frame(seed = seeds, reference = seeds == 54195L), file.path(out, "planned_seeds.csv"), row.names = FALSE)
  all_scores <- list()
  memberships <- list()
  for (s in seq_along(seeds)) {
    set.seed(seeds[s])
    folds <- rsample::vfold_cv(dat, v = 5)
    ids <- unlist(lapply(folds$splits, function(x) assessment(x)$row_id))
    stopifnot(length(ids) == 160, !anyDuplicated(ids))
    memberships[[s]] <- data.frame(seed = seeds[s], fold = rep(1:5, each = 32), row_id = ids)
    for (name in names(specs)) {
      spec <- specs[[name]]
      fit <- helpers$model_fit(folds, spec[[1]], spec[[2]])
      score <- fit$fit_results
      score$training_R2 <- vapply(fit$models, function(m) summary(m)$r.squared, numeric(1))
      stopifnot(all(is.finite(as.matrix(score))))
      all_scores[[length(all_scores) + 1L]] <- data.frame(seed = seeds[s], model = name, score)
    }
    if (s %% 20 == 0) message("Completed ", s, "/", length(seeds), " seeds")
  }
  scores <- do.call(rbind, all_scores)
  write.csv(scores, file.path(out, "fold_scores.csv"), row.names = FALSE)
  write.csv(do.call(rbind, memberships), file.path(out, "assessment_memberships.csv"), row.names = FALSE)
  metrics <- c("training_R2", "adj_r_sq", "relative_avg_abs_err")
  seed_means <- aggregate(scores[, metrics], scores[, c("seed", "model")], mean)
  write.csv(seed_means, file.path(out, "seed_means.csv"), row.names = FALSE)
  sensitivity <- do.call(rbind, lapply(names(specs), function(name) {
    d <- seed_means[seed_means$model == name & seed_means$seed != 54195L, ]
    ref <- seed_means[seed_means$model == name & seed_means$seed == 54195L, ]
    do.call(rbind, lapply(metrics, function(metric) {
      x <- d[[metric]]
      data.frame(model = name, metric = metric, reference = ref[[metric]],
                 mean = mean(x), sd = sd(x), minimum = min(x),
                 p05 = unname(quantile(x, .05)), median = median(x),
                 p95 = unname(quantile(x, .95)), maximum = max(x),
                 reference_percentile = 100 * mean(x <= ref[[metric]]))
    }))
  }))
  write.csv(sensitivity, file.path(out, "sensitivity_summary.csv"), row.names = FALSE)
  pairs <- list(c("Tdev_selected", "Tdev_raw"), c("DPdev_4_predictors", "DPdev_raw"),
                c("DPdev_4_predictors", "DPdev_5_predictors"))
  comparisons <- do.call(rbind, lapply(pairs, function(pair) {
    a <- seed_means[seed_means$model == pair[1] & seed_means$seed != 54195L, ]
    b <- seed_means[seed_means$model == pair[2] & seed_means$seed != 54195L, ]
    b <- b[match(a$seed, b$seed), ]
    delta <- a$relative_avg_abs_err - b$relative_avg_abs_err
    data.frame(model_A = pair[1], model_B = pair[2], mean_RMAE_A_minus_B = mean(delta),
               p05 = unname(quantile(delta, .05)), p95 = unname(quantile(delta, .95)),
               percent_seeds_A_lower_RMAE = 100 * mean(delta < 0))
  }))
  write.csv(comparisons, file.path(out, "paired_comparisons.csv"), row.names = FALSE)
  png(file.path(out, "seed_sensitivity.png"), width = 2400, height = 2400, res = 220)
  par(mfrow = c(3, 1), mar = c(5, 4.5, 2, 1), oma = c(0, 0, 2, 0))
  labels <- c("Tdev\nRaw", "Tdev\nSelected", "DPdev\nRaw", "DPdev\n5 predictors", "DPdev\n4 predictors")
  for (metric in metrics) {
    values <- lapply(names(specs), function(name) seed_means[seed_means$model == name & seed_means$seed != 54195L, metric])
    boxplot(values, names = labels, col = c("grey85", "#A6CEE3", "grey85", "#B2DF8A", "#33A02C"),
            ylab = switch(metric, training_R2 = "Mean training R-squared", adj_r_sq = "Mean training adjusted R-squared", relative_avg_abs_err = "Mean validation RMAE"),
            main = "100 seeds; each value averages five folds", cex.axis = .85)
    reference <- vapply(names(specs), function(name) seed_means[seed_means$model == name & seed_means$seed == 54195L, metric], numeric(1))
    points(seq_along(specs), reference, pch = 18, col = "red3", cex = 1.3)
  }
  mtext("Sensitivity to fold assignment (red diamonds: original seed 54195)", outer = TRUE, font = 2)
  dev.off()
  capture.output(sessionInfo(), file = file.path(out, "session_info.txt"))
  print(sensitivity, row.names = FALSE)
  print(comparisons, row.names = FALSE)
})
