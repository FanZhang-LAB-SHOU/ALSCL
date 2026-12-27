# Speed settings and how the results were checked

## Current likelihood and interval calculations

For `run_alscl()`, `algorithm = "auto"` can sum numbers across ages within each length bin before the growth transition when natural mortality within the bin and time step is the same across ages and `survey_q_age` is absent. The full age and length state is retained for reporting. Check `fit$algorithm`, `fit$algorithm_fallback` and `fit$diagnostics$numerical_ok`. Compare with `algorithm = "original"` on the same inputs, starting values, framework and standard-error settings. Leave compilation out of repeat timings.

### Why the two ALSCL algorithms agree

The survey likelihood needs the numbers at length summed over ages. When M and survey catchability do not vary with age, all age classes of a length bin have the same survival in a time step, so their numbers can be added before growth is applied, those of the plus group included. Each time step then needs one growth transition in the likelihood instead of one for each age class after the first.

The equations by age and length are those of [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1, equations 1 and 2. The summed equation has the same form as equation 1 of [Cronin-Fine and Punt (2021)](https://doi.org/10.1016/j.fishres.2021.105927), page 3, a size-structured model without ages. Using the sum to shorten the fit is our own derivation; we found no publication that describes it. `tests/testthat/test-alscl-algorithm.R` checks the sum in whole-number arithmetic, which has no rounding error, for 20 random systems, and checks that the two calculations differ when survival varies with age. The same file compares the values, gradients and Hessians of the two likelihoods at random parameter values. `tests/testthat/test-paper-equations.R` calculates the likelihood in R from the equations of the paper, one age class at a time, and both algorithms agree with it to rounding.

The other calculations follow published methods: the Laplace approximation and the delta method of TMB ([Kristensen et al. 2016](https://doi.org/10.18637/jss.v070.i05)), a Hessian from differences between gradients ([Braun 2017](https://doi.org/10.18637/jss.v082.i10), page 2) and its calculation on several cores ([Magnusson et al. 2023](https://meetings.wcpfc.int/node/19352), page 66). The [speed guide](SPEED_GUIDE.md) gives the derivation, lists the source of each calculation and says which parts are specific to ALSCL.

### Fit times and agreement in 2.6.1

ACL and ALSCL were fitted with the default fit settings to four simulated cases: `YTF_example` with 5 and with 10 estimated fixed-effect parameters, and the flatfish and tuna cases of `docs/data/cases`. ALSCL was also fitted to the North Sea whiting survey index of `whiting_example` for 1983-2002. The ACL fit to this series was left out because it does not pass the convergence diagnostics: the standard deviation of the initial log-number-at-age deviations and the recruitment correlation are both estimated at zero. Every fit ran twice, in opposite order, two at a time, in fresh R processes in a macOS terminal (Apple M2 Pro, R 4.6.0, TMB 1.9.25). The tables give the faster time in seconds, with standard errors and without compilation. The first column of the ALSCL table holds the speed settings of ALSCL 2.0.0: the original algorithm, CppAD and one core. Each other column before the last changes one setting from the default.

| ALSCL fit | Parameters | Settings of 2.0.0 | `algorithm = "original"` | `framework = "CppAD"` | `sd_cores = 1` | Socket workers | Default |
|---|---:|---:|---:|---:|---:|---:|---:|
| YTF_example | 5 | 83.2 | 23.5 | 25.1 | 14.1 | 13.6 | 11.0 |
| YTF_example | 10 | 171.7 | 41.4 | 46.3 | 24.0 | 23.4 | 18.4 |
| flatfish | 5 | 78.0 | 21.3 | 23.1 | 13.2 | 12.7 | 10.0 |
| tuna (quarterly) | 5 | 136.5 | 33.9 | 39.6 | 16.9 | 16.0 | 13.0 |
| North Sea whiting | 13 | 98.0 | 37.2 | 37.2 | 22.6 | 22.8 | 19.5 |

| ACL fit | Parameters | `framework = "TMBad"` | `sd_cores = 1` | Socket workers | Default |
|---|---:|---:|---:|---:|---:|
| YTF_example | 5 | 3.7 | 6.3 | 6.4 | 5.3 |
| YTF_example | 10 | 5.8 | 12.0 | 11.9 | 9.4 |
| flatfish | 5 | 3.5 | 5.9 | 6.0 | 5.0 |
| tuna (quarterly) | 5 | 5.6 | 9.7 | 9.7 | 8.0 |

![Fit time by speed setting](figures/speed/algorithms.png)

The default ALSCL fits were 7.6-10.5 times faster than with the settings of 2.0.0 for the simulated cases and 5.0 times faster for whiting. On their own, the length algorithm made them 2.1-2.6 and 1.9 times faster, and TMBad 2.3-3.1 and 1.9 times. The ACL fits were 1.4-1.6 times faster with TMBad on this computer. In version 2.6.0 they were slower on most of the computers in the next section, so ACL stays with CppAD.

ALSCL uses socket workers in RStudio and on Windows. They were selected here with `options(ALSCL.sd_backend = "socket")` in the same terminal; RStudio itself was not timed. With four socket workers, the simulated ALSCL cases ran at most 1.1 times faster than with one core, because the main optimization and the Hessian stay on one core. The delta method of the whiting fit and of the ACL fits was too short to start workers, and these fits were no faster. With four forked processes, fits were 1.2-1.3 times faster than with one core.

All 92 fits passed the convergence diagnostics (gradient, Hessian and covariance matrix, bounds and parameters at their limit) without returning to the original algorithm. The results were compared with fits on one core with CppAD, for ALSCL with the original algorithm. One core, four forked processes and four socket workers gave identical results. With CppAD, the length algorithm differed from the original by at most 3.4 × 10⁻¹³ in the parameter estimates and 2.5 × 10⁻¹⁰ in the standard errors (relative), and by at most 4.7 × 10⁻¹² in the objective function. The fits with TMBad (ALSCL with either algorithm, and ACL) differed from the fits with CppAD by at most 1.2 × 10⁻¹² in the parameter estimates and 6.7 × 10⁻¹⁰ in the standard errors (relative), and by at most 8.2 × 10⁻¹² in the objective function. The values of each case are in [algorithms_261.csv](results/speed/algorithms_261.csv). [algorithms_260.csv](results/speed/algorithms_260.csv) holds the records of 2.6.0. [algorithms_259.csv](results/speed/algorithms_259.csv) and [algorithms_258.csv](results/speed/algorithms_258.csv) hold those of earlier versions, in which CppAD was the default for both models.

To repeat the comparison (about 30 minutes) and redraw the figure:

```bash
Rscript scripts/benchmark_algorithms.R output/speed-algorithms.csv 2 2
Rscript scripts/plot_algorithms_benchmark.R output/speed-algorithms.csv output/speed-algorithms.png
```

### Windows and Ubuntu under WSL2 on the same computer

These are local measurements of ALSCL 2.6.1 ([a267cac](https://github.com/FanZhang-LAB-SHOU/ALSCL/commit/a267cac08e24160cd70f1673b3f3098d95bf622d)) on 27 December 2026. The [bilingual guide](SPEED_GUIDE.md#speed-platforms) gives the observed ranges for the three default fits. The 2.6.0 GitHub Actions timings in the next section have a different workload.

| Environment | R | TMB | BLAS |
|---|---|---|---|
| Windows 11, Core Ultra 7 265K | 4.6.2 | 1.9.27 | Shipped with R, LAPACK 3.12.1 |
| Ubuntu 24.04.5 on WSL2, same CPU | 4.6.2 | 1.9.27 | OpenBLAS 0.3.26 pthread, LAPACK 3.12.0 |
| Mac mini, Apple M2 Pro, earlier run | 4.6.0 | 1.9.25 | Unrecorded in the timing data |

The two Intel environments used Matrix 1.7-6 and RcppEigen 0.5.0.1-1. Hardware, libraries, background load and the way R computes standard errors can all affect elapsed time. Two rounds show the variation observed here and do not give a confidence interval or a general ranking.

**Two rounds with concurrent fits.** [platforms_261.csv](results/speed/platforms_261.csv) pairs the same case, model, setting and AD library with the [Mac records](results/speed/algorithms_261.csv). We ran the child process of `scripts/benchmark_algorithms.R` in fresh R sessions on the Intel computer. Take the rows of the Mac file in their original order for YTF with settings `default`, `one_core` and `tmbad` where present, and for whiting with `default` and `one_core`. Use up to two simultaneous fits, then reverse the order. Times in seconds include standard errors and exclude compilation. The columns with `se` in their names identify the standard-error method. The Mac file retains only the two endpoints of each range.

For each row, the last three columns give the larger discrepancy across the two pairs of Windows and Ubuntu fits. We compared the unrounded fits from the same round after checking the model, algorithm, parameter names, order and convergence. The maximum absolute objective difference was 8.53 × 10⁻¹². The largest relative differences in fixed effects and standard errors were 1.48 × 10⁻¹² and 5.37 × 10⁻¹⁰. Each absolute difference was divided by the absolute Windows value, with exact agreement required at zero. All 28 fits passed the diagnostics and used the requested algorithm. We had no paired Mac fits for this numerical check.

**Separate speed check.** With the release installed, run `Rscript scripts/check_speed.R speed-check.csv` in the checkout. All 13 Windows and 17 Ubuntu settings passed, including the objective check against the reference values (absolute tolerance 10⁻⁶). [platform_checks_261.csv](results/speed/platform_checks_261.csv) records seconds to three decimals. The last two columns repeat a single batch measurement for each platform. Four ACL fits through `fit_scenarios()` took 18.730 s in turn and 11.840 s with two workers on Windows, 13.559 s and 11.872 s on Ubuntu. The separate default YTF fit with ALSCL took 14.000 s and 9.073 s respectively. This test runs one setting at a time, so these times cannot be pooled with the two-round benchmark.

**Source tests.** We ran `testthat::test_local()` with `NOT_CRAN=true` and testthat 3.3.2. File contents and test names matched across the two systems. Both runs had zero failures, warnings and errors.

| Environment | Files | Cases | Passed expectations | Skipped cases | Elapsed |
|---|---:|---:|---:|---:|---:|
| Windows | 164 | 1,072 | 21,988 | 14 | 14 min 22 s |
| Ubuntu on WSL2 | 164 | 1,072 | 22,265 | 1 | 13 min 54 s |

Of the Windows skips, 12 have a Windows guard (10 process or parallel execution checks and two non-UTF-8 path checks). The other two required RhpcBLASctl and multithreaded OpenBLAS respectively. Ubuntu ran 13 of the 14. For the remaining image-path case in `test-round2-theme-254.R`, we ran `testthat::test_dir("tests/testthat", filter = "^round2-theme-254$", load_package = "installed", package = "ALSCL")` in a fresh Ubuntu session with the release installed. Its three expectations passed. The table keeps the original source counts and excludes this supplementary run. The historical Mac timing file contains no comparable test log.

### Fit times on other computers

The [weekly check](#weekly-check-with-the-newest-tmb) also records the fit times of the computers that GitHub Actions provides. These times are of version 2.6.0. Fits with TMBad are shorter since 2.6.1 ([Memory of a fit with TMBad](#memory-of-a-fit-with-tmbad)). The table gives the seconds of one fit for each processor that the check met in December 2026, or the median where a processor was timed more than once. The fits are those to `YTF_example` with both models, to the whiting series of 1983-2002 with ALSCL, and to `YTF_example` with the original algorithm of ALSCL, each on one core. The last three columns hold the ALSCL fit to `YTF_example` with all defaults and four ACL fits to `YTF_example`, one after another and with two workers. The computers have three (macOS) or four logical cores and use R 4.6.2 and TMB 1.9.27.

| Processor | System | Runs | ACL, CppAD | ACL, TMBad | ALSCL, CppAD | ALSCL, TMBad | Whiting, CppAD | Whiting, TMBad | Original algorithm, CppAD | Original algorithm, TMBad | ALSCL, all defaults | Four ACL fits in turn | Four ACL fits, `ncores = 2` |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| AMD EPYC 7763 | Ubuntu | 4 | 7.3 | 7.9 | 43.7 | 23.4 | 49.1 | 31.2 | 122.8 | 88.7 | 20.1 | 29.1 | 16.9 |
| AMD EPYC 9V45 | Ubuntu | 3 | 3.9 | 4.2 | 23.5 | 12.3 | 28.3 | 17.5 | 65.5 | 51.7 | 10.8 | 15.3 | 9.5 |
| AMD EPYC 9V74 | Ubuntu | 2 | 6.4 | 7.6 | 38.8 | 22.2 | 44.9 | 31.7 | 105.3 | 82.4 | 18.6 | 25.4 | 14.9 |
| Intel Xeon 6975P-C | Ubuntu | 2 | 4.4 | 5.2 | 31.8 | 18.1 | 34.9 | 24.2 | 94.5 | 67.8 | 14.9 | 17.9 | 10.9 |
| AMD EPYC 7763 | Windows | 5 | 8.7 | 15.4 | 52.6 | 42.7 | 63.7 | 77.2 | 144.7 | 131.8 | 42.6 | 35.4 | 20.7 |
| AMD EPYC 9V45 | Windows | 1 | 4.5 | 5.0 | 28.0 | 14.3 | 34.1 | 22.0 | 76.7 | 43.9 | 14.0 | 18.2 | 11.5 |
| AMD EPYC 9V74 | Windows | 1 | 7.1 | 13.7 | 41.4 | 35.5 | 49.9 | 67.0 | 113.3 | 114.6 | 36.5 | 29.1 | 17.2 |
| Intel Xeon Platinum 8370C | Windows | 2 | 8.7 | 8.6 | 49.7 | 27.7 | 65.2 | 40.0 | 132.1 | 78.0 | 26.1 | 34.9 | 20.7 |
| Intel Xeon Platinum 8573C | Windows | 2 | 7.7 | 8.2 | 45.8 | 25.4 | 59.4 | 38.7 | 118.7 | 74.9 | 26.2 | 31.5 | 18.6 |
| Apple M1 | macOS | 3 | 12.0 | 10.4 | 51.9 | 21.8 | 61.3 | 34.4 | 162.8 | 126.2 | 20.6 | 35.2 | 21.7 |

The default ALSCL fit was 3.1-8.1 times faster than with the settings of 2.0.0. TMBad made the fit to `YTF_example` 1.2-2.4 times faster than CppAD. The whiting fit was 1.4-1.9 times faster with TMBad, except under Windows on the AMD EPYC 7763 and 9V74, where it took 1.2-1.4 times as long. The check did not time the whiting fit on the EPYC 9V74 under Windows; these two times come from the records of the [compiler options](#compiler-options-for-tmbad). With the original algorithm the gain for `YTF_example` was 1.0-1.8 times. ACL fits took 1.0-1.9 times as long with TMBad as with CppAD, except on the Apple M1, where they were 1.1-1.4 times faster. Four ACL fits with two workers took 58-73% of the time that they took one after another. The Windows computers have two physical cores. ALSCL keeps one core free, so it computed the default standard errors on one core there. [computers_260.csv](results/speed/computers_260.csv) holds the records.

### TMBad for ALSCL, CppAD for ACL

TMB can compile a model with one of two automatic-differentiation (AD) libraries, CppAD, its default, or TMBad (argument `framework` of `compile()`, section "Selecting the AD framework" of the [TMB manual](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#compile)). The author of TMB [describes the purpose of TMBad](https://github.com/kaskr/adcomp/issues/374) as making TMB faster, simpler and less demanding of memory. Since 2.6.0, `framework = "auto"` is the default and compiles ALSCL with TMBad and ACL with CppAD. Since 2.6.1 the argument `framework` of `run_acl()`, `run_alscl()`, `retro_model()` and `sim_model()` chooses the library for the fits of one call. The reasons for the default are:

- **Speed.** On the Apple M2 Pro, TMBad made ALSCL fits 2.3-3.1 times faster than CppAD for the simulated cases and 1.9 times for whiting (table above). The gain was 2.4-2.9 times when natural mortality or survey catchability varied with age, which needs the original algorithm, and 1.5 times for the complete whiting series of 44 years (processor times of one pair of fits each, [library_times_261.csv](results/speed/library_times_261.csv)). In version 2.6.0 these gains were 1.1-1.5 and 1.4 times ([library_times_260.csv](results/speed/library_times_260.csv)). The other computers were timed with version 2.6.0. On them TMBad made the fit to `YTF_example` 1.1-2.5 times faster. The whiting fit was 1.4-1.9 times faster on most of them, but took 1.2-1.4 times as long on the AMD EPYC 7763 with Windows or Rocky Linux 9 and on the EPYC 9V74 with Windows. The compiler options that shorten fits on these processors have no effect there ([Compiler options for TMBad](#compiler-options-for-tmbad)). ACL fits were 1.4-1.6 times faster with TMBad on the M2 Pro. In version 2.6.0 they were 1.1-1.4 times faster on the Apple M1 and took 1.0-1.9 times as long on the other computers.
- **Agreement.** We fitted ALSCL with both libraries to 62 data sets and model settings: the five data sets of the table, three other periods of the whiting survey (1995-2014, 2005-2024 and the complete series 1983-2026), 20 surveys simulated from the fits, ten series without the last one to five years, and 24 fits with one model setting changed (among them the growth transition, the range of the correlations, fishing mortality by year only, natural mortality or survey catchability by age, and the original algorithm). Both libraries gave the same convergence code, used the same algorithm and led to the same decision of the convergence diagnostics in every pair. In the 53 pairs that passed the diagnostics, the parameter estimates differed by at most 6.2 × 10⁻⁹, the standard errors by at most 1.2 × 10⁻⁸ and the objective function by at most 2.5 × 10⁻¹² (all relative). These differences are below the tolerances in section 1. The two largest differences of an estimate, 6.2 × 10⁻⁹ and 4.6 × 10⁻⁹, belong to parameters on the log scale that are close to zero (`log_sigma_log_N0` = 0.049 and `log_init_Z` = 0.035); their absolute differences were 3.1 × 10⁻¹⁰ and 1.6 × 10⁻¹⁰. In the other pairs the estimates differed by at most 7.3 × 10⁻¹⁰. The other nine pairs failed the diagnostics with both libraries. In eight of them the recruitment correlation was estimated at its limit, or its confidence interval reached both limits. The likelihood is flat there; the estimates differed by up to 1.2 × 10⁻⁴ and the standard errors by up to 1.2 × 10⁻³. In the ninth, a survey simulated from the whiting fit, `nlminb()` stopped with false convergence with both libraries, and the relative difference of the two objective functions was 7.4 × 10⁻⁶. The fits used ALSCL 2.6.1. [frameworks_261.csv](results/speed/frameworks_261.csv) holds the records, and `scripts/benchmark_frameworks.R` repeats the comparison. The comparison before 2.6.0 ([frameworks_260.csv](results/speed/frameworks_260.csv)) led to the same decision of the diagnostics in every pair.
- **Use elsewhere.** The assessment packages WHAM ([news of version 2.1.0](https://timjmiller.github.io/wham/news/index.html)) and FIMS ([news of version 0.5.0](https://noaa-fims.github.io/FIMS/news/index.html)) have changed from CppAD to TMBad. The news of WHAM reports run times between one third and one half of those before the change.
- **Repeatable results.** TMB compiles TMBad models so that results are bitwise reproducible since version 1.9.15 ([news of TMB](https://cran.r-project.org/web/packages/TMB/NEWS)).

With a TMB version before 1.9.18, `"auto"` uses CppAD for both models. The news of TMB 1.9.18 reports that very slow calculations of `sdreport()` were fixed in that version. We found no journal article on TMBad.

A fit keeps its library. `refit_model()`, `profile_model()` and `self_test()` read it from the settings saved with the fit, so fits of earlier versions are repeated with the library that they used.

### Memory of a fit with TMBad

The inner optimization needs the Hessian of the random effects at every step, so TMB records its calculation once. TMBad records one calculation for each row of this matrix, that is for each random effect: a reverse sweep through the part of the recorded gradient that the row depends on (`SpJacFun()` in `TMBad/TMBad.hpp`). The numbers in a year depend on those in all years before it, so the calculation of a row can be nearly as long as that of the whole gradient. The record takes most of the memory of a fit, and it grows with the number of random effects multiplied by the length of the gradient, which is roughly the square of the number of years. ALSCL expects 44 bytes for each random effect and each input of an operation of the recorded gradient. In twelve fits of both models to series of 10-44 years the record needed 35-52 bytes.

In version 2.6.0, a fit to `YTF_example` with the original algorithm needed 17.1 GB. For the 44 years of whiting with natural mortality by age we estimated 29 GB. Version 2.6.1 makes two changes.

**The matrix product is one operation.** In each time step the model multiplies the growth transition matrix by the numbers that survive. TMBad used to record every multiplication and addition of this product. It now records the product as one operation, the function `atomic::matmul()` of TMB, which is made for products of large dense matrices ([TMB documentation](https://kaskr.github.io/adcomp/group__matrix__functions.html#ga481538cdd18f419396ee65eaec62c0ba)). The original algorithm multiplies the matrix by the numbers of all age classes at once. The [TMB book](https://kaskr.github.io/adcomp/_book/AtomicFunctions.html), section 15, explains how such functions save memory. With CppAD the default fit to `YTF_example` took 38 s with this function instead of 25 s, so models compiled with CppAD keep the product column by column (`matrix_product()` in `inst/extdata/model_math.hpp`).

**A compressed form above a limit.** TMB can record one calculation for each block of consecutive rows of the Hessian instead of one for each row (`TMB::config(tmbad.sparse_hessian_compress = 1)`). It is meant for models whose recorded Hessian needs very much memory; the [news of TMB](https://cran.r-project.org/web/packages/TMB/NEWS) calls it experimental and reports that version 1.9.18 improved it. Fits then need much less memory but take longer. A fit with TMBad uses this form when the expected memory of the usual one is more than `options(ALSCL.hessian_memory = )`, 8 GB by default. `0` always uses it and `Inf` never does. The limit does not depend on the computer or on the number of workers, so that the results do not depend on them either. The setting of TMB is on only during such a fit, and `fit$hessian_info` records the expected memory, the limit and the form.

The table gives the seconds and the largest memory (GB) of one fit on the Apple M2 Pro (R 4.6.0, TMB 1.9.25), with standard errors and without compilation. Every fit ran in a fresh R process with the default settings, two fits at a time. The memory is that of the R process, without the four forked processes for the standard errors.

| Fit | 2.6.0: time | 2.6.0: memory | 2.6.1: time | 2.6.1: memory | 2.6.1, compressed: time | 2.6.1, compressed: memory |
|---|---:|---:|---:|---:|---:|---:|
| ALSCL, `YTF_example` | 13 | 2.6 | 11 | 2.1 | | |
| ALSCL, `YTF_example`, original algorithm | 52 | 17.1 | 24 | 3.8 | 50 | 0.4 |
| ALSCL, whiting 1983-2002 | 22 | 1.5 | 20 | 1.3 | | |
| ALSCL, whiting 1983-2002, M by age | 63 | 6.1 | 38 | 2.4 | 107 | 0.4 |
| ALSCL, whiting 1983-2026 | 169 | 5.0 | 161 | 4.8 | | |
| ALSCL, whiting 1983-2026, M by age | not run | | 228 | 10.9 | 582 | 0.6 |
| ACL with TMBad, `YTF_example` | 4.4 | 1.2 | 3.8 | 0.9 | | |

The two fits with the original algorithm were 1.7-2.2 times faster than in 2.6.0 and needed 22-39% of the memory. The other fits were 1.0-1.2 times faster and needed 79-97% of the memory. The compressed form needed 0.4-0.6 GB and took 2.1-2.8 times as long as the usual one. The results agreed with those of 2.6.0 to rounding: in 11 fits, four of them with CppAD, the estimates differed by at most 1.5 × 10⁻¹⁰ and the standard errors by at most 3.1 × 10⁻⁹ (relative). The ACL fit with CppAD was identical. Between the two forms of 2.6.1 the differences were at most 1.7 × 10⁻¹¹ and 8.8 × 10⁻¹⁰ in four fits.

[memory_261.csv](results/speed/memory_261.csv) holds the records. `scripts/benchmark_memory.R` repeats the measurement (about 30 minutes for the fits of the current version).

### Compiler options for TMBad

TMB compiles a model with the option `-O2`. ALSCL adds options that shorten fits with TMBad: `-fno-tree-slp-vectorize` on every computer and, with GCC on Linux (x86-64), also `-fno-align-functions`, `-fno-align-loops`, `-fno-align-jumps` and `-fno-align-labels`. The estimates and standard errors were identical with and without these options in every fit. We found no publication on their effect with TMBad; the choice rests on the times below.

**`-fno-tree-slp-vectorize`.** At `-O2` clang and, since version 12, GCC join neighbouring calculations into one vector instruction (LLVM documentation, [The SLP Vectorizer](https://llvm.org/docs/Vectorizers.html#the-slp-vectorizer); GCC manual, option [`-ftree-slp-vectorize`](https://gcc.gnu.org/onlinedocs/gcc/Optimize-Options.html#index-ftree-slp-vectorize); [release notes of GCC 12](https://gcc.gnu.org/gcc-12/changes.html)). TMBad keeps its place among the inputs and the outputs of a model with two whole numbers and increases both after every operation (`IndexPair` in `TMBad/global.hpp`). The compilers join these two additions, and the option keeps them apart. We counted the vector instructions that add whole numbers in the compiled ALSCL model with TMBad. The option reduced their number from 871 to 9 with clang 21 on an Apple M2 Pro and from 1,180 to 85 with GCC 15.2 on Linux. The model with CppAD held at most 27 with either setting.

**`-fno-align-functions` and the options for loops, jumps and labels.** TMBad calls a small function for each operation of a model. At `-O2` GCC starts functions at multiples of a number of bytes (16 in our builds) and leaves gaps between them (GCC manual, option [`-falign-functions`](https://gcc.gnu.org/onlinedocs/gcc/Optimize-Options.html#index-falign-functions)). On AMD EPYC 7763 and 9V74 processors, the fit times with TMBad depended on where the compiler put these functions, for a reason that we do not know. Builds of the ACL model that differ only in these options took 6.2-12.0 s on the EPYC 9V74 with GCC 15.2. We compared five sets of options with GCC 13.4, 14.3 and 15.2 on both processors. Without any gaps, the fits took 0.41-0.94 times the processor time of fits with the first option alone. Leaving out only the gaps between functions made one of the three fits up to 1.21 times as long with GCC 14.3. With GCC 11.5 on Rocky Linux 9 and with clang 21 on Ubuntu the options changed the times by at most 1%. [compilers_260.csv](results/speed/compilers_260.csv) holds these records. On Windows the options made no difference, because the assembler starts each of these functions at a multiple of 16 bytes in any case (GNU Binutils, [`bfd/pe-x86_64.c`](https://sourceware.org/git/?p=binutils-gdb.git;a=blob;f=bfd/pe-x86_64.c;hb=refs/tags/binutils-2_44#l49), alignment of the sections `.text`). clang does not support the options for loops, jumps and labels.

`scripts/benchmark_flags.R` fits `YTF_example` with both models and the whiting series of 1983-2002 with ALSCL, on one core. The table gives the processor time of one fit with TMBad in seconds: with `-O2` alone, with `-fno-tree-slp-vectorize` added and, on Linux, with all options.

| Processor | System and compiler | ACL | ALSCL | ALSCL, whiting |
|---|---|---:|---:|---:|
| AMD EPYC 7763 | Ubuntu, GCC 15.2 | 14.3, 13.9, 7.3 | 38.7, 37.7, 22.0 | 67.6, 72.8, 30.1 |
| AMD EPYC 9V45 | Ubuntu, GCC 15.2 | 4.3, 4.0, 3.9 | 13.4, 12.2, 11.7 | 19.0, 17.4, 16.8 |
| Intel Xeon 6975P-C | Ubuntu, GCC 15.2 | 4.5, 4.4, 4.5 | 16.8, 16.3, 16.7 | 21.0, 19.1, 19.6 |
| AMD EPYC 7763 | Rocky Linux 9, GCC 11.5 | 14.0, 14.0, 14.1 | 36.6, 36.6, 36.6 | 66.6, 67.2, 66.7 |
| AMD (family 26, model 2) | Windows, GCC 14.3 | 4.5, 4.3 | 14.6, 13.4 | 22.4, 21.8 |
| AMD EPYC 7763 | Windows, GCC 14.3 | 15.2, 14.9 | 43.6, 41.2 | 77.3, 75.8 |
| AMD EPYC 9V74 | Windows, GCC 14.3 | 13.1, 12.8 | 36.3, 34.8 | 67.5, 66.4 |
| Intel Xeon Platinum 8573C | Windows, GCC 14.3 | 6.5, 6.6 | 21.7, 21.0 | 31.7, 30.7 |
| Apple M1 | macOS, clang 21 | 6.9, 5.7 | 21.8, 19.3 | 36.3, 29.9 |
| Apple M2 Pro | macOS, clang 21 | 6.8, 4.9 | 19.8, 15.9 | 33.6, 25.2 |

`-fno-tree-slp-vectorize` made fits with TMBad 1.1-1.4 times faster on the Apple processors. On the others it changed the times by at most 9%, mostly to shorter ones. The other four options made the fits 1.7-2.4 times faster on the EPYC 7763 with GCC 15.2, made no difference there with GCC 11.5, and changed the times by at most 4% on the EPYC 9V45 and the Xeon 6975P-C. With CppAD, fits with the options that ALSCL uses took 0.94-1.06 times as long as with `-O2` alone, except in one of two runs on the Apple M1 (up to 1.19 times), a virtual computer whose times vary more between runs. One computer with Windows reported only the family and the model number of its processor. [flags_260.csv](results/speed/flags_260.csv) holds the records.

### One thread for OpenBLAS

R on Linux usually calls OpenBLAS for calculations with matrices, and OpenBLAS starts one thread for each core in every R process ([its default](https://www.openmathlib.org/OpenBLAS/docs/distributing/) is a build with several threads). The weekly check described below showed that this makes fits slower. The matrices of a fit are small, so the threads save little or no time, and when several R processes run at once, all their threads compete for the same cores. The [vignette](https://stat.ethz.ch/R-manual/R-devel/library/parallel/doc/parallel.pdf) of the R package parallel (page 3) points to R processes that each use several BLAS threads, and the [OpenBLAS documentation](https://www.openmathlib.org/OpenBLAS/docs/faq/#multi-threaded) advises one thread for programs that run in parallel themselves.

Since 2.6.0 every fit limits OpenBLAS to one thread and gives the threads back when it ends, also after an error. The R processes that ALSCL starts have the same limit. OpenBLAS runs threads of its own (pthreads, the build that [Ubuntu](https://packages.ubuntu.com/noble/libopenblas0) installs first) or OpenMP threads (the usual build on [Fedora](https://fedoraproject.org/wiki/Changes/FlexiBLAS_as_BLAS/LAPACK_manager) and Red Hat Enterprise Linux, where R calls it through FlexiBLAS). ALSCL limits the first kind with the function [`openblas_set_num_threads()`](https://www.openmathlib.org/OpenBLAS/docs/extensions/#utility-functions) of the library, and the second with the number of OpenMP threads of the R process, which this build [reads at every call](https://github.com/OpenMathLib/OpenBLAS/blob/v0.3.32/common_thread.h#L142-L171) and TMB can set. OpenBLAS reads its [environment variables](https://www.openmathlib.org/OpenBLAS/docs/runtime_variables/) when R starts, so ALSCL cannot use them for the session that is running. If `OPENBLAS_NUM_THREADS` or `OPENBLAS_DEFAULT_NUM_THREADS` gives OpenBLAS more than one thread before R starts, ALSCL changes nothing.

The limit also makes forked processes possible with the OpenMP build. On Rocky Linux 9 a forked process that called this build with several threads waited without end in our tests, so ALSCL used socket workers there before. With one thread the forked processes worked, and the complete test suite passed on Ubuntu with either build and on Rocky Linux 9.

`scripts/benchmark_threads.R` fits `YTF_example` with the limit and with one thread for each of the four logical cores. The table gives the seconds on computers of GitHub Actions, first with the limit and then with four threads:

| Fits | Ubuntu, pthreads build | Ubuntu, OpenMP build | Rocky Linux 9, OpenMP build |
|---|---:|---:|---:|
| One ACL fit, `sd_cores = 1` | 5.7, 7.1 | 4.1, 4.8 | 5.0, 5.1 |
| One ACL fit, default cores | 5.1, 6.8 | 3.8, 4.7 | 4.4, 5.1 |
| Four ACL fits, one after another | 22.5, 28.0 | 16.1, 19.3 | 19.3, 22.6 |
| Four ACL fits, `ncores = 2` | 13.2, 137.7 | 9.6, 137.6 | 11.9, 369.7 |
| One ALSCL fit, `sd_cores = 1` | 20.2, 21.6 | 13.6, 14.7 | 18.7, 18.8 |
| One ALSCL fit, default cores | 16.8, 22.3 | 11.7, 15.4 | 15.2, 18.7 |
| Two ALSCL fits, one after another | 40.1, 42.4 | 27.3, 28.7 | 36.6, 37.1 |
| Two ALSCL fits, `ncores = 2` | 22.5, 105.5 | 15.9, 108.2 | 20.1, 194.8 |

The computers have an AMD EPYC 9V74 (first column of times), an AMD EPYC 9V45 and an Intel Xeon 6975P-C. With four threads, two workers took 4.9-16.4 times as long as the same ACL fits one after another and 2.5-5.3 times as long for ALSCL. With the limit they took 0.55-0.61 of that time. Setting `OPENBLAS_NUM_THREADS=1` before R starts gave the same times as the limit, within 7%. With four threads ALSCL uses no forked processes, so the standard errors of the ACL fits ran on one core and those of the ALSCL fits on socket workers.

With four threads the parameter estimates and standard errors differed from those with one thread by at most 1.6 × 10⁻¹¹ (relative). [threads_260.csv](results/speed/threads_260.csv) holds the records.

### Compiled models kept between sessions

Up to 2.5.10 a model was compiled in the temporary folder of each R session, so the first fit of every session waited for the compiler. Since 2.6.0 the compiled model is kept in `tools::R_user_dir("ALSCL", "cache")`, the [folder that R provides](https://stat.ethz.ch/R-manual/R-devel/library/tools/html/userdir.html) for the cache files of a package. The [CRAN Repository Policy](https://cran.r-project.org/web/packages/policies.html), section "Source packages", allows such files if their sizes are kept small and the contents are actively managed. ALSCL therefore keeps only the library and its two source files (about 13 MB for ACL and 3.5 MB for ALSCL on macOS) and removes models that were not used for 90 days when it adds a new one. The option [`auto_write`](https://mc-stan.org/rstan/reference/rstan_options.html) of rstan also saves compiled Stan programs to disk, so that they are not compiled again.

The first fit to `YTF_example` in a new session, with a compiled model from an earlier session, took 5 s for ACL and 12 s for ALSCL with version 2.6.0. With ALSCL 2.5.10, which compiled the model first, it took 19 s and 41 s. With version 2.6.1 it takes 5 s and 11 s, and 19 s and 35 s when the model has to be compiled.

The name of the folder of a model contains a key of the model source, the versions and builds of R, TMB and RcppEigen, the AD library, the platform and the compiler settings. After a change of any of these the model is compiled again, so an outdated library is never loaded. [Reproduce results and fix problems](https://fanzhang-lab-shou.github.io/ALSCL/articles/reproducibility.html#compile) explains how to choose another folder and how to remove the files.

### Comparison with `TMB::sdreport()` in each session

The parallel calculation of standard errors follows the steps of `TMB::sdreport()` and uses functions internal to TMB, which a new version of TMB can change. Up to 2.5.10 it ran only with TMB versions from a list in the package (1.9.21, 1.9.25 and 1.9.27). CRAN published six versions of TMB in 2026 ([news](https://cran.r-project.org/web/packages/TMB/NEWS), [archive](https://cran.r-project.org/src/contrib/Archive/TMB/)), and each new one switched the parallel calculation off until ALSCL was updated.

Since 2.6.0, ALSCL compares the two calculations on the user's computer. Before the first parallel calculation of a session it computes the standard errors of a small model (8 length bins, 4 ages, 4 time steps) in both ways, once for each compiled model and method, and requires `identical()` results. This took about 0.1 s with forked processes and 0.6 s with socket workers. If the results differ or the comparison fails, `TMB::sdreport()` computes the standard errors of that model on one core for the rest of the session, and `fit$sd_info$note` gives the reason. The comparison is our own design. It follows the advice of [Punt et al. (2020)](https://doi.org/10.1016/j.fishres.2020.105617), section 8.5, to test automatically that a change of the software does not change results.

### Weekly check with the newest TMB

The workflow [weekly-check.yaml](../.github/workflows/weekly-check.yaml) runs `scripts/check_speed.R` every Monday on Linux and Windows with the newest packages from CRAN. It includes macOS only when it is started by hand, because GitHub often has no free macOS machine. Two more jobs on Linux use the build of OpenBLAS with OpenMP threads and the development version of TMB. The script fits `YTF_example` with both models and the whiting series of 1983-2002 with ALSCL. The check fails when

- a fit does not pass the convergence diagnostics;
- parallel standard errors differ from those of one core, or an objective function differs by more than 1 × 10⁻⁶ from the recorded value;
- the default ALSCL fit is less than twice as fast as with the settings of ALSCL 2.0.0, or takes more than 1.3 times as long as on one core;
- fits with the default library of a model take more than twice as long as with the other library;
- four ACL fits with two workers differ from the same fits one after another, or take longer.

The fit times of each run are kept for 90 days. Other assessment packages also run scheduled tests; FIMS runs its [slow tests](https://github.com/NOAA-FIMS/FIMS/blob/main/.github/workflows/run-slow-tests.yml) every Monday. GitHub runs scheduled workflows on the default branch only and [disables them](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/disable-and-enable-workflows) after 60 days without activity in a public repository; `gh workflow enable weekly-check.yaml` starts them again.

### Optional search for a profile likelihood interval in 2.5.7

For `extract_parameters(fit, mean_log_R_ci = "profile")`, every search point has full standard errors by default. With `options(ALSCL.profile_method = "auto")` the search computes fixed-effect covariance but defers the delta method for derived quantities. The endpoints or search limits and all flagged points are refitted with full standard errors. When the original fit (the fit whose interval is computed) uses the ALSCL length algorithm, the first point at or beyond the cutoff on each side of the initial grid also receives a full check. The search uses full standard errors throughout for a prior algorithm fallback, a Hessian-only fit or a report too large to square. A change in a signed root, a bound or the result of the convergence diagnostics triggers a repeat with full standard errors throughout. Rejected points retain any additional reasons for failure from the full refit. Inspect `attr(result, "profile_info")` and `attr(result, "profile_endpoints")`. Restore the default with `options(ALSCL.profile_method = "full")`. An explicitly requested blocked delta method uses the full search.

We compared both methods twice on [27 paired cases](results/speed/recruitment_profile_257.csv), reversing the order on the second run. The 19 selected CppAD surveys included deliberately difficult cases. Six surveys were also fitted with TMBad, and two were repeated at 90% confidence with two socket workers. In each round both methods gave identical tables, signed roots, endpoint decisions and warnings for all 571 profile rows, including the 27 centers. Automatic search used full standard errors at 168 refit values per round.

| Outcome | Cases | Full, seconds | Automatic, seconds | Cases faster with automatic search |
|---|---:|---:|---:|---:|
| Both endpoints verified | 19 | 508.6 | 438.7 | 16 |
| At least one unresolved endpoint | 8 | 277.6 | 410.0 | 0 |
| All | 27 | 786.2 | 848.7 | 16 |

Times include interval extraction only, summed over both rounds on a Mac running other jobs. For each case, we divided the total time for the full calculation by the total time for automatic search. The median of the 27 ratios was 1.12 (range 0.57 to 2.08). The complete batch took longer with automatic search because the slower cases required more full checks. For this reason `"full"` is the default. These selected cases measure agreement and timing, not coverage or the frequency of endpoint failures.

From a checkout with the same package installed, run `Rscript scripts/benchmark-recruitment-profile.R timings.csv` for a smaller, reproducible comparison. The `full` rows use one worker and full standard errors throughout. The `serial`, `new` and `reuse` rows use automatic search with one worker, two workers started per parallel batch and two workers shared within one interval, respectively. Each configuration must match the full calculation exactly in the same differentiation framework. A single point runs in the calling R session. Socket workers stop when the call ends, including on errors or interruption.

### Historical timings for a 95% interval in 2.5.6

These timings use simulated eight-year ALSCL surveys with a true recruitment correlation of 0.25, re-estimated in every fit. Each configuration ran once on macOS (arm64, R 4.6.0, TMB 1.9.25) with other jobs running. The estimates, signed roots and diagnostics agreed exactly within each framework. The table measures the cost of searching for an interval after the fit. It does not measure the time for a stock assessment or estimate coverage.

| Framework | Seed | Points including optimum | One core (s) | Restart two workers per batch (s) | Reuse two workers (s) |
|---|---:|---:|---:|---:|---:|
| CppAD | 832001 | 22 | 15.442 | 18.802 | 12.880 |
| CppAD | 832018 | 23 | 18.905 | 28.054 | 15.147 |
| TMBad | 832001 | 22 | 11.540 | 18.025 | 9.205 |
| TMBad | 832018 | 23 | 9.582 | 20.371 | 7.850 |

### Scoring intervals on independent surveys

To evaluate coverage with independent surveys, add `--profile` to `Rscript scripts/summarize-recruitment-ar1.R HOLDOUT CALIBRATION OUT`. The refits in `CALIBRATION`, which are used for the bootstrap t interval, must come from the current implementation. In each design, `profile_n` in the summary counts intervals with two verified endpoints. In contrast, `attr(p, "profile_n")` for a single interval counts model time steps through the last positive survey observation. The summary gives separate denominators for verified intervals, successful restricted fits at the true mean and all finite likelihood ratios. Report failures and open endpoints alongside coverage.

## Historical benchmarks for standard errors and automatic differentiation

This page records the changes that make `run_acl()` and `run_alscl()` faster, how each change was checked against the original code (ALSCL 2.0.0, commit [`4dc1fc3`](https://github.com/FanZhang-LAB-SHOU/ALSCL/commit/4dc1fc3)), and which candidate changes were rejected. The changes come from the speed-up scheme developed for the tuna version of the model (ALSCLtuna). ALSCL estimates three sets of random effects with the Laplace approximation, which ALSCLtuna does not, so each part of the scheme was tested again here; the parts that were not kept are listed in section 4.

The work had four steps:

1. Profile one ALSCL fit to find where the time goes (section 2).
2. Implement each candidate change and compare its results with the original code (sections 3 and 4).
3. Make the default the change that leaves results identical; offer the change that alters them slightly as an option; reject the rest (section 4).
4. Benchmark the original code against both changes on six model and data combinations (section 5), and check fits that estimate more fixed effects.

With the default settings (parallel standard errors, CppAD), results were identical to those of ALSCL 2.0.0 in the benchmark made at that time, and fits were 1.13-1.24 times faster. Complete fits are no longer identical to those of ALSCL 2.0.0: since 2.2.2 the additional Newton steps taken by default after `nlminb()` can change estimates, and without them (`polish = FALSE`) a fit of ACL to `YTF_example` still differed by 1.4 × 10⁻⁹ (relative) in the estimates (section 5); parallel standard errors still match the sequential calculation at the same parameters. With `framework = "TMBad"` fits were 1.25-1.68 times faster, but results are not identical: estimates differed from the original code by up to 2.3 × 10⁻¹¹ (relative) when 5 fixed effects were estimated and by up to 2.7 × 10⁻⁸ when 10 were estimated. Both changes are set with `alscl_speed()`:

```r
library(ALSCL)
alscl_speed()                      # defaults: sd_cores = "auto", framework = "auto"
alscl_speed(framework = "CppAD")   # CppAD for both models, as in ALSCL 2.0.0
alscl_speed(sd_cores = 1)          # sequential standard errors
alscl_speed_info()                 # what the settings mean on this computer
```

The [speed guide](SPEED_GUIDE.md) explains the settings for users; this page records how they were developed, checked and reviewed, and sections 7 to 10 keep the change report of the 2.1.0 release.

An external review of the first version (12 October 2026) found four problems, all confirmed and fixed (section 6): a failure to start forked processes left fits without standard errors, `sd_cores = Inf` was accepted, the documentation website did not build, and TMBad, then the default, differed from CppAD by up to 2.7 × 10⁻⁸ in a fit with 10 fixed effects.

## 1. When results count as unchanged

The rule carried over from ALSCLtuna is that a speed change may alter how quantities are computed but not the results:

- A change that can give identical results must give identical results, checked with `identical()` on the estimates, the objective function and every row of `summary(sdreport)`.
- A change that alters the order of floating-point operations can be the default only if the differences in the estimates and the objective function are below the convergence tolerances of `nlminb()` (relative tolerance 10⁻¹⁰ for the objective function and 1.5 × 10⁻⁸ for the parameters) in every case tested, and the standard errors differ by less than 10⁻⁷ (relative). The standard errors use a Hessian from finite differences of the gradient, which magnifies rounding error. In ALSCLtuna, which has no random effects, such changes gave relative differences of about 10⁻¹²; in ALSCL the rounding differences also pass through the inner Newton optimisation over the random effects. TMBad met this condition in the six benchmark combinations but not in an ACL fit with 10 fixed effects (section 3.2), so it was an option rather than the default up to 2.5.10. With the additional Newton steps, which were added in 2.2.2, it meets the condition for ALSCL and has been the default for that model since 2.6.0 (see the comparison above). Two parts of this rule changed in 2.6.0. It asks for differences below the tolerances, where it said "far below" before, and it applies to fits that pass the convergence diagnostics. An optimization that has not converged can stop at different points with the two calculations; such fits are listed separately.
- Changes that alter the model or the optimisation (for example, fewer random effects or looser inner-optimisation tolerances) are not considered.

## 2. Where the time goes

In single runs, with fewer other jobs on the computer than during the benchmark in section 5, a conditional fit of ALSCL to the 20 annual years of `YTF_example` (23 length classes, 15 ages; 5 estimated fixed effects and 494 random effects; `train_times = 2`) took 100-111 s with the original code. Of this, about 88 s was the outer optimisation (`nlminb()`, each call of the objective function or its gradient running the inner Newton optimisation over the random effects), 11.4 s was the fixed-effect Hessian for the standard errors (`stats::optimHess()`, 10 gradient evaluations), and 10.6 s was the delta method for the 3,866 ADREPORT quantities (one calculation per quantity). At the optimum, one objective evaluation took 0.21 s and one gradient evaluation 0.65 s.

## 3. Changes kept

### 3.1 Standard errors on several cores (`sd_cores`)

`TMB::sdreport(..., getReportCovariance = FALSE)`, which `run_acl()` and `run_alscl()` call after the optimisation, does two expensive things in sequence:

- It computes the fixed-effect Hessian with `stats::optimHess()`: for each fixed effect, the gradient with that parameter increased and decreased by 0.001. The columns do not depend on each other.
- It applies the delta method to each ADREPORT quantity separately. TMB records the operations of the model once (the tape) and obtains derivatives by sweeping through the tape; each quantity needs one reverse sweep of the ADREPORT tape, one sparse solve with the random-effect Hessian and one reverse sweep of the gradient tape. The quantities do not depend on each other.

`.acl_sdreport()` (in `R/speed.R`) computes the Hessian columns and the delta method for groups of quantities in forked processes, and leaves every other step to `TMB::sdreport()` itself (called with `hessian.fixed` and `skip.delta.method = TRUE`). The returned object is identical to that of the sequential `TMB::sdreport()`: in the tests every component (`value`, `sd`, `cov.fixed`, `gradient.fixed`, `par.random`, `diag.cov.random` and `summary()`) passes `identical()` for both models.

The step of 0.001 is the default on the working scale (the log or logit scale of most parameters). If the positive probe would reach or exceed the recruitment age, ALSCL takes the smaller of 0.00001 and a quarter of the distance to the limit. This affects only `t0` in ACL or `log_t0` in ALSCL. For ALSCL the limit is `log(min(age) - t0_lower)`. The additional Newton steps and covariance estimation use the same rule in the main process, in forked processes and after a fallback to sequential calculation. ALSCL checks the affected diagonal again at half this step. It rejects nonfinite curvature and differences exceeding 0.001 times the larger absolute curvature, with a floor of one on that scale. When the step changes, `fit$sd_info$t0_step` records its value. The sequential reference for this case is `TMB::sdreport()` supplied with the same local Hessian. A positive definite Hessian alone cannot establish the reliability of Wald intervals near a boundary.

Two details keep the exact parallel calculation consistent with the sequential one.

- `optimHess()` (R's C routine `optimhess`) reuses one parameter vector and, after each column j, resets coordinate j to `((p + h) - 2 * h) + h` with step `h` for that coordinate, which can differ from p in the last bit. Later columns are evaluated at that value, so the parallel version reproduces it.
- With random effects, each gradient call starts the inner Newton optimisation from `obj$env$last.par.best`. Only calls of the objective function update it, never gradient calls, so in the sequential `optimHess()` every column starts from the same point, and each forked process starts from that point too.

On the 20-year ALSCL fit compiled with CppAD, the standard errors took 9.0 s on four cores instead of 23.4 s; on an ACL fit with 10 fixed effects, 1.58 s instead of 3.70 s.

The automatic choice avoids forking on Windows, in GUI front-ends and when the BLAS may use multiple OpenMP threads. In those sessions socket workers can share the per-quantity delta method (section 3.3). With the default settings, the following cases use sequential `TMB::sdreport()`.

- one core (`sd_cores = 1`, or fits on the parallel socket workers of `retro_model()`, `sim_acl()` and `fit_scenarios()`, that is with `ncores` greater than 1; with `ncores = 1` these functions fit in the main process and use the `sd_cores` of the session);
- a session in which the comparison with `TMB::sdreport()` described above found a difference or failed. Up to 2.5.10 this rule was a list of TMB versions;
- any failure of the parallel calculation, including a failure to start forked processes or socket workers, with a warning.

### 3.2 TMBad automatic differentiation (`framework`)

TMB can compile a model with one of two automatic-differentiation (AD) libraries: CppAD, its default, and TMBad, its newer library. ALSCL 2.0.0 used CppAD, which stayed the default for both models up to 2.5.10; `alscl_speed(framework = )` selects a library. The model code is the same for both; only the compiler setting (`TMB::compile(..., framework = "TMBad")`) changes. On the 20-year ALSCL fit at the optimum, TMBad evaluated the objective function in 0.010 s instead of 0.21 s, and the gradient in 0.20 s instead of 0.65 s. The whole fit became faster by a smaller factor (section 5). The author of TMB [describes the purpose of TMBad](https://github.com/kaskr/adcomp/issues/374) as making TMB faster, simpler and less demanding of memory; we found no journal article on it.

These evaluation times are too favorable to TMBad. They were measured at the optimum, where the parameters keep the values of the previous evaluation, and TMBad skips calculations whose inputs have not changed (`DomainVecSet()` in TMB's `TMBad.hpp`). In 2.5.10 we therefore timed every evaluation during the optimization of a fit to `YTF_example`, with the length algorithm for ALSCL. One gradient took 0.055 s with TMBad instead of 0.193 s with CppAD for ALSCL, and 0.020 s instead of 0.040 s for ACL. One value of the marginal likelihood took 0.218 s instead of 0.338 s for ALSCL and 0.083 s instead of 0.071 s for ACL. Each value needs about six steps of the inner optimization, and each step computes and factorizes the random-effect Hessian, where TMBad saved much less time than for the gradient. With `-fno-tree-slp-vectorize`, which 2.6.0 added ([compiler options](#compiler-options-for-tmbad)), one value took 0.156 s with TMBad instead of 0.344 s with CppAD for ALSCL and 0.058 s instead of 0.073 s for ACL, and the times of the gradients did not change. Since 2.6.1 TMBad records the product of the growth transition matrix and the numbers at length as one operation ([Memory of a fit with TMBad](#memory-of-a-fit-with-tmbad)). One value then took 0.120 s with TMBad instead of 0.324 s with CppAD for ALSCL and 0.040 s instead of 0.069 s for ACL, and one gradient 0.072 s instead of 0.183 s and 0.020 s instead of 0.039 s. The gradient of ALSCL takes longer than in 2.6.0, but this is less than the time saved in the values. `scripts/benchmark_evaluations.R` repeats the measurement; [evaluations_259.csv](results/speed/evaluations_259.csv) holds the records without the option, [evaluations_260.csv](results/speed/evaluations_260.csv) those with it and [evaluations_261.csv](results/speed/evaluations_261.csv) those of 2.6.1.

TMBad computes the same derivatives with a different order of floating-point operations. In the six benchmark combinations, which estimate 5 fixed effects, results differed from CppAD by at most 2.3 × 10⁻¹¹ (relative; section 5). In an ACL fit to `YTF_example` that estimates 10 fixed effects (`log_Linf`, `log_vbk`, `log_cv_len`, `log_std_log_N0` and `logit_log_R` freed from the bundled configuration), the estimates differed by up to 4.1 × 10⁻⁸ (absolute; 2.7 × 10⁻⁸ relative, for `logit_log_R`) and the standard errors by up to 3.5 × 10⁻⁸ (relative), while the objective function differed by 1.7 × 10⁻¹¹. With more free parameters the likelihood surface is flatter, and the small differences between the libraries move the point at which `nlminb()` stops by an amount comparable to its parameter tolerance (1.5 × 10⁻⁸). Both fits converged with a positive definite Hessian. With the additional Newton steps, which were added in 2.2.2, the estimates of this fit differ by at most 3.4 × 10⁻¹⁵ and the standard errors by at most 7.7 × 10⁻¹³ in 2.6.1. The AD library is part of the key of the compiled-model cache, so models compiled with each library are kept apart. In the historical CppAD benchmark in section 5, both tested core counts reproduced ALSCL 2.0.0 exactly. Later optimizer changes can alter complete-fit results; the standard-error comparison applies at the same fitted parameters.

### 3.3 Socket workers for Windows and GUI front-ends

Forking is unavailable on Windows, and `?parallel::mclapply` discourages it in GUI or embedded front-ends (R.app, RGui, RStudio, Positron) and with multithreaded libraries such as Apple's Accelerate BLAS. The first version therefore computed standard errors on one core in these sessions. They now use socket workers (new R processes started with `parallel::makePSOCKcluster()`), which rebuild the model from the same data and parameters with `TMB::MakeADFun()`.

Since 2.6.0 a fit limits OpenBLAS to one thread (see above), and forked processes are used with it. For other BLAS libraries the automatic choice checks the settings of their threads. [Intel MKL](https://www.intel.com/content/www/us/en/docs/onemkl/developer-guide-linux/2025-2/techniques-to-set-the-number-of-threads.html) and [BLIS](https://github.com/flame/blis/blob/master/docs/Multithreading.md) can override the OpenMP setting. A limit on another library does not establish a single thread. Set thread limits before starting R. If relevant thread limits conflict or a single thread cannot be established for a library that may use OpenMP, the automatic choice favors sockets.

A prototype that computed the Hessian columns on socket workers gave identical results but was slower than the sequential calculation: a newly built TMB object spends a long time on its first gradient, building the sparse Hessian tape of the random effects (for the 20-year ALSCL example, 13.7 s with CppAD and 42 s with TMBad, against 1.0 s and 0.4 s for later gradients). Each worker would pay this cost before computing its first column. So with socket workers:

- the Hessian is computed in the main session, as in `stats::optimHess()`;
- the delta method runs on the workers. They need only the gradient tape of the objective (`type = "ADGrad"`, built by `MakeADFun()` in about 0.1 s) and the ADREPORT object, and they receive the joint mode, the fixed-effect covariance and the random-effect Hessian (with the Cholesky factor that `TMB::sdreport()` attaches) from the main session, so they build no sparse Hessian tape. Each worker checks that its ADREPORT values are identical to those of the main session;
- the main session first computes ADREPORT quantities itself for about 0.5 s (at least 5, at most 200) to measure the time per quantity, and starts workers if at least two quantities remain and the estimated time reaches the threshold (3 seconds by default). Use `options(ALSCL.sd_socket_min_seconds = 0)` to skip timing. The threshold must be one finite nonnegative number. Only the full, per-quantity delta method can use sockets, and only after the comparison with `TMB::sdreport()` found identical results. Blocked calculations and Hessian-only calculations stay in the main process when sockets are selected.

The worker functions use only base R, TMB and Matrix, so the workers do not need ALSCL itself, and they keep their state in `options()`. Serialized callbacks have source references removed before dispatch, so retained source environments cannot preload another package installation before worker library paths are set. For the 20-year ALSCL example the delta method took 6.5 s on four socket workers, including 0.3 s to start the workers and 0.9 s to rebuild the model in them, instead of 13.9 s, with standard errors identical to `TMB::sdreport()`. In a simulated RStudio session (`RSTUDIO=1`), the standard errors of the whole fit took 25.4 s instead of 28.3 s and the fit 114.9 s instead of 120.4 s, with identical results; the Hessian, computed in the main session, takes about half of the standard-error time. These fits used the original algorithm; the table at the top of this page gives the gain with the length algorithm. On macOS and Linux, `options(ALSCL.sd_backend = "fork")` selects forked processes in a GUI front-end at the user's own risk.

### 3.4 Reporting how standard errors were computed

For a fit with standard errors, `fit$sd_info` records `method` (`"forked processes"`, `"socket workers (delta method)"` or `"sequential"`), `cores`, elapsed `seconds` and a `note` explaining a sequential calculation (one core, a comparison with `TMB::sdreport()` that found a difference, too little work for socket workers, or a failure of the parallel calculation). With `silent = FALSE` a fit prints this as one line, for example `Standard errors: forked processes on 4 cores, 9.0 s.` `alscl_speed_info()` reports before a fit what the settings mean in the current session: the upper limit on cores (zero when standard errors are skipped), the method and the reason, the AD library and the notice about numerical agreement across package versions. The user guide [SPEED_GUIDE.md](SPEED_GUIDE.md) explains every setting.

### 3.5 Hessians of the additional Newton steps

The additional Newton steps (taken after `nlminb()` with `polish = TRUE`) now use the same checked finite-difference Hessian implementation as parallel standard errors. `sd_cores` limits the workers, with at most one worker per free fixed effect. One-effect fits, sessions in which the comparison with `TMB::sdreport()` found a difference and sessions selecting socket workers retain `stats::optimHess()`. A failed fork warns and falls back to that sequential calculation. The acceptance rules, gradient tolerances, optimizer codes and model equations are unchanged. `fit$refinement$hessian_calculations` records returned Hessians; `fit$refinement$status` still records why these steps stopped.

The regression tests compare the additional Newton steps with sequential and with forked Hessians for actual ACL and ALSCL random effects, check the one-core and unsupported-backend paths, and force a parallel failure to verify sequential recovery. Existing Hessian and standard-error tests continue to exercise both CppAD and TMBad.

### 3.6 Simulation from the fitted model

`simulate_fit(process = "resample")` evaluates population reports with `TMB::MakeADFun(type = "Fun")`. No derivatives or optimization are needed for these draws. Because this mode does not supply `$par`, simulation uses the parameter order returned by TMB in `env$parameters`. Regression tests deliberately reverse the supplied parameter order and compare reports with a full AD evaluator for both models, both F structures and both AD frameworks. The generating distributions, random-number stream and returned input lists are unchanged. Small simulations may show little wall-clock improvement because validation and output construction still take time.

## 4. Changes tested and not kept

| Candidate change | Result in ALSCL | Decision |
|---|---|---|
| Reusing length-by-time survival and catch integrals across ALSCL ages (November 2026 review) | In a paired full `YTF_example` fit with CppAD, elapsed time increased from 138.6 s to 178.7 s and CPU time from 111.8 s to 140.9 s. Numerical comparisons passed, but the shorter source expression did not reduce runtime. These are single-pair measurements on a shared machine, not a general speed ratio. | Not kept; model sources remain unchanged |
| Growth transition product `G * survival` with TMB's atomic matrix product (`atomic::matmul`, October 2026) | Under CppAD the fit took 168 s instead of 100 s (gradient 1.19 s instead of 0.65 s). Under TMBad it was faster (55 s instead of 71 s) but moved the estimates by up to 1.4 × 10⁻⁸ and the reported quantities by up to 5 × 10⁻⁶ (relative), because the optimiser took a different path. | Not kept then. Version 2.6.1 uses it with TMBad only. The additional Newton steps of 2.2.2, which were added after this test, bring the fits to the same optimum ([Memory of a fit with TMBad](#memory-of-a-fit-with-tmbad)) |
| Leave quantities that do not enter the likelihood (biomass, catch and F-at-age arrays) out of the tape during the optimisation | The gradient took 0.155 s instead of 0.172 s, within run-to-run variation; TMB already removes operations that do not affect the objective function when it optimises the tape. | Not kept: no measurable gain |
| Newton steps with the AD Hessian after `nlminb()` | With random effects, `obj$he()` stops with an error for an object built in the usual way. It works with TMBad and `TMB::MakeADFun(intern = TRUE)`, an argument that the [TMB manual](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#MakeADFun) marks as experimental. For an ACL fit to the first 10 years of `YTF_example`, one Hessian then took 0.45 s instead of 0.16 s from differences between gradients, with a relative difference of 1.7 × 10⁻⁶. | Not kept: slower, and experimental in TMB |
| Report fewer ADREPORT quantities | With parallel standard errors the delta method takes a few seconds, and the plotting functions use all reported quantities. | Not added |
| TMBad's compressed sparse Hessian (`TMB::config(tmbad.sparse_hessian_compress = 1)`), not part of the ALSCLtuna scheme | The gradient took 1.8 s instead of 0.3 s and the fit about twice as long; results were not identical. | Not the default, because it is slower. Since 2.6.1 it is used for fits that would need more than 8 GB of memory ([Memory of a fit with TMBad](#memory-of-a-fit-with-tmbad)) |

## 5. Benchmark

The benchmark measured the gain of each setting on fits like those of the case studies, and repeated the result checks of section 1 on more data. ACL and ALSCL were fitted to three data sets: `YTF_example` (20 annual years), and the flatfish (20 annual years) and tuna (20 quarters) cases in `docs/data/cases`. The fits used the conditional configurations of `scripts/case_studies.R` and the bundled `fit_config`: 5 estimated fixed effects, 334-499 random effects and `train_times = 2`. These fits fixed the standard deviation of log F at 0.2. The bundled `fit_config` and `scripts/benchmark_speed.R` now fix it at 0.302, the marginal SD of the AR(1) process of the operating model. A repeat of the benchmark fixes it at 0.302 in every fit, those of the original code included, and turns off the additional Newton steps of the current code (`polish = FALSE`), because ALSCL 2.0.0 has no such step; the timings of the current code then leave out that step, and a repeat gives other timings than those reported here. Five settings were compared: the original code (ALSCL 2.0.0) and the new code with CppAD or TMBad, each with one core or `sd_cores = "auto"` (four cores on this computer) for the standard errors. Each fit ran three times in a fresh R process, with the order of the settings rotated; compilation was excluded. The computer was an Apple M2 Pro (10 cores, 32 GiB) with R 4.6.0, TMB 1.9.21 and Matrix 1.7.5.

Other users' jobs ran on the computer throughout (one-minute load average 12-27 on 10 cores, median 16), so elapsed times are longer than on an idle computer and varied by up to a factor of 1.7 between repeats; the gain from several cores is also smaller than without other jobs. Table 1 gives medians; CPU time, which other jobs affect less, is in `docs/results/speed/summary.csv`. Without parallel standard errors, TMBad reduced the CPU time of the ALSCL fits by a factor of 1.35-1.42 and of the ACL fits by 1.06-1.16.

**Table 1.** Median elapsed time of one fit, including standard errors, and speed-up relative to the original code (in parentheses).

| Data | Model | Random effects | ADREPORT quantities | Original | CppAD, 4 cores (default) | TMBad, 1 core | TMBad, 4 cores |
|---|---|---:|---:|---:|---:|---:|---:|
| YTF_example | ACL | 334 | 1,160 | 8.6 s | 7.7 s (1.13) | 7.3 s (1.18) | 6.6 s (1.31) |
| YTF_example | ALSCL | 494 | 3,866 | 140.9 s | 118.8 s (1.19) | 97.3 s (1.45) | 83.9 s (1.68) |
| flatfish | ACL | 334 | 1,160 | 9.0 s | 7.4 s (1.21) | 7.9 s (1.13) | 7.2 s (1.25) |
| flatfish | ALSCL | 494 | 3,866 | 107.8 s | 86.9 s (1.24) | 85.6 s (1.26) | 78.8 s (1.37) |
| tuna | ACL | 439 | 1,360 | 14.3 s | 11.8 s (1.21) | 13.1 s (1.09) | 11.3 s (1.27) |
| tuna | ALSCL | 499 | 4,361 | 217.4 s | 180.9 s (1.20) | 153.9 s (1.41) | 141.3 s (1.54) |

![Fit time before and after the speed settings](figures/speed/timing.png)

In this benchmark, with CppAD on one core or four, the estimates, the objective function and every row of `summary(sdreport)` were identical to those of the original code in all six combinations. With TMBad, the results differed by at most 2.3 × 10⁻¹¹ in these six combinations (Table 2), which estimate 5 fixed effects; with 10 fixed effects the differences were larger (section 3.2). The differences were the same with one and four cores, because the parallel standard errors are identical to the sequential ones. All 90 fits converged (`nlminb()` code 0) with a positive definite Hessian and a maximum absolute gradient below 0.0002. A repeat with the current code is not expected to reproduce this identity, because other changes since ALSCL 2.0.0 also move the fits: in a check of the revised script, ACL fitted to `YTF_example` differed from the original code by 1.4 × 10⁻⁹ in the estimates and 2.3 × 10⁻⁹ in the standard errors (relative).

**Table 2.** Largest difference between TMBad and the original code. Estimates and standard errors: relative difference. Objective function: absolute difference in the negative log-likelihood. Reported values: difference in the estimates of the random effects and ADREPORT quantities, divided by the largest absolute value of the same quantity, so that values near zero (for example random effects) do not inflate the relative difference.

| Data | Model | Estimates | Objective function | Reported values | Standard errors |
|---|---|---:|---:|---:|---:|
| YTF_example | ACL | 4.2 × 10⁻¹² | 5.7 × 10⁻¹² | 7.6 × 10⁻¹² | 7.6 × 10⁻¹² |
| YTF_example | ALSCL | 3.1 × 10⁻¹⁵ | 1.0 × 10⁻¹¹ | 6.7 × 10⁻¹⁵ | 2.2 × 10⁻¹³ |
| flatfish | ACL | 5.2 × 10⁻¹³ | 3.0 × 10⁻¹² | 7.7 × 10⁻¹³ | 7.8 × 10⁻¹³ |
| flatfish | ALSCL | 1.1 × 10⁻¹⁴ | 1.6 × 10⁻¹² | 2.3 × 10⁻¹⁴ | 3.3 × 10⁻¹³ |
| tuna | ACL | 6.1 × 10⁻¹⁵ | 3.4 × 10⁻¹³ | 6.1 × 10⁻¹⁵ | 4.4 × 10⁻¹³ |
| tuna | ALSCL | 2.2 × 10⁻¹¹ | 1.5 × 10⁻¹¹ | 2.2 × 10⁻¹¹ | 2.3 × 10⁻¹¹ |

The figure below, from the same benchmark, compares the rows of `summary(sdreport)` from one fit (ALSCL fitted to `YTF_example`; of the 4,365 rows, the 4,212 positive estimates and all 4,365 standard errors are drawn, on log scales) between the original code and the two settings: the default settings lie exactly on the line of equality, and TMBad differs only in the last digits. The values are in `docs/results/speed/agreement_YTF_ALSCL.csv`.

![Estimates and standard errors before and after the speed settings](figures/speed/agreement.png)

To repeat the benchmark (about 90 minutes), from the repository root, write to a folder outside `docs/`, because `docs/results/speed` and `docs/figures/speed` hold the records and figures of the benchmark reported here:

```bash
git archive 4dc1fc3 | (mkdir -p /tmp/alscl-original && tar -x -C /tmp/alscl-original)
Rscript scripts/benchmark_speed.R /tmp/alscl-original output/speed-repeat 3
Rscript scripts/plot_speed_benchmark.R output/speed-repeat output/speed-repeat/figures
```

`Rscript scripts/plot_speed_benchmark.R` without arguments redraws both published figures from the saved results without refitting. The benchmark script writes every fit to `runs.csv` (elapsed and CPU time, load average, convergence) and the comparison with the original code to `summary.csv`, in which `n_report` counts all rows of `summary(sdreport)` (fixed effects, random effects and ADREPORT quantities). It writes the estimates and standard errors of the ALSCL fit to `YTF_example` to `agreement_YTF_ALSCL.csv`, as the values of the original code and the exact differences of the two settings from them, and the computer and the number of repeats to `environment.txt`. The figure captions take the number of runs and the computer from these files, so the four files of one run belong together.

## 6. Implementation notes

- Inside the package namespace, `solve()` on the sparse random-effect Hessian must be `Matrix::solve()`. Base R's `solve()` converts the matrix to dense and uses LAPACK, which changed the standard errors by about 10⁻¹⁶ (relative) and broke `identical()`. TMB itself calls the Matrix method, which uses a sparse Cholesky factorisation.
- `TMB::sdreport(obj, hessian.fixed = optimHess(...))` evaluates the Hessian lazily inside `sdreport()`, after it has stored the random effects that maximise the joint likelihood at the estimates (the joint mode), and leaves `obj$env$last.par` at the last finite-difference point. `.acl_sdreport()` therefore computes the Hessian first, and checks that `obj$env$last.par` holds the estimates and the joint mode before the delta method starts.
- Socket workers that fit models themselves (`retro_model()`, `sim_acl()`) receive the AD library of the main process and use one core for standard errors, so the number of processes does not multiply. The same functions with `ncores = 1` fit in the main process and use the `sd_cores` of the session, with identical results. Fits run in a user's own parallel loop should use `alscl_speed(sd_cores = 1)`.
- Benchmarks were run on frozen copies of the code (`git archive`), because `pkgload::load_all()` reads the source when each process starts.
- The key of a compiled model is computed from the template sources, the R, TMB and RcppEigen versions, the builds of TMB and RcppEigen (since 2.6.0), the AD library, the compiler flags, the platform of the R build and the C++ settings of R (the compiler entries of `Makeconf` and the site and user `Makevars` files). A build is installed in the cache atomically, so a session never loads a partly written library.

Fixes after the external review of the first version (commit `54f1350`):

- **Failure to fork.** `parallel::mclapply()` signals an ordinary error when it cannot start the forked processes. Only errors inside the workers were converted to the class that triggers the sequential fallback, so a failure to fork reached `run_acl()`/`run_alscl()`, which then returned `est_std = NULL`, `vcov = NULL` and `pdHess = NA` with a warning. Any error from `mclapply()` now triggers the sequential `TMB::sdreport()`; a test replaces `mclapply()` with a function that fails and checks that the standard errors are identical to the sequential ones.
- **Core count.** `alscl_speed(sd_cores = Inf)` was accepted and later became `NA`. The check now requires a finite whole number between 1 and `.Machine$integer.max`.
- **Documentation website.** `website/build.py` requires every exported function to have an entry in `docs/FUNCTION_REFERENCE.md`, bilingual notes in `website/reference-notes.json` and a place in a function group. These were added for `alscl_speed()`; the site builds and `website/check.py` passes (136 pages, 44 functions per language).
- **Default AD library.** TMBad was the default in the first version and then became an option (section 3.2). Since 2.6.0 it is the default for ALSCL.
- **TMB versions and environments.** The parallel delta method was allowed for all TMB 1.9.x versions; it was then limited to the versions it was checked against (up to 2.5.10). `sd_cores = "auto"` no longer forks in GUI or embedded front-ends or with Apple's Accelerate BLAS (section 3.1).

Fixes after a second review (commit `2b7d418`), both in the tests:

- **Fork-failure test with an unchecked TMB version.** With a TMB version outside `.acl_tmb_checked`, standard errors are computed sequentially without forking, so the test that expected a fallback warning failed. The test now treats the installed TMB as checked, and a separate test checks that an unchecked version computes the standard errors sequentially without calling `mclapply()`.
- **Identity test hid failures of the parallel code.** It muffled all warnings, so if the parallel code failed and fell back, it compared `TMB::sdreport()` with itself and passed. `.acl_sdreport()` has an argument `fallback = FALSE`, used only by the tests, that turns a parallel failure into an error; the test muffles only "NaNs produced" warnings and runs for both CppAD and TMBad. A further test makes the parallel delta method fail on purpose and checks that this gives an error.

## 7. Commits and files

The changes were released as ALSCL 2.1.0 and compared with ALSCL 2.0.0 (commit [`4dc1fc3`](https://github.com/FanZhang-LAB-SHOU/ALSCL/commit/4dc1fc3a69b5140c898b61a57a8c023cdbcbba6b)). Sections 7 to 10 keep the change report that accompanied that release.

| Commit | Content |
|---|---|
| [`4402f78`](https://github.com/FanZhang-LAB-SHOU/ALSCL/commit/4402f780cb35e8272f003cbfc1e699648261b4df) | First version of the code, tests and help page |
| [`7bf2c5a`](https://github.com/FanZhang-LAB-SHOU/ALSCL/commit/7bf2c5a652e657d46a53280eb6a3d97d7918be91) | Documentation (`docs/SPEED.md`), benchmark script and results (`docs/results/speed/`), README and NEWS |
| [`54f1350`](https://github.com/FanZhang-LAB-SHOU/ALSCL/commit/54f1350) | First version of this report (the version reviewed) |
| [`243469b`](https://github.com/FanZhang-LAB-SHOU/ALSCL/commit/243469b2f8104b31075d30a771d157c74f50a56b) | Fixes after the first review (section 6), CppAD as the default, website and function reference |
| [`2b7d418`](https://github.com/FanZhang-LAB-SHOU/ALSCL/commit/2b7d418) | Report revised after the first review (the version reviewed second) |
| [`23d1cc2`](https://github.com/FanZhang-LAB-SHOU/ALSCL/commit/23d1cc27c5969c3d8743881c1c769b1ecfc9c857) | Test fixes after the second review (section 6) |

The TMB templates (`inst/extdata/*.cpp`) are unchanged.

Links point to commit `23d1cc2`.

| File | Change |
|---|---|
| [`R/speed.R`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/23d1cc27c5969c3d8743881c1c769b1ecfc9c857/R/speed.R) | New. `alscl_speed()` (L39); `.acl_check_cores()` (L53); `.acl_fork_safe()` (L64, whether `"auto"` may fork); `.acl_cores()` (L74); `.acl_tmb_checked` and `.acl_tmb_supported()` (L89-L90, TMB versions the parallel delta method was checked against); `.acl_mclapply()` (L100, turns a failure to fork or a worker failure into an error of class `acl_parallel_error`); `.acl_optimhess()` (L120, parallel `stats::optimHess()`); `.acl_delta_sd()` (L141, parallel delta method); `.acl_sdreport()` (L200, the replacement for the `TMB::sdreport()` call; `check_version` and `fallback` are for the tests). |
| [`R/model_fit.R`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/23d1cc27c5969c3d8743881c1c769b1ecfc9c857/R/model_fit.R#L151) | One line: `TMB::sdreport(obj, par.fixed = opt$par, getReportCovariance = FALSE)` becomes `.acl_sdreport(obj, opt$par)`. |
| [`R/compile_acl.R`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/23d1cc27c5969c3d8743881c1c769b1ecfc9c857/R/compile_acl.R#L6-L30) | `.acl_compile()` gains `framework`, passes it to `TMB::compile()` and adds it to the cache key. |
| [`R/retro_model.R`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/23d1cc27c5969c3d8743881c1c769b1ecfc9c857/R/retro_model.R#L193-L195), [`R/sim_acl.R`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/23d1cc27c5969c3d8743881c1c769b1ecfc9c857/R/sim_acl.R#L61-L63) | Socket workers receive the main process's AD library and `sd_cores = 1`. |
| `DESCRIPTION` | `TMB (>= 1.9.0)`; `Matrix` added to Imports (for `Matrix::solve`). |
| [`tests/testthat/test-speed.R`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/23d1cc27c5969c3d8743881c1c769b1ecfc9c857/tests/testthat/test-speed.R) | Settings and input validation (including `Inf`, `NA`, `2^31`); fork-safety rules; TMB version list; `identical()` checks of the parallel Hessian and of the whole sdreport object against TMB for both models and both AD libraries, with fallback turned into an error; a deliberate failure of the parallel delta method gives an error; a simulated failure to fork; an unchecked TMB version computes standard errors without forking; one and two cores give identical `est_std`; TMBad and CppAD agree within 10⁻⁸ on the test fixture. |
| `docs/FUNCTION_REFERENCE.md`, `website/build.py`, `website/check.py`, `website/reference-notes.json`, `website/content/*/news.md`, `docs/BOOK.md`, `docs/wiki/14-Function-Reference.md`, `README.md` | `alscl_speed()` added to the function reference, the website groups, the bilingual notes and the changelog; 43 changed to 44 functions. `BOOK.md` and the wiki were regenerated with `scripts/build_wiki.py`. |

## 8. Checks on Linux, macOS and Windows

The repository's GitHub Actions workflow ran `R CMD check --no-manual` (warnings treated as errors, `NOT_CRAN = true`) on commit `07e0fb8` for [pull request #3](https://github.com/FanZhang-LAB-SHOU/ALSCL/pull/3), and the documentation workflow built the website. A local `R CMD check` on macOS gave 0 errors, 0 warnings and 0 notes.

| System | `R CMD check` | Tests |
|---|---|---|
| ubuntu-latest | OK | 353 passed, 0 failed, 0 skipped |
| macos-latest | OK | 353 passed, 0 failed, 0 skipped |
| windows-latest | OK | 292 passed, 0 failed, 6 skipped |

The six tests skipped on Windows are those that need forked processes; on Windows standard errors are computed sequentially. The comparison of TMBad and CppAD fits ran on all three systems, so the templates compile with TMBad on Windows as well.

## 9. Open points

1. **TMBad as the default.** Done for ALSCL in 2.6.0, after checks with fits that estimate more fixed effects and with real data.
2. **Not yet done:** a benchmark on an idle computer, and an explanation of the small gain from TMBad on the AMD EPYC 7763 and 9V74.
3. **Dependence on TMB internals.** `.acl_sdreport()` and `.acl_delta_sd()` use `obj$env$spHess`, `obj$env$f` (with `rangeweight`, `doforward = 0` and `type = "ADGrad"`), `obj$env$L.created.by.newton` and the TMB 1.9.21 semantics of `last.par.best`. The comparison in each session (since 2.6.0) and the weekly check are meant to catch changes in TMB.
4. **Fits in a user's own parallel loop** should set `sd_cores = 1`; this is documented but not detected.

## 10. How to reproduce

```bash
git clone https://github.com/FanZhang-LAB-SHOU/ALSCL.git && cd ALSCL && git checkout v2.1.0
Rscript -e 'devtools::test()'
git archive 4dc1fc3 | (mkdir -p /tmp/alscl-original && tar -x -C /tmp/alscl-original)
Rscript scripts/benchmark_speed.R /tmp/alscl-original output/speed-repeat 3
python3 -m venv .venv-docs && .venv-docs/bin/python -m pip install -r website/requirements.txt
.venv-docs/bin/python website/build.py && .venv-docs/bin/python website/check.py
```

The tests compile both templates with both AD libraries, which takes several minutes; the benchmark takes about 90 minutes. On macOS with a non-ASCII path, set `LC_ALL=en_US.UTF-8`.

## 11. Changes in 2.2.9

The checked TMB versions are 1.9.21 and 1.9.25. TMB 1.9.25 passed the strict, no-fallback parallel-equivalence tests for both models and both AD frameworks in the existing Windows, macOS and Linux checks; Windows uses socket workers and skips Unix-fork tests. Other TMB versions retain the sequential safety fallback. This extends eligibility for acceleration, without promising a speed-up for small fits; inspect `fit$sd_info` for the actual method.

After standard-error calculation, the returned live TMB objective is restored to the final fitted parameters. In the fitting R session, `fit$obj$report()` therefore describes the same fitted state as `fit$report`, including sequential standard errors and a fallback from parallel calculation. This does not change the saved estimates or standard errors. Serialized fits still require refitting before using a live TMB objective.

## 12. Changes in 2.5.8

TMB 1.9.27 joins the checked versions, so parallel standard errors stay on after an update of TMB. Its `R/sdreport.R` is identical to that of 1.9.25. The strict comparisons with `TMB::sdreport()`, which do not allow a fallback to the sequential calculation, passed with 1.9.27 for both models and both AD frameworks in the package checks on macOS and Windows of 22 December 2026. The forked comparisons are skipped on Windows. The check on Ubuntu also passed with 1.9.27. Earlier releases compute standard errors sequentially with TMB 1.9.27; their results are the same, and a fit takes longer.

## 13. Changes in 2.5.10

The calculations of a fit are unchanged. The first table of this page was measured again with the North Sea whiting survey index and with socket workers. Evaluations of the likelihood and its gradient with both AD libraries were timed again during the optimization of a fit (section 3.2). The sources of the calculations were added, together with a test that checks the sum over ages in whole-number arithmetic.

## 14. Changes in 2.6.0

ALSCL is compiled with TMBad by default, both models are compiled with [options](#compiler-options-for-tmbad) that shorten fits with TMBad, and OpenBLAS runs one thread during a fit. Compiled models are kept between sessions, and the comparison with `TMB::sdreport()` on the user's computer replaces the list of checked TMB versions. The first part of this page describes each change with its sources and measurements. The equations, the likelihood and the optimization are unchanged. Estimates of ALSCL differ from those of 2.5.10 in the last digits because of the other AD library. Those of ACL are the same, except for the last digits on Linux, where OpenBLAS ran several threads before.

## 15. Changes in 2.6.1

The argument `framework` of `run_acl()`, `run_alscl()`, `retro_model()` and `sim_model()` chooses the AD library for the fits of one call. With TMBad, the product of the growth transition matrix and the numbers at length is recorded as one operation, and a fit whose Hessian of the random effects would need more than 8 GB uses the compressed form of TMB. [Memory of a fit with TMBad](#memory-of-a-fit-with-tmbad) describes both changes with their sources and measurements. The equations, the likelihood and the optimization are unchanged. ACL fits with CppAD, the default of ACL, give the same results as in 2.6.0, bit for bit. The results of the other fits agree with those of 2.6.0 to rounding.

The fit times on the Apple M2 Pro, the times of single evaluations and the comparison of the two libraries were measured again with this version. The tables of [other computers](#fit-times-on-other-computers), [compiler options](#compiler-options-for-tmbad) and [BLAS threads](#one-thread-for-openblas) are those of 2.6.0.
