# Run from the project_b root. All output stays in this experiment directory.
project_root <- normalizePath(".", winslash = "/")
output_dir <- file.path(project_root, "codex_lab/2026-12-04_model_search/repeated_cv_trial30")
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
input_files <- c(list.files(file.path(project_root, "scripts"), full.names = TRUE),
                 file.path(project_root, "results/trial_notes.md"),
                 file.path(project_root, "data/Manhattan_UHI (1).csv"))
before <- tools::md5sum(input_files)

# Freeze exactly the functions and data used, without sourcing workbench scripts.
file.copy(file.path(project_root, "scripts/00_functions_B.R"),
          file.path(output_dir, "functions_snapshot.R"), overwrite = TRUE)
file.copy(file.path(project_root, "data/Manhattan_UHI (1).csv"),
          file.path(output_dir, "data_snapshot.csv"), overwrite = TRUE)
suppressPackageStartupMessages(library(rsample))
source(file.path(output_dir, "functions_snapshot.R"))
dat <- read.csv(file.path(output_dir, "data_snapshot.csv"), check.names = FALSE)
dat$row_id <- seq_len(nrow(dat))
dat$NDVI2 <- dat$NDVI^2
dat$rootalbedo <- sqrt(dat$albedo)
dat$waterfrac2 <- dat$waterfrac^2

specifications <- list(
  untransformed = c("NDVI", "albedo", "Bareafrac", "Bheight", "elevation", "waterfrac"),
  trial21 = c("NDVI2", "rootalbedo", "Bareafrac", "elevation", "waterfrac2"),
  trial30 = c("NDVI2", "rootalbedo", "elevation", "waterfrac2")
)
stopifnot(nrow(dat) == 160L,
          all(is.finite(as.matrix(dat[, unique(c("RHdev", "DPdev", unlist(specifications)))]))))

# Frozen before inspecting results: 20 new seeds; original seed is reference only.
repeat_seeds <- 20261205:20261224
write.csv(data.frame(repeat_index = seq_along(repeat_seeds), seed = repeat_seeds),
          file.path(output_dir, "planned_seeds.csv"), row.names = FALSE)
fold_scores <- list()
repeat_scores <- list()
memberships <- list()
for (seed in c(54195L, repeat_seeds)) {
  set.seed(seed)
  folds <- vfold_cv(dat, v = 5)
  held_ids <- unlist(lapply(folds$splits, function(s) assessment(s)$row_id))
  stopifnot(identical(sort(held_ids), seq_len(nrow(dat))))
  for (i in seq_len(nrow(folds))) {
    memberships[[length(memberships) + 1L]] <- data.frame(
      seed = seed, fold = i, row_id = assessment(folds$splits[[i]])$row_id)
  }
  for (response in c("DPdev", "RHdev")) {
    baseline_mae <- vapply(folds$splits, function(s) {
      mean(abs(assessment(s)[[response]] - median(analysis(s)[[response]])))
    }, numeric(1))
    for (model_name in names(specifications)) {
      result <- model_fit(folds, response, specifications[[model_name]])
      scores <- result$fit_results
      stopifnot(all(is.finite(as.matrix(scores))))
      observed <- unlist(lapply(result$assess, function(a) a$response), use.names = FALSE)
      predicted <- unlist(result$predictions, use.names = FALSE)
      stopifnot(length(observed) == nrow(dat), length(predicted) == nrow(dat))
      fold_scores[[length(fold_scores) + 1L]] <- data.frame(
        seed = seed, response = response, model = model_name,
        scores, median_baseline_MAE = baseline_mae)
      repeat_scores[[length(repeat_scores) + 1L]] <- data.frame(
        seed = seed, response = response, model = model_name,
        mean_rMAE = mean(scores$relative_avg_abs_err),
        sd_rMAE_across_folds = sd(scores$relative_avg_abs_err),
        mean_MAE = mean(scores$avg_abs_err),
        mean_training_adj_R2 = mean(scores$adj_r_sq),
        pooled_validation_R2 = 1 - sum((observed - predicted)^2) / sum((observed - mean(observed))^2),
        MAE_reduction_vs_median_pct = 100 * (1 - mean(scores$avg_abs_err) / mean(baseline_mae)))
    }
  }
}
fold_scores <- do.call(rbind, fold_scores)
repeat_scores <- do.call(rbind, repeat_scores)
reference <- subset(repeat_scores, seed == 54195L)
expected <- c(DPdev_untransformed = 0.64656, DPdev_trial21 = 0.61868, DPdev_trial30 = 0.61219,
              RHdev_untransformed = 0.72186, RHdev_trial21 = 0.69153, RHdev_trial30 = 0.68698)
keys <- paste(reference$response, reference$model, sep = "_")
stopifnot(all(abs(reference$mean_rMAE - expected[keys]) < 0.000006))
repeats <- subset(repeat_scores, seed != 54195L)
groups <- split(repeats, list(repeats$response, repeats$model), drop = TRUE)
summary_table <- do.call(rbind, lapply(groups, function(d) data.frame(
  response = d$response[1], model = d$model[1], repeats = nrow(d),
  mean_rMAE = mean(d$mean_rMAE), sd_repeat_mean_rMAE = sd(d$mean_rMAE),
  min_repeat_mean_rMAE = min(d$mean_rMAE), max_repeat_mean_rMAE = max(d$mean_rMAE),
  mean_training_adj_R2 = mean(d$mean_training_adj_R2),
  sd_repeat_training_adj_R2 = sd(d$mean_training_adj_R2),
  mean_pooled_validation_R2 = mean(d$pooled_validation_R2),
  mean_MAE_reduction_vs_median_pct = mean(d$MAE_reduction_vs_median_pct))))
rownames(summary_table) <- NULL
paired <- list()
for (response in c("DPdev", "RHdev")) {
  target <- repeats[repeats$response == response & repeats$model == "trial30", ]
  for (comparator in c("trial21", "untransformed")) {
    other <- repeats[repeats$response == response & repeats$model == comparator, ]
    other <- other[match(target$seed, other$seed), ]
    stopifnot(identical(target$seed, other$seed))
    delta <- target$mean_rMAE - other$mean_rMAE
    paired[[length(paired) + 1L]] <- data.frame(
      response = response, comparison = paste("trial30 minus", comparator),
      mean_difference = mean(delta), sd_difference_across_repeats = sd(delta),
      min_difference = min(delta), max_difference = max(delta),
      trial30_wins = sum(delta < 0), ties = sum(abs(delta) < 1e-12), repeats = length(delta),
      mean_relative_MAE_reduction_pct = mean(100 * (1 - target$mean_MAE / other$mean_MAE)))
  }
}
paired <- do.call(rbind, paired)
write.csv(fold_scores, file.path(output_dir, "fold_scores.csv"), row.names = FALSE)
write.csv(repeat_scores, file.path(output_dir, "repeat_scores.csv"), row.names = FALSE)
write.csv(summary_table, file.path(output_dir, "summary.csv"), row.names = FALSE)
write.csv(paired, file.path(output_dir, "paired_comparisons.csv"), row.names = FALSE)
write.csv(do.call(rbind, memberships), file.path(output_dir, "assessment_memberships.csv"), row.names = FALSE)
writeLines(capture.output(sessionInfo()), file.path(output_dir, "session_info.txt"))
after <- tools::md5sum(input_files)
stopifnot(identical(before, after))
write.csv(data.frame(file = names(before), before = unname(before), after = unname(after),
                     unchanged = unname(before == after)),
          file.path(output_dir, "preservation_check.csv"), row.names = FALSE)

png(file.path(output_dir, "repeat_rMAE.png"), width = 1100, height = 550, res = 110)
par(mfrow = c(1, 2), mar = c(5, 4, 3, 1))
for (response in c("DPdev", "RHdev")) {
  d <- repeats[repeats$response == response, ]
  plot(1:3, rep(NA_real_, 3), ylim = range(d$mean_rMAE), xaxt = "n", xlab = "",
       ylab = "Mean held-out rMAE per five-fold repeat", main = response)
  axis(1, at = 1:3, labels = c("Untransformed", "Trial 21", "Trial 30"))
  for (seed in repeat_seeds) {
    s <- d[d$seed == seed, ]
    lines(1:3, s$mean_rMAE[match(names(specifications), s$model)], col = "grey75", type = "b", pch = 16)
  }
  means <- vapply(names(specifications), function(m) mean(d$mean_rMAE[d$model == m]), numeric(1))
  lines(1:3, means, col = "blue", lwd = 3, type = "b", pch = 19)
}
invisible(dev.off())
cat("Original-seed reference reproduced; all source files unchanged.\n\n")
print(summary_table, row.names = FALSE)
cat("\nPaired comparisons (negative differences favor trial 30):\n")
print(paired, row.names = FALSE)
