# What can a fit to a real survey be used for?

Fit ALSCL and ACL to the North Sea whiting (*Merlangius merlangus*) survey index for 1983 to 2026. Both fits track some of the changes in spawning stock biomass and recruitment. Their estimates of fishing mortality depend strongly on the assumed natural mortality and survey catchability.

Use age readings and the assessment by the International Council for the Exploration of the Sea (ICES) to check where the fits agree or differ. Both comparisons draw on the same first-quarter survey as the fits. They help assess consistency but cannot establish accuracy independently.

First [install ALSCL](getting-started.html) and review the convergence diagnostics (gradient, Hessian and covariance matrices, and parameters at a bound or limit) in [Understand your first fit](first-model.html). One optimization run on the full series took about 3 minutes on an Apple M2 Pro, so step 1 uses a shorter series.

The scripts [whiting_case.R](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/whiting_case.R) and [whiting_case_report.R](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/whiting_case_report.R) reproduce the analysis. See [numbers.csv](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/whiting-case/numbers.csv) for the recorded results.

<h2 id="quick">1. Run a short series first</h2>

```r
library(ALSCL)
x <- whiting_example
short <- x
for (tab in c("data.CatL", "data.wgt", "data.mat")) short[[tab]] <- x[[tab]][, 1:21]
check_alscl_data(short, "alscl")$summary
quick <- run_alscl(short, nstarts = 3, ncores = 3, start_spread = 0.5)
quick$start_diagnostics[, c("start_id", "objective", "convergence")]
quick$diagnostics$numerical_ok
```

`whiting_example` is an input list. It holds the survey index table `data.CatL`, the weight table `data.wgt` and the maturity table `data.mat` for 18 length bins and 44 years, the settings in `fit_args` and `fit_config`, and the tables that steps 5 and 6 use for checks. `short` keeps the `LengthBin` column and the first 20 years, 1983-2002, with the same settings. It is a subset for speed. With it you can run the code of this page in a few minutes before you start the complete series.

`check_alscl_data()` should show 18 length bins, 20 time steps, 360 positive observations and 13 free fixed-effect parameters. In the recorded run the optimizations from the three sets of starting values ended at the same objective (the negative log-likelihood), 245.56, and `numerical_ok` was `TRUE`. On an Apple M2 Pro the fit took 52 seconds with three sets of starting values on three cores. About 25 of these seconds went into compiling the model, which later fits do not repeat. With fewer cores, lower `ncores`; the optimization runs then follow one another. The results in the following steps are those of the complete series `x` and differ from those of `short`.

For an optional check, fit ACL to the same 20 years. If your computer cannot start parallel workers, set `ncores = 1` in both calls and keep all three sets of starting values.

```r
a_short <- run_acl(short, nstarts = 3, ncores = 1, start_spread = 0.5, silent = TRUE)
a_short$start_diagnostics[, c("start_id", "objective", "convergence")]
a_short$diagnostics[c("numerical_ok", "issues", "advice")]
pair <- compare_models(a_short, quick, short$data.CatL)
pair$comparison[c("eligible", "issues", "preferred")]
```

In a single-core run, all three ACL optimization runs returned code 0, yet `numerical_ok` was `FALSE`. The standard deviation of the initial log-number-at-age deviations and the recruitment correlation were both close to zero. If you see this warning, inspect `issues` and `advice` before interpreting the estimates. The comparison reports AIC but leaves `preferred` empty (`NULL`) because the ACL fit failed the convergence diagnostics. Check the complete series separately.

<h2 id="data">2. Read where the data and the fixed inputs come from</h2>

```r
x$provenance[c("survey", "areas", "gear", "index", "incomplete_years")]
subset(x$survey_coverage, hauls_missing > 2)
x$fit_args[c("rec.age", "nage", "M", "sel_L50", "sel_L95")]
as.list(x$provenance$settings)
as.list(x$provenance$citation)
```

The [ICES Database of Trawl Surveys (DATRAS)](https://datras.ices.dk/) provides the first-quarter records for the North Sea International Bottom Trawl Survey (NS-IBTS). We used hauls recorded as GOV (Grande Ouverture Verticale) bottom trawls in roundfish areas 1 to 7.

For each year and 1-cm length class, average the number of fish caught per hour across hauls within each ICES statistical rectangle. Include zero catches. Then average those means, giving **each sampled rectangle equal weight**. Sum over the length classes in each bin. For sources, extraction dates and the CC BY 4.0 licence covering these public data, see `x$provenance` and `?whiting_example`.

The fits use one quarter of one survey and no commercial catch data. Across all areas and gears, the DATRAS catch-per-hour product lacks 63 of 398 valid hauls in 2009 and 56 of 389 in 2012. These counts in `x$survey_coverage$hauls_missing` refer to the full survey before filtering for area and gear.

The survey began changing trawls in 2025. The index for 2025 and 2026 does not separate hauls made with the new trawl. We also use the same weight and maturity curves in every year.

Both models fit the survey index at length. Its scale depends on both abundance and catchability. To estimate fishing mortality (F), we specify a natural mortality rate (M) and a survey catchability curve for each fit ([Zhang and Cadigan 2022](https://doi.org/10.1111/faf.12673)). Record the basis for these choices in `x$provenance$settings`.

| Input | Value | How it was chosen |
|---|---|---|
| Length bins | 2 cm, labelled 9 to 43 | The smallest of 1, 2 and 5 cm with which the central 98% of the index spans at most 24 bins; the first and the last bin hold all smaller and all larger fish |
| `rec.age`, `nage` | 1, 10 | Age 1 is the youngest age in the quarter 1 index; with 10 age classes the last one, a plus group, holds about 1% of a cohort under M alone |
| `M` | 0.50 per year | We used 4.899 × `tmax^(-0.916)` ([Then et al. 2015](https://doi.org/10.1093/icesjms/fsu136)). For this example we chose tmax = 12 years, the oldest age with at least three readings |
| `sel_L50`, `sel_L95` | 10 cm, 14 cm | We assume first-quarter relative catchability rises to 50% and 95% at these lengths. Step 7 keeps this assumption |
| `cv_len`, coefficient of variation of length at age | Fixed at 0.15 | The mean of the coefficients for ages 1 to 3 was 0.148 in the age readings |
| Growth parameters Linf (asymptotic length), k (growth rate parameter) and t0 (theoretical age at zero length) | estimated | Starting values from the age readings; `t0_lower = -2` lets the t0 of ALSCL be negative |

![Survey index of North Sea whiting by year and length bin](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/index.png?raw=true)

The heat map shows the log10 survey index by year and length bin. The index summed over length ranges from 339 fish per hour in 2007 to 2,360 in 1989, and the number of hauls per year from 192 to 491.

<h2 id="fit">3. Fit the complete series from several sets of starting values</h2>

```r
b <- run_alscl(x, nstarts = 5, ncores = 2, start_spread = 0.5)
b$start_diagnostics[, c("start_id", "objective", "convergence")]
b$start_summary[c("converged", "agree_with_best", "objective_range")]
b$diagnostics[c("numerical_ok", "issues", "advice")]
b$diagnostics$plausibility
plot_residuals(b, facet_by = "length", facet_ncol = 6)
```

`nstarts = 5` runs the optimization from five sets of starting values, and `ncores = 2` does two of these runs at a time. `start_spread = 0.5` is the standard deviation of the normal deviates that are added to the second and later sets of starting values on the working scale (log or logit); the default is 0.15. The fit keeps the run with the lowest objective.

Each run needs about 5 GB of memory, so this call needs about 10 GB. With about 24 GB of free memory, `ncores = 5` does all five runs at once and takes less time. The results do not depend on the number of workers ([Memory of a fit with TMBad](speed.html#memory)).

Four runs reached 722.59. The other stopped at 755.72 with the coefficient of variation of the growth increment, cv_grow, at its lower bound of 0.01. This last solution would have failed the convergence diagnostics. With two workers the fit took 6.6 minutes on an Apple M2 Pro.

The message “runs from different starting values reached different optima” in `b$diagnostics$issues` refers to the differences among these runs. The retained solution passed the checks (`numerical_ok` was `TRUE`). Both `advice` and `plausibility` were empty.

Check `b$start_summary$agree_with_best`. If only one run reached the lowest objective, try more sets of starting values. Agreement makes the solution more reproducible but cannot establish a global minimum. Read any entries in `advice` before refitting, as in step 4.

![Residuals of the log survey index by length bin, ALSCL](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/residuals.png?raw=true)

Several length bins show runs of residuals with the same sign. Mean residuals were 0.53 at 9 cm, 0.27 for 23 to 29 cm and -0.40 for 13 to 17 cm.

In the same year, residuals in neighbouring bins had a mean correlation of 0.54. The model assumes independent observation errors. The convergence diagnostics do not assess these patterns, and the reported standard errors may understate uncertainty.

<h2 id="acl">4. Fit ACL and follow its advice</h2>

```r
a <- run_acl(x, nstarts = 5, ncores = 5, start_spread = 0.5)
a$diagnostics[c("numerical_ok", "issues", "advice")]
a$diagnostics$plausibility$note
a2 <- run_acl(x,
  parameters = c(x$fit_config$acl$parameters, list(log_std_log_N0 = -3)),
  map = c(x$fit_config$acl$map, list(log_std_log_N0 = factor(NA))),
  nstarts = 5, ncores = 5, start_spread = 0.5)
a2$diagnostics[c("numerical_ok", "issues")]
```

All five ACL optimization runs ended at the same objective, 736.88, with a positive definite Hessian, and the fit still failed the convergence diagnostics. The standard deviation of the initial log-number-at-age deviations was estimated at 0.00002, which is zero in practice. Such a parameter has not reached a bound of the optimizer, but the data do not determine it. `a$diagnostics$advice` says to fix `log_std_log_N0` with `map` at a chosen value and to refit.

The second call follows the advice with a standard deviation of exp(-3) = 0.05. An explicit `map` or `parameters` argument replaces the one stored in the input list, so the second call repeats the stored entries in both arguments. The objective changed by 0.08, the estimates of Linf, k and t0 changed by less than 0.001, and `numerical_ok` was `TRUE`. Three entries remained in `issues` that do not fail the checks: a correlation of 0.96 between the estimates of k and t0, additional Newton steps after the optimization that stopped at a maximum gradient of 0.00001, above their tolerance, and one run that stopped at an objective of 1308.

One plausibility note stayed in both ACL fits. The initial total mortality rate was estimated at 0.34 per year, below the assumed M of 0.5. The numbers at age of 1983 then decline with age more slowly than natural mortality alone would give, which can come from the assumed M, from the assumed survey catchability, or from recruitment that decreased in the years before 1983. The note does not change the verdict of the checks; report it with the fit. ALSCL estimated 0.88 per year.

The ALSCL objective was 722.59 with 13 estimated fixed-effect parameters. The refitted ACL objective was 736.96 with 9. The lower objective alone cannot establish which model describes the stock better. Steps 5 and 6 compare the fits with survey age readings and the ICES assessment.

<h2 id="growth">5. Compare mean length at age with age readings</h2>

```r
by_age <- function(fit) {
  la <- length_at_age(fit, "survey")
  tapply(la$mean_length, la$age, mean)
}
readings <- subset(x$age_readings$length_at_age, period == "1983-2026")
round(cbind(readings = readings$mean_length, ALSCL = by_age(b), ACL = by_age(a2)), 1)
```

The survey collects otoliths by length class. A simple mean across aged fish can therefore misrepresent the survey catch. To calculate `x$age_readings$length_at_age`, first multiply each 1-cm class index by the proportions at age in that year's age-length key. Use those indices as weights for the length midpoints at each age.

Compare with `length_at_age(fit, "survey")`, which weights numbers at length by survey catchability. The likelihood uses the index at length. The age readings helped set M, `cv_len` and the growth starting values, so this comparison checks consistency.

The code averages fitted values over all 44 years. For the age readings, a year counts only if at least five fish of that age were aged. Ages 1 to 6 have 44 years each, ages 7, 8 and 9 have 43, 36 and 21. The table omits age 10 because the model pools ages 10 and older.

Use mean length at age to compare growth. In ACL, Linf, k and t0 describe the von Bertalanffy curve for mean length at age. In ALSCL, Linf and k determine growth increments at length and, with t0, the mean length of recruits. These different roles matter when interpreting Linf (53.1 cm for ALSCL and 33.9 cm for ACL) and k (0.17 and 0.43 per year).

| Age (years) | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|
| Age readings (cm) | 17.0 | 23.2 | 27.3 | 30.0 | 32.0 | 33.1 | 33.8 | 35.0 | 34.1 |
| ALSCL (cm) | 15.8 | 22.1 | 27.1 | 30.5 | 33.5 | 36.2 | 38.5 | 40.4 | 41.8 |
| ACL (cm) | 15.7 | 22.0 | 26.2 | 28.9 | 30.6 | 31.8 | 32.5 | 33.0 | 33.3 |

![Mean length at age of North Sea whiting: age readings, ALSCL and ACL](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/length_at_age.png?raw=true)

ALSCL lies within 1.3 cm of the age readings at ages 1 to 4. From age 5 it lies above them, by 1.5 cm at age 5 and by 7.7 cm at age 9. ACL lies 0.9 to 2.0 cm below the age readings at every age and follows their shape. Both models lie more than 1 cm below the age readings at ages 1 and 2.

Lengths overlap among older ages. Slow growth or high mortality of larger fish can both lead to few large fish in the survey. Here ALSCL estimates greater lengths at older ages and higher fishing mortality at ages 2 to 5 (step 6). From age 6, the ACL means are closer to the age readings.

Mean length at age 5 ranges from 30.2 to 33.5 cm across decades. Both models use the same growth parameters throughout the series. For these data the readings support the ALSCL means most clearly at ages 1 to 4. Differences at older ages also need to be interpreted in light of the fewer years with age readings.

<h2 id="assessment">6. Compare trends and mortality with the assessment</h2>

```r
ices <- x$ices$assessment
at <- function(v, lag = 0) v[match(b$year - lag, ices$year)]
cor(log(b$report$SSB), log(at(ices$ssb)))
cor(log(b$report$Rec), log(at(ices$recruitment_age0, lag = 1)))
maturity <- x$ices$maturity[c(1:6, 6, 6, 6, 6), as.character(pmin(pmax(b$year, 1991), 2021))]
cor(log(ssb_at_age(b, maturity)$SSB), log(at(ices$ssb)))
catch <- relative_catch(b, years = 1983:2025)
keep <- !catch$extrapolated
cor(log(catch$catch_weight[keep]), log(at(ices$catch)[keep]))
```

The [2026 ICES assessment](https://standardgraphs.ices.dk/ViewSourceData.aspx?key=22488) covers whiting in the North Sea and eastern English Channel (Subarea 4 and Division 7.d). It uses catch at age and model-based indices for quarters 1 and 3. The first-quarter survey overlaps with ours ([ICES 2026, section 22.5](https://doi.org/10.17895/ices.pub.32676345.v2)).

In `x$ices$assessment`, spawning stock biomass (SSB) and catch are in tonnes, recruitment at age 0 is in thousands of fish and F is the annual mean rate across ages 2 to 5. The survey fits estimate SSB and recruitment on a relative scale. Compare trends by correlating the log series. Match age 1 in each survey year to age 0 in the previous ICES year.

`ssb_at_age()` recalculates SSB with ICES maturity at age (Table 22.14). Use the 6+ value from age 6 onwards and the nearest available year outside 1991 to 2021. `relative_catch()` divides fitted catch by its mean for 1983 to 2025. Exclude 2026 from the catch and F comparisons because ICES reports neither for that year.

| Comparison with the assessment | ALSCL | ACL | ICES |
|---|---|---|---|
| Correlation of log SSB | 0.74 | 0.72 | |
| Correlation of log SSB, maturity at age of the assessment | 0.74 | 0.71 | |
| Correlation of log recruitment | 0.67 | 0.67 | |
| Correlation of log catch in weight | 0.62 | 0.71 | |
| Mean F at ages 2 to 5 (per year), 1983-1999 | 0.62 | 0.57 | 0.51 |
| Mean F at ages 2 to 5 (per year), 2000-2012 | 0.44 | 0.31 | 0.21 |
| Mean F at ages 2 to 5 (per year), 2013-2025 | 0.36 | 0.12 | 0.18 |

![Spawning stock biomass, recruitment and mean fishing mortality rate of North Sea whiting: ALSCL and the ICES assessment](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/ices_comparison.png?raw=true)

The trends of SSB and recruitment agree in part with the assessment, with correlations of 0.67 to 0.74 for ALSCL. SSB is lowest in 2006 in the ALSCL fit and in 2009 in the assessment, and rises afterwards in both. The two differ in the recent level. Mean SSB of 2017-2026 divided by that of 1983-1992 is 0.87 for ALSCL and 1.22 for the assessment. The maturity at age of the assessment in place of maturity at length changes the correlation by less than 0.01.

ALSCL estimates higher F than ICES in every period, about twice as high after 2000. The rank correlation is 0.31. ACL is closer to ICES in the first two periods and lower in the last.

The estimate of total mortality depends on the assumed survey catchability. Subtracting the assumed M gives F. Step 7 shows how sensitive F is to these choices.

To measure how fast each cohort declines in the survey, divide its index at age a in year t by its index at age a + 1 in year t + 1. Average the natural logs of these ratios over starting ages 2 to 5 and the starting years shown below. The first three estimates use the age-length key (`x$age_readings$index_at_age`) or the fitted indices at age. They show how each method assigns the same survey information to ages.

The last column adds the available ICES means of F and M for ages 2 to 5. For the last row, F covers 2013 to 2025 and the M table covers only 2013 to 2022. Treat 0.73 as an approximate comparison across those different periods.

| Starting years | Age readings | ALSCL | ACL | Mean ICES F + mean ICES M |
|---|---|---|---|---|
| 1983-1999 | 1.05 | 1.12 | 1.07 | 1.03 |
| 2000-2012 | 0.78 | 0.94 | 0.81 | 0.76 |
| 2013-2025 | 0.95 | 0.86 | 0.62 | 0.73 |

ALSCL is within 0.17 per year of the age readings in every period. ACL is within 0.04 per year in the first two periods but falls to 0.62 in the last, compared with 0.95 from the age readings. Changes in catchability as a cohort ages can make this apparent decline differ from the stock's total mortality rate.

<h2 id="sensitivity">7. Change two fixed inputs</h2>

```r
M_age <- x$ices$M[c(1:6, 6, 6, 6, 6), ]
M_ices <- cbind(M_age, M_age[, rep("2022", 4)])
dimnames(M_ices) <- list(age = 1:10, year = 1983:2026)
b_M <- run_alscl(x, M = M_ices, nstarts = 3, ncores = 3, start_spread = 0.5)
q_dome <- survey_catchability(x$fit_args$len_mid, "dome", L50 = 10, L95 = 14,
                              L50_desc = 29.5, L95_desc = 22, minimum = 0.22)
b_q <- run_alscl(x, survey_q = q_dome, sel_L50 = NULL, sel_L95 = NULL,
                 nstarts = 3, ncores = 2, start_spread = 0.5)
c(M_ices = b_M$diagnostics$numerical_ok, q_dome = b_q$diagnostics$numerical_ok)
```

With M by age, each run of the first fit would need about 10 GB of memory. This is more than the limit of 8 GB, so ALSCL uses a compressed form of TMB that needs less than 1 GB and takes longer. Each run of the second fit needs about 5 GB, so only two of them run at the same time.

**Vary natural mortality.** The base model is the ALSCL fit `b` of step 3, whose results this page reports. Replace its constant M with the multispecies estimates in `x$ices$M` ([ICES 2026, Table 22.15](https://doi.org/10.17895/ices.pub.32676345.v2)). The matrix has one row per age class and one column per year. Use the 6+ values for ages 6 to 10. Over 1983 to 2022, mean M was 1.18 per year at age 1, 0.66 at age 2 and 0.40 at ages 6 and older.

For this sensitivity fit we repeated the 2022 values in 2023 to 2026. ICES projects M in the stock assessment model (SAM) using a Gaussian Markov random field (section 22.5.5).

**Reduce catchability for large fish.** The appendix of [Fraser et al. (2007)](https://doi.org/10.1093/icesjms/fsm145) gives a piecewise curve for whiting caught by the GOV trawl in **quarter 3**. Catchability is constant up to 21 cm, declines linearly from 22 to 37 cm and levels off from 38 cm at about 0.224 of the initial value.

For **quarter 1** we use a smooth double-logistic curve as a sensitivity scenario. The ascending limb retains the assumed 10 and 14 cm settings. For the descending limb we chose `L95_desc = 22`, `L50_desc = 29.5` and `minimum = 0.22` to approximate the shape for larger fish. These are scenario settings. `survey_catchability()` normalizes the curve to a peak of 1. When supplying `survey_q`, set `sel_L50` and `sel_L95` to `NULL`.

![Survey catchability at length and natural mortality rate at age in the base model and in the two sensitivity fits](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/sensitivity_inputs.png?raw=true)

| Result | Base model | Natural mortality rate by age and year | Catchability declining with length |
|---|---|---|---|
| Objective | 722.59 | 857.41 | 752.76 |
| Runs that reached the lowest objective | 4 of 5 | 3 of 3 | 2 of 3 |
| Mean F at ages 2 to 5 (per year), 1983-1999 | 0.62 | 0.54 | 0.37 |
| Mean F at ages 2 to 5 (per year), 2000-2012 | 0.44 | 0.33 | 0.21 |
| Mean F at ages 2 to 5 (per year), 2013-2025 | 0.36 | 0.28 | 0.08 |
| Correlation of log SSB with the base model | | 0.99 | 0.97 |
| Correlation of log recruitment with the base model | | 0.99 | 1.00 |
| Mean SSB divided by that of the base model | 1 | 0.92 | 1.66 |
| Mean recruitment divided by that of the base model | 1 | 1.48 | 1.13 |
| Mean length at age 7 (cm); age readings 33.8 | 38.5 | 38.3 | 38.6 |

![Spawning stock biomass, recruitment and mean fishing mortality rate in the base model and in the two sensitivity fits](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/sensitivity_results.png?raw=true)

Neither sensitivity fit passed the convergence diagnostics. In both, the 95% Wald interval of the recruitment correlation (`logit_log_R`) covers nearly the whole range from 0 to 1, so the survey does not determine this parameter. The other checks were met. In the base model the interval passes the check, yet it still runs from 0.00005 to 0.98.

Use these two fits only to see how the estimates respond to the inputs. Before reporting such a fit, check the likelihood with `profile_model()`, or fix the correlation and refit.

The log series for SSB and recruitment have correlations of 0.97 to 1.00 with the base model. Their means changed substantially. With M varying by age and year, mean recruitment was 1.48 times that of the base model. With lower catchability of large fish, mean SSB was 1.66 times that of the base model.

For 2013 to 2025, mean F at ages 2 to 5 was 0.36, 0.28 and 0.08 per year in the three fits, compared with 0.18 in the ICES assessment. Mean length at age 7 remained 4 to 5 cm above the age readings in all three fits.

The objectives increased by 135 and 30. Survey data alone may confound natural mortality, fishery selectivity and survey catchability ([Cook 2013](https://doi.org/10.1016/j.fishres.2013.01.003)). Use biological and survey evidence when choosing M and the catchability curve.

[Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673) express F on an absolute scale. The range of estimates here shows why a reported F should include the assumptions about M and survey catchability.

<h2 id="use">8. Decide what to report</h2>

```r
estimates <- extract_estimates(b)
subset(estimates, quantity %in% c("SSB", "Rec") & year >= 2022,
       c(quantity, year, estimate, conf_low, conf_high))
tail(relative_catch(b), 3)
save_assessment(b, "whiting_alscl.rds")
```

`extract_estimates()` returns SSB and recruitment with intervals. `relative_catch()` divides catch by its mean. The last year's catch has `extrapolated = TRUE` because there is no subsequent survey observation. `save_assessment()` saves the fit for later use.

The table summarizes the results of the ALSCL base model. Repeat the checks before interpreting results for another survey.

| Output | Use | Basis on this page |
|---|---|---|
| Recruitment by year | Trend | The log survey index at age 1 from the fit and that from the age-length key correlate at 0.77. Log recruitment correlates at 0.67 with ICES, and at 0.99 and 1.00 between the base model and the other two fits in step 7 |
| SSB | Trend, as a relative series | Correlation of 0.74 with the assessment, and of 0.97 and 0.99 between the base model and the other two fits |
| Mean length at ages 1 to 4 | As the survey sees it | Within 1.3 cm of the age readings |
| Apparent total mortality rate from the survey, ages 2 to 5 | As a rate of decline of the index, not as the total mortality rate of the stock | Within 0.17 per year of the age readings in each period |
| Level of F and of catch | Do not use | F is total mortality minus the assumed M; 0.08 to 0.36 per year in 2013-2025 among the three fits |
| Absolute SSB and recruitment | Report as relative series | The survey supplies a relative scale. In step 7 mean SSB reached 1.66 times and mean recruitment 1.48 times that of the base model |
| Linf and mean length from age 5 | Interpret growth cautiously | At ages 5 to 9 the fitted means exceed the age-reading means by 1.5 to 7.7 cm |
| Standard errors and intervals | Conditional on the fixed inputs and error model | They exclude uncertainty in the fixed inputs. Correlated residuals in neighbouring bins (0.54) may also affect precision |

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Lay out your own tables and settings | [How do I fit my own survey data?](case-fit-survey.html) |
| Read the convergence diagnostics, the advice and the plausibility notes | [Judge whether a fit can be used](diagnostics.html) |
| Choose starting values, bounds and the parameters to fix | [Choose the fitting settings](fitting-controls.html) |
| Compare ACL and ALSCL on data with known true values | [Do ACL and ALSCL give different answers?](case-compare-assessments.html) |
| Run fits with other values of M as scenarios | [How sensitive is an assessment, and what happens under future F scenarios?](case-sensitivity-projection.html) |
| Refit after removing the last years | [Run a retrospective analysis](retrospectives.html) |
