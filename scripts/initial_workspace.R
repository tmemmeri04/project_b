library(dplyr)
library(readr)

T_difference <- Manhattan_UHI_1_$Tdiff
T_deviation <- Manhattan_UHI_1_$Tdev

UHI_predictor_frame <- Manhattan_UHI_1_ |> select(
  NDVI,
  albedo,
  Bareafrac,
  Bheight,
  elevation,
  waterfrac
)

#create training and validation datasets
random_indeces <- sample(1:160, 112, replace = FALSE)

#training
T_diff_train <- T_difference[random_indeces]
T_dev_train <- T_deviation[random_indeces]

RH_diff_train <- Manhattan_UHI_1_$RHdiff[random_indeces]
RH_dev_train <- Manhattan_UHI_1_$RHdev[random_indeces]

DP_diff_train <- Manhattan_UHI_1_$DPdiff[random_indeces]
DP_dev_train <- Manhattan_UHI_1_$DPdev[random_indeces]

#validation
T_diff_val<- T_difference[-random_indeces]
T_dev_val <- T_deviation[-random_indeces]

RH_diff_val <- Manhattan_UHI_1_$RHdiff[-random_indeces]
RH_dev_val <- Manhattan_UHI_1_$RHdev[-random_indeces]

DP_diff_val <- Manhattan_UHI_1_$DPdiff[-random_indeces]
DP_dev_val <- Manhattan_UHI_1_$DPdev[-random_indeces]


#short function for modeling
model_data <- function(vector, dataframe) {
  the_model <- lm(vector~ ., data= dataframe)
  return(the_model)
} 

T_diff_model <- model_data(T_difference, UHI_predictor_frame) 

T_dev_model <- model_data(T_deviation, UHI_predictor_frame)

   
compare_lm <- function(x, y) {
  
  keep <- is.finite(x) & is.finite(y) & x > 0 & y > 0
  data <- data.frame(x = x[keep], y = y[keep])

  models <- list(
    "No transformation" = lm(y ~ x, data = data),
    "Semi-log" = lm(log(y) ~ x, data = data),
    "Log-log" = lm(log(y) ~ log(x), data = data)
  )
  
  summaries <- lapply(models, summary)
  
  data.frame(
    model = names(models),
    R_squared = vapply(summaries, function(model_summary) model_summary$r.squared, numeric(1)),
    F_statistic = vapply(
      summaries, function(model_summary) unname(model_summary$fstatistic["value"]), numeric(1)
    ),
    row.names = NULL
  )
}
