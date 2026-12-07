# Model trial notes

<!-- model-trial-notes:v1 -->

Metrics are means across folds. The coefficient maximum includes the intercept.

<!-- trial-id: 1 -->
## Trial 1

**Recorded:** 2026-12-04T11:59:33-0500

**Tdiff predictors (5 folds):** NDVI2, albedo, Bareafrac, Bheight, elevation, waterfrac

**Tdev predictors (5 folds):** NDVI2, albedo, Bareafrac, Bheight, elevation, waterfrac

| Response | Mean validation rMAE | Mean training adjusted R^2 | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.68659 | 0.33286 | 0.63665 | Bheight |
| Tdev | 0.67691 | 0.34171 | 0.54802 | Bheight |

**Thought:**

> lower r2 than expected, Bhieght bad?


<!-- trial-id: 2 -->
## Trial 2

**Recorded:** 2026-12-04T12:03:28-0500

**Tdiff predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, Bheight, elevation, waterfrac

**Tdev predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, Bheight, elevation, waterfrac

| Response | Mean validation rMAE | Mean training adjusted R^2 | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.66781 | 0.36169 | 3.7208 | NDVI2 |
| Tdev | 0.6457 | 0.38965 | 3.015 | NDVI2 |

**Thought:**

> highest r2 yet, interestingly ndvi2 has biggest mean diff by a lot... but maybe that makes sense because its squared so of course it would? the validation data does not have a quared term, but this still leads to smaller rMAE.


<!-- trial-id: 3 -->
## Trial 3

**Recorded:** 2026-12-04T12:08:15-0500

**Tdiff predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, Bheight, elevation, rootwaterfrac

**Tdev predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, Bheight, elevation, rootwaterfrac

| Response | Mean validation rMAE | Mean training adjusted R^2 | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.65127 | 0.38827 | 2.9203 | NDVI2 |
| Tdev | 0.63182 | 0.41475 | 2.3001 | NDVI2 |

**Thought:**

> r2 even higher, ndvi2 meanabsdiff for coefficients made smaller too.


<!-- trial-id: 4 -->
## Trial 4

**Recorded:** 2026-12-04T12:11:09-0500

**Tdiff predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, Bheight, elevation, waterfrac, rootwaterfrac

**Tdev predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, Bheight, elevation, waterfrac, rootwaterfrac

| Response | Mean validation rMAE | Mean training adjusted R^2 | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.6554 | 0.38706 | 3.0584 | NDVI2 |
| Tdev | 0.63678 | 0.41484 | 2.4396 | NDVI2 |

**Thought:**

> ever so slightly better r2! butrmae went up. and now i have 7 predictors, and i really was trying to get rid of some.


<!-- trial-id: 5 -->
## Trial 5

**Recorded:** 2026-12-04T12:17:16-0500

**Tdiff predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, elevation, rootwaterfrac

**Tdev predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, elevation, rootwaterfrac

| Response | Mean validation rMAE | Mean training adjusted R^2 | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.6411 | 0.38238 | 3.1337 | NDVI2 |
| Tdev | 0.62468 | 0.41145 | 2.8281 | NDVI2 |

**Thought:**

> qq shows less normal residuals, r2 decreased slightly but rmae also decreased. however, spread of rmae decreased as well.. shows more consistency?

