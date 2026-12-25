# Speed settings

Compare the two likelihood calculations on the same simulated survey, then check how R computes standard errors. The example fits the model twice. See [installation](getting-started.html) for the R and compiler requirements.

The table compares each setting with the default for four simulated cases and for the survey index of North Sea whiting, fitted with ALSCL 2.5.9 on an Apple M2 Pro in December 2026. Each factor is a [speed-up](glossary.html#terms-computation), the longer time divided by the shorter one. [Measured fit times](#measured) gives the times in seconds, and [Sources of the methods](#sources) says where each calculation comes from. The gain depends on the data, the model and the computer, so measure your own data as well.

| Setting | Default | Results | Speed | When to change it |
|---|---|---|---|---|
| `algorithm` in `run_alscl()` | `"auto"`: the faster `"length"` calculation where it applies | Agree to rounding with `"original"` | ALSCL fits 2.7-2.9 times faster than with `"original"` for the simulated cases, 2.2 times for whiting | Set `"original"` to compare the two |
| `sd_cores` | `"auto"`: up to four cores | Identical to the sequential calculation | In a macOS terminal, fits 1.1-1.4 times faster than with one core; with the method used in RStudio and on Windows, at most 1.1 times faster | Set `1` inside your own parallel loops; set a number to use a fixed number of cores |
| `framework` | `"CppAD"`, TMB's default library | Baseline | `"TMBad"` makes ALSCL fits 1.7-2.3 times faster for the simulated cases, 1.3 times for whiting, and does not shorten ACL fits | Set `"TMBad"` for many ALSCL fits; results differ in the last digits (step 3) |

<h2 id="algorithm">Compare the two ALSCL algorithms</h2>

Check `fit$algorithm` to see which calculation produced the result. With the default `algorithm = "auto"`, ALSCL uses `"length"` when M is the same across ages within each length bin and time step and `survey_q_age` is absent. It sums numbers over ages before applying growth in the survey likelihood. Both algorithms retain the full age and length structure for estimates and standard errors. The order of summation can affect rounding. If the faster fit stops with an error or fails the convergence diagnostics (gradient, Hessian and covariance matrix, bounds and parameters at their limit), ALSCL retries once from the same starting values using `"original"` and records the reason in `fit$algorithm_fallback`. It does not retry when the only problem is a parameter at an optimizer bound or at a limit of its range, or a correlation interval that spans both limits, and no objective evaluation returned NaN: both algorithms have the same likelihood and stop at the same limit. Check `fit$diagnostics$numerical_ok` before using the intervals. To run the original calculation directly, use `run_alscl(x, algorithm = "original")`.

```r
library(ALSCL)
x <- YTF_example
auto_time <- system.time(fit <- run_alscl(x, algorithm = "auto", silent = TRUE))
original_time <- system.time(original <- run_alscl(x, algorithm = "original", silent = TRUE))
data.frame(requested = c("auto", "original"),
           used = c(fit$algorithm, original$algorithm),
           seconds = c(auto_time[["elapsed"]], original_time[["elapsed"]]),
           passed = c(fit$diagnostics$numerical_ok, original$diagnostics$numerical_ok))
fit$algorithm_fallback
```

Interpret the timings only if both fits pass and `used` shows two different algorithms. The first call can include compilation. Run the block again with the compiled model and the same speed settings.

The likelihood calculation is independent of the number of cores and of the automatic differentiation library. The settings below also apply to `run_acl()`, which models F by age.

### Why do the two calculations agree?

ALSCL follows the numbers $`N_{l,i,t}`$ in length bin $`l`$, age class $`i`$ and time step $`t`$ ([model equations](model-theory.html#growth)). The likelihood of the survey data needs only their sum over ages, $`N_{l,t}`$. When all age classes of a length bin have the same total mortality $`Z_{l,t}`$, the equations of the age classes, including the plus group, can be added before growth is applied:

```math
N_{l,t}=\sum_i N_{l,i,t},\qquad
N_{j,t+1}=r_{j,t+1}+\sum_l G_{j,l}N_{l,t}\exp(-Z_{l,t}),
```

where $`r_{j,t+1}`$ are the recruits in length bin $`j`$ and $`G_{j,l}`$ is the probability of growing from bin $`l`$ to bin $`j`$. The likelihood then needs one growth transition per time step instead of one for each age class after the first. If M varied with age, no single survival rate would apply to the sum. If survey catchability varied with age, the expected index would need the numbers of each age class. ALSCL therefore checks M and `survey_q_age` before it uses the sum.

The equations by age and length are those of [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673). The summed equation has the same form as equation 1 of [Cronin-Fine and Punt (2021)](https://doi.org/10.1016/j.fishres.2021.105927), a size-structured model without ages. Using the sum to shorten the fit is our own derivation; we found no publication that describes it. The [package tests](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/tests/testthat/test-alscl-algorithm.R) check the sum in whole-number arithmetic, which has no rounding error, and compare the two likelihoods, their gradients and their Hessians at random parameter values.

### Can the search for a profile likelihood interval run faster?

For `extract_parameters(fit, mean_log_R_ci = "profile")`, ALSCL computes full standard errors at every search point by default. Set `options(ALSCL.profile_method = "auto")` to try a search that does part of this work later. It first computes the likelihood and fixed-effect covariance at each point. It then computes full standard errors at each endpoint or search limit and at points flagged by the convergence diagnostics. The estimate of the original fit (`fit`) supplies the center. For ALSCL using the length algorithm, the first grid point at or beyond the cutoff on each side also receives a full check.

The `"auto"` search uses full standard errors throughout if the original algorithm had to be restored, the original fit only computed a Hessian, or a model output would overflow when squared. A change in a signed root, a bound or the result of the convergence diagnostics triggers a new search with full standard errors at every point.

Check `attr(p, "profile_info")` on the returned table `p`. It gives the method, the refit values with full standard errors (`full_values`) and any reason for repeating the search (`fallback`). Set `options(ALSCL.profile_method = "full")` to restore the default. This setting does not change `profile_model()`, the likelihood cutoff or the fitted model.

We ran 27 comparisons on 19 simulated surveys twice, reversing the order of the two methods. Each round covered 571 profile rows. The results, endpoint decisions and warnings agreed exactly. The table sums elapsed time for both rounds on a Mac running other jobs.

| Endpoint checks | Cases | `"full"` (default) | `"auto"` |
|---|---:|---:|---:|
| Both endpoints verified | 19 | 508.6 s | 438.7 s |
| At least one endpoint unresolved | 8 | 277.6 s | 410.0 s |
| All | 27 | 786.2 s | 848.7 s |

The `"auto"` search was faster in 16 of the 27 comparisons. The complete batch took longer because the difficult cases required more refits. Keep the default when many points have diagnostic flags. These simulations deliberately include difficult cases. They cannot tell you how often an endpoint will fail in your own data.

### How many cores should I use for a profile interval?

Start with one refit at a time. In the [example with an estimated recruitment correlation](diagnostics.html#recruitment-ar1), add `ncores = 2` to `extract_parameters()` to run independent refits in parallel. Parallel batches share the workers for that interval. Single points run in the calling R session. This setting is separate from `sd_cores`, which controls standard errors within a fit.

In the 2.5.6 benchmark with full standard errors at each point, two eight-year simulations were run with each of CppAD and TMBad. Reusing two workers took 7.85 to 15.15 seconds per interval. Starting a new pair for each batch took 18.03 to 28.05 seconds. Within each framework the profiles and endpoints matched the single-core results exactly. Each setting was timed once on a Mac with other jobs running. Check the time on your own data with `system.time()` before choosing a core count.

<h2 id="check">1. Check what your session does</h2>

```r
alscl_speed_info()
fit$sd_info
```

If the optional blocked delta method fails, ALSCL issues a warning and recomputes standard errors with `TMB::sdreport()`. Check `fit$sd_info` for the method used and the reason.

`alscl_speed_info()` prints the setting, the maximum number of cores and the method for standard errors, the method for the Hessian of the additional Newton steps after `nlminb()` (`Hessian, additional Newton steps`), the reason, the AD library, a note that estimates can differ between package versions, and the TMB version. With `silent = FALSE` the fit prints one line about the standard errors, and `fit$sd_info` stores the same information: `method` (`"forked processes"`, `"socket workers (delta method)"` or `"sequential"`), `cores`, `seconds` and a `note` that explains a sequential calculation. An example from a macOS terminal with a single-threaded BLAS follows.

```r
#> Standard errors: forked processes on 4 cores, 3.5 s.
alscl_speed_info()
#> ALSCL speed settings
#>   sd_cores setting:                  auto
#>   cores for standard errors:         4
#>   standard errors computed by:       forked processes on 4 cores: Hessian and delta method
#>   Hessian, additional Newton steps:  up to 4 forked processes, limited by the number of free fixed effects
#>   reason:                            forked processes are safe here (macOS or Linux outside a GUI front-end)
#>   framework:                         CppAD
#>   cross-version numerical identity:  not guaranteed across package versions (the additional Newton steps can change estimates at numerical precision)
#>   TMB version:                       1.9.25 (checked)
```

The main optimization, `nlminb()` searching over the fixed effects with an inner Newton optimization of the random effects (the Laplace approximation) at every evaluation, runs on one core in the current implementation. The speed settings below parallelize the subsequent standard-error calculation and, where forked processes are selected, the Hessian used in the optional additional Newton steps after `nlminb()` (`polish = TRUE`). Optimization runs from different starting values can also run in parallel using `ncores`. The standard errors come afterwards from `TMB::sdreport()`: the Hessian of the fixed effects, from two gradient evaluations per fixed effect, and the delta-method standard error of every ADREPORT quantity (recruitment, abundance, biomass, spawning stock biomass, catch and fishing mortality by year, age and length; 3,866 quantities for the 20-year ALSCL example). Hessian columns and delta-method calculations for separate ADREPORT quantities can be computed as separate tasks. At the same fitted parameters, the tested parallel calculations match the sequential results. With the default settings, the ALSCL fit to the 20 years of `YTF_example` spent about 18 s in `nlminb()`, 3 s in the additional Newton steps and 4 s on the standard errors.

Where forked processes are safe (R or `Rscript` in a terminal on macOS or Linux, and computing clusters), ALSCL starts copies of the R session with `parallel::mclapply()`. Each copy already holds the fitted model, so the Hessian columns and the delta method are shared out with almost no start-up cost. The standard errors of the 20-year ALSCL example took 4.1 s on four cores instead of 10.1 s. Forking is unavailable on Windows, and R's documentation (`?parallel::mclapply`) discourages it in GUI front-ends (R.app, RGui, RStudio, Positron) and with multithreaded libraries such as Apple's Accelerate BLAS. In these sessions ALSCL uses socket workers, new R processes that receive the data and rebuild the model. A new process must rebuild TMB's derivative tapes before its first gradient, which takes several seconds for the 20-year ALSCL example. So with socket workers the Hessian is computed in the main session; the delta method is shared out among workers that need only the objective's gradient tape (built in about 0.1 s) and receive the random-effect Hessian from the main session; and ALSCL first computes a few ADREPORT quantities itself to measure the time per quantity, and starts workers only if the remaining quantities would take more than about 3 seconds. Small models, such as most ACL fits, therefore compute the standard errors in the main session. The standard errors of the 20-year ALSCL example took 6.9 s with four socket workers instead of 10.1 s on one core. The whole fit took 31.8 s instead of 34.8 s, because the main optimization and the Hessian still run on one core.

| Situation | What happens |
|---|---|
| `sd_cores = 1`, or one core available | Sequential `TMB::sdreport()` |
| Fits inside `retro_model()` or `sim_acl()` running on parallel workers | One core per fit, which keeps the number of processes bounded |
| The installed TMB version is outside the checked ones (1.9.21, 1.9.25 and 1.9.27) | Sequential `TMB::sdreport()`; `fit$sd_info$note` says so |
| Socket workers would save no time (little work) | Computed in the main session |
| The parallel calculation fails (for example, processes fail to start) | A warning, then the sequential `TMB::sdreport()`; results are unaffected |

Check the thread settings for the BLAS library linked to R before choosing a parallel method. For example, an OpenMP build of OpenBLAS uses `OMP_NUM_THREADS`. Setting `MKL_NUM_THREADS = 1` cannot limit OpenBLAS. Intel MKL gives its own thread limit priority over `OMP_NUM_THREADS`. When the library may use OpenMP, ALSCL chooses sockets if relevant thread limits conflict or do not establish a single thread.

The default parallel calculation reproduces the sequential arithmetic for each task. Hessian columns follow the parameter perturbations used by `stats::optimHess()`, and gradients restart the inner random-effect optimization at the same point. Tests compare results with `TMB::sdreport()` using `identical()` for ACL and ALSCL under CppAD and TMBad. Fork tests run on macOS and Linux; socket tests also run on Windows, where fork tests are skipped. This checks standard-error methods at the same fitted parameters and AD library. Record `alscl_speed_info()` with `sessionInfo()` when reporting results.

If the usual Hessian step of 0.001 would take the estimated `t0` to or past the recruitment age, ALSCL reduces the step for that parameter. The additional Newton steps and the standard errors use the same rule, on the `t0` scale for ACL and the `log_t0` scale for ALSCL. ALSCL checks the curvature again at half the reduced step and rejects an unstable Hessian. Check `fit$sd_info$t0_step` for the reduced step. A positive definite Hessian alone does not establish that a Wald interval for `t0` is reliable near this limit.

When the additional Newton steps need a Hessian, its calculation shares the `sd_cores` limit on checked TMB versions where forked processes are selected. The number of workers is capped by the number of free fixed effects. One-effect fits and socket sessions stay sequential; a fork failure warns and retries sequentially. `fit$refinement$hessian_calculations` records the method, cores and fallback note for each computed Hessian. An empty table means no Hessian was returned; inspect `fit$refinement$status` to distinguish skipped Newton steps from an evaluation failure.

<h2 id="cores">2. Choose the number of cores</h2>

```r
alscl_speed(sd_cores = 2)        # a fixed number of cores for the standard errors
alscl_speed_info()
alscl_speed(sd_cores = "auto")   # back to the default
```

- `"auto"` (default) uses up to four cores and keeps one free for the rest of the computer. It counts physical cores on macOS and Windows, and it does not exceed the cores given to the job by Slurm (`SLURM_CPUS_PER_TASK`) or by `options(mc.cores = )`. More than four cores shortened fits little in tests, because the optimization itself runs on one core.
- A number uses that many cores. On a computing cluster, use the number of cores your job was given; `parallel::detectCores()` may report all cores of the node.
- Memory: forked processes share the memory of the R session until they change it. Each socket worker holds its own copy of the model and its data; with large models, fewer workers use less memory.
- Starting values: `ncores` in `run_acl()` and `run_alscl()` sets how many optimization runs, one from each set of starting values, are carried out at once; the standard errors are computed afterwards, once, with `sd_cores`.
- Your own parallel loops: if you run many fits in parallel yourself (for example with `parallel::mclapply()`, `foreach` or `future`), set `alscl_speed(sd_cores = 1)` inside the workers, so that each fit uses one core. `retro_model()`, `sim_acl()` and `fit_scenarios()` do this for their workers automatically when `ncores` is greater than 1. With `ncores = 1` they fit one after another in the main session and use the `sd_cores` of the session; the results are identical.
- RStudio and Windows: with several cores a fit was at most 1.1 times faster in the [benchmark](#measured), because only the delta method is shared out.
- RStudio on macOS or Linux: `options(ALSCL.sd_backend = "fork")` uses forked processes for the full speed-up. R's documentation advises against it, so use it only if your session runs fits without problems.

`alscl_speed_info()` confirms the choice. Memory errors with many cores mean fewer cores, for example `alscl_speed(sd_cores = 2)`.

<h2 id="tmbad">3. Choose the AD library</h2>

```r
args <- x  # YTF_example
alscl_speed(framework = "CppAD"); fit_cppad <- run_alscl(args)
alscl_speed(framework = "TMBad"); fit_tmbad <- run_alscl(args)  # compiles the model with TMBad once
# largest relative differences in the estimates and in the standard errors
max(abs(fit_tmbad$opt$par - fit_cppad$opt$par) / abs(fit_cppad$opt$par))
max(abs(fit_tmbad$est_std[, 2] - fit_cppad$est_std[, 2]) / fit_cppad$est_std[, 2],
    na.rm = TRUE)
alscl_speed(framework = "CppAD")   # later fits of the session use CppAD again
```

TMB can compile a model with one of two automatic-differentiation libraries. CppAD is TMB's default and the ALSCL default. TMBad computes the gradient of the marginal likelihood two to four times faster but gains less for the likelihood value. During the optimization of the ALSCL fit to `YTF_example`, one gradient took 0.055 s instead of 0.193 s, and one likelihood value 0.218 s instead of 0.338 s. Each value needs about six steps of the inner optimization, and each step computes and factorizes the Hessian of the random effects, where TMBad saves much less time than for the gradient. In the cases below, whole ALSCL fits were therefore only 1.3-2.3 times faster, and ACL fits were no faster. TMBad computes the same derivatives in a different order, so results differ in the last digits. In the five cases below, parameter estimates differed by less than 1 × 10⁻¹¹ and standard errors by less than 1 × 10⁻⁹ (relative) from the fits with CppAD. The additional Newton steps after `nlminb()` bring both libraries to the same optimum. Without them (`polish = FALSE`), estimates differed by up to 2.7 × 10⁻⁸ in an ACL fit with 10 estimated fixed-effect parameters.

Use TMBad for exploratory ALSCL fits, many ALSCL fits (simulation studies, sensitivity runs) and wherever differences of this size are acceptable. ACL fits gain nothing from it. Use CppAD when a result must match one computed with CppAD, such as a published assessment, and state which library was used. The code above shows the differences on your own data; `args` is the list of arguments you pass to `run_alscl()`. The first fit after `alscl_speed(framework = "TMBad")` is slow because the model is compiled once for TMBad; later fits in the session reuse it. The library chosen with `alscl_speed()` stays in force for the rest of the session, so the last line of the code returns to CppAD.

<h2 id="measured">Measured fit times</h2>

Seconds per fit, including standard errors and without compilation:

| Model, data | `algorithm = "original"` | `sd_cores = 1` | Default | Socket workers (RStudio, Windows) | `framework = "TMBad"` |
|---|---:|---:|---:|---:|---:|
| ALSCL, YTF_example, 5 parameters | 72.3 | 34.8 | 26.4 | 31.8 | 15.8 |
| ALSCL, YTF_example, 10 parameters | 147.1 | 66.8 | 50.8 | 63.1 | 27.2 |
| ALSCL, flatfish, 5 parameters | 69.0 | 32.8 | 24.2 | 29.4 | 13.6 |
| ALSCL, tuna (quarterly), 5 parameters | 126.8 | 55.9 | 43.0 | 50.1 | 19.0 |
| ALSCL, North Sea whiting, 13 parameters | 91.0 | 47.0 | 41.1 | 46.5 | 30.5 |
| ACL, YTF_example, 5 parameters | | 6.6 | 5.5 | 6.7 | 5.7 |
| ACL, YTF_example, 10 parameters | | 12.3 | 9.8 | 12.6 | 9.5 |
| ACL, flatfish, 5 parameters | | 6.5 | 5.2 | 6.4 | 5.4 |
| ACL, tuna (quarterly), 5 parameters | | 10.2 | 8.3 | 10.4 | 8.8 |

![Fit time by speed setting for ACL and ALSCL](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/speed/algorithms.png?raw=true)

Each column changes one setting from the default. We ran every fit twice in opposite order, two at a time, in fresh R processes in a macOS terminal (Apple M2 Pro, R 4.6.0, TMB 1.9.25), and give the faster time. `"original"` does not apply to ACL, which has one algorithm. The whiting case is the short series of the [North Sea whiting case](case-north-sea-whiting.html#quick), the survey index of 1983-2002; the other cases are simulated. We left out the ACL fit to this series because it does not pass the convergence diagnostics: the standard deviation of the initial log-number-at-age deviations and the recruitment correlation are both estimated at zero.

ALSCL uses socket workers in RStudio and on Windows. We selected them with `options(ALSCL.sd_backend = "socket")` in the same macOS terminal, so the column shows this method but not RStudio itself or a Windows computer, which we did not time.

All 82 fits passed the convergence diagnostics. The `"length"` and `"original"` algorithms gave parameter estimates within 1 × 10⁻¹² and standard errors within 1 × 10⁻⁹ (relative). One core, four forked processes and four socket workers gave identical results. The [records](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/algorithms_259.csv) give the differences for each case, and `scripts/benchmark_algorithms.R` repeats the comparison.

The gain from more cores grows with the number of estimated fixed-effect parameters (more Hessian columns) and of ADREPORT quantities (longer time series, more length bins). Socket workers shorten only the delta method, and ALSCL starts them only when it would take more than about 3 seconds. The simulated ALSCL cases ran 1.1 times faster with them than with one core. The delta method of the whiting fit and of the ACL fits was too short to start workers, so these fits were no faster. The [record of the speed changes](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md) holds the earlier benchmark against ALSCL 2.0.0.

<h2 id="troubleshoot">Troubleshooting</h2>

| Message or symptom | Meaning and what to do |
|---|---|
| `Parallel standard errors failed (...); computing them sequentially.` | Processes could not be started or a worker failed. The standard errors were computed sequentially and are correct. If it happens often, set `alscl_speed(sd_cores = 1)`. |
| `Standard errors: sequential (TMB x.y.z was not checked)` | The parallel code reproduces `TMB::sdreport()` of the checked TMB versions only. Results are correct; to use another TMB version in parallel, run the package tests with it (`tests/testthat/test-speed.R`) and add it to the list in `R/speed.R`. |
| `Standard errors: sequential (too little work to start socket workers)` | In a GUI front-end or on Windows, the model was small enough that starting workers would save no time. |
| Little or no speed-up in RStudio | Several cores make a fit at most 1.1 times faster there ([measured fit times](#measured)). Check `alscl_speed_info()` and `fit$sd_info`. Only the full, per-quantity delta method can use socket workers. For small fits, starting workers can take longer than computing the standard errors. |

<h2 id="options">Advanced options</h2>

These options are for testing and special cases; the defaults suit normal use. Reset an option with, for example, `options(ALSCL.sd_backend = NULL)`.

| Option | Effect |
|---|---|
| `options(ALSCL.sd_backend = "fork")` | Use forked processes even where R advises against it (Windows always uses socket workers) |
| `options(ALSCL.sd_backend = "socket")` | Use socket workers even where forking is safe |
| `options(ALSCL.sd_socket_min_seconds = 3)` | One finite, nonnegative threshold in seconds. Setting `0` skips the timing test. Sockets still require full standard errors, the `"exact"` method, a checked TMB version, at least two cores and at least two remaining quantities |
| `options(ALSCL.tmb.cache = path)` | Folder for compiled models |
| `options(ALSCL.se_level = "hessian")` | Compute the covariance of the fixed-effect parameters and the Hessian check only, so that standard errors of derived quantities are `NA`; `"none"` skips the standard-error step and `"full"` is the default. Unless the option is set, `retro_model()`, and `hindcast_model()` with `save_fits = FALSE`, use `"hessian"` for their fits, because they do not use those standard errors |
| `options(ALSCL.delta_method = "blocked")` | Compute standard errors in blocks. This can save time and agrees with `"exact"` to rounding error. With sockets the blocked calculation runs in the main process. With an unchecked TMB version ALSCL uses sequential `TMB::sdreport()` |

<h2 id="sources">Sources of the methods</h2>

The table gives the source of each calculation on this page and says which parts are our own.

| What ALSCL does | Source | Specific to ALSCL |
|---|---|---|
| Follows the numbers by length, age and time step | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1, equations 1 and 2 | See the [differences from the paper](model-theory.html#paper-differences) |
| Sums the numbers over ages before growth (`algorithm = "length"`) | [Cronin-Fine and Punt (2021)](https://doi.org/10.1016/j.fishres.2021.105927), page 3, equation 1, for the form of the summed equation | Using the sum to shorten the fit is [our own derivation](#algorithm) |
| Computes the marginal likelihood with the Laplace approximation, and its gradient by automatic differentiation | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 3, equation 3, and page 4 | No change to TMB |
| Computes the standard errors of derived quantities by the delta method | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 4, equation 5; [TMB documentation](https://kaskr.github.io/adcomp/_book/Appendix.html#theory-underlying-sdreport), section 16.3 | Sharing the quantities among several processes is our own code; its results are identical to those of `TMB::sdreport()` |
| Computes the Hessian from differences between gradients, one column per parameter | [Braun (2017)](https://doi.org/10.18637/jss.v082.i10), page 2; [`optimHess()`](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/optim.html) in R | A smaller step for a `t0` close to the recruitment age |
| Computes the columns of the Hessian on several cores | [Magnusson et al. (2023)](https://meetings.wcpfc.int/node/19352), page 66, for the yellowfin tuna assessment | The columns are shared among processes within one fit |
| Uses forked processes or socket workers | R help pages of [`mclapply()`](https://stat.ethz.ch/R-manual/R-devel/library/parallel/html/mclapply.html) and [`makeCluster()`](https://stat.ethz.ch/R-manual/R-devel/library/parallel/html/makeCluster.html) | The rules that choose between them (step 1) |
| Runs several fits at the same time (`ncores`) | The assessment package SAM has the same argument in [`retro()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/retro.Rd), [`jit()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/jit.Rd) and [`simstudy()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/simstudy.Rd) | Socket workers on every operating system |
| Compiles the model with TMBad instead of CppAD | [TMB manual](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#compile), `compile()`; a [note by the author of TMB](https://github.com/kaskr/adcomp/issues/374) on the purpose of TMBad | We found no journal article on TMBad |

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Run the optimization from several sets of starting values, or several fits, on worker processes | [Reproduce results and fix problems](reproducibility.html#parallel) |
| Keep the compiled models between sessions | [Reproduce results and fix problems](reproducibility.html#compile) |
| Run retrospective peels on several cores | [Run a retrospective analysis](retrospectives.html) |
| Fit many simulation replicates | [Simulate survey data](simulation.html) |
