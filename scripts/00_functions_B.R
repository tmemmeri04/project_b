

#short function for modeling
model_data <- function(vector, dataframe) {
  the_model <- lm(vector~ ., data= dataframe)
  return(the_model)
} 

#scaling function for predictor variables
scale_predictors <- function(dataframe, predictors) {

resultant_predictor_values <- list()

  for(i in 1:5) {
    scaling_vars <- analysis(dataframe$splits[[i]])[,predictors]
    minimums <- vapply(scaling_vars, min, numeric(1))
    maximums <- vapply(scaling_vars, max, numeric(1))
    scaled_vars <- lapply(scaling_vars, function(x) {
    (x - min(x)) / (max(x) - min(x))
    })
    validation_vars <- assessment(dataframe$splits[[i]])[,predictors] 
    
    for(j in 1:length(predictors)) {
    validation_vars[[j]] <- (validation_vars[[j]] - minimums[j]) / (maximums[j] - minimums[j])
    }
    resultant_predictor_values[[i]] <- list(analysis = as.data.frame(scaled_vars), assessment = validation_vars)
  }
  
  return(resultant_predictor_values)
}
#Relative average absolute error. it is adjusted by dividing by the standard deviation of the set so that it is comparable across different scales.
