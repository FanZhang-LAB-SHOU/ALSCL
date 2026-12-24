# Can the fitted model reproduce observations and predict withheld time steps?

On this page you check a fitted model from two sides. First, you simulate new survey data from the fitted model and refit the model to them, to see whether the estimates recover the known values. Second, in a hindcast cross-validation (hindcasting) you fit the model to the earlier time steps and score its predictions of the withheld later ones against the observations. You need the package installed ([Install ALSCL](getting-started.html)); the code uses the synthetic `YTF_example`. Steps 3 and 4 refit the models several times, so allow time for the optimizations; runtime depends on your computer and the fitting settings. For hindcast cross-validation alone, run step 1 and go to step 4. At the end you have simulated datasets with their true values, a table of bias, RMSE and interval coverage, the prediction scores of both models against a naive forecast, and a fit saved with `save_assessment()`.

<h2 id="section-1">1. Load the input list</h2>

```r
library(ALSCL)
data("YTF_example")
x <- YTF_example
names(x)
```

`x` contains the three survey tables and the model settings. For hindcast cross-validation alone, continue directly to [step 4](#section-4), which fits the training windows from `x` and requires no fit to all time steps. For simulation, continue to step 2.

<h2 id="section-2">2. Generate survey observations from the fit</h2>

<h3 id="source-fit">Fit the model used for simulation</h3>

```r
b <- run_alscl(x, silent = TRUE)
b$diagnostics
stopifnot(b$diagnostics$numerical_ok)
```

`b` is the ALSCL fit from which the data are simulated, called the original fit below. Its `numerical_ok` must be `TRUE`, because `simulate_fit()` rejects a fit that failed the convergence diagnostics (gradient, Hessian and covariance matrices, and parameters at a bound or limit) unless `allow_failed_fit = TRUE`; if it is `FALSE`, follow [Judge whether a fit can be used](diagnostics.html) before simulating. The example fixes growth and several process parameters through `map`; with your own input list choose supported biological settings ([Choose the fitting settings](fitting-controls.html)). Each simulated `x` keeps the values at which the original fit held its fixed parameters, including `mean_log_R` when its value was derived from the original data. To choose a particular fixed value yourself, provide it in `parameters` when you fit `b`.

<h3 id="conditional-draws">Keep the fitted population states</h3>

```r
conditional <- simulate_fit(b, nsim = 3, seed = 20261101,
  process = "conditional")
conditional$metadata
conditional$simulations[[1]]$observations[1:3, 1:3]
```

`process = "conditional"` keeps the fitted population and redraws only the observation error, the shortest way to see repeated surveys of the same states. `metadata` records the model, the process, the seed, which cells of the original survey had positive observations, the status of the original fit and the assumption `parameter_uncertainty = "none"`.

<h3 id="process-draws">Generate new population trajectories</h3>

```r
resampled <- simulate_fit(b, nsim = 3, seed = 20261101,
  process = "resample")
resampled$simulations[[1]]$truth$SSB
simulated_x <- resampled$simulations[[1]]$x
```

`process = "resample"` also draws new deviations of recruitment, fishing mortality and the initial log numbers at age at the fitted fixed-effect parameter values. Recruitment and F follow the fitted stationary AR(1) processes (one shared F time series across groups, with one F value per time step, under `F_structure = "year"`), the initial log-number-at-age deviations are drawn in the form that the fit uses (accumulated over age classes by default, independent by age class with `structure = list(initial_deviations = "independent")`), and the C++ population model turns the draws into a new population. Conditional draws use the original fit's `Elog_index`; resampled draws use `Elog_index` recomputed from the new process states. Each mode adds observation noise on the log scale using the fitted observation SD, so `exp(Elog_index)` for that state is the observation median; fixed-effect parameters, biology and survey catchability stay fixed, so neither mode carries parameter uncertainty. Each element of `$simulations` holds `observations` (length bins by time steps), `truth` (population quantities, fixed-effect parameters and the deviations used) and `x`, an input list for `run_alscl()` that keeps the fitting configuration of `b` except `output`, `ncores` and `silent`, which you choose when fitting it. Missing and zero cells of the original survey stay as they are unless `preserve_missing = FALSE`; the seed makes the draws repeatable, and the caller's random-number state is restored afterwards. A `map` that fixes or ties the random effects stops the resample mode, while conditional draws still work. For an operating model with its own recruitment assumptions, use [Simulate survey data](simulation.html).

![ALSCL observations simulated conditionally or with resampled processes](../assets/manual/figures/workflows/fitted-simulation.png)

The figure shows three draws per mode, conditional on the left and resampled on the right, in one row for each of the length bins 6, 28 and 50 cm; the black dashed line is the fitted log median. Conditional draws scatter around the same fitted states, and resampled draws also move the trajectory. Each curve is one draw, an example of the generating distribution.

<h2 id="section-3">3. Refit the replicates and compare with the true values</h2>

```r
replicate_fits <- lapply(resampled$simulations, function(s) {
  tryCatch(run_alscl(s$x, nstarts = 2, ncores = 1, silent = TRUE),
    error = function(e) list(error = conditionMessage(e)))
})
truth <- lapply(resampled$simulations, function(s) s$truth)
performance <- summarize_simulations(replicate_fits, truth,
  quantities = c("SSB", "Rec"))
performance$replicates
performance$summary
```

Each refit is an ordinary fit of the simulated input list, `run_alscl(s$x)` here and `run_acl(s$x)` for draws from an ACL fit, each from two sets of starting values; `tryCatch()` keeps the error message of a failed replicate so that it stays in the summary. `summarize_simulations()` matches the fits with the true values by replicate name and year and returns `replicates` (convergence diagnostics, time and error of each fit) and `summary` (per quantity: failure rate, bias, relative bias, RMSE and interval coverage with their denominators); bias and RMSE use the fits that passed the checks, and coverage uses only intervals with a finite standard error ([Simulate survey data](simulation.html#fit) explains the denominators). In the recorded run all three refits passed, with coverage of the default lognormal intervals 0.98 for spawning stock biomass (SSB) and 0.95 for recruitment over 60 pairs (1.0 and 0.95 with `interval = "wald"`) ([simulation-performance.csv](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/model-validation/simulation-performance.csv)). The `elapsed` column of `performance$replicates` records seconds per refit. Three replicates show the mechanics; a study of bias or coverage needs enough replicates for the failure rate to mean something, and a parametric bootstrap also needs a stated refitting protocol and interval construction, for which `simulate_fit()` supplies only the generating step. For replicates already on disk, `sim_model()` fits them in batch ([Simulate survey data](simulation.html#fit)).

<h3 id="self-test">Run a self-test in one call</h3>

```r
a <- run_acl(x, silent = TRUE)
st <- self_test(a, nsim = 5, seed = 20261101, process = "conditional")
st
head(st$by_year)
plot_self_test(st)
```

`self_test()` does steps 2 and 3 in one call. It simulates `nsim` data sets with `simulate_fit()`, refits the same model to each with the settings stored in the fit, and compares the estimates with the values used to simulate them. The example uses an ACL fit, `a`, because one ACL fit takes a few seconds; `self_test(b)` works in the same way for ALSCL. `process` has the meaning of step 2. With `"conditional"` the population stays that of the original fit, so the true values are the same in every replicate; with `"resample"` new deviations of recruitment, F and the initial log numbers at age are drawn from their estimated distribution, so each replicate has its own true values and the test also covers the estimated process variances. By default each refit uses the starting values of the original fit and the same number of sets of starting values, so that a refit that stops at a local optimum counts as an error, as it would with real data. `start = "estimates"` starts each refit at the values used to simulate; this is faster but can hide local optima and parameters that the data do not determine. `ncores` fits several data sets in parallel.

With `"conditional"` the deviations of the original fit are kept as they were fitted, and their arithmetic mean need not be zero. The true value of every fixed-effect parameter, `mean_log_F` and `mean_log_R` included, is still its estimate in the original fit. At the estimate, the mean parameter of an AR(1) process is close to a weighted mean of the fitted process in which the first and last time steps weigh more, and a refit that recovers the process recovers this weighted mean. The level of F and recruitment is measured by the time series, whose true values are those of the realized process. Parameters that can trade off with the deviations, such as `init_Z` with the initial log-number-at-age deviations, are also better judged by the time series.

Printing `st` shows how many refits pass the convergence diagnostics and, for each time series and estimated parameter, the median relative error (the bias), its 10th and 90th percentiles, the median absolute relative error and the coverage of the approximate 95% intervals. The relative error is (estimate - true value) / |true value|, so this bias is not the `bias` column of `summarize_simulations()`, which is the mean of estimate minus true value in the units of the quantity. F is the mean over ages here and has no standard error, so it has no coverage. `st$by_year` gives the same summaries by year, `st$replicates` the checks of each refit, and `st$series` and `st$parameters` every estimate with its true value; refits that fail the checks stay in these tables but not in the summaries. In the recorded run all five refits passed. The median relative error was -0.2% for SSB, -0.5% for recruitment and 1.9% for mean F, and 99 and 98 of the 100 intervals of SSB and recruitment contained the true value ([self-test-summary.csv](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/model-validation/self-test-summary.csv)). Five data sets show how the function works; [Deroba et al. (2015)](https://doi.org/10.1093/icesjms/fst237) used 100 simulated data sets for each self-test.

![Relative error of the ACL estimates in a self-test with five simulated data sets](../assets/manual/figures/workflows/self-test.png)

The upper panels show the median relative error by year (line) and its 10th to 90th percentiles across the refits (band); the dashed line marks no error. The lower panel shows the median (point) and the 10th to 90th percentiles (line) for the estimated parameters, on the natural scale and named in words, for example "Median recruitment" for `mean_log_R`. Here the medians stay within 8% of the true values in every year; with five data sets most of their change from year to year is noise. A self-test in which the estimates recover the true values shows that the model can estimate its parameters from data like these when its assumptions hold. It says nothing about the bias from a wrong natural mortality rate, survey catchability or growth form. In the [North Sea whiting case](case-north-sea-whiting.html#sensitivity), another M or another shape of survey catchability changed the level of F, SSB or recruitment while their trends hardly changed; testing such errors needs simulations from an operating model with different assumptions ([Simulate survey data](simulation.html)).

<h2 id="section-4">4. Predict time steps withheld from fitting</h2>

```r
acl_validation <- hindcast_model(x, model = "acl", horizon = 1,
  nfolds = 2, min_train = 8, nstarts = 1, ncores = 2)
alscl_validation <- hindcast_model(x, model = "alscl", horizon = 1,
  nfolds = 2, min_train = 8, nstarts = 1, ncores = 2)
acl_validation$diagnostics
alscl_validation$diagnostics
acl_validation$scores
alscl_validation$scores
head(alscl_validation$predictions)
```

`hindcast_model()` fits each model using data through a forecast origin, the last time step in that training dataset, then predicts the next `horizon` survey-index steps. It uses the last `nfolds` eligible origins, starting each fit afresh from `x` with the stored configuration. Here each model uses data through 2017 to predict 2018, and through 2018 to predict 2019.

| Setting | Meaning in this annual example |
|---|---|
| `horizon = 1` | Predict one time step ahead |
| `nfolds = 2` | Use the last two eligible forecast origins |
| `min_train = 8` | Require at least eight training time steps |
| `ncores = 2` | Run at most two training folds in parallel; within a fold, the optimization runs from different sets of starting values follow one another |

`horizon` and `min_train` count time steps (quarters for quarterly data); each fold truncates the three tables and the time-varying maps, and a `map` that fixes or ties the random effects over time stops the call. Read `$diagnostics` first. It has one row per fold with `origin`, the convergence diagnostics, `prediction_ok`, warnings and errors; a fold that failed stays in the table and contributes no predictions or scores. `$predictions` lists every withheld cell with the observed log index, the log index predicted by the model and by the naive forecast, and an inclusion flag.

![Withheld survey indices, model predictions and naive forecasts](../assets/manual/figures/workflows/hindcast-predictions.png)

The figure has one row for each of the length bins 6, 28 and 50 cm and one column for each model, and compares the withheld log survey index ("Observed") of 2018 and 2019 with two predictions.

The naive forecast ([naive method](https://otexts.com/fpp3/toolbox.html)), "Naive forecast" in the figure, repeats the latest positive training observation in that bin.

For the "Model prediction", the model advances the population using the fitted AR(1) paths for log recruitment and log F deviations (the last deviation times phi raised to the forecast horizon). On this path, predicted numbers at each length multiplied by the specified survey catchability give the median survey index on the original scale. The last training weights and maturity are reused for biomass.

These point predictions hold parameters fixed and omit future process innovations. Choose fixed values and starting values using training data only, and compare models on the same forecast origins, horizons and observations.

<h2 id="section-5">5. Read the scores and save the analysis</h2>

<h3 id="prediction-scores">Read the scores and their sample sizes together</h3>

| Output | How to read it |
|---|---|
| `n_positive`, `n_prediction`, `n` | Positive withheld observations, those with a model prediction, and cells scored for both the model and the naive forecast |
| `log_RMSE`, `log_MAE` | Prediction error on the log-index scale; smaller is better on those cells |
| `naive_log_RMSE`, `naive_log_MAE` | The errors of the naive forecast on the same cells |
| `log_MASE`, `naive_log_MASE`, `n_scaled` | Scaled absolute errors and the number of cells with a usable training scale |

Scores use natural-log survey indices; zero and missing withheld observations are excluded, and the errors of the model and of the naive forecast use the same cells. A fold whose withheld time steps have no positive observation therefore adds nothing to the scores. It stays in `$diagnostics` and `$predictions`, and `hindcast_model()` gives a warning that names its forecast origin. For MASE, divide each absolute log error by the mean absolute log-index change between adjacent training time steps in that length bin, using pairs whose two observations are positive. The time grid is kept, so two observations separated by a missing or zero observation do not form a pair. The package thus divides by the mean absolute change between successive observations in the training time steps, whereas [Carvalho et al. (2021, Eq. 3)](https://doi.org/10.1016/j.fishres.2021.105959) use the observations of the evaluation period, so the two values can differ. Bins without a usable pair, or with a zero scaling denominator, receive no scaled score; check `n_scaled` before interpreting the result. In the recorded run both models scored the same 46 positive observations of 2018-2019 and all four training fits passed the checks ([hindcast-scores.csv](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/model-validation/hindcast-scores.csv)):

| Prediction | Scored observations | Log RMSE | Log MAE | Log MASE |
|---|---:|---:|---:|---:|
| ACL | 46 | 0.097 | 0.081 | 0.42 |
| ALSCL | 46 | 0.22 | 0.18 | 0.95 |
| Naive forecast | 46 | 0.17 | 0.15 | 0.74 |

**How to read log MASE.** For each length bin, the scale is the mean absolute change in the log index between adjacent training periods with two positive observations. Cells with a missing or zero scale are omitted from this score. A value below 1 compares the forecast error with past changes in the training data. To judge whether the model improves on the naive forecast, compare the two scores on the same held-out observations. Here ALSCL scores 0.95 and the naive forecast 0.74, so the naive forecast has the smaller error.

On this synthetic dataset, with the maps of the example and two forecast origins, ACL predicts better than the naive forecast and ALSCL worse. All four training fits passed the convergence diagnostics, so the difference does not come from a failed fit. The data come from an age-based operating model whose growth structure is that of ACL ([Do ACL and ALSCL give different answers?](case-compare-assessments.html#fit)), and two validation time steps give no general ranking of the models.

<h3 id="save-record">Save the validation results</h3>

```r
validation_file <- tempfile(fileext = ".rds")
saveRDS(list(acl = acl_validation, alscl = alscl_validation),
  validation_file)
file.exists(validation_file)
```

The validation results are plain lists, so `saveRDS()` keeps both models together. Replace the temporary path with a permanent file. This completes the hindcast-only route.

<h3 id="simulation-archive">Save the original fit after simulation</h3>

Run this block if you fitted `b` in step 2. If you only ran hindcast cross-validation, continue to [What next](#next).

```r
archive <- tempfile(fileext = ".rds")
save_assessment(b, archive)
saved <- read_assessment(archive)
saved$recipe$implementation
again <- simulate_fit(saved, nsim = 1, seed = 20261101,
  process = "conditional")
```

`save_assessment()` writes the fit without the live TMB object, and `simulate_fit()` accepts what `read_assessment()` returns, so a new session can simulate without refitting; the same seed gives the same draws. `saved$recipe$versions` records the ALSCL, TMB and R versions. `saved$recipe$implementation` records the MD5 hashes of the model source files, the Git revision of the source when it is known (for a package loaded from a Git checkout or installed with `remotes::install_github()`), the platform, the BLAS and LAPACK libraries and the Matrix and RcppEigen versions. Before refitting, `refit_model()` compares the ALSCL, TMB, Matrix and RcppEigen versions, the revision and the hashes with the current installation and warns on a difference. Keep the simulation objects and the true values beside this fit in permanent files.

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Examine residual patterns of the original fit | [Judge whether a fit can be used](diagnostics.html) |
| See how the estimates change when recent time steps are removed | [Do estimates change when recent data are removed?](case-retrospective-bias.html) |
| Test the sensitivity to the fixed values | [How sensitive is an assessment, and what happens under future F scenarios?](case-sensitivity-projection.html) |
| Fit many simulated replicates in batch | [Simulate survey data](simulation.html#fit) |
| Regenerate the figures and tables of this page | From the repository root: `pkgload::load_all("."); source("scripts/model_validation.R"); run_model_validation_guide()` |
