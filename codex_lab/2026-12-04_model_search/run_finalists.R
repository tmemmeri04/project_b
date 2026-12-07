# Standalone finalist review. Open Experiment.Rproj and source this file.
# It reads the snapshot and writes ONLY inside this experiment workspace.
local({
  lab <- if (file.exists("data_with_ids.csv")) "." else "codex_lab/2026-12-04_model_search"
  library(dplyr)
  library(rsample)
  library(readr)
  source(file.path(lab,"snapshot/scripts/00_functions_B.R"),local=TRUE)
  out <- file.path(lab,"finalists")
  dir.create(out,showWarnings=FALSE)
  d <- read_csv(file.path(lab,"data_with_ids.csv"),show_col_types=FALSE) |>
    mutate(NDVI2=NDVI^2, albedo2=albedo^2,
           sqrt_Bareafrac=sqrt(Bareafrac),sqrt_waterfrac=sqrt(waterfrac),
           waterfrac2=waterfrac^2)
  set.seed(54195)
  folds <- vfold_cv(d,v=5)
  specifications <- list(
    temperature_user_snapshot=c("NDVI","NDVI2","albedo","Bareafrac","elevation","sqrt_waterfrac"),
    temperature_exploratory=c("NDVI","NDVI2","albedo","sqrt_Bareafrac","elevation","sqrt_waterfrac"),
    temperature_original_six=c("NDVI","albedo","Bareafrac","Bheight","elevation","waterfrac"),
    humidity_exploratory=c("NDVI2","albedo","albedo2","elevation","waterfrac2"),
    humidity_original_six=c("NDVI","albedo","Bareafrac","Bheight","elevation","waterfrac")
  )
  models <- list();summaries <- list();parameters <- list();residuals <- list()
  for (spec in names(specifications)) {
    responses <- if (startsWith(spec,"temperature")) c("Tdiff","Tdev") else c("RHdev","DPdev")
    for (response in responses) {
      key <- paste(spec,response,sep=":")
      result <- model_fit(folds,response,specifications[[spec]])
      models[[key]] <- result
      comparison <- compare_model_parameters(result)
      largest <- which.max(comparison$mean_abs_difference)
      summaries[[key]] <- data.frame(
        specification=spec,response=response,
        mean_rMAE=mean(result$fit_results$relative_avg_abs_err),
        sd_rMAE=sd(result$fit_results$relative_avg_abs_err),
        mean_training_adj_R2=mean(result$fit_results$adj_r_sq),
        sd_training_adj_R2=sd(result$fit_results$adj_r_sq),
        validation_MAE=mean(result$fit_results$avg_abs_err),
        max_mean_abs_coef_diff=comparison$mean_abs_difference[largest],
        max_diff_term=comparison$term[largest])
      parameters[[key]] <- data.frame(specification=spec,response=response,comparison)
      residuals[[key]] <- data.frame(specification=spec,response=response,compare_residual_sd(result))
    }
  }
  summary <- do.call(rbind,summaries)
  write_csv(summary,file.path(out,"original_fold_summary.csv"))
  write_csv(do.call(rbind,parameters),file.path(out,"parameter_comparisons.csv"))
  write_csv(do.call(rbind,residuals),file.path(out,"residual_comparisons.csv"))
  saveRDS(list(models=models,specifications=specifications,folds=folds),file.path(out,"fitted_models.rds"))

  png(file.path(out,"held_out_predictions.png"),width=1400,height=1100,res=150)
  par(mfrow=c(2,2),mar=c(4.4,4.4,3,1))
  for (response in c("Tdiff","Tdev","RHdev","DPdev")) {
    spec <- if (startsWith(response,"T")) "temperature_exploratory" else "humidity_exploratory"
    result <- models[[paste(spec,response,sep=":")]]
    observed <- unlist(lapply(result$assess,function(frame)frame$diff_dev))
    predicted <- unlist(result$predictions)
    units <- if (response=="Tdiff") "deg C" else "dimensionless"
    limits <- range(c(observed,predicted))
    plot(observed,predicted,pch=19,cex=.75,col="#2271B299",xlim=limits,ylim=limits,
         xlab=paste("Observed",response,paste0("(",units,")")),
         ylab=paste("Held-out prediction",paste0("(",units,")")),
         main=paste(response,"- original-fold exploratory predictions"))
    abline(a=0,b=1,lty=2,col="#D95050",lwd=2)
  }
  dev.off()
  print(summary,row.names=FALSE,digits=5)
  cat("\nThese original-fold scores selected the specifications and are exploratory.\n")
  cat("See REPORT.md for nested assessment and interpretation.\n")
})
