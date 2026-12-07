# Search protocol fixed before the broad search

The original project is preserved. All inputs are copied into `snapshot/`; all experiment output stays here.

The assignment permits transforming the six surface predictors and choosing a subset, but prohibits transforming temperature or humidity responses. It asks for the same predictor transformations when comparing the two temperature responses, and likewise when comparing RH and dewpoint. Coordinates and other response variables will never be predictors.

Primary procedure: ordinary least squares with shared transformation/subset choices for each response pair. Search deterministic transformations (powers, roots, logs, inverse hyperbolic sine), a few zero-presence representations, and at most two hierarchical interactions. Cap complexity at 12 coefficients including the intercept. Select using mean inner-fold rMAE across both response columns, with a small predeclared complexity cost of 0.00075 per non-intercept term. The cost discourages adding terms for negligible error changes.

Validation: five frozen outer folds (seed 20261204) with four frozen inner folds per outer training set. Transformation/subset selection sees only inner training/assessment rows. Each outer assessment row is predicted once after selection is locked. All scaling is learned on analysis rows. The user's original folds (seed 54195) are retained for comparison and final specification selection; their winning scores are explicitly exploratory.

Flexible alternatives: low-rank GAMs, regularization, kernels and tree ensembles are benchmarks. They have their own inner selection and outer predictions. OLS adjusted R-squared is not assigned to arbitrary black-box models. Comparing outer results across families introduces another selection step; an apparent winning family is not presented as an independently confirmed final model.

Report both normalized and absolute errors; SD means variation across folds, not uncertainty of an independent sample of models. Compare to the training median on identical assessment rows. Keep all observations. Include a geographic-block sensitivity check because observations are nearby street segments; random CV evaluates interpolation within this sampled setting.

Stop after the planned searches and a short finalist review. Report limits honestly if substantial unexplained error remains. Do not modify methods to chase outer assessment scores.
