#script for making the final model with the decided upon transformed variables
#scaled too

#MEOW!!! :3

#final model for T with all values
final_Tdev_predictor_frame <- Manhattan_UHI_1_ |> select(
  Tdev,
  NDVI,
  albedo,
  Bareafrac,
  elevation,
  waterfrac
)

#here we can apply transformations
final_Tdev_predictor_frame <- final_Tdev_predictor_frame |>
  mutate(
    NDVI2 = NDVI^2,
    rootwaterfrac = sqrt(waterfrac),
    rootBareafrac = sqrt(Bareafrac)
  ) |> select( -Bareafrac, -waterfrac)

final_T_predictors <- c(
  "NDVI", "NDVI2", "albedo", "rootBareafrac",
  "elevation", "rootwaterfrac"
)

final_Tdev_predictor_frame <- data.frame(
  Tdev = final_Tdev_predictor_frame$Tdev,
  scale_predictors_noncross(
    final_Tdev_predictor_frame,
    final_T_predictors
  )
)

final_Tdev_model <- lm(
  Tdev ~ .,
  data = final_Tdev_predictor_frame
)

final_Tdev_model


#final model for H with all values
final_DPdev_predictor_frame <- Manhattan_UHI_1_ |> select(
  DPdev,
  NDVI,
  albedo,
  elevation,
  waterfrac
)

#here we can apply transformations
final_DPdev_predictor_frame <- final_DPdev_predictor_frame |>
  mutate(
    NDVI2 = NDVI^2,
    rootalbedo = sqrt(albedo),
    waterfrac2 = waterfrac^2
  ) |> select(-NDVI, -albedo, -waterfrac)

final_H_predictors <- c(
  "NDVI2", "rootalbedo", "elevation", "waterfrac2"
)

final_DPdev_predictor_frame <- data.frame(
  DPdev = final_DPdev_predictor_frame$DPdev,
  scale_predictors_noncross(
    final_DPdev_predictor_frame,
    final_H_predictors
  )
)

final_DPdev_model <- lm(
  DPdev ~ .,
  data = final_DPdev_predictor_frame
)

final_DPdev_model