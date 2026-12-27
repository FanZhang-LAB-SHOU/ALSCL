# Reproduce results and fix problems

After [Understand your first fit](first-model.html) you have the input list `x` and the fitted ACL model `a`. On this page you record what the fit depends on, rebuild it in a later session, run fits in parallel, choose where the compiled models are kept, and look up the common errors.

<h2 id="record">1. Record what a fit depends on</h2>

```r
save_assessment(a, "ytf_acl.rds", overwrite = TRUE)
packageVersion("ALSCL")
a$recipe$versions
a$recipe$implementation$source$revision
writeLines(capture.output(sessionInfo()), "sessionInfo.txt")
```

`save_assessment()` writes the fit without the live TMB object `a$obj` and with a recipe that records everything the fit depends on:

| Item | Where in a fit saved with `save_assessment()` |
|---|---|
| Tables, settings, starting values, bounds, `map`, `nstarts` and the other arguments of the call | `recipe$args` |
| ALSCL, TMB and R versions | `recipe$versions` |
| MD5 hashes of the model source, Git revision when known, platform, BLAS, LAPACK, Matrix and RcppEigen | `recipe$implementation` |
| The speed settings `framework` and `sd_cores` | `recipe$settings` |

`sessionInfo()` adds the operating system, the BLAS and LAPACK libraries and the loaded packages; keep its output next to the saved file. A simulation from the fitted model also depends on its seed, which `simulate_fit()` records in `metadata$seed`.

`save_assessment()` stops when the file exists (set `overwrite = TRUE`), when its folder is missing, or when a fit has no recipe; then pass the input list as `x` and the recipe is rebuilt from it. It also stops when given a result that is not one fit, such as that of `retro_model()` or `hindcast_model()`; save such a result with `saveRDS()` and read it with `readRDS()`.

<h2 id="reproduce">2. Reproduce a fit later</h2>

```r
saved <- read_assessment("ytf_acl.rds")
plot_compare_selectivity(a, saved, model1_name = "Original", model2_name = "Saved")
refit <- refit_model(saved)
max(abs(refit$opt$par - saved$opt$par))
all.equal(refit$report$SSB, saved$report$SSB)
```

`read_assessment()` returns the saved fit, which every plot and extraction function accepts; it has no live TMB object, because `a$obj` holds pointers into the compiled model of the session that made the fit. `plot_compare_selectivity()` recovers fixed survey catchability from the saved inputs, so the original and saved curves coincide without refitting. `refit_model()` fits the recipe again and returns a fit with a live object; named arguments override the recipe, and a list such as `map` replaces the stored list.

Compare refitted estimates explicitly. `all.equal()` checks agreement within a numerical tolerance; TRUE does not establish bitwise identity. `identical()` provides an exact object comparison, including attributes. Matching package versions helps reproducibility, but source revisions, compiler and numerical libraries, fitting settings and numerical sensitivity can also matter. If differences affect a conclusion, compare those records, objectives, gradients and fits from other starting values before interpreting the change.

`refit_model()` compares the MD5 hashes of the model source, the Git revision of the source and the versions of ALSCL, TMB, Matrix and RcppEigen with the recipe before fitting, and warns on a difference. The revision is known for a package installed with `remotes::install_github()` or loaded from a Git checkout; for a package loaded from its source folder, as with `pkgload::load_all()`, the MD5 hashes of the R source files are compared as well. An item missing from the recipe or from the current installation is skipped, and the R version, the platform and the BLAS and LAPACK libraries are recorded but not compared. Use `saved$recipe$versions` together with the implementation and session records to reconstruct the original environment. `A complete fit recipe is required` means the fit has no recipe; save it again with `x` as in step 1.

<h2 id="parallel">3. Run fits in parallel</h2>

```r
a4 <- run_acl(x, nstarts = 4, ncores = 2, silent = TRUE)
a4$start_diagnostics
a4$workers
```

`ncores` sets how many socket workers, new R processes, a function starts. Each worker carries out whole optimization runs or whole fits, so the results equal a sequential run.

| Function | What runs on the workers | Sets of starting values in each fit |
|---|---|---|
| `run_acl()`, `run_alscl()` | The optimization runs, one from each set of starting values, on at most `min(ncores, nstarts)` workers | `nstarts`, default `ncores` |
| `retro_model()`, `retro_acl()`, `retro_alscl()` | The peels of the retrospective analysis | The explicit `nstarts` of the input list or call, otherwise one, in sequence |
| `fit_scenarios()`, `hindcast_model()` | The tasks: one scenario or training fold each | The same rule |
| `sim_model()`, `sim_acl()`, `sim_alscl()` | The replicates | `nstarts`, default one |

Because `nstarts` defaults to `ncores`, set both when you compare timings. The later sets of starting values add fixed perturbations to the first set and the run with the lowest objective is kept, so the result is the same for any `ncores`; `a4$start_diagnostics` records each run. The other functions ignore the `ncores` of an input list and give each fit one worker. Fits that run on parallel workers compute their standard errors on one core; with `ncores = 1` the fits run in the main session and use its `sd_cores` setting, with identical results. If several workers take longer than one, the BLAS library may be running several threads in each of them; ALSCL limits OpenBLAS to one thread but not other libraries ([Threads of the BLAS library](speed.html#blas-threads)). Each worker needs the memory of a whole fit, so fits to long time series on several workers can need more memory than the computer has; [Memory of a fit with TMBad](speed.html#memory) gives examples and shows how to limit it.

The cores used for the standard errors inside one fit are a separate setting, `alscl_speed(sd_cores = ...)`, with results identical to the sequential calculation; [Speed settings](speed.html) explains it.

In a benchmark on 25 December 2026 (ALSCL 2.6.0, Apple M2 Pro, R 4.6.0, TMB 1.9.25), both models were fitted to the first 10 years of `YTF_example` with the same four sets of starting values, three times per number of workers; compilation was excluded and worker start-up included.

| Model | Workers | Median (s) | Range (s) | Speed-up |
|---|---:|---:|---:|---:|
| ACL | 1 | 3.52 | 3.50-3.53 | 1.00x |
| ACL | 2 | 3.22 | 3.22-3.22 | 1.09x |
| ACL | 4 | 2.51 | 2.50-2.53 | 1.40x |
| ALSCL | 1 | 6.94 | 6.91-7.13 | 1.00x |
| ALSCL | 2 | 6.35 | 6.34-6.48 | 1.09x |
| ALSCL | 4 | 4.84 | 4.61-5.04 | 1.43x |

![Measured fitting times with one, two and four workers](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/parallel/260/timing.png?raw=true)

The points are the three measurements, the lines the medians and the bars the ranges. The computer was shared with other analyses, so the results are conditional on that workload and machine. See the [benchmark report](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/PARALLEL_BENCHMARK.md), the [raw timings](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/parallel/260/runs.csv) and the [benchmark script](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/benchmark_parallel.R).

<h2 id="compile">4. Compiled models</h2>

```r
folder <- tools::R_user_dir("ALSCL", "cache")
a <- run_acl(x, silent = TRUE)
list.files(folder)
```

The first fit of each model compiles its C++ code. ALSCL keeps the compiled model, and later sessions use it again. The files are in the folder that R provides for the cache files of a package, `tools::R_user_dir("ALSCL", "cache")`. `alscl_speed_info()` prints its path. Each compiled model has a folder of its own there and takes about 13 MB for ACL and 3.5 MB for ALSCL on macOS.

ALSCL compiles a model again when something that it depends on has changed. The name of its folder holds a key computed from the model source and header, the versions and builds of R, TMB and RcppEigen, the `framework`, the platform of the R build, and the C++ settings of R (the compiler entries of its `Makeconf` file and the site and user `Makevars` files). After an update of TMB, for example, the next fit compiles the model once more. Computers or builds of R that share a folder each keep a compiled model of their own in it. Socket workers load the model compiled by the session.

| What you want to do | Code |
|---|---|
| Keep the models in another folder | `options(ALSCL.tmb.cache = "D:/alscl-models")` before the first fit, for example in `.Rprofile` |
| Keep them only until the end of the session | `options(ALSCL.tmb.cache = tempdir())` |
| Remove all compiled models | `unlink(tools::R_user_dir("ALSCL", "cache"), recursive = TRUE)` |

When ALSCL adds a model to its own folder, it removes the models that were not used for 90 days. In a folder that you set, unused models stay. In both folders, ALSCL compiles a model again if the kept one does not load, and it removes the files of interrupted compilations after one day. If its own folder cannot be written, ALSCL compiles the model for the session only, and a fit with `silent = FALSE` prints the reason. The [CRAN Repository Policy](https://cran.r-project.org/web/packages/policies.html), section "Source packages", allows a package to keep cache files if they are small and the package manages them, including the removal of outdated files. The R help page of [`R_user_dir()`](https://stat.ethz.ch/R-manual/R-devel/library/tools/html/userdir.html) says where the folder is on each system and how the environment variable `R_USER_CACHE_DIR` moves it.

Compiling needs a C++ compiler:

| System | Compiler |
|---|---|
| Windows | Rtools for your R version |
| macOS | The Xcode Command Line Tools (`xcode-select --install`) |
| Linux | A C++ compiler and `make`, for example `build-essential` |

[Install ALSCL and run a first fit](getting-started.html#compiler) explains the installation; compilation errors name `TMB::compile`, `make` or the compiler.

<h2 id="troubleshoot">5. Troubleshooting</h2>

Error messages are quoted as the package prints them.

| Symptom | Likely cause | What to do |
|---|---|---|
| `YTF$data.CatL` is `NULL` | `YTF` holds parameters, not tables | Use `YTF_example` |
| Year labels read as `X2000`, or `must match data.CatL length labels and time columns` | `read.csv()` adds `X`; the tables differ | Read all tables with `check.names = FALSE` |
| `Length intervals must have positive widths and be contiguous` | Bin labels overlap or leave gaps | Correct the labels or supply `len_mid` and `len_border` |
| `The time labels in the header row of data.CatL must be increasing numbers` (from `read_survey_csv()`, `read_survey_excel()`, `prepare_alscl_data()`, `check_alscl_data()`, `inspect_parameters()`, `run_acl()`, `run_alscl()`, `retro_model()`, `hindcast_model()`, `fit_scenarios()`, `plot_compare_residuals()`, `plot_compare_CatL()` and `plot_compare_metrics()`) | A time label is not a number, such as `2000Q1`, the labels do not increase, or the table has no column names; the end of the message says which. When `data.wgt` or `data.mat` is a data frame without column names, `prepare_alscl_data()` names that table instead | Write the labels as increasing numbers, for example 2000, 2000.25, 2000.5 and 2000.75 for quarters |
| `Time column spacing must equal growth_step` | A missing time step, a wrong `growth_step`, or monthly labels with fewer than three decimals | Keep the step as an NA column, set `growth_step`, and write monthly labels with three or more decimals, for example 2000.083 |
| Zeros in the survey table | Zeros count as missing (`zero_action = "missing"`) | Decide whether a zero is real before fitting |
| Blank cells in the weight or maturity table | Both tables must be complete | Fill them and record the source |
| Convergence code not 0, large gradient or Hessian not positive definite | The optimizer stopped early or a parameter is not informed | See [Understand your first fit](first-model.html#checks) |
| `numerical_ok` is `FALSE` and `issues` names a parameter at its limit in practice | A variance is estimated at zero, a correlation is at the end of its range, or the ALSCL `t0` equals `t0_lower` | Follow `diagnostics$advice`; see [Judge whether a fit can be used](diagnostics.html#limits) |
| `survey_q replaces the logistic survey catchability curve, so it cannot be combined with sel_L50 or sel_L95` | The input list or the saved fit holds `sel_L50` and `sel_L95` | Add `sel_L50 = NULL, sel_L95 = NULL` to the call |
| `M is a numeric vector, which is read as the natural mortality rate by length` from `run_acl()` | A vector is M by length, which only ALSCL accepts | For M by age, supply a matrix with one column, `matrix(M_at_age, ncol = 1)` |
| `The fitted natural mortality rate varies over time, and no value is carried forward` from `project_model()` | The fitted M by age differs between time steps | Supply `M` for the future time steps |
| Quarterly F looks small | Every output gives F per time step | Report F per time step |
| `plot_fishing_mortality(a, type = "length")` warns on an ACL fit | ACL has no F by length; `"length"` means `"age"` | Use `type = "age"` or fit ALSCL |
| `plot_VB()` draws a line without an interval | The growth parameters are fixed | Expected; release them with `map` |
| The first fit names `TMB::compile`, `make`, `g++` or `clang`, without the message of the next row | No compiler, or Rtools for another R version | Install the compiler (step 4), restart R |
| `TMB::compile() stopped: Compilation failed` with `could not compile the model templates with RcppEigen` and the installed versions of TMB and RcppEigen | With RcppEigen 0.5.0 or later, TMB must be 1.9.25 or later; the installed TMB is older | Update TMB to 1.9.25 or later; where that is not possible (Windows with R 4.1 to 4.2.2), install RcppEigen 0.3.4.0.2 as [Install the package](getting-started.html#install) says. Then restart R and fit again. If compiling still fails, follow the row above |
| `Could not keep the compiled model in ...`, with the path and the reason | The folder that you set with `options(ALSCL.tmb.cache = )` cannot be written | Set another folder, or `options(ALSCL.tmb.cache = NULL)` to return to the default |
| `Install RcppEigen to compile model templates` or `Model sources are missing` | RcppEigen absent, or a damaged installation | Install RcppEigen or reinstall ALSCL |
| `The optimization failed from every set of starting values` with `NA/NaN`, after a warning that TMB was built with another Matrix ABI version | The TMB binary does not match the installed Matrix package | Run `install.packages(c("Matrix", "TMB"))` and restart R; if TMB still warns, run `install.packages("TMB", type = "source")`. The error names the two ABI versions when this is the cause |
| The installation or `library(ALSCL)` says that TMB 1.9.17 or later is required | The binary TMB that CRAN keeps for R 4.2 and older is older than 1.9.17 | Install TMB from source as [Install the package](getting-started.html#install) says for your R version, then install ALSCL again |
| `Could not initialize ... socket workers` | A worker started but could not load the same package, model or dependencies | Check the cause in parentheses. Use the suggested `ncores = 1` settings to retry and keep the printed `nstarts` for a single fit. |
| `creation of server socket failed` or `port ... cannot be opened` | R could not open a local port for its workers | Keep the same number of sets of starting values and carry out the runs in sequence, for example `run_acl(x, nstarts = 4, ncores = 1)`. Use `ncores = 1` for batches too. |
| `Socket worker loaded a different ALSCL installation` | A worker found another copy in a different library | Keep one installation, or use `ncores = 1` |
| Socket workers fail on Windows or in RStudio, or `Parallel standard errors failed` | The new R processes could not start | Use `ncores = 1` or `alscl_speed(sd_cores = 1)` |
| `rho_text$Rho` is `NA` after a retrospective analysis | A fit failed the convergence diagnostics (its `diagnostics$numerical_ok` is `FALSE`) | Read `fit_diagnostics` and `rho_by_peel`, fix that fit |
| `The current implementation differs from the saved assessment` | The model or R source, the Git revision of the source, or the ALSCL, TMB, Matrix or RcppEigen version changed since the save; the message lists which | Expect last-digit differences, or install the recorded versions |
| `A complete fit recipe is required` | The fit has no recipe | Refit, or save with `x = x` |
| `fit is the result of a retrospective analysis (...), not one fit` | A function that takes one fit, such as `save_assessment()`, was given the result of `retro_model()`; the message names other results, such as that of `hindcast_model()`, in the same way | Pass one fit; save such a result with `saveRDS()` and read it with `readRDS()` |

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| Test the sensitivity of the estimates to the fixed values | [Judge whether a fit can be used](diagnostics.html#sensitivity) |
| Choose the speed settings and check what your session does | [Speed settings](speed.html) |
| Run a retrospective analysis and read Mohn's rho | [Run a retrospective analysis](retrospectives.html) |
| Simulate from the fit or test predictions of withheld time steps | [Can the fitted model reproduce observations and predict withheld time steps?](case-model-validation.html) |
| Compare scenarios, profile a parameter, project forward | [Assessment workflows](assessment-workflows.html) |
