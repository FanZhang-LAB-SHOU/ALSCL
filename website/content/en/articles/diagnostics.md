# Judge whether a fit can be used

Use the input list `x`, ACL fit `a` and ALSCL fit `b` from [Understand your first fit](first-model.html). Start with the convergence diagnostics, which check the gradient, the Hessian and covariance matrices, and whether a parameter is at a bound or limit. Then examine residuals, compare fits and vary the fixed inputs. Section 5 covers stability over time. The examples use `b` for individual checks. You can repeat them with `a`.

<h2 id="numerical">1. Convergence diagnostics</h2>

```r
diagnose_model(x$data.CatL, b)
b$diagnostics$issues
b$diagnostics$notes
b$diagnostics$high_correlations
b$refinement$status
b$start_diagnostics
```

**Read `b$diagnostics$numerical_ok` first.** It is `TRUE` when the fit passes the convergence diagnostics: the maximum absolute gradient is finite and below 0.001, the Hessian and covariance matrices are positive definite, the model output contains no nonfinite values, and no parameter is at a bound or effectively at its limit.

`diagnose_model()` prints these checks and the original `nlminb()` code. The code alone does not determine the outcome. For example, `nlminb()` may stop at its iteration limit and the additional Newton steps that follow may bring the gradient below tolerance. The `converged` columns returned by `self_test()` and `summarize_simulations()` are a smaller check: the fit returned no error, its objective is finite and its maximum absolute gradient is below 0.001.

| Where to look | What to check |
|---|---|
| `b$diagnostics$issues` | Review every flag. If a fit fails with a nonzero optimizer code, the code and message come first. |
| `b$diagnostics$notes` | If the fit passes with a nonzero code, read the explanation here or in `summary(b)`. |
| `b$diagnostics$high_correlations` | Check parameter pairs with an absolute estimated correlation of at least 0.95. Strong correlations alone do not cause failure. |
| `b$refinement$status` | `"gradient_tolerance"` means the additional Newton steps after `nlminb()` reached their stricter gradient target of 1 × 10⁻⁶. |
| `b$start_diagnostics` | Compare the objective values across the sets of starting values. |

For `b`, `issues` and `notes` are empty, `high_correlations` has no rows and the status of the additional Newton steps is `"gradient_tolerance"`. There is only one row in `start_diagnostics` because the example used one set of starting values.

**If a check fails**, change one setting at a time. Try more sets of starting values (`nstarts = 4`), check scales and bounds, and use likelihood profiles for poorly determined parameters. With supporting evidence, fix a parameter or share F across groups within each time step (`F_structure = "year"`). See [Choose the fitting settings](fitting-controls.html) and compare the fits in step 3.

**If a fit passes**, it can still be a local optimum or have poorly identified parameters. Before reporting results, use several sets of starting values with a wider `start_spread` and read `b$start_summary` ([optimizer settings](fitting-controls.html#optimizer)). [Carvalho et al. (2021), section 2.1](https://repository.library.noaa.gov/view/noaa/32687/noaa_32687_DS1.pdf) explain why several diagnostics are needed.

<h3 id="limits">Parameters at their limit, advice and plausibility notes</h3>

```r
# Estimate the correlation of F across ages. The estimate approaches 1.
cfg <- x$fit_config$acl
cfg$map["logit_log_F_a"] <- list(NULL)
a_limit <- run_acl(x, map = cfg$map, silent = TRUE)
a_limit$diagnostics$numerical_ok
a_limit$diagnostics$limit_parameters[, c("parameter", "estimate", "natural")]
a_limit$diagnostics$advice
# A fit that passes with a note: M is set above the initial total mortality rate
a_note <- run_acl(x, M = 0.5, silent = TRUE)
a_note$diagnostics$numerical_ok
a_note$diagnostics$plausibility[, c("check", "parameter", "value", "threshold")]
a_note$diagnostics$plausibility$note
a_note$diagnostics$check_thresholds
```

**A parameter near its limit.** In `a_limit` the estimated correlation of F across ages is 19.1 on the logit scale, which corresponds to a correlation very close to 1. The covariance matrix also fails the positive-definiteness check. Here `numerical_ok` is `FALSE`.

Check `fit$diagnostics$report_ok` before using estimates. Nonfinite values in model output, estimates or requested standard errors cause the fit to fail the convergence diagnostics. A standard error deliberately omitted by the selected reporting level is excluded from this check.

If an estimated correlation is within 0.0001 of either endpoint, or its 95% Wald interval on the logit scale covers both −15 and 15, the fit fails the convergence diagnostics. `extract_parameters()` and `summary()` retain that estimate but show `NA` for its standard error and interval. The raw covariance remains in `fit$vcov`. If negative correlations are plausible, compare a separate fit with `structure = list(correlation_range = "symmetric")`. This changes the range of all AR(1) correlations and is never selected automatically.

A parameter can approach a limit on its natural scale before reaching an optimizer bound. `diagnostics$limit_parameters` reports the value on both the natural scale and the working scale (log or logit). The package checks the following transformed values as well as natural-scale boundaries.

| Parameter on the working scale | What the threshold means |
|---|---|
| `log_t0` below -10 in ALSCL | `t0` is less than 0.00005 years above `t0_lower`. |
| Log standard deviation or log coefficient of variation below -9 | The standard deviation or coefficient of variation is below 0.00013. |
| Absolute logit correlation above 15 | The correlation is very close to one end of its range. |

The natural-scale check also flags correlations within 0.0001 of either endpoint and standard deviations or coefficients of variation of 0.0001 or less.

**What to try.** Read `diagnostics$advice` or `summary()`. A boundary estimate can indicate problems with the data or model structure ([Carvalho et al. 2021](https://doi.org/10.1016/j.fishres.2021.105959)). A small variance estimate alone does not establish that the process has no variation.

- If independent evidence supports a fixed value, set it with `map` and refit.
- For a correlation near the lower limit of 0, [allow negative correlations](fitting-controls.html#correlation-range) with `structure = list(correlation_range = "symmetric")` if appropriate.
- If `t0` is close to `t0_lower`, consider lowering that limit. If it reaches the upper bound, check the implied mean length of recruits.
- ACL has five default upper bounds below those of ALSCL. If a fit stops at one of them, review the [bounds](fitting-controls.html#starts) and consider `bounds = "wide"`.

**A fit with a plausibility note.** In `a_note`, `M = 0.5` exceeds the estimated initial total mortality rate of 0.49 per time step. The fit passes the convergence diagnostics but warrants a review of the inputs.

The four notes below leave `numerical_ok` unchanged. Except for the mean length of recruits, these checks apply only to estimated parameters.

| Check | A note is given when | What to examine |
|---|---|---|
| `recruit_length` | The mean length of recruits, calculated from `Linf`, `k`, `t0` and `rec.age`, lies more than two length-bin widths below the lower border of the second length bin | Whether `rec.age` is the age of the smallest fish in the survey index, and the growth parameters |
| `observation_sd` | The estimated standard deviation of the observation error on the log scale is above 0.9 | The residuals, and the settings for growth and survey catchability |
| `growth_cv` | The estimated coefficient of variation of length at age (`cv_len`) or growth increment (`cv_grow` in ALSCL) exceeds 0.3 | Compare fitted length at age with [independent age data](assessment-workflows.html#outputs). Fix the parameter only if those data support a value. |
| `initial_Z` | The estimated initial total mortality rate is below the smallest natural mortality rate | `M`, the survey catchability, and whether recruitment decreased before the first time step |

The 0.10 to 0.25 range mentioned in the `cv_len` note comes from the example parameter bounds for young and old fish in the [Stock Synthesis 3.30.26 manual, section 8.5.10](https://nmfs-ost.github.io/ss3-doc/SS330_User_Manual_release.html#read-biology-parameters). These bounds apply to that example. Use age data for your stock to assess whether its fitted variation in length is plausible.

The thresholds are stored in `diagnostics$check_thresholds`. They are screening values chosen for this package and are not taken from the literature. `diagnose_model()` reports the number of parameters at their limit and the number of notes, and `summarize_simulations()` counts a parameter at its limit among the reasons for failure. A fit saved with `save_assessment()` that passed an earlier version of the convergence diagnostics can fail the current ones if the Wald interval for an estimated correlation spans both practical limits. A recorded failure stays a failure.

<h3 id="recruitment-ci">How sensitive is the interval for mean log recruitment?</h3>

For short surveys, compare the default Wald interval with `mean_log_R_ci = "t"`. This changes only the interval for mean log recruitment. On the natural scale the endpoints describe median recruitment, `exp(mean_log_R)`. Annual recruitment intervals and the reported standard errors stay the same.

Use this approximation only when the fit passes the convergence diagnostics, estimates both `mean_log_R` and the recruitment process standard deviation, fixes the recruitment AR(1) coefficient (`logit_log_R`) and allows a separate recruitment deviation at each time step. Each step needs at least one positive survey observation. Fix the correlation only when independent information supports the value.

```r
wald <- extract_parameters(b, scale = "internal")
small <- extract_parameters(b, scale = "internal", mean_log_R_ci = "t")
rbind(wald = subset(wald, parameter == "mean_log_R"),
      t = subset(small, parameter == "mean_log_R"))
```

For n model time steps the half-width on the log scale is `qt((1 + conf_level) / 2, n - 1) * sqrt(n / (n - 1)) * SE`. The formula follows from fitting a mean to directly observed Gaussian values with a known correlation matrix. The square root changes the variance divisor from n to n − 1. In ACL and ALSCL recruitment is inferred from the survey, so coverage can differ from the nominal level.

To check coverage of mean log recruitment, set `process = "resample"` so each simulation draws new recruitment deviations. Compare `mean_log_R_ci = "wald"` and `mean_log_R_ci = "t"` with the same seed and number of simulations. Read the `mean_log_R` row in `parameter_summary` alongside the number of refits that passed in `screen`. Failed refits have no t interval and do not enter the coverage calculation.

<h3 id="recruitment-ar1">When the recruitment correlation is also estimated</h3>

If the model estimates both `mean_log_R` and `logit_log_R`, a short series tends to underestimate the correlation. The Wald standard error of `mean_log_R` is then too small, and the Wald interval covers the true mean less often than the nominal level. The profile likelihood interval lets the correlation and the process standard deviation change with the mean.

The example below fits ACL to the same simulated survey in `x`. It releases `logit_log_R` in the map and allows positive and negative correlations. On this scale the starting value 0 corresponds to a correlation of 0. The original fit `a` is unchanged.

```r
cfg <- x$fit_config$acl
cfg$map["logit_log_R"] <- list(NULL)
cfg$parameters$logit_log_R <- 0
fit <- run_acl(x, parameters = cfg$parameters, map = cfg$map,
               structure = list(correlation_range = "symmetric"), silent = TRUE)
fit$diagnostics$numerical_ok
p <- extract_parameters(fit, scale = "internal", mean_log_R_ci = "profile")
subset(p, parameter == "mean_log_R")
attr(p, "profile_n")
attr(p, "cutoff")
attr(p, "profile_endpoints")
attr(p, "profile_info")
attr(p, "profile")
```

`attr(p, "profile_info")$full_values` lists refits on the log scale with full standard errors. By default this is every search point. For a saved fit with an unverified recipe or a changed implementation, the function first checks that refitting at the estimate reproduces the objective. A discrepancy above 0.000001 in either direction stops the profile. See [how the profile search works](speed.html).

With `mean_log_R_ci = "profile"`, a refit holds `mean_log_R` fixed and estimates the remaining free parameters, including the recruitment correlation if it is free. In `attr(p, "profile")`, r is the signed square root of twice the increase in negative log likelihood from the original optimum. The interval includes values where |r| does not exceed `c = sqrt(n * log(1 + q^2 / (n - 1)))`, with `q = qt((1 + conf_level) / 2, n - 1)`. For n independent normal observations with unknown variance this gives the t interval for the mean. For these stock assessment models it is an approximation.

`profile_n` counts model time steps from the first one through the last one with a positive survey observation. It retains gaps between observations and excludes later prediction periods. Each side starts with a search out to 10 standard errors and doubles the distance if necessary, up to a parameter bound or 320 standard errors. The number of refits depends on the profile. The default is one core. With `ncores = 2` the parallel batches share two socket workers until the interval is complete.

Read each row of `attr(p, "profile_endpoints")` on the log scale. `verified` means the refit passed and `cutoff_error`, the absolute difference between |r| and c, is at most 0.001. With `nuisance_bound`, another parameter reached a bound. Check `at_bound` and assess sensitivity to that bound. With `parameter_bound` or `search_limit`, the search stopped without a crossing. An open end records this limit of the search and does not prove that the interval is unbounded. `refit_failed` or `unverified` gives `NA` for the affected endpoint. Review the diagnostics and use `profile_model()` on a finer grid before interpreting the interval.

Under the default positive range, a short series often puts the correlation estimate at 0, the lower end of the range, and the fit fails the convergence diagnostics. If negative correlations are plausible, refit with `structure = list(correlation_range = "symmetric")`. The estimate is then usually inside the range.

**What did the simulations measure?** In each scenario, 300 simulated ALSCL surveys were fitted with `correlation_range = "symmetric"`. The likelihood-ratio test at the true mean used the nominal 95% cutoff. The table counts only simulations in which both the original fit and the refit at the true mean passed. A refit failure is reported separately. This calculation does not require two verified endpoints.

| Years | True correlation | Original fits passing | Failed refits at the true mean | True mean within the cutoff |
|---|---|---|---|---|
| 8 | 0.25 | 289/300 | 2 | 275/287 (95.8%) |
| 12 | 0.25 | 298/300 | 2 | 282/296 (95.3%) |
| 20 | 0.25 | 300/300 | 0 | 286/300 (95.3%) |
| 12 | 0.80 | 284/300 | 6 | 248/278 (89.2%) |
| 20 | 0.60 | 300/300 | 0 | 270/300 (90.0%) |

The earlier calculation included all finite likelihood ratios, even when a refit failed the convergence diagnostics. At a correlation of 0.80 it counted 249/284 (87.7%). Both calculations indicate undercoverage. In a separate check of 19 selected ACL and ALSCL surveys, including difficult cases, six intervals had at least one unresolved endpoint. Those 19 surveys cannot estimate a failure rate. Inspect both endpoints for each assessment.

A bootstrap t interval (`mean_log_R_ci = "bootstrap"`) takes its critical value from a parametric bootstrap instead, that is, from refits to surveys simulated from the fitted model. The argument `calibration` supplies these refits. Produce them with `self_test()` with `process = "resample"`, the original starting values and the same missing observations. Each refit estimates the correlation again. Choose plausible correlations for the simulations from independent information before examining the intervals. A single run without `recruitment_rho` uses the fitted correlation, which can be poorly estimated in a short series.

The refits used for the bootstrap t interval must match the target fit in the time steps and length bins of the survey, the positions of missing observations, the model settings, the effective fixed values and the optimizer bounds. For example, two fits can fix `log_Linf` with the same map but use different values derived from the data. Run `self_test()` again for the target fit when these differ or when older refits lack the records.

```r
compare_recruitment_ci <- function(fit, rho, nsim = 500L, seed = 123L) {
  runs <- lapply(seq_along(rho), function(i) {
    self_test(fit, nsim = nsim, seed = seed + i, process = "resample",
              recruitment_rho = rho[i], quantities = "Rec")
  })
  w <- extract_parameters(fit, scale = "internal")
  s <- extract_parameters(fit, scale = "internal",
                          mean_log_R_ci = "bootstrap", calibration = runs)
  list(intervals = rbind(wald = subset(w, parameter == "mean_log_R"),
                         bootstrap = subset(s, parameter == "mean_log_R")),
       scenarios = attr(s, "calibration"), critical = attr(s, "critical_value"))
}
```

The example fit `b` fixes the correlation. For your own passing fit with both parameters free, use `compare_recruitment_ci(fit, c(0.20, 0.65))` if those two correlations are appropriate for the stock. This example runs 500 refits per scenario. In simulated 12-year ALSCL surveys with 200 refits for each of the correlations 0.20 and 0.65, this interval covered the true mean in all 39 passing fits for a true correlation of 0.25 and in 32 of 36 for 0.8.

For each passing refit, divide the absolute error in mean log recruitment by its log-scale standard error. Among m usable refits, the critical value is the ordered ratio at rank `ceiling((m + 1) * conf_level)`. If that rank exceeds m, more passing refits are needed. The interval uses the largest of the scenario critical values and the normal quantile. Only the endpoints for `mean_log_R` change. The interval for the correlation itself remains a Wald interval.

Start with several hundred simulations per scenario and check stability with other seeds. Inspect the number of passing refits in each scenario. Coverage is conditional on passing the convergence diagnostics and depends on the generating assumptions. An interval whose critical value comes from simulations with a strong correlation may be too wide when the correlation is weak, and one based only on correlations weaker than the true one can be too narrow. Use independent surveys to evaluate coverage. Do not count the simulations that supplied the critical value as validation.

<h2 id="residuals">2. Residual patterns</h2>

```r
plot_residuals(b, facet_by = "year", facet_ncol = 5)
plot_residuals(b, facet_by = "length", facet_ncol = 4)
checks <- check_fit(b, max_lag = 4)
checks$plots$heatmap
checks$plots$lag
checks$plots$qq
checks$lag_correlations
```

The residual is the observed log survey index minus the fitted log index. Use `facet_by = "year"` to check the pattern across lengths within each year. Use `facet_by = "length"` to check the pattern over time within each length bin.

| Plot from `check_fit()` | What to look for in the standardized residuals |
|---|---|
| `heatmap` | Patches of positive or negative residuals across length bins and time steps |
| `lag` | Correlations at lags of one to `max_lag` time steps |
| `qq` | Departures from the standard normal reference, especially asymmetry or a single heavy tail |

**Read the quantile-quantile plot with care.** The diagonal is the line of equality. Standardized conditional residuals can have a standard deviation below 1 even under the fitted model because the fitted random effects absorb some observation error. Both tails may then lie slightly inside the line.

Of 48 refits to data simulated from ACL and ALSCL fits to `YTF_example`, 47 passed the convergence diagnostics. Their residual standard deviations ranged from 0.94 to 0.98. See the [refitting script](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/residual_sd_refits.R) and [results for individual refits](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/residual-sd-refits.csv).

Use these patterns to choose hypotheses to examine. A pattern in the smallest bins may motivate a sensitivity analysis of survey catchability (`sel_L50`, `sel_L95`); a diagonal pattern may motivate checks of growth and cohort dynamics. Neither pattern identifies a unique cause, and short-lag correlation alone does not identify a missing year effect. The residuals condition on fitted random effects, so these plots have no calibrated significance threshold. Compare alternative assumptions before assigning a biological explanation.

<h2 id="compare">3. Compare configurations and models</h2>

```r
comparison <- compare_models(a, b, x$data.CatL)
comparison$comparison
comparison$fit_metrics
comparison$length_at_age
comparison$growth
comparison$correlation
plot_compare_residuals(a, b, x$data.CatL)
plot_compare_ts(a, b, quantities = c("SSB", "Rec"), se = TRUE)
```

Use `compare_models()` to compare ACL and ALSCL or two configurations of the same model fitted to the same observations. Read `comparison$comparison` first.

| Field | How to interpret it |
|---|---|
| `data_verified` | Both fits used the same survey observations. |
| `eligible` | Both fits passed the convergence diagnostics and the package could verify that their assumptions are comparable. |
| `delta_aic` | AIC of the second fit minus AIC of the first. A positive difference means the first fit has a lower AIC. |
| `preferred` | The fit with the lower AIC when both fits are eligible and their AIC values differ by at least 2. |

Compare fits with matching maps for `dev_log_R`, `dev_log_F` and `dev_log_N0`. Keep M, survey catchability at length (`survey_q` or `sel_L50` and `sel_L95`) and `survey_q_age` the same. Use [sensitivity analysis](#sensitivity) to assess different assumptions about M or survey catchability.

If a map fixes deviations or ties them to a common value, both fits must use the same standard deviation and the same active correlations for that process. Otherwise its density can change AIC even when both fits predict the same survey index. When all deviations of a process are free, AIC can compare its fixed and estimated standard deviations or correlations because the Laplace approximation integrates out those deviations.

**If `preferred` is empty**, read `reason` and `issues`. A failed check, incompatible assumptions or a missing `recipe` prevents a preference even though AIC and BIC are reported. When eligible fits differ by less than 2 AIC units, `issues` is empty. A small difference does not establish equivalence.

Read `comparison$summary` for the AIC difference and `comparison$fit_metrics` for seven fit statistics at full precision. The printed table uses four significant digits. `SD_log_resid` measures the sample standard deviation of log residuals about their mean. The observation error standard deviation is a separate model parameter.

| Table | What to compare |
|---|---|
| `comparison$length_at_age` | Mean length at each age averaged across time steps. `Basis` is `"survey"` when catchability is available for both fits and `"population"` otherwise. |
| `comparison$growth` | Each model's `Linf`, `k`, `t0`, `cv_len`, `cv_grow` (ALSCL only) and observation error standard deviation. |
| `comparison$correlation` | Correlations between the two series for spawning stock biomass (SSB), recruitment, biomass and abundance. `Ratio_Mean` divides the second fit's mean by the first fit's mean. |

Use length at age to compare growth. In ACL, `Linf`, `k` and `t0` define a von Bertalanffy curve for mean length at age. In ALSCL, they determine growth increments at length and mean size at recruitment ([Model principles](model-theory.html#difference-increment)).

For catch in numbers and weight, `CN (relative)` and `CB (relative)` report correlations only. A relative survey index alone cannot establish the absolute level of catch.

Pass the survey table that both fits used. `compare_models()` checks each positive index against the observations of both fits, with a relative tolerance of 10⁻¹², and stops before it gives a preference when they differ.

<h2 id="sensitivity">4. Sensitivity to the fixed values</h2>

```r
scenarios <- fit_scenarios(x, list(reference = list(), low_M = list(M = 0.15), high_M = list(M = 0.25)),
                           model = "acl", ncores = 2)
scenarios$status
subset(scenarios$estimates, quantity == "SSB" & year == max(year))
# Other forms of the inputs: M by age class and a dome-shaped survey catchability
q_dome <- survey_catchability(x$fit_args$len_mid, "dome", L50 = 15, L95 = 20,
                              L50_desc = 42, L95_desc = 34, minimum = 0.2)
inputs <- fit_scenarios(x, list(
  reference = list(),
  M_by_age = list(M = matrix(c(0.4, 0.3, rep(0.2, 13)), ncol = 1)),
  dome = list(survey_q = q_dome, sel_L50 = NULL, sel_L95 = NULL)),
  model = "acl", ncores = 2, F_summary = "mean", silent = TRUE)
inputs$status[, c("scenario", "numerical_ok")]
mean_F <- subset(inputs$estimates, quantity == "F")
tapply(mean_F$estimate, mean_F$scenario, mean)
ssb <- subset(inputs$estimates, quantity == "SSB")
tapply(ssb$estimate, ssb$scenario, mean)
tapply(ssb$estimate, ssb$scenario, function(v) v[length(v)] / mean(v))
```

`fit_scenarios()` refits the same observations under each set of fixed inputs. Read `status` before comparing estimates. A scenario that fails the convergence diagnostics remains in the table with a flag. The first example compares SSB in the last year under three values of `M`. [Assessment workflows](assessment-workflows.html) covers likelihood profiles and projections.

**Choose a range for M.** The example uses 0.15 and 0.25 as illustrative alternatives to 0.20. For a maximum-age estimate, [Hamel and Cope (2022)](https://doi.org/10.1016/j.fishres.2022.106477) proposed a lognormal prior for annual M with a median of 5.40 divided by maximum age in years. They attributed half the residual variance to error in the original M estimates, giving a standard deviation of 0.31 for the natural logarithm of M.

Under this prior, one log standard deviation below and above the median corresponds to multiplying it by 0.73 and 1.36. With a median of 0.20 this gives about 0.147 and 0.273. The models use the M supplied in each scenario. They do not apply this prior automatically.

**Compare survey catchability curves.** The second example replaces the logistic curve with `survey_q` in the dome scenario. Set `sel_L50` and `sel_L95` to `NULL` to remove the values stored in the input list. Compare the result with the base model, the `reference` scenario with the logistic curve. The direction and size of the change depend on the data and assumptions.

In this ACL example, mean F across ages and years and mean SSB both depend on the assumed curve. The final column compares SSB in the last year with the mean for the same scenario.

| Scenario | Mean F | Mean SSB | Last SSB / mean SSB |
|---|---|---|---|
| Base model | 0.32 | 57 | 1.33 |
| Higher M for the two youngest ages | 0.28 | 57 | 1.34 |
| Dome-shaped survey catchability | 0.12 | 141 | 1.19 |

A survey index gives limited information about the split between F and M or the overall level of catchability ([Model principles](model-theory.html#survey)). Report the assumptions behind each F estimate and show how trends and total mortality vary across scenarios.

<h2 id="stability">5. Stability over time</h2>

Two further checks look at the time dimension. A retrospective analysis refits the model after removing the last one, two and three time steps and reports how much the terminal estimates change (Mohn's rho); see [Run a retrospective analysis](retrospectives.html). Hindcast cross-validation fits the model to the earlier time steps and scores its predictions of the later ones against the withheld observations; [Can the fitted model reproduce observations and predict withheld time steps?](case-model-validation.html) works through this check.

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Change a setting that a check pointed to | [Choose the fitting settings](fitting-controls.html) |
| Run retrospectives | [Run a retrospective analysis](retrospectives.html) |
| Profile a parameter or project the stock forward | [Assessment workflows](assessment-workflows.html) |
| Check predictions of future time steps | [Can the fitted model reproduce observations and predict withheld time steps?](case-model-validation.html) |
| Draw other comparison figures | [Model comparisons](model-comparison.html) |
