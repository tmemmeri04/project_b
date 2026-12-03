# archived chunks

UHI_predictor_frame <- Manhattan_UHI_1_ |> select(
  NDVI,
  albedo,
  Bareafrac,
  Bheight,
  elevation,
  waterfrac
)

#create training and validation datasets
set.seed(54195)
random_indeces <- sample(1:160, 112, replace = FALSE)

#training
T_diff_train <- Manhattan_UHI_1_$Tdiff[random_indeces]
T_dev_train <- Manhattan_UHI_1_$Tdev[random_indeces]

RH_diff_train <- Manhattan_UHI_1_$RHdiff[random_indeces]
RH_dev_train <- Manhattan_UHI_1_$RHdev[random_indeces]

DP_diff_train <- Manhattan_UHI_1_$DPdiff[random_indeces]
DP_dev_train <- Manhattan_UHI_1_$DPdev[random_indeces]

UHI_predictors_train <- UHI_predictor_frame[random_indeces,]

#validation
T_diff_val<- Manhattan_UHI_1_$Tdiff[-random_indeces]
T_dev_val <- Manhattan_UHI_1_$Tdev[-random_indeces]

RH_diff_val <- Manhattan_UHI_1_$RHdiff[-random_indeces]
RH_dev_val <- Manhattan_UHI_1_$RHdev[-random_indeces]

DP_diff_val <- Manhattan_UHI_1_$DPdiff[-random_indeces]
DP_dev_val <- Manhattan_UHI_1_$DPdev[-random_indeces]

UHI_predictors_val <- UHI_predictor_frame[-random_indeces,]
