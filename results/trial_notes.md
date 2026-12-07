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


<!-- trial-id: 6 -->
## Trial 6

**Recorded:** 2026-12-04T13:48:42-0500

**Tdiff predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, asinh\_Bheight, elevation, rootwaterfrac

**Tdev predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, asinh\_Bheight, elevation, rootwaterfrac

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.65481 (0.17542) | 0.39246 (0.037929) | 3.2664 | NDVI2 |
| Tdev | 0.63415 (0.1584) | 0.42486 (0.031626) | 2.6915 | NDVI2 |

**Thought:**

> higher r squared but also higher rmae means no good


<!-- trial-id: 7 -->
## Trial 7

**Recorded:** 2026-12-04T14:12:13-0500

**Tdiff predictors (5 folds):** NDVI, NDVI2, albedo, rootBareafrac, Bheight, elevation, rootwaterfrac

**Tdev predictors (5 folds):** NDVI, NDVI2, albedo, rootBareafrac, Bheight, elevation, rootwaterfrac

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.65045 (0.17381) | 0.39655 (0.036847) | 2.7338 | NDVI2 |
| Tdev | 0.63137 (0.14919) | 0.42572 (0.026757) | 2.3095 | NDVI2 |

**Thought:**

> Bheight seems unhelpful as a predictor.although, this is the hhighest r2, and the rmae is still lower than some others, some intial things etc


<!-- trial-id: 8 -->
## Trial 8

**Recorded:** 2026-12-04T14:16:59-0500

**Tdiff predictors (5 folds):** NDVI, NDVI2, albedo, rootBareafrac, elevation, rootwaterfrac

**Tdev predictors (5 folds):** NDVI, NDVI2, albedo, rootBareafrac, elevation, rootwaterfrac

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.63861 (0.14785) | 0.39302 (0.02831) | 2.9032 | NDVI2 |
| Tdev | 0.62238 (0.13308) | 0.42444 (0.018867) | 2.9757 | NDVI2 |

**Thought:**

> absolutely smallest rmae and 2nd highest r2 makes this a very good candidate ********** AND the sds are smallest, which shows more consistency among each fold's model


<!-- trial-id: 9 -->
## Trial 9

**Recorded:** 2026-12-04T14:33:13-0500

**Tdiff predictors (5 folds):** NDVI, albedo, Bareafrac, Bheight, elevation, waterfrac

**Tdev predictors (5 folds):** NDVI, albedo, Bareafrac, Bheight, elevation, waterfrac

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.68402 (0.15723) | 0.34883 (0.031218) | 0.63226 | Bheight |
| Tdev | 0.67283 (0.13414) | 0.36189 (0.024146) | 0.54672 | Bheight |

**Thought:**

> Totally untransformed data, only scaled. this initial max mean coeff diff also helps justify dropping Bheight as a predictor


<!-- trial-id: 10 -->
## Trial 10

**Recorded:** 2026-12-04T14:38:17-0500

**Tdiff predictors (5 folds):** NDVI, NDVI2, albedo, rootBareafrac, elevation, waterfrac

**Tdev predictors (5 folds):** NDVI, NDVI2, albedo, rootBareafrac, elevation, waterfrac

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.64732 (0.15143) | 0.36815 (0.02821) | 3.7897 | NDVI2 |
| Tdev | 0.62847 (0.13601) | 0.40025 (0.023531) | 3.2514 | NDVI2 |

**Thought:**

> better than others but rootwaterfrac is better ultimately


<!-- trial-id: 11 -->
## Trial 11

**Recorded:** 2026-12-04T14:39:30-0500

**Tdiff predictors (5 folds):** NDVI, NDVI2, albedo, rootBareafrac, elevation, waterfrac, rootwaterfrac

**Tdev predictors (5 folds):** NDVI, NDVI2, albedo, rootBareafrac, elevation, waterfrac, rootwaterfrac

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.64357 (0.15015) | 0.39108 (0.030502) | 2.9054 | NDVI2 |
| Tdev | 0.62768 (0.13854) | 0.42384 (0.02155) | 2.3932 | NDVI2 |

**Thought:**

> with waterfrac and rootwaterfac, rmae still higher and r2 lower plus thats 7 preds


<!-- trial-id: 12 -->
## Trial 12

**Recorded:** 2026-12-04T15:32:33-0500

**RHdev predictors (5 folds):** NDVI, albedo, Bareafrac, Bheight, elevation, waterfrac

**DPdev predictors (5 folds):** NDVI, albedo, Bareafrac, Bheight, elevation, waterfrac

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.72186 (0.1833) | 0.13737 (0.01346) | 0.82792 | waterfrac |
| DPdev | 0.64656 (0.082468) | 0.33644 (0.019963) | 0.6568 | waterfrac |

**Thought:**

> RH has a super low r2 and high mae, we'll see if we cant fix that...dp with no transformation actually looks really good already


<!-- trial-id: 13 -->
## Trial 13

**Recorded:** 2026-12-04T16:15:15-0500

**RHdev predictors (5 folds):** NDVI, albedo, Bareafrac, Bheight, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI, albedo, Bareafrac, Bheight, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.70342 (0.16681) | 0.1757 (0.0054713) | 1.6978 | waterfrac2 |
| DPdev | 0.63025 (0.082483) | 0.35036 (0.028914) | 1.1098 | waterfrac2 |

**Thought:**

> barely smaller rmae and larger r2


<!-- trial-id: 14 -->
## Trial 14

**Recorded:** 2026-12-04T16:17:41-0500

**RHdev predictors (5 folds):** NDVI, albedo, Bareafrac, Bheight, elevation, waterfrac, waterfrac2

**DPdev predictors (5 folds):** NDVI, albedo, Bareafrac, Bheight, elevation, waterfrac, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.71816 (0.11295) | 0.22992 (0.036146) | 1.6215 | waterfrac2 |
| DPdev | 0.64465 (0.093167) | 0.34954 (0.02734) | 1.3728 | waterfrac2 |

**Thought:**

> better without waterfrac ando nly waterfrac2


<!-- trial-id: 15 -->
## Trial 15

**Recorded:** 2026-12-04T16:19:30-0500

**RHdev predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, Bheight, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI, NDVI2, albedo, Bareafrac, Bheight, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.68894 (0.15731) | 0.18601 (0.017257) | 3.5375 | NDVI2 |
| DPdev | 0.6315 (0.081042) | 0.34566 (0.028979) | 1.4184 | NDVI2 |

**Thought:**

> barely worse than waterfrac2 only


<!-- trial-id: 16 -->
## Trial 16

**Recorded:** 2026-12-04T16:21:35-0500

**RHdev predictors (5 folds):** NDVI2, albedo, Bareafrac, Bheight, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI2, albedo, Bareafrac, Bheight, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.68695 (0.15774) | 0.1885 (0.012825) | 1.6143 | waterfrac2 |
| DPdev | 0.62871 (0.084829) | 0.34162 (0.028648) | 1.0542 | waterfrac2 |

**Thought:**

> slightly worse r2 but a lower rmae, much lower for RH too


<!-- trial-id: 17 -->
## Trial 17

**Recorded:** 2026-12-04T16:28:14-0500

**RHdev predictors (5 folds):** NDVI2, albedo, rootalbedo, Bareafrac, Bheight, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI2, albedo, rootalbedo, Bareafrac, Bheight, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.68213 (0.15523) | 0.2046 (0.020015) | 6.6833 | rootalbedo |
| DPdev | 0.62786 (0.091297) | 0.34172 (0.031815) | 7.447 | albedo |

**Thought:**

> very slight imrovement, best so far


<!-- trial-id: 18 -->
## Trial 18

**Recorded:** 2026-12-04T16:31:36-0500

**RHdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, Bheight, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, Bheight, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.68923 (0.15821) | 0.18424 (0.012764) | 1.6248 | waterfrac2 |
| DPdev | 0.62868 (0.086846) | 0.3412 (0.028888) | 1.0503 | waterfrac2 |

**Thought:**

> not as good as 17! but really small difference


<!-- trial-id: 19 -->
## Trial 19

**Recorded:** 2026-12-04T16:38:50-0500

**RHdev predictors (5 folds):** NDVI2, threerootalbedo, Bareafrac, Bheight, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI2, threerootalbedo, Bareafrac, Bheight, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.69029 (0.15828) | 0.18278 (0.012786) | 1.6286 | waterfrac2 |
| DPdev | 0.62865 (0.087708) | 0.34105 (0.028998) | 1.0493 | waterfrac2 |

**Thought:**

> just barely worse, leave it sqrt


<!-- trial-id: 20 -->
## Trial 20

**Recorded:** 2026-12-04T16:40:11-0500

**RHdev predictors (5 folds):** NDVI2, rootalbedo, rootBareafrac, Bheight, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI2, rootalbedo, rootBareafrac, Bheight, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.69166 (0.14934) | 0.19286 (0.011825) | 1.5645 | waterfrac2 |
| DPdev | 0.63165 (0.089661) | 0.3412 (0.029723) | 1.0068 | waterfrac2 |

**Thought:**

> worse


<!-- trial-id: 21 -->
## Trial 21

**Recorded:** 2026-12-04T16:41:39-0500

**RHdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.69153 (0.15556) | 0.1879 (0.012648) | 1.6138 | waterfrac2 |
| DPdev | 0.61868 (0.068128) | 0.33963 (0.022135) | 1.0934 | waterfrac2 |

**Thought:**

> r2 down by small amount but rmae down by a whole percent, best yet


<!-- trial-id: 22 -->
## Trial 22

**Recorded:** 2026-12-04T16:43:11-0500

**RHdev predictors (5 folds):** NDVI2, rootalbedo, rootBareafrac, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI2, rootalbedo, rootBareafrac, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.69174 (0.15287) | 0.19451 (0.011448) | 1.5463 | waterfrac2 |
| DPdev | 0.61893 (0.071776) | 0.33924 (0.021888) | 1.0604 | waterfrac2 |

**Thought:**

> ever so slightly worse, bareafrac basically isnt saying anything.


<!-- trial-id: 23 -->
## Trial 23

**Recorded:** 2026-12-04T16:45:20-0500

**RHdev predictors (5 folds):** NDVI2, NDVI3, rootalbedo, Bareafrac, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI2, NDVI3, rootalbedo, Bareafrac, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.69577 (0.15611) | 0.18491 (0.016745) | 5.6494 | NDVI3 |
| DPdev | 0.62217 (0.058143) | 0.3483 (0.024322) | 1.6332 | NDVI3 |

**Thought:**

> rmae up r2 up, no good probably


<!-- trial-id: 24 -->
## Trial 24

**Recorded:** 2026-12-04T16:45:45-0500

**RHdev predictors (5 folds):** NDVI3, rootalbedo, Bareafrac, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI3, rootalbedo, Bareafrac, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.68734 (0.15236) | 0.18689 (0.02011) | 1.5754 | waterfrac2 |
| DPdev | 0.62212 (0.081574) | 0.32227 (0.023846) | 1.1299 | NDVI3 |

**Thought:**

> worse worse


<!-- trial-id: 25 -->
## Trial 25

**Recorded:** 2026-12-04T16:46:27-0500

**RHdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, elevation, waterfrac2, waterfrac3

**DPdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, elevation, waterfrac2, waterfrac3

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.72863 (0.11225) | 0.229 (0.044309) | 2.4824 | waterfrac2 |
| DPdev | 0.63384 (0.068881) | 0.33885 (0.022) | 2.11 | waterfrac3 |

**Thought:**

> nope


<!-- trial-id: 26 -->
## Trial 26

**Recorded:** 2026-12-04T16:46:41-0500

**RHdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, elevation, waterfrac3

**DPdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, elevation, waterfrac3

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.6917 (0.13876) | 0.2071 (0.013038) | 3.327 | waterfrac3 |
| DPdev | 0.62211 (0.067798) | 0.33918 (0.029442) | 2.1271 | waterfrac3 |

**Thought:**

> also no


<!-- trial-id: 27 -->
## Trial 27

**Recorded:** 2026-12-04T16:47:04-0500

**RHdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, elevation, waterfrac, waterfrac3

**DPdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, elevation, waterfrac, waterfrac3

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.71875 (0.10709) | 0.23759 (0.038911) | 1.9581 | waterfrac3 |
| DPdev | 0.63526 (0.075653) | 0.34072 (0.019288) | 1.6445 | waterfrac3 |

**Thought:**

> nope!


<!-- trial-id: 28 -->
## Trial 28

**Recorded:** 2026-12-04T16:53:56-0500

**RHdev predictors (5 folds):** NDVI2, rootalbedo, elevation, waterfrac, waterfrac3

**DPdev predictors (5 folds):** NDVI2, rootalbedo, elevation, waterfrac, waterfrac3

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.71538 (0.10055) | 0.23798 (0.040428) | 0.99049 | waterfrac3 |
| DPdev | 0.62379 (0.067732) | 0.34273 (0.020972) | 0.79545 | waterfrac3 |

**Thought:**

> #here you choose which predictors to include in the models


<!-- trial-id: 29 -->
## Trial 29

**Recorded:** 2026-12-04T16:55:17-0500

**RHdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI2, rootalbedo, Bareafrac, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.69153 (0.15556) | 0.1879 (0.012648) | 1.6138 | waterfrac2 |
| DPdev | 0.61868 (0.068128) | 0.33963 (0.022135) | 1.0934 | waterfrac2 |

**Thought:**

> _No note entered._


<!-- trial-id: 30 -->
## Trial 30

**Recorded:** 2026-12-04T16:58:02-0500

**RHdev predictors (5 folds):** NDVI2, rootalbedo, elevation, waterfrac2

**DPdev predictors (5 folds):** NDVI2, rootalbedo, elevation, waterfrac2

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| RHdev | 0.68698 (0.15244) | 0.1918 (0.010068) | 1.4284 | waterfrac2 |
| DPdev | 0.61219 (0.065445) | 0.34256 (0.023465) | 0.96248 | waterfrac2 |

**Thought:**

> best r2 and rmae!


<!-- trial-id: 31 -->
## Trial 31

**Recorded:** 2026-12-04T18:59:50-0500

**Tdiff predictors (5 folds):** albedo, rootBareafrac, elevation, rootwaterfrac

**Tdev predictors (5 folds):** albedo, rootBareafrac, elevation, rootwaterfrac

| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |
| --- | ---: | ---: | ---: | --- |
| Tdiff | 0.65284 (0.1107) | 0.34734 (0.013697) | 0.38269 | (Intercept) |
| Tdev | 0.63621 (0.10276) | 0.36002 (0.004037) | 0.26483 | (Intercept) |

**Thought:**

> source("C:/Users/terra/project_b/scripts/07_report_figures.R", echo = TRUE)

