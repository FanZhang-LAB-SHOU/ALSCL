# Speed settings

Compare the two likelihood calculations on the same simulated survey, then check how R computes standard errors. The example fits the model twice. See [installation](getting-started.html) for the R and compiler requirements.

The table summarizes the October 2026 comparison of ALSCL 2.1.0 and 2.0.0 on an Apple M2 Pro. Those timings concern standard errors and automatic differentiation. Measure the likelihood calculation separately on your data. Multiplying these speed ratios would count some of the same work twice.

| Setting | Default | Results | Speed | When to change it |
|---|---|---|---|---|
| `sd_cores` | `"auto"`: up to four cores | Identical to the sequential calculation | Fits 1.13-1.24 times faster in the benchmark (macOS, terminal) | Set `1` inside your own parallel loops; set a number to use a fixed number of cores |
| `framework` | `"CppAD"`, TMB's default library | Baseline | Baseline | `"TMBad"` makes fits 1.25-1.68 times faster, but results differ in the last digits (step 3) |

<h2 id="algorithm">Compare the two ALSCL algorithms</h2>

Check `fit$algorithm` to see which calculation produced the result. With the default `algorithm = "auto"`, ALSCL uses `"length"` when M is the same across ages within each length bin and time step and `survey_q_age` is absent. It sums numbers over ages before applying growth in the survey likelihood. Both algorithms retain the full age and length structure for estimates and standard errors. The order of summation can affect rounding. If the faster fit stops with an error or fails the numerical checks, ALSCL retries once from the same starts using `"original"` and records the reason in `fit$algorithm_fallback`. It does not retry when the only problem is a parameter at an optimizer bound or at a limit of its range, or a correlation interval that spans both limits, and no objective evaluation returned NaN: both algorithms have the same likelihood and stop at the same limit. Check `fit$diagnostics$numerical_ok` before using the intervals. To run the original calculation directly, use `run_alscl(x, algorithm = "original")`.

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

### Can the profile search run faster?

For `extract_parameters(fit, mean_log_R_ci = "profile")`, ALSCL computes full standard errors at every search point by default. Set `options(ALSCL.profile_method = "auto")` to try a search that does part of this work later. It first computes the likelihood and fixed-effect covariance at each point. It then computes full standard errors at each endpoint or search limit and at points flagged by the numerical checks. The original estimate supplies the center. For ALSCL using the length algorithm, the first grid point at or beyond the cutoff on each side also receives a full check.

The `"auto"` search uses full standard errors throughout if the original algorithm had to be restored, the source fit only computed a Hessian, or a model output would overflow when squared. A change in a signed root, bound or screening decision triggers a new search with full standard errors at every point.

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

`alscl_speed_info()` prints the setting, the maximum number of cores and the method for standard errors, the method for the Hessian of the optimizer refinement (`refinement Hessian`), the reason, the AD library, a note that estimates can differ between package versions, and the TMB version. With `silent = FALSE` the fit prints one line about the standard errors, and `fit$sd_info` stores the same information: `method` (`"forked processes"`, `"socket workers (delta method)"` or `"sequential"`), `cores`, `seconds` and a `note` that explains a sequential calculation. An example from a macOS terminal with a single-threaded BLAS follows.

```r
#> Standard errors: forked processes on 4 cores, 9.0 s.
alscl_speed_info()
#> ALSCL speed settings
#>   sd_cores setting:                  auto
#>   cores for standard errors:         4
#>   standard errors computed by:       forked processes on 4 cores: Hessian and delta method
#>   refinement Hessian:                up to 4 forked processes, limited by the number of free fixed effects
#>   reason:                            forked processes are safe here (macOS or Linux outside a GUI front-end)
#>   framework:                         CppAD
#>   cross-version numerical identity:  not guaranteed across package versions (the optimizer refinement can change estimates at numerical precision)
#>   TMB version:                       1.9.25 (checked)
```

The main optimization, `nlminb()` searching over the fixed effects with an inner Newton optimization of the random effects (the Laplace approximation) at every evaluation, runs on one core in the current implementation. The speed settings below parallelize the subsequent standard-error calculation and, where forked processes are selected, the Hessian used in optional optimizer refinement. Independent starts can also run in parallel using `ncores`. The standard errors come afterwards from `TMB::sdreport()`: the Hessian of the fixed effects, from two gradient evaluations per fixed effect, and the delta-method standard error of every ADREPORT quantity (recruitment, abundance, biomass, spawning stock biomass, catch and fishing mortality by year, age and length; 3,866 quantities for the 20-year ALSCL example). Hessian columns and delta-method calculations for separate ADREPORT quantities can be computed as separate tasks. At the same fitted parameters, the tested parallel calculations match the sequential results. In the benchmark, the ALSCL fit to the 20 years of `YTF_example` spent about 88 s in the optimization, 11.4 s on the Hessian and 10.6 s on the delta method before the speed changes.

Where forked processes are safe (R or `Rscript` in a terminal on macOS or Linux, and computing clusters), ALSCL starts copies of the R session with `parallel::mclapply()`. Each copy already holds the fitted model, so the Hessian columns and the delta method are shared out with almost no start-up cost. The standard errors of the 20-year ALSCL example took 9.0 s on four cores instead of 23.4 s. Forking is unavailable on Windows, and R's documentation (`?parallel::mclapply`) discourages it in GUI front-ends (R.app, RGui, RStudio, Positron) and with multithreaded libraries such as Apple's Accelerate BLAS. In these sessions ALSCL uses socket workers, new R processes that receive the data and rebuild the model. A new process must rebuild TMB's derivative tapes before its first gradient, which took 14 s with CppAD (42 s with TMBad) for the 20-year ALSCL example, more than the whole Hessian. So with socket workers the Hessian is computed in the main session; the delta method is shared out among workers that need only the objective's gradient tape (built in about 0.1 s) and receive the random-effect Hessian from the main session; and ALSCL first computes a few ADREPORT quantities itself to measure the time per quantity, and starts workers only if the remaining quantities would take more than about 3 seconds. Small models, such as most ACL fits, therefore compute the standard errors in the main session. For the 20-year ALSCL example the delta method took 6.5 s on four socket workers, including 0.3 s to start the workers and 0.9 s to rebuild the model in them, instead of 13.9 s.

| Situation | What happens |
|---|---|
| `sd_cores = 1`, or one core available | Sequential `TMB::sdreport()` |
| Fits inside `retro_model()` or `sim_acl()` running on parallel workers | One core per fit, which keeps the number of processes bounded |
| The installed TMB version is outside the checked ones (1.9.21 and 1.9.25) | Sequential `TMB::sdreport()`; `fit$sd_info$note` says so |
| Socket workers would save no time (little work) | Computed in the main session |
| The parallel calculation fails (for example, processes fail to start) | A warning, then the sequential `TMB::sdreport()`; results are unaffected |

Check the thread settings for the BLAS library linked to R before choosing a parallel method. For example, an OpenMP build of OpenBLAS uses `OMP_NUM_THREADS`. Setting `MKL_NUM_THREADS = 1` cannot limit OpenBLAS. Intel MKL gives its own thread limit priority over `OMP_NUM_THREADS`. When the library may use OpenMP, ALSCL chooses sockets if relevant thread limits conflict or do not establish a single thread.

The default parallel calculation reproduces the sequential arithmetic for each task. Hessian columns follow the parameter perturbations used by `stats::optimHess()`, and gradients restart the inner random-effect optimization at the same point. Tests compare results with `TMB::sdreport()` using `identical()` for ACL and ALSCL under CppAD and TMBad. Fork tests run on macOS and Linux; socket tests also run on Windows, where fork tests are skipped. This checks standard-error methods at the same fitted parameters and AD library. Record `alscl_speed_info()` with `sessionInfo()` when reporting results.

If the usual Hessian step of 0.001 would take the estimated `t0` to or past the recruitment age, ALSCL reduces the step for that parameter. Refinement and standard errors use the same rule, on the `t0` scale for ACL and the `log_t0` scale for ALSCL. ALSCL checks the curvature again at half the reduced step and rejects an unstable Hessian. Check `fit$sd_info$t0_step` for the reduced step. A positive definite Hessian alone does not establish that a Wald interval for `t0` is reliable near this limit.

When refinement needs a Hessian, it shares the `sd_cores` limit on checked TMB versions where forked processes are selected. The number of workers is capped by the number of free fixed effects. One-effect fits and socket sessions stay sequential; a fork failure warns and retries sequentially. `fit$refinement$hessian_calculations` records the method, cores and fallback note for each computed Hessian. An empty table means no Hessian was returned; inspect `fit$refinement$status` to distinguish skipped refinement from an evaluation failure.

<h2 id="cores">2. Choose the number of cores</h2>

```r
alscl_speed(sd_cores = 2)        # a fixed number of cores for the standard errors
alscl_speed_info()
alscl_speed(sd_cores = "auto")   # back to the default
```

- `"auto"` (default) uses up to four cores and keeps one free for the rest of the computer. It counts physical cores on macOS and Windows, and it does not exceed the cores given to the job by Slurm (`SLURM_CPUS_PER_TASK`) or by `options(mc.cores = )`. More than four cores shortened fits little in tests, because the optimization itself runs on one core.
- A number uses that many cores. On a computing cluster, use the number of cores your job was given; `parallel::detectCores()` may report all cores of the node.
- Memory: forked processes share the memory of the R session until they change it. Each socket worker holds its own copy of the model and its data; with large models, fewer workers use less memory.
- Starts: `ncores` in `run_acl()` and `run_alscl()` sets how many starts run at once; the standard errors are computed afterwards, once, with `sd_cores`.
- Your own parallel loops: if you run many fits in parallel yourself (for example with `parallel::mclapply()`, `foreach` or `future`), set `alscl_speed(sd_cores = 1)` inside the workers, so that each fit uses one core. `retro_model()`, `sim_acl()` and `fit_scenarios()` do this for their workers automatically when `ncores` is greater than 1. With `ncores = 1` they fit one after another in the main session and use the `sd_cores` of the session; the results are identical.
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

TMB can compile a model with one of two automatic-differentiation libraries. CppAD is TMB's default and the ALSCL default. TMBad evaluates the Laplace approximation and its gradient several times faster, so it shortens the optimization as well as the standard errors, but it computes the same derivatives in a different order, so results differ in the last digits. In the benchmark, with 5 estimated fixed effects, estimates and standard errors differed by at most 2.3 × 10⁻¹¹ (relative). In an ACL fit with 10 estimated fixed effects they differed by up to 2.7 × 10⁻⁸ (relative; the objective function by 1.7 × 10⁻¹¹).

Use TMBad for exploratory fits, many fits (simulation studies, sensitivity runs) and wherever differences of this size are acceptable. Use CppAD when a result must match one computed with CppAD, such as a published assessment, and state which library was used. The code above shows the differences on your own data; `args` is the list of arguments you pass to `run_alscl()`. The first fit after `alscl_speed(framework = "TMBad")` is slow because the model is compiled once for TMBad; later fits in the session reuse it. The library chosen with `alscl_speed()` stays in force for the rest of the session, so the last line of the code returns to CppAD.

<h2 id="measured">Measured speed-up</h2>

In a benchmark of 90 fits (ACL and ALSCL fitted to `YTF_example` and the flatfish and tuna cases, three runs each, Apple M2 Pro shared with other jobs, macOS terminal so forked processes):

| Model, data | Before the speed changes | Default | TMBad |
|---|---:|---:|---:|
| ACL, YTF_example | 8.6 s | 7.7 s (1.13x) | 6.6 s (1.31x) |
| ALSCL, YTF_example | 140.9 s | 118.8 s (1.19x) | 83.9 s (1.68x) |
| ALSCL, flatfish | 107.8 s | 86.9 s (1.24x) | 78.8 s (1.37x) |
| ALSCL, tuna (quarterly) | 217.4 s | 180.9 s (1.20x) | 141.3 s (1.54x) |

![Fit time before and after the speed settings](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/speed/timing.png?raw=true)

The CppAD comparison matched the pre-change estimates and standard errors exactly; the figure below compares the rows of `summary(sdreport)` for the ALSCL `YTF_example` fit: of the 4,365 rows, the 4,212 positive estimates and all 4,365 standard errors are drawn, on log scales. The TMBad results have the small differences described in step 3. These timings predate the optimizer refinement, enabled by `polish = TRUE` in current fits, so they do not measure the current default workflow. The refinement can change estimates at numerical precision. The benchmark fits also fixed the standard deviation of log F at 0.2; the `fit_config` of `YTF_example` now fixes it at 0.302, the marginal SD of the generating AR(1) process, so current fits of the example take other times.

![Estimates and standard errors before and after the speed settings](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/speed/agreement.png?raw=true)

In a simulated RStudio session (macOS with `RSTUDIO=1`, so socket workers; load average about 12 on 10 cores), the standard errors of the 20-year ALSCL fit took 25.4 s on four socket workers instead of 28.3 s sequentially, and the whole fit 114.9 s instead of 120.4 s, with identical results. With socket workers the gain comes from the delta method only; the Hessian, computed in the main session, takes about half of the standard-error time. The gain grows with the number of estimated fixed effects (more Hessian columns) and ADREPORT quantities (longer time series, more length bins). For an ACL fit with 10 fixed effects, the standard errors took 1.6 s on four forked processes instead of 3.7 s.

<h2 id="troubleshoot">Troubleshooting</h2>

| Message or symptom | Meaning and what to do |
|---|---|
| `Parallel standard errors failed (...); computing them sequentially.` | Processes could not be started or a worker failed. The standard errors were computed sequentially and are correct. If it happens often, set `alscl_speed(sd_cores = 1)`. |
| `Standard errors: sequential (TMB x.y.z was not checked)` | The parallel code reproduces `TMB::sdreport()` of the checked TMB versions only. Results are correct; to use another TMB version in parallel, run the package tests with it (`tests/testthat/test-speed.R`) and add it to the list in `R/speed.R`. |
| `Standard errors: sequential (too little work to start socket workers)` | In a GUI front-end or on Windows, the model was small enough that starting workers would save no time. |
| No speed-up in RStudio | Check `alscl_speed_info()` and `fit$sd_info`. Only the full, per-quantity delta method can use socket workers. For small fits, starting workers can take longer than computing the standard errors. |

<h2 id="options">Advanced options</h2>

These options are for testing and special cases; the defaults suit normal use. Reset an option with, for example, `options(ALSCL.sd_backend = NULL)`.

| Option | Effect |
|---|---|
| `options(ALSCL.sd_backend = "fork")` | Use forked processes even where R advises against it (Windows always uses socket workers) |
| `options(ALSCL.sd_backend = "socket")` | Use socket workers even where forking is safe |
| `options(ALSCL.sd_socket_min_seconds = 3)` | One finite, nonnegative threshold in seconds. Setting `0` skips the timing test. Sockets still require full standard errors, the `"exact"` method, a checked TMB version, at least two cores and at least two remaining quantities |
| `options(ALSCL.tmb.cache = path)` | Folder for compiled models |
| `options(ALSCL.se_level = "hessian")` | Compute the covariance of the scalar parameters and the Hessian check only, so that standard errors of derived quantities are `NA`; `"none"` skips the standard-error step and `"full"` is the default. Unless the option is set, `retro_model()`, and `hindcast_model()` with `save_fits = FALSE`, use `"hessian"` for their fits, because they do not use those standard errors |
| `options(ALSCL.delta_method = "blocked")` | Compute standard errors in blocks. This can save time and agrees with `"exact"` to rounding error. With sockets the blocked calculation runs in the main process. With an unchecked TMB version ALSCL uses sequential `TMB::sdreport()` |

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Run several starts or several fits on worker processes | [Reproduce results and fix problems](reproducibility.html#parallel) |
| Keep the compiled models between sessions | [Reproduce results and fix problems](reproducibility.html#compile) |
| Run retrospective peels on several cores | [Run a retrospective analysis](retrospectives.html) |
| Fit many simulation replicates | [Simulate survey data](simulation.html) |
