# Run a retrospective analysis

At the end of this page you have, for each model, Mohn's rho for biomass, spawning stock biomass, recruitment and abundance, a plot of the refitted series and the convergence diagnostics of every refit (gradient, Hessian and covariance matrices, and parameters at a bound or limit). You need the input list `x` and the ALSCL fit `b` from [Understand your first fit](first-model.html).

A retrospective analysis refits the model after removing successive blocks of recent data. Each shorter fit is called a peel. Compare the terminal estimate of each peel with the estimate for that same time step from the full model (the fit to all time steps). Revisions in the same direction across peels warrant investigation.

<h2 id="run">1. Run the analysis</h2>

```r
ra <- retro_acl(x, nyear = 3, silent = TRUE)
rb <- retro_alscl(x, nyear = 3, silent = TRUE)
```

`retro_acl()` fits ACL and `retro_alscl()` fits ALSCL. Each call fits the full model once, then runs `nyear` peels. Each peel drops `peel_step` more time steps than the preceding fit. The default is one time step, or one quarter for quarterly data. Step 5 shows how to remove a full year at a time.

**Choose where the full model ends.** With the default `retro_end = "last_observed"`, the full model ends at the last time step with a positive survey index in any length bin. If the tables run through 2019 but the last positive index is in 2017, the function warns and excludes 2018 and 2019 before fitting. With annual data, the first peel then ends in 2016. Keep the original time columns in all three input tables, the maps and any time-varying M or survey catchability.

To reproduce earlier versions, set `retro_end = "last_step"`. The same example then has a full model through 2019 and peels through 2018 and 2017 that remove no survey observations. The function warns and retains these comparisons in Mohn's rho if the fits pass the checks. Near-zero differences can reduce the mean revision. The plot caption identifies the last positive observation and any peels that remove no additional observations.

Every fit uses the settings stored in the input list, as `run_acl(x)` does, with the number of sets of starting values stored in the input list as `nstarts`, or one set when it stores none; arguments in the call override them for every fit. `ncores` runs the full model and the peels on worker processes; a fitting `ncores` stored in the input list is ignored, and the optimization runs from the different sets of starting values of one fit follow one another. With `silent = FALSE` the console prints one line per fit.

The survey index table needs increasing numeric time labels ([Prepare your survey data](data-preparation.html)). Every peel must retain at least two time steps. Count the steps through the chosen end of the full model, then subtract two to get the largest allowed value of `nyear * peel_step`. If a fit fails during optimization, the analysis continues and records the error. If every fit fails, the function stops with the reason.

<h2 id="tables">2. Read the returned tables</h2>

```r
rb$fit_diagnostics[, c("Peel", "RetrospectiveYear", "last_observed",
                       "positive_removed", "positive_removed_total", "numerical_ok")]
rb$rho_by_peel
rb$rho_text
rb$raw_rho_text
rb$errors
```

The result is a list of tables, and `ra` has the same elements as `rb`:

| Element | One row per | Contents |
|---|---|---|
| `fit_diagnostics` | fit | `Peel` (0 for the full model), the end of the fit, survey counts, elapsed time, `numerical_ok`, `issues`, `error` and `warnings` |
| `rho_by_peel` | peel and quantity | `RawRho` is the relative difference at the end of the peel. `Rho` equals `RawRho` when `Valid` is true and is `NA` otherwise. |
| `rho_text` | quantity | Mohn's rho, the mean of `Rho` over the peels, with `Valid`, `ValidPeels` and `RequestedPeels`; `Year` is only a label position |
| `raw_rho_text` | quantity | the mean of `RawRho` without the checks, for diagnosis only; `NA` when any comparison is missing |
| `errors` | failed fit | `Peel`, `RetrospectiveYear` and the message; zero rows when every fit ran |

Compare `RetrospectiveYear`, the last time step retained, with `last_observed`, the last one with a positive survey index in that fit. Each positive length-bin value at one time step counts as one observation. `positive_removed` counts observations removed since the preceding fit and `positive_removed_total` counts them relative to the full model. Both are zero for the full model. `rb$trailing_steps_removed` counts the steps excluded before fitting.

If an interior gap leaves a peel with `positive_removed = 0`, the default analysis keeps the requested spacing, warns and reports `NA` for Mohn's rho. Inspect the gap before choosing a longer `peel_step` that suits the survey schedule. `RawRho` remains available for diagnosis.

The series in `rb$results` are total biomass `B`, recruitment `Rec`, spawning stock biomass `SSB` and abundance `N`. If any fit fails the convergence diagnostics, rho is also withheld. A missing terminal comparison or a full-model estimate of zero leaves rho undefined for the affected quantity. Check `fit_diagnostics$issues` and `errors` before you [review and rerun the fit](diagnostics.html).

<h2 id="plot">3. Plot the refitted series</h2>

```r
plot_retro(rb, rho_digits = 3)
```

![ALSCL retrospective analysis of the example](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/retro_ALSCL.png?raw=true)

`plot_retro()` draws the stored series without refitting, one panel per quantity ("Total biomass", "Recruitment", "Spawning stock biomass (SSB)" and "Total abundance", on a y axis named "Estimate") in two columns, the default layout for four panels. Each line is one fit, colored by its last time step. The full model ends in 2019, the peels in 2018, 2017 and 2016. Under the default style the full model is orange and drawn on top, the peels are greys, darkest for the first peel, and each panel leaves room for the Mohn's rho label above the lines. The legend is titled "Terminal year" for annual time steps and "Terminal period" for shorter ones, where quarters are labelled as in "2019 Q4", also when `peel_step` is above 1. A fit that failed the convergence diagnostics is drawn with a dashed line, and a second legend, "Convergence diagnostics", has the entries "Passed" and "Failed"; a fit without estimates stays in the legend marked "(no estimates)", and the subtitle gives the terminal time steps of the fits that failed the checks or returned no estimates. The open point marks each fit's terminal estimate, the value that Mohn's rho compares with the full model, and the panel label reads "Mohn's rho = " followed by the value with `rho_digits` decimals. The figures on this page add `rho_size = 3` and `point_size = 1`.

![ACL retrospective analysis of the example](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/retro_ACL.png?raw=true)

In both figures, the largest visible differences between the peels and the full model occur near the end of the series. Compare the stored estimates to quantify revisions at other time steps. When Mohn's rho is `NA` the panel reads "Mohn's rho not available", and the caption gives the number of valid peels, for example "Mohn's rho is not available (2 of 3 peels valid); see the fit diagnostics." If no fit produced estimates, `plot_retro()` stops and asks you to read `fit_diagnostics` and `errors`. Titles, labels, font sizes and the colors of the fits (`palette`, `colors`) follow [Colors and export](plot-customization.html); every argument is in the [plot_retro reference](../reference/plot_retro.html).

`plot` and `silent` must each be a single `TRUE` or `FALSE`; invalid values stop before any fitting. If no stored row has both a finite time and a finite estimate, `plot_retro()` stops with a diagnostic message. With some valid estimates, missing interior values stay as gaps rather than being joined across.

<h2 id="rho">4. Interpret Mohn's rho</h2>

Mohn's rho averages, over the peels, the relative difference between the terminal estimate of each peel and the full model's estimate for the same time step:

```math
\rho=\frac{1}{K}\sum_{k=1}^{K}\frac{\hat\theta^{(-k)}_{T-k}-\hat\theta^{(0)}_{T-k}}{\hat\theta^{(0)}_{T-k}}.
```

`K` is `nyear` and `T` the last time step of the full model; peel `k` ends at `T-k` with the default `peel_step = 1`, and at `T` minus `k` times `peel_step` otherwise. A rho of +0.03 means that the terminal estimates of the peels were on average 3% above the corresponding full-model estimates. A negative rho means they were lower on average. Terms of opposite sign cancel, so read `rho_by_peel` as well; a full-model estimate of zero leaves its term undefined. Mohn's rho measures the revision of terminal estimates when later observations are added; forecast accuracy is the question of [hindcast cross-validation](case-model-validation.html). Report the direction and magnitude of the revisions for each quantity.

<h2 id="adapt">5. Adapt the analysis to your assessment</h2>

```r
rb2 <- retro_alscl(x, nyear = 3, nstarts = 2, ncores = 3, silent = TRUE)
rb2$fit_diagnostics
```

Run the analysis with the settings of the base model, the fit whose results you report, so that differences between peels come from the removed observations only. Arguments in the call reach every fit. `nstarts = 2` runs each fit from two sets of starting values and keeps the result with the lower objective, `ncores = 3` runs the full model and the three peels on three worker processes (at most `nyear + 1` workers), and a `map`, `parameters` or `control` argument replaces the whole stored list ([Choose the fitting settings](fitting-controls.html)). An optional model structure, `start_spread`, the ACL `bounds`, the ALSCL `t0_lower` and a survey catchability given as `survey_q` or `survey_q_age`, stored in the input list or given in the call, also reach every fit. Five rules apply to your own input list:

- Maps for `dev_log_R` and `dev_log_F`, the recruitment and fishing mortality deviations, must cover the complete time grid of the full tables, all groups of one time step before the next (one group when `F_structure = "year"`); each peel keeps the map entries of its retained time steps, and a map of another length stops the analysis. The restriction on fixed or repeated entries in [Choose the fitting settings](fitting-controls.html#map) applies to every peel; a map that breaks it makes every fit fail, and the call stops with the reason.
- A natural mortality rate by age and time step, and a survey catchability by length and time step, have one column per time step of the complete tables. Each peel uses the columns of the time steps that it keeps.
- Use the same F structure as the base model. The stored `F_structure` is used, and an explicit one in the call applies to every fit.
- Keep at least two observed time steps in the shortest peel, and more when the series is short, because a short peel estimates the same parameters from fewer observations.
- Choose the length of a peel with `peel_step`. With quarterly data the default removes one quarter per peel, and `retro_alscl(x, nyear = 3, peel_step = 4)` removes one year per peel, so that peel `k` ends `k` years before the end of the full model and Mohn's rho is a mean over annual peels. `RetrospectiveYear` shows the last time step kept.

In ACL, if `map` fixes `log_Linf` and `parameters` supplies no value for it, every peel uses the value from the full model. The asymptotic length then stays fixed even if the largest fish occur only in the last survey. When `log_Linf` is free, each peel can still estimate its own value.

<h2 id="record">6. Record the result</h2>

```r
save_assessment(b, "ytf_alscl.rds")
saveRDS(rb, "ytf_alscl_retro.rds")
plot_retro(readRDS("ytf_alscl_retro.rds"), rho_digits = 3)
```

The retrospective result holds tables only, with no live TMB object, so `saveRDS()` keeps all of it and `plot_retro()` draws the reloaded object in a new session. `save_assessment()` is for fits. It stores `b` with its recipe for `refit_model()`, and given the retrospective result it stops with `fit is the result of a retrospective analysis (retro_model(), retro_acl() or retro_alscl()), not one fit. save_assessment() saves one fit with its refit recipe; save this result with saveRDS() and read it with readRDS().` Keep the two files together; [Reproduce results and fix problems](reproducibility.html) shows how to record the package versions and the session.

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Work through the case | [Do estimates change when recent data are removed?](case-retrospective-bias.html) |
| Repair a failed peel | [Judge whether a fit can be used](diagnostics.html) |
| Change the map, F structure or starting values | [Choose the fitting settings](fitting-controls.html) |
| Test predictions of later time steps | [Can the fitted model reproduce observations and predict withheld time steps?](case-model-validation.html) |
| Run the peels on more cores | [Speed settings](speed.html) |
| Change colors and labels | [Colors and export](plot-customization.html) |
| Read every argument | [retro_model](../reference/retro_model.html), [retro_acl](../reference/retro_acl.html), [retro_alscl](../reference/retro_alscl.html), [plot_retro](../reference/plot_retro.html) |
