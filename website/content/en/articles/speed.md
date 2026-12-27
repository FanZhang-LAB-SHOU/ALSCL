# Speed settings

Compare the two likelihood calculations on the same simulated survey, then check how R computes standard errors. The example fits the model twice. See [installation](getting-started.html) for the R and compiler requirements.

The defaults suit most analyses. The table compares each setting with the default for four simulated cases and for the survey index of North Sea whiting, fitted with ALSCL 2.6.1 on an Apple M2 Pro in December 2026. Each factor is a [speed-up](glossary.html#terms-computation), the longer time divided by the shorter one. [Measured fit times](#measured) gives the times in seconds, [Fit times on other computers](#other-computers) those on other processors, and [Sources of the methods](#sources) says where each method comes from. The gain depends on the data, the model and the computer, so measure your own data as well.

| Setting | Default | Results | Speed | When to change it |
|---|---|---|---|---|
| `algorithm` in `run_alscl()` | `"auto"`: the faster `"length"` calculation where it applies | Agree to rounding with `"original"` | ALSCL fits 2.1-2.6 times faster than with `"original"` for the simulated cases, 1.9 times for whiting | Set `"original"` to compare the two |
| `framework` in `run_acl()` and `run_alscl()` for one fit, or in `alscl_speed()` for the session | `"auto"`: TMBad for ALSCL, CppAD for ACL | Differ between the two libraries in the last digits (step 3) | ALSCL fits 2.3-3.1 times faster than with `"CppAD"` for the simulated cases, 1.9 times for whiting; on some AMD processors the gain was small or the fit took longer (step 3). ACL fits 1.4-1.6 times faster with `"TMBad"` than with the default | Set `"CppAD"` to repeat a result computed with CppAD, or where it is faster on your computer. Try `"TMBad"` for ACL on a Mac (step 3) |
| `sd_cores` | `"auto"`: up to four cores | Identical to the sequential calculation | In a macOS terminal, fits 1.2-1.3 times faster than with one core; with the method used in RStudio and on Windows, at most 1.1 times faster | Set `1` inside your own parallel loops; set a number to use a fixed number of cores |
| Option `ALSCL.hessian_memory` | 8 GB for each fit with TMBad | The same to rounding | A fit that would need more memory uses a compressed form, which takes 2-3 times as long | Lower it when several fits run at the same time or the computer has little memory; raise it on a computer with much memory ([Memory of a fit with TMBad](#memory)) |
| Option `ALSCL.tmb.cache` | The folder that R provides for the cache files of a package | The same compiled model | Later sessions do not compile the model again; compiling took 13 s for ACL and 24 s for ALSCL | Set a folder of your own, or `tempdir()` to keep nothing ([Compiled models](reproducibility.html#compile)) |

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

The equations by age and length are those of [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673). The summed equation has the same form as equation 1 of [Cronin-Fine and Punt (2021)](https://doi.org/10.1016/j.fishres.2021.105927), a size-structured model without ages. Using the sum to shorten the fit is our own derivation; we found no publication that describes it. The [package tests](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/tests/testthat/test-alscl-algorithm.R) check the sum in whole-number arithmetic, which has no rounding error, and compare the two likelihoods, their gradients and their Hessians at random parameter values. [Another test](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/tests/testthat/test-paper-equations.R) calculates the likelihood in R from the equations of the paper, one age class at a time. Both algorithms agree with it to rounding.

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

`alscl_speed_info()` prints what the settings mean on this computer: the maximum number of cores and the method for standard errors, the method for the Hessian of the additional Newton steps after `nlminb()` (`Hessian, additional Newton steps`), the reason, the AD library of each model, the [memory limit](#memory) of a fit with TMBad, the comparison with `TMB::sdreport()` described below, the folder for compiled models, a note that estimates can differ between package versions, and the TMB version. With `silent = FALSE` the fit prints one line about the standard errors, and `fit$sd_info` stores the same information: `method` (`"forked processes"`, `"socket workers (delta method)"` or `"sequential"`), `cores`, `seconds` and a `note` that explains a sequential calculation. An example from a macOS terminal with a single-threaded BLAS follows.

```r
#> Standard errors: forked processes on 4 cores, 2.2 s.
alscl_speed_info()
#> ALSCL speed settings
#>   sd_cores setting:                  auto
#>   cores for standard errors:         4
#>   standard errors computed by:       forked processes on 4 cores: Hessian and delta method
#>   Hessian, additional Newton steps:  up to 4 forked processes, limited by the number of free fixed effects
#>   reason:                            forked processes are safe here (macOS or Linux outside a GUI front-end)
#>   comparison with TMB::sdreport():   identical for ALSCL (forked processes)
#>   framework:                         auto: CppAD for ACL, TMBad for ALSCL
#>   memory limit for the Hessian:      8 GB for each fit with TMBad
#>   folder for compiled models:        ~/Library/Caches/org.R-project.R/R/ALSCL
#>   cross-version numerical identity:  not guaranteed across package versions (the additional Newton steps can change estimates at numerical precision)
#>   TMB version:                       1.9.25
```

The main optimization, `nlminb()` searching over the fixed effects with an inner Newton optimization of the random effects (the Laplace approximation) at every evaluation, runs on one core in the current implementation. The speed settings below parallelize the subsequent standard-error calculation and, where forked processes are selected, the Hessian used in the optional additional Newton steps after `nlminb()` (`polish = TRUE`). Optimization runs from different starting values can also run in parallel using `ncores`. The standard errors come afterwards from `TMB::sdreport()`: the Hessian of the fixed effects, from two gradient evaluations per fixed effect, and the delta-method standard error of every ADREPORT quantity (recruitment, abundance, biomass, spawning stock biomass, catch and fishing mortality by year, age and length; 3,866 quantities for the 20-year ALSCL example). Hessian columns and delta-method calculations for separate ADREPORT quantities can be computed as separate tasks. At the same fitted parameters, the tested parallel calculations match the sequential results. With the default settings and no other fit running, the ALSCL fit to the 20 years of `YTF_example` took about 10 s: 7.3 s in `nlminb()`, 1.0 s in the additional Newton steps and 1.7 s on the standard errors.

Where forked processes are safe (R or `Rscript` in a terminal on macOS or Linux, and computing clusters), ALSCL starts copies of the R session with `parallel::mclapply()`. Each copy already holds the fitted model, so the Hessian columns and the delta method are shared out with almost no start-up cost. In the [benchmark](#measured), the standard errors of the 20-year ALSCL example took 1.9 s on four cores instead of 4.5 s on one core. Forking is unavailable on Windows, and R's documentation (`?parallel::mclapply`) discourages it in GUI front-ends (R.app, RGui, RStudio, Positron) and with multithreaded libraries such as Apple's Accelerate BLAS. In these sessions ALSCL uses socket workers, new R processes that receive the data and rebuild the model. A new process must rebuild TMB's derivative tapes before its first gradient, which takes about 2 s for the 20-year ALSCL example. So with socket workers the Hessian is computed in the main session; the delta method is shared out among workers that need only the objective's gradient tape (built in about 0.1 s) and receive the random-effect Hessian from the main session; and ALSCL first computes a few ADREPORT quantities itself to measure the time per quantity, and starts workers only if the remaining quantities would take more than about 3 seconds. Small models, such as most ACL fits, therefore compute the standard errors in the main session. In the benchmark, the standard errors of the 20-year ALSCL example took 4.0 s with four socket workers instead of 4.5 s, and the whole fit took 13.6 s instead of 14.1 s, because the main optimization and the Hessian still run on one core. This example is close to the limit of 3 seconds: when no other fit was running, ALSCL computed its standard errors in the main session.

| Situation | What happens |
|---|---|
| `sd_cores = 1`, or one core available | Sequential `TMB::sdreport()` |
| Fits inside `retro_model()` or `sim_acl()` running on parallel workers | One core per fit, which keeps the number of processes bounded |
| The comparison with `TMB::sdreport()` on a small model finds a difference or fails | Sequential `TMB::sdreport()`; `fit$sd_info$note` says so |
| Socket workers would save no time (little work) | Computed in the main session |
| The parallel calculation fails (for example, processes fail to start) | A warning, then the sequential `TMB::sdreport()`; results are unaffected |

<h3 id="section-6">How ALSCL checks the parallel calculation</h3>

The parallel calculation follows the steps of `TMB::sdreport()` and uses functions internal to TMB, which a new version of TMB can change. ALSCL therefore checks it on your computer. Before the first parallel calculation of a session, it computes the standard errors of a small model in both ways, once for each model and method, and continues in parallel only if the results are identical. If they are not, or if the comparison fails, the standard errors of that model are computed sequentially for the rest of the session. The comparison took about 0.1 s with forked processes and 0.6 s with socket workers. A new version of TMB therefore does not switch the parallel calculation off unless it changes the results.

Every Monday, an automatic [weekly check](https://github.com/FanZhang-LAB-SHOU/ALSCL/actions/workflows/weekly-check.yaml) also fits both models on Linux and Windows with the newest version of TMB. It compares results and fit times, so that a change in TMB that makes fits slower is noticed as well.

The default parallel calculation reproduces the sequential arithmetic for each task. Hessian columns follow the parameter perturbations used by `stats::optimHess()`, and gradients restart the inner random-effect optimization at the same point. The package tests compare results with `TMB::sdreport()` using `identical()` for ACL and ALSCL under CppAD and TMBad, with forked processes on macOS and Linux and with socket workers on Windows as well. These tests and the comparison in each session check the standard-error methods at the same fitted parameters and with the same AD library. Record `alscl_speed_info()` with `sessionInfo()` when reporting results.

If the usual Hessian step of 0.001 would take the estimated `t0` to or past the recruitment age, ALSCL reduces the step for that parameter. The additional Newton steps and the standard errors use the same rule, on the `t0` scale for ACL and the `log_t0` scale for ALSCL. ALSCL checks the curvature again at half the reduced step and rejects an unstable Hessian. Check `fit$sd_info$t0_step` for the reduced step. A positive definite Hessian alone does not establish that a Wald interval for `t0` is reliable near this limit.

When the additional Newton steps need a Hessian, its calculation shares the `sd_cores` limit where forked processes are selected. The number of workers is capped by the number of free fixed effects. One-effect fits and socket sessions stay sequential; a fork failure warns and retries sequentially. `fit$refinement$hessian_calculations` records the method, cores and fallback note for each computed Hessian. An empty table means no Hessian was returned; inspect `fit$refinement$status` to distinguish skipped Newton steps from an evaluation failure.

<h2 id="cores">2. Choose the number of cores</h2>

```r
alscl_speed(sd_cores = 2)        # a fixed number of cores for the standard errors
alscl_speed_info()
alscl_speed(sd_cores = "auto")   # back to the default
```

- `"auto"` (default) uses up to four cores and keeps one free for the rest of the computer. It counts physical cores on macOS and Windows, and it does not exceed the cores given to the job by Slurm (`SLURM_CPUS_PER_TASK`) or by `options(mc.cores = )`. More than four cores shortened fits little in tests, because the optimization itself runs on one core.
- A number uses that many cores. On a computing cluster, use the number of cores your job was given; `parallel::detectCores()` may report all cores of the node.
- Memory: forked processes share the memory of the R session until they change it. Each socket worker holds its own copy of the model and its data; with large models, fewer workers use less memory. [Memory of a fit with TMBad](#memory) gives the memory of whole fits and shows how to limit it.
- Starting values: `ncores` in `run_acl()` and `run_alscl()` sets how many optimization runs, one from each set of starting values, are carried out at once; the standard errors are computed afterwards, once, with `sd_cores`.
- Your own parallel loops: if you run many fits in parallel yourself (for example with `parallel::mclapply()`, `foreach` or `future`), set `alscl_speed(sd_cores = 1)` inside the workers, so that each fit uses one core. `retro_model()`, `sim_acl()` and `fit_scenarios()` do this for their workers automatically when `ncores` is greater than 1. With `ncores = 1` they fit one after another in the main session and use the `sd_cores` of the session; the results are identical.
- RStudio and Windows: with several cores a fit was at most 1.1 times faster in the [benchmark](#measured), because only the delta method is shared out.
- RStudio on macOS or Linux: `options(ALSCL.sd_backend = "fork")` uses forked processes for the full speed-up. R's documentation advises against it, so use it only if your session runs fits without problems.

`alscl_speed_info()` confirms the choice. Memory errors with many cores mean fewer cores, for example `alscl_speed(sd_cores = 2)`.

<h3 id="blas-threads">Threads of the BLAS library</h3>

R calls a BLAS library for calculations with matrices ([R manual](https://cran.r-project.org/doc/manuals/r-release/R-admin.html#Linear-algebra)), and `extSoftVersion()["BLAS"]` names the one in use. On Linux this is usually OpenBLAS, which starts one thread for each core in every R process. The matrices of a fit are small, so these threads save little or no time, and the threads of several R processes compete for the same cores. The [OpenBLAS documentation](https://www.openmathlib.org/OpenBLAS/docs/faq/#multi-threaded) advises one thread for programs that run in parallel themselves. ALSCL therefore limits OpenBLAS to one thread during a fit and in the R processes that it starts, and gives the threads back when the fit ends. Seconds for fits to `YTF_example` on a computer with Ubuntu and four logical cores (AMD EPYC 9V74):

| Fits | One thread, as ALSCL sets it | Four threads |
|---|---:|---:|
| One ACL fit | 5.1 | 6.8 |
| Four ACL fits, one after another | 22.5 | 28.0 |
| Four ACL fits with `ncores = 2` | 13.2 | 137.7 |
| One ALSCL fit | 16.8 | 22.3 |
| Two ALSCL fits, one after another | 40.1 | 42.4 |
| Two ALSCL fits with `ncores = 2` | 22.5 | 105.5 |

Results with one and with several threads agree to rounding ([records](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/threads_260.csv)). To let OpenBLAS run several threads during a fit, set the environment variable `OPENBLAS_NUM_THREADS` to their number before R starts.

ALSCL does not change the threads of other BLAS libraries. With Intel MKL, for example, set `MKL_NUM_THREADS=1` before R starts when you run several fits at the same time. A forked process can wait forever when it calls a library that runs several OpenMP threads, so with such a library ALSCL uses socket workers.

<h2 id="tmbad">3. Choose the AD library</h2>

The argument `framework` of `run_acl()` and `run_alscl()` chooses the library for one fit. It does not change the setting of the session, so the next fit uses the default again.

```r
acl_tmbad <- run_acl(x, framework = "TMBad")  # the default of ACL is CppAD
fit_cppad <- run_alscl(x, framework = "CppAD", silent = TRUE)
fit_tmbad <- run_alscl(x, silent = TRUE)      # the default of ALSCL is TMBad
c(acl_tmbad$framework, fit_cppad$framework, fit_tmbad$framework)
# largest relative differences between the two ALSCL fits: estimates, then standard errors
max(abs(fit_tmbad$opt$par - fit_cppad$opt$par) / abs(fit_cppad$opt$par))
max(abs(fit_tmbad$est_std[, 2] - fit_cppad$est_std[, 2]) / fit_cppad$est_std[, 2],
    na.rm = TRUE)
```

The first fit with a library compiles the model with it, and later fits and sessions use the compiled model again. `retro_model()`, `hindcast_model()`, `fit_scenarios()` and `sim_model()` accept the same argument and use the library for all their fits. To keep the choice with your data, store it in the input list, for example `x$fit_config$acl$framework <- "TMBad"`; an argument in the call comes before it.

TMB can compile a model with one of two automatic-differentiation libraries: CppAD, its default, or TMBad ([TMB manual](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#compile), section "Selecting the AD framework"). By default, ALSCL compiles the ALSCL model with TMBad and the ACL model with CppAD. The assessment packages [WHAM](https://timjmiller.github.io/wham/news/index.html) (version 2.1.0) and [FIMS](https://noaa-fims.github.io/FIMS/news/index.html) (version 0.5.0) have changed from CppAD to TMBad as well. With a TMB version before 1.9.18, ALSCL uses CppAD for both models, because the [news of TMB](https://cran.r-project.org/web/packages/TMB/NEWS) reports that `sdreport()` was very slow until then.

Which library is faster depends on the model, the data and the processor. On the Apple M2 Pro, TMBad made ALSCL fits 1.9-3.1 times faster in the [table below](#measured), 2.4-2.9 times faster when natural mortality or survey catchability varied with age, and 1.5 times faster for the 44 years of North Sea whiting. On [other computers](#other-computers), timed with version 2.6.0, the fit to `YTF_example` was 1.1-2.5 times faster with TMBad. The whiting fit was 1.4-1.9 times faster on most of them, but took 1.2-1.4 times as long on the AMD EPYC 7763 with Windows or Rocky Linux 9 and on the EPYC 9V74 with Windows.

ACL fits were 1.4-1.6 times faster with TMBad on the M2 Pro. With version 2.6.0 they were also faster on an Apple M1, but took longer in eight of the nine rows for Ubuntu and Windows in the table of [other computers](#other-computers), so CppAD stays the default of ACL.

If you have a Mac and use ACL, or a computer with an AMD processor, compare the two libraries on your own data. Once both models are compiled with both libraries, this code gives the times in seconds:

```r
seconds <- function(fit_model, framework)
  system.time(fit_model(x, framework = framework, silent = TRUE))[["elapsed"]]
data.frame(framework = c("CppAD", "TMBad"),
           ACL = c(seconds(run_acl, "CppAD"), seconds(run_acl, "TMBad")),
           ALSCL = c(seconds(run_alscl, "CppAD"), seconds(run_alscl, "TMBad")))
```

To use one library for all fits of a session, call `alscl_speed(framework = "CppAD")` or `alscl_speed(framework = "TMBad")` at its start; `alscl_speed(framework = "auto")` returns to the default. To keep the choice for every session, add for example `options(ALSCL.framework = "CppAD")` to your [`.Rprofile`](https://stat.ethz.ch/R-manual/R-devel/library/base/html/Startup.html). An argument in the call comes before these settings.

On the same Mac, TMBad shortens both calculations that the optimization repeats. During the ALSCL fit to `YTF_example`, one value of the marginal likelihood took 0.120 s instead of 0.324 s, and one gradient 0.072 s instead of 0.183 s. Each value needs about six steps of the inner optimization, and each step computes and factorizes the Hessian of the random effects.

TMBad computes the same derivatives in a different order, so results differ in the last digits. We fitted ALSCL with both libraries to 62 data sets and model settings, among them simulated surveys, shorter time series and four periods of the North Sea whiting survey. In the 53 pairs that passed the convergence diagnostics, estimates differed by at most 6.2 × 10⁻⁹ and standard errors by at most 1.2 × 10⁻⁸ (relative). The other nine pairs failed the diagnostics with both libraries, eight of them because the recruitment correlation could not be estimated (at its limit, or an interval that reached both limits). Differences in these fits can be larger. The [records](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/frameworks_261.csv) give the differences for each pair, and `scripts/benchmark_frameworks.R` repeats the comparison. The additional Newton steps after `nlminb()` bring both libraries to the same optimum. In the fit to `YTF_example`, estimates differed by up to 1.1 × 10⁻⁸ without these steps (`polish = FALSE`) and by up to 1.6 × 10⁻¹⁴ with them.

Use CppAD when a result must match one computed with CppAD, such as an assessment made with ALSCL 2.5.10 or earlier, and state which library was used; `fit$framework` names it. A saved fit keeps its library: `refit_model()`, `profile_model()` and `self_test()` use the library of the original fit, and `refit_model(fit, framework = "CppAD")` changes it. To see the differences on your own data, run the first code block of this step with your input list as `x`.

<h3 id="memory">Memory of a fit with TMBad</h3>

Every step of the inner optimization needs the Hessian of the random effects, so TMB records its calculation once. With TMBad this record takes most of the memory of a fit. It grows with about the square of the number of years, because a longer series has more random effects and a longer calculation for each of them. It is also larger with more length bins, and when M or survey catchability varies with age, which needs the `"original"` algorithm.

TMB can store this record in a compressed form ([news of TMB](https://cran.r-project.org/web/packages/TMB/NEWS), version 1.9.18). A fit then needs less than 1 GB, but takes 2-3 times as long. Seconds and largest memory (GB) of one fit on the Apple M2 Pro:

| ALSCL fit | Usual form: time | Usual form: memory | Compressed form: time | Compressed form: memory |
|---|---:|---:|---:|---:|
| `YTF_example`, 20 years | 11 | 2.1 | | |
| `YTF_example`, original algorithm | 24 | 3.8 | 50 | 0.4 |
| North Sea whiting, 20 years | 20 | 1.3 | | |
| North Sea whiting, 20 years, M by age | 38 | 2.4 | 107 | 0.4 |
| North Sea whiting, 44 years | 161 | 4.8 | | |
| North Sea whiting, 44 years, M by age | 228 | 10.9 | 582 | 0.6 |

ALSCL uses the compressed form only when the usual one would need more than 8 GB. In the table this is the last row. The fit then prints a message, and `fit$hessian_info` gives the expected memory in GB, the limit and the form. TMB still calls this form experimental. In our fits its estimates and standard errors agreed with those of the usual form to rounding.

Set another limit with `options(ALSCL.hessian_memory = )`, for example 1 GB:

```r
options(ALSCL.hessian_memory = 1)     # GB for one fit
small <- run_alscl(x)
options(ALSCL.hessian_memory = NULL)  # back to the default of 8 GB
rbind(fit = unlist(fit$hessian_info), small = unlist(small$hessian_info))
max(abs(small$opt$par - fit$opt$par) / abs(fit$opt$par))
```

Fits that run at the same time need their memory each. Five sets of starting values with `ncores = 5` for the 44 years of whiting need about 24 GB. If your computer has less, use fewer workers or a lower limit. `options(ALSCL.hessian_memory = 0)` always uses the compressed form and `Inf` never does. The limit has no effect on fits with CppAD. These needed 2.1 GB for `YTF_example` and 7.4 GB with the original algorithm.

<h2 id="measured">Measured fit times</h2>

Seconds per fit, including standard errors and without compilation:

| ALSCL fit | Settings of 2.0.0 | Original algorithm | CppAD | One core | Socket workers | Default |
|---|---:|---:|---:|---:|---:|---:|
| YTF_example, 5 parameters | 83.2 | 23.5 | 25.1 | 14.1 | 13.6 | 11.0 |
| YTF_example, 10 parameters | 171.7 | 41.4 | 46.3 | 24.0 | 23.4 | 18.4 |
| flatfish, 5 parameters | 78.0 | 21.3 | 23.1 | 13.2 | 12.7 | 10.0 |
| tuna (quarterly), 5 parameters | 136.5 | 33.9 | 39.6 | 16.9 | 16.0 | 13.0 |
| North Sea whiting, 13 parameters | 98.0 | 37.2 | 37.2 | 22.6 | 22.8 | 19.5 |

| ACL fit | TMBad | One core | Socket workers | Default |
|---|---:|---:|---:|---:|
| YTF_example, 5 parameters | 3.7 | 6.3 | 6.4 | 5.3 |
| YTF_example, 10 parameters | 5.8 | 12.0 | 11.9 | 9.4 |
| flatfish, 5 parameters | 3.5 | 5.9 | 6.0 | 5.0 |
| tuna (quarterly), 5 parameters | 5.6 | 9.7 | 9.7 | 8.0 |

![Fit time by speed setting for ACL and ALSCL](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/speed/algorithms.png?raw=true)

The first column of the ALSCL table holds the speed settings of ALSCL 2.0.0 (original algorithm, CppAD, one core); the default was 7.6-10.5 times faster for the simulated cases and 5.0 times faster for whiting. Each other column before the last changes one setting from the default: `algorithm = "original"`, `framework = "CppAD"` (`"TMBad"` for ACL), `sd_cores = 1`, or socket workers in place of forked processes. We ran every fit twice in opposite order, two at a time, in fresh R processes in a macOS terminal (Apple M2 Pro, R 4.6.0, TMB 1.9.25), and give the faster time. The whiting case is the short series of the [North Sea whiting case](case-north-sea-whiting.html#quick), the survey index of 1983-2002; the other cases are simulated. We left out the ACL fit to this series because it does not pass the convergence diagnostics: the standard deviation of the initial log-number-at-age deviations and the recruitment correlation are both estimated at zero.

ALSCL uses socket workers in RStudio and on Windows. We selected them with `options(ALSCL.sd_backend = "socket")` in the same macOS terminal, so the column shows this method and not RStudio itself, which we did not time. The next section includes computers with Windows.

All 92 fits passed the convergence diagnostics. One core, four forked processes and four socket workers gave identical results. Between the two algorithms and the two libraries, parameter estimates differed by less than 1 × 10⁻¹¹ and standard errors by less than 1 × 10⁻⁹ (relative). The [records](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/algorithms_261.csv) give the differences for each case, and `scripts/benchmark_algorithms.R` repeats the comparison.

The gain from more cores grows with the number of estimated fixed-effect parameters (more Hessian columns) and of ADREPORT quantities (longer time series, more length bins). Socket workers shorten only the delta method, and ALSCL starts them only when it would take more than about 3 seconds. The simulated ALSCL cases ran at most 1.1 times faster with them than with one core. The delta method of the whiting fit and of the ACL fits was too short to start workers, and these fits were no faster. The [record of the speed changes](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md) holds the earlier benchmark against ALSCL 2.0.0.

<h3 id="platforms">Windows, Ubuntu under WSL2 and a Mac mini</h3>

How long should you allow for one fit? The table gives the two observed times as a range in seconds, with default settings. Each fit ran in a fresh R process, with up to two fits running at once. The second round reversed the order. Times include standard errors and exclude compilation. The whiting series covers 1983-2002.

| Data and model | Windows 11 | Ubuntu 24.04 (WSL2) | Mac mini (M2 Pro) |
|---|---:|---:|---:|
| YTF · ACL | 5.410-5.430 | 3.537-3.599 | 5.345-5.407 |
| YTF · ALSCL | 15.590-17.020 | 10.356-10.484 | 10.978-11.034 |
| North Sea whiting · ALSCL | 23.890-24.210 | 19.070-19.422 | 19.482-19.504 |

On 27 December 2026 we ran ALSCL 2.6.1 ([a267cac](https://github.com/FanZhang-LAB-SHOU/ALSCL/commit/a267cac08e24160cd70f1673b3f3098d95bf622d)) on one Intel Core Ultra 7 265K with R 4.6.2 and TMB 1.9.27. Windows used the BLAS supplied with R. Ubuntu used OpenBLAS 0.3.26. The [earlier Mac mini measurements](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/algorithms_261.csv) used the same package release with R 4.6.0 and TMB 1.9.25. They do not identify the BLAS library.

Ubuntu took less time in all three rows. The default fits used forked processes for standard errors in the Ubuntu and Mac terminals. Windows used sequential calculations, except for one YTF fit with ALSCL that used socket workers for the delta method. With two rounds and differences in libraries, parallel execution and load, we cannot isolate the effect of the operating system.

**Check the fit as well as the time.** The [seven settings](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/platforms_261.csv) include one-core fits and ACL with TMBad. All 14 pairs of Windows and Ubuntu fits passed the convergence diagnostics without switching algorithms. Comparing each pair before rounding, the largest absolute difference in the objective was 8.53 × 10⁻¹². The largest relative differences in fixed-effect estimates and standard errors were 1.48 × 10⁻¹² and 5.37 × 10⁻¹⁰, respectively. These comparisons cover the two Intel environments.

**Time batches separately.** With the installed package, run `Rscript scripts/check_speed.R` from the repository root. The [separate speed check](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/platform_checks_261.csv) passed for 13 settings on Windows and 17 on Ubuntu, including four extra fork settings. It timed one default ALSCL fit to YTF on its own (14.000 s on Windows and 9.073 s on Ubuntu). For four independent ACL fits, two workers reduced total time from 18.730 to 11.840 s on Windows and from 13.559 to 11.872 s on Ubuntu. Try `ncores = 2` in `fit_scenarios()` on your data before increasing the number of workers.

**Test coverage.** Both source runs covered the same 164 files and 1,072 test cases with no failures, errors or warnings. Of the 14 cases skipped on Windows, 12 explicitly skip Windows, one needed the optional RhpcBLASctl package and one needed a multithreaded OpenBLAS. Ubuntu passed 13 of these in the source run. The remaining case checks saving a plot to a non-ASCII path in a session without UTF-8. It required an installed library and passed separately on Ubuntu. See the [test counts and comparison method](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md).

<h3 id="other-computers">Fit times on other computers</h3>

The [weekly check](#section-6) times fits on computers of GitHub Actions. These times are of version 2.6.0; since then, fits with TMBad have become shorter ([Memory of a fit with TMBad](#memory)). Seconds per fit on one core, for `YTF_example` with both models and for the short series of North Sea whiting (1983-2002) with ALSCL:

| Processor | System | ACL, CppAD | ACL, TMBad | ALSCL, CppAD | ALSCL, TMBad | ALSCL whiting, CppAD | ALSCL whiting, TMBad |
|---|---|---:|---:|---:|---:|---:|---:|
| AMD EPYC 7763 | Ubuntu | 7.3 | 7.9 | 43.7 | 23.4 | 49.1 | 31.2 |
| AMD EPYC 9V45 | Ubuntu | 3.9 | 4.2 | 23.5 | 12.3 | 28.3 | 17.5 |
| AMD EPYC 9V74 | Ubuntu | 6.4 | 7.6 | 38.8 | 22.2 | 44.9 | 31.7 |
| Intel Xeon 6975P-C | Ubuntu | 4.4 | 5.2 | 31.8 | 18.1 | 34.9 | 24.2 |
| AMD EPYC 7763 | Windows | 8.7 | 15.4 | 52.6 | 42.7 | 63.7 | 77.2 |
| AMD EPYC 9V45 | Windows | 4.5 | 5.0 | 28.0 | 14.3 | 34.1 | 22.0 |
| AMD EPYC 9V74 | Windows | 7.1 | 13.7 | 41.4 | 35.5 | 49.9 | 67.0 |
| Intel Xeon Platinum 8370C | Windows | 8.7 | 8.6 | 49.7 | 27.7 | 65.2 | 40.0 |
| Intel Xeon Platinum 8573C | Windows | 7.7 | 8.2 | 45.8 | 25.4 | 59.4 | 38.7 |
| Apple M1 | macOS | 12.0 | 10.4 | 51.9 | 21.8 | 61.3 | 34.4 |

The computers have three (macOS) or four logical cores; the table gives the median where a processor was timed more than once. The two whiting times on the EPYC 9V74 under Windows come from our [comparison of compiler options](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md#compiler-options-for-tmbad), which also covers Rocky Linux 9. ACL fits took longer with TMBad in eight of the ten rows, so CppAD is the default of ACL. The [records](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/computers_260.csv) also hold the fits with the original algorithm and with the default number of cores. The default ALSCL fit was 3.1-8.1 times faster than with the settings of 2.0.0.

<h3 id="section-10">The first fit of a session</h3>

The first fit of each model on a computer compiles the model. ALSCL keeps the compiled model, so the first fit of a later session starts at once. Seconds for the first fit to `YTF_example` in a new R session:

| First fit in a new session | ACL | ALSCL |
|---|---:|---:|
| The model has to be compiled | 18.7 | 35.1 |
| A compiled model from an earlier session is used | 5.2 | 10.5 |

<h2 id="troubleshoot">Troubleshooting</h2>

| Message or symptom | Meaning and what to do |
|---|---|
| `Parallel standard errors failed (...); computing them sequentially.` | Processes could not be started or a worker failed. The standard errors were computed sequentially and are correct. If it happens often, set `alscl_speed(sd_cores = 1)`. |
| `The comparison with TMB::sdreport() on a small model failed (...); computing standard errors sequentially in this session.` | Processes could not be started for the comparison, or a worker failed; the reason is in parentheses. The standard errors were computed sequentially and are correct. The next R session makes the comparison again. |
| `Standard errors: sequential (the parallel calculation was not identical to TMB::sdreport() in the comparison on this computer)` | The parallel calculation differs from `TMB::sdreport()` on this computer, for example after an update of TMB. The standard errors are correct, but the fit takes longer. Please [report it](https://github.com/FanZhang-LAB-SHOU/ALSCL/issues) with the output of `alscl_speed_info()` and `sessionInfo()`. |
| `The compiled model could not be kept in ... It is available in this session only.` | ALSCL cannot write to its folder, or programs may not run from there; the message gives the reason. The fit is not affected, but the next session compiles the model again. Choose another folder with `options(ALSCL.tmb.cache = path)`. |
| `Standard errors: sequential (too little work to start socket workers)` | In a GUI front-end or on Windows, the model was small enough that starting workers would save no time. |
| `The fit would need about ... GB of memory for the Hessian of the random effects, more than the limit of 8 GB. It uses the compressed form of TMB ...` | The fit needs much less memory and takes longer, and its results agree with those of the usual form to rounding. If the computer has enough memory for every fit that runs at the same time, you can raise the limit, for example with `options(ALSCL.hessian_memory = 16)` ([Memory of a fit with TMBad](#memory)). |
| The computer becomes very slow during a fit, or R stops | The fits may need more memory than the computer has. Use fewer workers (`ncores`) or a lower limit ([Memory of a fit with TMBad](#memory)). |
| Several fits at the same time take longer than one after another | The threads of the BLAS library may compete for the cores. ALSCL limits only OpenBLAS; for another library, set its number of threads to one before R starts ([Threads of the BLAS library](#blas-threads)). |
| Little or no speed-up in RStudio | Several cores make a fit at most 1.1 times faster there ([measured fit times](#measured)). Check `alscl_speed_info()` and `fit$sd_info`. Only the full, per-quantity delta method can use socket workers. For small fits, starting workers can take longer than computing the standard errors. |

<h2 id="options">Advanced options</h2>

These options are for testing and special cases; the defaults suit normal use. Reset an option with, for example, `options(ALSCL.sd_backend = NULL)`.

| Option | Effect |
|---|---|
| `options(ALSCL.sd_backend = "fork")` | Use forked processes even where R advises against it (Windows always uses socket workers) |
| `options(ALSCL.sd_backend = "socket")` | Use socket workers even where forking is safe |
| `options(ALSCL.sd_socket_min_seconds = 3)` | One finite, nonnegative threshold in seconds. Setting `0` skips the timing test. Sockets still require full standard errors, the `"exact"` method, identical results in the comparison with `TMB::sdreport()`, at least two cores and at least two remaining quantities |
| `options(ALSCL.hessian_memory = 8)` | Limit in GB for the record of the Hessian of the random effects in one fit with TMBad. A fit that would need more uses the compressed form of TMB. `0` always uses this form and `Inf` never does ([Memory of a fit with TMBad](#memory)) |
| `options(ALSCL.tmb.cache = path)` | Keep compiled models in the folder `path` ([Compiled models](reproducibility.html#compile)); `tempdir()` keeps them for the session only |
| `options(ALSCL.se_level = "hessian")` | Compute the covariance of the fixed-effect parameters and the Hessian check only, so that standard errors of derived quantities are `NA`; `"none"` skips the standard-error step and `"full"` is the default. Unless the option is set, `retro_model()`, and `hindcast_model()` with `save_fits = FALSE`, use `"hessian"` for their fits, because they do not use those standard errors |
| `options(ALSCL.delta_method = "blocked")` | Compute standard errors in blocks. This can save time and agrees with `"exact"` to rounding error. With sockets the blocked calculation runs in the main process. ALSCL first compares it with `TMB::sdreport()` on a small model, with a relative tolerance of 1 × 10⁻⁸ |

<h2 id="sources">Sources of the methods</h2>

The table gives the source of each method on this page and says which parts are our own.

| What ALSCL does | Source | Specific to ALSCL |
|---|---|---|
| Follows the numbers by length, age and time step | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1, equations 1 and 2 | See the [differences from the paper](model-theory.html#paper-differences) |
| Sums the numbers over ages before growth (the `"length"` algorithm) | [Cronin-Fine and Punt (2021)](https://doi.org/10.1016/j.fishres.2021.105927), page 3, equation 1, for the form of the summed equation | Using the sum to shorten the fit is [our own derivation](#algorithm) |
| Computes the marginal likelihood with the Laplace approximation, and its gradient by automatic differentiation | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 3, equation 3, and page 4 | No change to TMB |
| Computes the standard errors of derived quantities by the delta method | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 4, equation 5; [TMB documentation](https://kaskr.github.io/adcomp/_book/Appendix.html#theory-underlying-sdreport), section 16.3 | Sharing the quantities among several processes is our own code; its results are identical to those of `TMB::sdreport()` |
| Computes the Hessian from differences between gradients, one column per parameter | [Braun (2017)](https://doi.org/10.18637/jss.v082.i10), page 2; [`optimHess()`](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/optim.html) in R | A smaller step for a `t0` close to the recruitment age |
| Computes the columns of the Hessian on several cores | [Magnusson et al. (2023)](https://meetings.wcpfc.int/node/19352), page 66, for the yellowfin tuna assessment | The columns are shared among processes within one fit |
| Uses forked processes or socket workers | R help pages of [`mclapply()`](https://stat.ethz.ch/R-manual/R-devel/library/parallel/html/mclapply.html) and [`makeCluster()`](https://stat.ethz.ch/R-manual/R-devel/library/parallel/html/makeCluster.html) | The rules that choose between them (step 1) |
| Runs several fits at the same time (`ncores`) | The assessment package SAM has the same argument in [`retro()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/retro.Rd), [`jit()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/jit.Rd) and [`simstudy()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/simstudy.Rd) | Socket workers on every operating system |
| Compiles ALSCL with TMBad and ACL with CppAD by default | [TMB manual](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#compile), `compile()`, section "Selecting the AD framework"; a [note by the author of TMB](https://github.com/kaskr/adcomp/issues/374) on the purpose of TMBad. [WHAM](https://timjmiller.github.io/wham/news/index.html) 2.1.0 and [FIMS](https://noaa-fims.github.io/FIMS/news/index.html) 0.5.0 have changed to TMBad | The choice for each model, from our own [fit times](#measured). We found no journal article on TMBad |
| Uses CppAD for both models with TMB before 1.9.18 | [News of TMB](https://cran.r-project.org/web/packages/TMB/NEWS), version 1.9.18: very slow `sdreport()` fixed | |
| Adds options to the compiler that shorten fits with TMBad: `-fno-tree-slp-vectorize` on every computer; with GCC on Linux (x86-64) also `-fno-align-functions`, `-fno-align-loops`, `-fno-align-jumps` and `-fno-align-labels` | [GCC manual](https://gcc.gnu.org/onlinedocs/gcc/Optimize-Options.html#index-ftree-slp-vectorize) and [LLVM documentation](https://llvm.org/docs/Vectorizers.html#the-slp-vectorizer), for the step that the first option switches off; GCC manual, option [`-falign-functions`](https://gcc.gnu.org/onlinedocs/gcc/Optimize-Options.html#index-falign-functions), for the gaps between functions that the others leave out | The choice, from our own [fit times](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md#compiler-options-for-tmbad). We found no publication on their effect with TMBad |
| Records the product of the growth transition matrix and the numbers at length as one operation with TMBad | [TMB documentation](https://kaskr.github.io/adcomp/group__matrix__functions.html#ga481538cdd18f419396ee65eaec62c0ba), `atomic::matmul()`, for products of large dense matrices; [TMB book](https://kaskr.github.io/adcomp/_book/AtomicFunctions.html), section 15, on the memory that such functions save | The use with TMBad only, from our own [times and memory](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md#memory-of-a-fit-with-tmbad); with CppAD fits took longer |
| Uses the compressed form of the Hessian of the random effects when the usual form would need much memory | [News of TMB](https://cran.r-project.org/web/packages/TMB/NEWS), version 1.9.18: setting `tmbad.sparse_hessian_compress` | The expected memory and the limit of 8 GB ([Memory of a fit with TMBad](#memory)) |
| Limits OpenBLAS to one thread during a fit | [OpenBLAS documentation](https://www.openmathlib.org/OpenBLAS/docs/faq/#multi-threaded), which advises one thread for programs that run in parallel themselves; [vignette of the R package parallel](https://stat.ethz.ch/R-manual/R-devel/library/parallel/doc/parallel.pdf), page 3, on R processes that each use several BLAS threads | A limit that starts and ends with each fit ([Threads of the BLAS library](#blas-threads)) |
| Keeps compiled models between sessions | [CRAN Repository Policy](https://cran.r-project.org/web/packages/policies.html), section "Source packages", on cache files of packages; R help page of [`R_user_dir()`](https://stat.ethz.ch/R-manual/R-devel/library/tools/html/userdir.html). The option [`auto_write`](https://mc-stan.org/rstan/reference/rstan_options.html) of rstan also saves compiled models | The rules for compiling again and for removing old models ([Compiled models](reproducibility.html#compile)) |
| Compares the parallel standard errors with `TMB::sdreport()` in each session | [Punt et al. (2020)](https://doi.org/10.1016/j.fishres.2020.105617), section 8.5, page 9, recommend automated tests that show whether a change of the software changes results | The comparison on a small model on the user's computer |
| Checks results and fit times every week with the newest TMB | [GitHub documentation](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule) of scheduled workflows; FIMS runs its [slow tests](https://github.com/NOAA-FIMS/FIMS/blob/main/.github/workflows/run-slow-tests.yml) every Monday | The cases and limits in [`check_speed.R`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/check_speed.R) |

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Run the optimization from several sets of starting values, or several fits, on worker processes | [Reproduce results and fix problems](reproducibility.html#parallel) |
| Choose the folder for compiled models or remove them | [Reproduce results and fix problems](reproducibility.html#compile) |
| Run retrospective peels on several cores | [Run a retrospective analysis](retrospectives.html) |
| Fit many simulation replicates | [Simulate survey data](simulation.html) |
