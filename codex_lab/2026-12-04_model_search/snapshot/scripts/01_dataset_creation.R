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

#here we can apply transformations
T_UHI_predictor_frame <- T_UHI_predictor_frame |>
  mutate(
    NDVI2 = NDVI^2,
    rootwaterfrac = sqrt(waterfrac)
         )


set.seed(54195)
T_folds <- vfold_cv(T_UHI_predictor_frame, v=5)
