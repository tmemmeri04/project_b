

#short function for modeling
model_data <- function(vector, dataframe) {
  the_model <- lm(vector~ ., data= dataframe)
  return(the_model)
} 

#scaling for final fit
scale_predictors_noncross <- function(dataframe, predictors) {
  
    scaling_vars <- select(dataframe, all_of(predictors))

    scaled_vars <- lapply(scaling_vars, function(x) {
      (x - min(x)) / (max(x) - min(x))
    })
   
  return(as.data.frame(scaled_vars))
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

#model fitting loop using cross validation
model_fit <- function(folds, response_string, predictors) {
  scaled_predictor_frame <- scale_predictors(folds, predictors)

  models <- list()
  predictions <- list()
  assess <- list()
  model_data_frame <- list()

  
for (i in 1:5) {
  model_data_frame[[i]] <- data.frame( 
    response = analysis(folds$splits[[i]])[[response_string]],  
    scaled_predictor_frame[[i]]$analysis
    )
}

#cross validation loop
for (i in 1:5) {
  #model fitting
  models[[i]] <- lm(response ~ ., data = model_data_frame[[i]])
  
  #validation
  assess[[i]] <- data.frame(
    response = assessment(folds$splits[[i]])[[response_string]],
    scaled_predictor_frame[[i]]$assessment
  )

  predictions[[i]] <- predict(models[[i]], newdata = assess[[i]])
}

#cross validation adjusted R^2 and a3e
fit_results <- data.frame(
  fold = 1:5,
  adj_r_sq = NA_real_,
  avg_abs_err = NA_real_,
  relative_avg_abs_err = NA_real_
)

for(i in 1:5) {
  fit_results$fold[i]=i
  fit_results$adj_r_sq[i] = summary(models[[i]])$adj.r.squared
  fit_results$avg_abs_err[i] = mean(abs(predictions[[i]] - assess[[i]]$response))
  #Relative average absolute error. it is adjusted by dividing by the standard deviation of the set so that it is comparable across different scales.
  fit_results$relative_avg_abs_err[i] = mean(abs(predictions[[i]] - assess[[i]]$response)) / sd(model_data_frame[[i]]$response)
}

return(list(models = models, predictions = predictions, assess = assess, model_data_frame = model_data_frame, fit_results = fit_results))
}

# Method 1: fit the same formula separately on training and validation data.
# Both sets already use the training fold's predictor scaling.
# Differences are descriptive; the smaller validation fit is less precise.
# Default: one mean comparison per term. Use by_fold = TRUE for all folds.
# Means retain each fold's scaling and do not define a pooled fitted model.
compare_model_parameters <- function(results, by_fold = FALSE) {
  comparisons <- lapply(seq_along(results$models), function(i) {
    training_model <- results$models[[i]]
    validation_model <- lm(formula(training_model), data = results$assess[[i]])

    training_estimates <- coef(training_model)
    validation_estimates <- coef(validation_model)
    terms <- names(training_estimates)
    training_se <- sqrt(diag(vcov(training_model)))
    validation_se <- sqrt(diag(vcov(validation_model)))

    data.frame(
      fold = i,
      term = terms,
      training_estimate = unname(training_estimates),
      validation_estimate = unname(validation_estimates[terms]),
      difference = unname(validation_estimates[terms] - training_estimates),
      training_se = unname(training_se[terms]),
      validation_se = unname(validation_se[terms]),
      row.names = NULL
    )
  })

  comparisons <- do.call(rbind, comparisons)

  if (by_fold) {
    return(comparisons)
  }

  mean_comparisons <- lapply(unique(comparisons$term), function(term_name) {
    term_comparison <- comparisons[comparisons$term == term_name, ]

    data.frame(
      term = term_name,
      mean_training_estimate = mean(term_comparison$training_estimate),
      mean_validation_estimate = mean(term_comparison$validation_estimate),
      mean_difference = mean(term_comparison$difference),
      mean_abs_difference = mean(abs(term_comparison$difference)),
      row.names = NULL
    )
  })

  # Fold fits overlap, so their standard errors are not pooled here.
  return(do.call(rbind, mean_comparisons))
}

# Method 2: use the training model for predictions on BOTH sets.
# SD measures residual spread; the mean also reveals prediction bias.
compare_residual_sd <- function(results) {
  comparisons <- lapply(seq_along(results$models), function(i) {
    training_model <- results$models[[i]]
    training_residuals <- residuals(training_model)
    validation_residuals <- results$assess[[i]]$response -
      predict(training_model, newdata = results$assess[[i]])

    training_sd <- sd(training_residuals)
    validation_sd <- sd(validation_residuals)

    data.frame(
      fold = i,
      training_mean_residual = mean(training_residuals),
      validation_mean_residual = mean(validation_residuals),
      training_sd = training_sd,
      validation_sd = validation_sd,
      sd_ratio = if (training_sd > 0) validation_sd / training_sd else NA_real_
    )
  })

  return(do.call(rbind, comparisons))
}

#this function plots residuals vs fitted and qq plots
plot_diagnostics <- function(results, response_name) {
  
  for( i in seq_along(results$models)) {
    plot(fitted(results$models[[i]]), residuals(results$models[[i]]), 
         main = paste(response_name, "- fold", i, "- residuals vs fitted"))
    abline(h = 0, col = "red", lty = 2)
    # Smooth the local average residual to help identify curvature.
    lines(
      stats::lowess(fitted(results$models[[i]]), residuals(results$models[[i]]),
                    f = 2/3, iter = 0),
      col = "blue", lwd = 2
    )
    qqnorm(residuals(results$models[[i]]), 
           main = paste(response_name, "- fold", i, "- Q-Q plot"))
    qqline(residuals(results$models[[i]]))
    
  }

}

# Pool held-out errors across folds, with predictor values in their original units.
# Each observation appears once in an ordinary, non-repeated v-fold split.
plot_pooled_residuals <- function(results, folds, predictors, response_name) {
  if (length(results$predictions) != nrow(folds)) {
    stop("The results and folds do not match; rerun the model with these folds.")
  }

  pooled <- lapply(seq_along(results$predictions), function(i) {
    validation <- rsample::assessment(folds$splits[[i]])
    observed <- validation[[response_name]]
    predicted <- as.numeric(results$predictions[[i]])
    if (length(observed) != length(predicted) ||
        !isTRUE(all.equal(as.numeric(observed), as.numeric(results$assess[[i]]$response)))) {
      stop("The results and assessment rows do not match; rerun the model.")
    }

    data.frame(
      validation[, predictors, drop = FALSE],
      fold = i,
      observed = observed,
      predicted = predicted,
      residual = observed - predicted
    )
  })
  pooled <- do.call(rbind, pooled)

  old_par <- par(mfrow = c(2, 3))
  on.exit(par(old_par))
  for (predictor in predictors) {
    plot(
      pooled[[predictor]], pooled$residual,
      xlab = predictor,
      ylab = "Validation residual",
      main = paste(response_name, "- all folds -", predictor),
      pch = 19
    )
    abline(h = 0, col = "red", lty = 2)
    lines(
      stats::lowess(pooled[[predictor]], pooled$residual, f = 2/3, iter = 0),
      col = "blue", lwd = 2
    )
  }

  return(invisible(pooled))
}

# Inspect the largest training residuals alongside their scaled predictors.
inspect_residuals <- function(results, predictors, fold = 2, n = 10) {
  model <- results$models[[fold]]
  model_frame <- results$model_data_frame[[fold]]

  residual_check <- data.frame(
    fold = fold,
    fold_row = seq_len(nrow(model_frame)),
    observed_response = model_frame$response,
    fitted_values = fitted(model),
    residuals = residuals(model),
    model_frame[, predictors, drop = FALSE]
  )

  residual_check <- residual_check[
    order(abs(residual_check$residuals), decreasing = TRUE), , drop = FALSE
  ]

  return(head(residual_check, n))
}
