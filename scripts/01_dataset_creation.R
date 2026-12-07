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
    rootwaterfrac = sqrt(waterfrac),
    rootBareafrac = sqrt(Bareafrac)
         )


set.seed(54195)
T_folds <- vfold_cv(T_UHI_predictor_frame, v=5)



#predictor frame for humidity, this isn't really necessary but its clean since i already labeled everything with 'T'
H_UHI_predictor_frame <- Manhattan_UHI_1_ |> select(
  RHdev,
  DPdev,
  NDVI,
  albedo,
  Bareafrac,
  Bheight,
  elevation,
  waterfrac
)

#here we can apply transformations
H_UHI_predictor_frame <- H_UHI_predictor_frame |>
  mutate(
    NDVI2 = NDVI^2,
    NDVI3 = NDVI^3,
    rootalbedo = sqrt(albedo),
    waterfrac2 = waterfrac^2,
    waterfrac3 = waterfrac^3,
    rootBareafrac = sqrt(Bareafrac)
  )


set.seed(54195)
H_folds <- vfold_cv(H_UHI_predictor_frame, v=5)
