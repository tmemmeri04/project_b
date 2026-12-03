############-=-=-1-=1=1-=-=-=23-=3-=-=-=-=-=>>>>>>>>................~/~/~/~/~///////
## This script handles the data by excising the things that aren't used for each process, then
# uses vfold_cv to create 5 folds to use for 5-fold cross validation.

library(dplyr)
library(readr)
library(rsample)

Manhattan_UHI_1_ <- read_csv("data/Manhattan_UHI (1).csv")

#this frame excludes humidity 
T_UHI_predictor_frame <- Manhattan_UHI_1_ |> select(
  Tdiff,
  Tdev,
  NDVI,
  albedo,
  Bareafrac,
  Bheight,
  elevation,
  waterfrac
)

set.seed(54195)
T_folds <- vfold_cv(T_UHI_predictor_frame, v=5)

tdiffanal <- list()
models <- list()
predictions <- list()

#cross validation loop
for (i in 1:5) {
  #model fitting
  tdiffanal[[i]] <- analysis(T_folds$splits[[i]]) |> select(-Tdev)
  models[[i]] <- lm(Tdiff ~ ., data = tdiffanal[[i]])
  
  #validation
  assess <- assessment(T_folds$splits[[i]])
  predictions[[i]] <- predict(models[[i]], newdata = assess)
}
#cross validation adjusted R^2 and RMSE
fit_results <- data.frame(
  fold = 1:5,
  adj_r_sq = NA_real_,
  avg_abs_err = NA_real_
)

for(i in 1:5) {
  fit_results$fold[i]=i
  fit_results$adj_r_sq[i] = summary(models[[i]])$adj.r.squared
  fit_results$avg_abs_err[i] = mean(abs(predictions[[i]] - assess$Tdiff))
}


predictors <- c("NDVI", "albedo", "Bareafrac",
                "Bheight", "elevation", "waterfrac")
  scaling_vars <- analysis(T_folds$splits[[i]])[,predictors]
    minimums <- vapply(scaling_vars, min, numeric(1))
    maximums <- vapply(scaling_vars, max, numeric(1))