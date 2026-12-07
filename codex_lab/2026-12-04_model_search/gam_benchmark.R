# Penalized additive models: a flexible benchmark, separate from the primary OLS search.
library(mgcv)
root <- "codex_lab/2026-12-04_model_search"
out <- file.path(root, "gam_benchmark")
dir.create(out, showWarnings = FALSE)
d <- read.csv(file.path(root, "data_with_ids.csv"))
outer <- read.csv(file.path(root, "outer_folds.csv"))
inner <- read.csv(file.path(root, "inner_folds.csv"))
original <- read.csv(file.path(root, "original_folds.csv"))
outer <- outer$fold[match(d$row_id, outer$row_id)]
original <- original$fold[match(d$row_id, original$row_id)]
rhs <- c(
  "NDVI + I(NDVI^2) + albedo + sqrt(Bareafrac) + elevation + sqrt(waterfrac)",
  "s(NDVI,k=4) + s(albedo,k=4) + s(Bareafrac,k=4) + s(Bheight,k=4) + s(elevation,k=4) + s(waterfrac,k=4)",
  "s(NDVI,k=4) + s(albedo,k=4) + s(Bareafrac,k=4) + s(elevation,k=4) + s(waterfrac,k=4)",
  "s(NDVI,k=4) + albedo + Bareafrac + Bheight + s(elevation,k=4) + s(waterfrac,k=4)",
  "s(NDVI,k=4) + albedo + s(Bareafrac,k=4) + Bheight + elevation + s(waterfrac,k=4)",
  "s(NDVI,k=5) + s(albedo,k=5) + s(Bareafrac,k=5) + s(Bheight,k=5) + s(elevation,k=5) + s(waterfrac,k=5)",
  "s(NDVI,k=4) + s(waterfrac,k=4) + ti(NDVI,waterfrac,k=c(3,3)) + s(Bareafrac,k=4) + s(elevation,k=4) + albedo + Bheight"
)
grid <- expand.grid(rhs_index=seq_along(rhs), gamma=c(1,1.4,2))

fit_one <- function(train, response, candidate) {
  gam(as.formula(paste(response, "~", rhs[grid$rhs_index[candidate]])),
      data=train, method="REML", select=TRUE, gamma=grid$gamma[candidate])
}
choose <- function(rows, folds, responses) {
  scores <- rep(Inf,nrow(grid))
  for (candidate in seq_len(nrow(grid))) {
    err <- c()
    for (fold in sort(unique(folds))) {
      train <- d[rows[folds != fold], ]; valid <- d[rows[folds == fold], ]
      for (response in responses) {
        err <- c(err, tryCatch({
          fit <- fit_one(train,response,candidate)
          mean(abs(valid[[response]] - predict(fit,valid))) / sd(train[[response]])
        },error=function(e) Inf))
      }
    }
    scores[candidate] <- mean(err)
  }
  list(candidate=which.min(scores),scores=scores)
}

run_pair <- function(responses,label) {
  predictions <- list(); selections <- list()
  for (fold in sort(unique(outer))) {
    rows <- which(outer != fold); testing <- which(outer == fold)
    mapping <- inner[inner$outer_fold == fold, ]
    folds <- mapping$inner_fold[match(d$row_id[rows],mapping$row_id)]
    selected <- choose(rows,folds,responses)
    candidate <- selected$candidate
    selections[[fold]] <- data.frame(outer_fold=fold,candidate=candidate,
      rhs=rhs[grid$rhs_index[candidate]],gamma=grid$gamma[candidate],inner_rMAE=min(selected$scores))
    for (response in responses) {
      fit <- fit_one(d[rows,],response,candidate)
      predictions[[paste(fold,response)]] <- data.frame(
        family="nested_GAM",row_id=d$row_id[testing],response=response,fold=fold,
        prediction=as.numeric(predict(fit,d[testing,])), observed=d[[response]][testing],
        training_sd=sd(d[[response]][rows]),training_adj_R2=summary(fit)$r.sq,
        baseline_median=median(d[[response]][rows]),n_parameters=sum(fit$edf))
    }
    cat(label,"outer selection",fold,"complete; formula",candidate,"gamma",grid$gamma[candidate],"\n")
    flush.console()
  }
  write.csv(do.call(rbind,predictions),file.path(out,paste0(label,"_outer_predictions.csv")),row.names=FALSE)
  write.csv(do.call(rbind,selections),file.path(out,paste0(label,"_selections.csv")),row.names=FALSE)
  final <- choose(seq_len(nrow(d)),original,responses)
  candidate <- final$candidate
  write.csv(data.frame(rhs=rhs[grid$rhs_index],gamma=grid$gamma,original_rMAE_pair=final$scores),
    file.path(out,paste0(label,"_original_leaderboard.csv")),row.names=FALSE)
  models <- lapply(responses,function(response)fit_one(d,response,candidate));names(models)<-responses
  saveRDS(list(models=models,candidate=candidate,rhs=rhs[grid$rhs_index[candidate]],gamma=grid$gamma[candidate]),
    file.path(out,paste0(label,"_final_models.rds")))
}
run_pair(c("Tdiff","Tdev"),"temperature")
run_pair(c("RHdev","DPdev"),"humidity")
cat("GAM benchmark completed.\n")
