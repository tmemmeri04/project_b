

#short function for modeling
model_data <- function(vector, dataframe) {
  the_model <- lm(vector~ ., data= dataframe)
  return(the_model)
} 

#scaling function for predictor variables
scale_predictors <- function(dataframe, predictors) {

  for(i in 1:5) {
    scaling_vars <- analysis(dataframe$splits[[i]])[,predictors]
    
    for(j in 1:length(predictors)) {
    scaled_vars <- (scaling_vars[i]-min(scaling_vars)) / (max(scaling_vars)-min(scaling_vars))
    }
  }
  return(scaled_vars)
}
#Relative average absolute error. it is adjusted by dividing by the standard deviation of the set so that it is comparable across different scales.
