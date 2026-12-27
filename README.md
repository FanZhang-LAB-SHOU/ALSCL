<p align="right"><strong>English</strong> | <a href="README.zh-CN.md">简体中文</a></p>

# ALSCL <img src="ALSCLlogo.png" align="right" height="140" alt="ALSCL logo" />

> Age-structured and age- and length-structured statistical catch-at-length models for stock assessment from survey length data

<!-- badges: start -->
[![R-CMD-check](https://github.com/FanZhang-LAB-SHOU/ALSCL/actions/workflows/R-CMD-check.yaml/badge.svg?branch=main)](https://github.com/FanZhang-LAB-SHOU/ALSCL/actions/workflows/R-CMD-check.yaml)
[![Documentation](https://github.com/FanZhang-LAB-SHOU/ALSCL/actions/workflows/documentation.yaml/badge.svg?branch=main)](https://fanzhang-lab-shou.github.io/ALSCL/)
[![Latest release](https://img.shields.io/github/v/release/FanZhang-LAB-SHOU/ALSCL?label=release&color=1f6feb)](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/latest)
[![License: GPL-3](https://img.shields.io/badge/license-GPL--3-blue.svg)](LICENSE.md)
[![Model paper](https://img.shields.io/badge/paper-Fish%20and%20Fisheries%202022-6f42c1.svg)](https://doi.org/10.1111/faf.12673)
<!-- badges: end -->

ALSCL is an R package for stock assessment from fishery-independent survey data at length. It fits two population models written in [TMB](https://github.com/kaskr/adcomp): the age-structured catch-at-length model **ACL** and the age- and length-structured statistical catch-at-length model **ALSCL** of [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673). Both models can fit length observations without individual ages. If you use age data to set biological inputs, record which values you fixed or used as starting values.

<p>
  <a href="https://fanzhang-lab-shou.github.io/ALSCL/articles/getting-started.html"><img src="docs/readme/en-start.svg" height="36" alt="Get started"></a>
  <a href="https://fanzhang-lab-shou.github.io/ALSCL/"><img src="docs/readme/en-website.svg" height="36" alt="Website"></a>
  <a href="https://fanzhang-lab-shou.github.io/ALSCL/reference/index.html"><img src="docs/readme/en-functions.svg" height="36" alt="Function reference"></a>
  <a href="docs/PLOT_GALLERY.md"><img src="docs/readme/en-plots.svg" height="36" alt="Plot gallery"></a>
  <a href="https://github.com/FanZhang-LAB-SHOU/ALSCL/wiki"><img src="docs/readme/en-wiki.svg" height="36" alt="Wiki"></a>
</p>

**Package version 2.6.1** · [News](#news) · [All changes](NEWS.md)

## News

### 📌 ALSCL now fits with TMBad

Since version 2.6.0, ALSCL models are compiled with [TMBad](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#compile), the newer of the two automatic-differentiation libraries of TMB. This is the default, so your code stays the same. On an Apple M2 Pro, one ALSCL fit to the bundled example takes 11 s with the default settings. It takes 25 s if you change only the library back to CppAD, and 83 s with the settings of version 2.0.0.

<p>
  <img src="docs/readme/en-speed.svg" width="440" alt="Time of one ALSCL fit to the bundled example: 83 s with the settings of 2.0.0, 25 s with CppAD and 11 s with TMBad">
</p>

- **TMBad** makes ALSCL fits 2.3-3.1 times faster than CppAD in four simulated cases and 1.9 times faster for North Sea whiting.
- **Numbers summed over ages** (the `"length"` algorithm, since 2.5.5) make the same fits 2.1-2.6 and 1.9 times faster.
- **Compiled models are kept**, so a new R session no longer starts with a compilation.

With the two libraries, estimates and standard errors differed by at most 1.2 × 10⁻⁸ (relative) in 53 pairs of fits that passed the convergence diagnostics. The gain depends on the data and the processor. On some AMD EPYC processors the whiting fit took longer with TMBad in version 2.6.0. ACL stays with CppAD by default. The argument `framework` chooses the library for one fit, for example `run_acl(x, framework = "TMBad")` or `run_alscl(x, framework = "CppAD")`, and `alscl_speed()` for the whole session. [Speed settings](https://fanzhang-lab-shou.github.io/ALSCL/articles/speed.html) gives the times on other computers and the source of each method.

### Releases

- **2026-12-27** · [2.6.1](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.6.1) · Choose the automatic-differentiation library for one fit, also for ACL: `run_acl(x, framework = "TMBad")`. ALSCL fits need less memory and time.
- **2026-12-25** · [2.6.0](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.6.0) · ALSCL uses TMBad, and compiled models are kept between R sessions. A new page helps you [check whether ALSCL suits your data](https://fanzhang-lab-shou.github.io/ALSCL/articles/suitable-data.html).
- **2026-12-24** · [2.5.10](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.10) · The speed article gives the source of each speed-up. Fit times were measured again, with North Sea whiting added.
- **2026-12-24** · [2.5.9](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.9) · Technical terms follow published sources, listed in [Terms and their sources](https://fanzhang-lab-shou.github.io/ALSCL/articles/glossary.html).
- **2026-12-22** · [2.5.8](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.8) · Standard errors run in parallel with TMB 1.9.27. The website shows the results of its examples.
- **2026-12-22** · [2.5.7](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.7) · The full fit of a retrospective analysis ends at the last time step with a positive survey index.
- **2026-12-21** · [2.5.6](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.6) · The profile interval of mean log recruitment checks both endpoints by refitting the model.
- **2026-12-21** · [2.5.5](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.5) · `run_alscl()` gains the faster `"length"` algorithm.

[NEWS.md](NEWS.md) describes every change of every version.

## What you can do

- Read the survey tables with `read_survey_excel()` or `read_survey_csv()`, build the input list with `prepare_alscl_data()`, check it with `check_alscl_data()` and list the parameters to be estimated with `inspect_parameters()`.
- Fit ACL with `run_acl()` and ALSCL with `run_alscl()`, from several sets of starting values on parallel workers if you choose (`nstarts`, `ncores`).
- Judge and compare fits with `diagnose_model()`, `check_fit()` and `compare_models()`.
- Test the assessment with retrospective analysis and Mohn's rho (`retro_model()`), sensitivity scenarios (`fit_scenarios()`), likelihood profiles (`profile_model()`), projections (`project_model()`), simulation from the fitted model (`simulate_fit()`), self-tests (`self_test()`) and hindcast cross-validation (`hindcast_model()`).
- Save a fit with its settings and refit it later (`save_assessment()`, `read_assessment()`, `refit_model()`), and extract the estimates with their standard errors (`extract_estimates()`).
- Draw the results with 27 plotting functions that share their argument names and one theme (`acl_theme_set()`). The [gallery](docs/PLOT_GALLERY.md) shows all 48 figures with their code.

## Two models, one input format

| | ACL | ALSCL |
|---|---|---|
| Population state | Numbers at age in each time step | Numbers at length and age in each time step |
| Length and growth | Age-length transition matrix | Age-length transition matrix for recruits and initial numbers; growth transition matrix for survivors |
| Fishing mortality | Estimated by age | Estimated by length; F at age is derived |
| Fitting function | `run_acl()` | `run_alscl()` |

Both models read three tables with the same layout: the survey index table `data.CatL` (survey numbers at length, or an index of them such as numbers per tow), the weight table `data.wgt` (mean weight at length) and the maturity table `data.mat` (proportion mature at length). The rows are length bins, and there is one column per time step (years, or shorter steps such as quarters or months), as in the first rows of the bundled example (`YTF_example$data.CatL[1:3, 1:4]`):

```text
  LengthBin       2000       2001       2002
1         6 0.05136105 0.05195001 0.05024584
2         8 0.62793494 0.54556356 0.71844051
3        10 4.35942573 3.44653552 4.68790196
```

`prepare_alscl_data()` adds the settings of the stock and the survey, given as the list `fit_args`, to the three tables and returns the input list that both fitting functions read. The settings to supply in `fit_args` are the age of the youngest age class `rec.age`, the number of age classes `nage`, the natural mortality rate `M`, survey catchability at length (`sel_L50` and `sel_L95`, the lengths at 50% and 95% of its maximum, or values by length bin in `survey_q`) and, for time steps other than one year, the step length in years `growth_step`. The [example workbook](docs/data/ALSCL_Data_Entry_Example.xlsx) shows the layout.

The code below reads three CSV files from the folder `my_survey`, builds the input list and checks it. The values in `fit_args` are those of `YTF_example`; replace them with the values of your stock. Keep a field for every time step. For a row with length bin 10 and survey values 1, missing and 3, write `10,1,NA,3`.

```r
library(ALSCL)
tables <- read_survey_csv("my_survey")   # folder with data.CatL.csv, data.wgt.csv and data.mat.csv
x <- prepare_alscl_data(tables, fit_args = list(rec.age = 1, nage = 15, M = 0.2,
                                               sel_L50 = 15, sel_L95 = 20))
check_alscl_data(x)            # checks the input list for run_acl()
check_alscl_data(x, "alscl")   # and for run_alscl()
```

## Assumptions and choice of model

The models use the survey index alone and need neither age readings nor catch data. Natural mortality and survey catchability are fixed inputs. The default logistic catchability curve has a maximum of 1, so abundance, biomass and recruitment are on the scale of the survey index and are absolute only when the index is an absolute abundance estimate. The level of fishing mortality holds only for the supplied natural mortality and survey catchability.

ACL gives all fish of one age the same mortality. ALSCL lets mortality depend on length within an age and moves survivors between length bins with a growth transition matrix. Fit both and compare them with `compare_models()` (see the quick start below). Interpret the AIC difference only when `cmp$comparison$eligible` is `TRUE`. Whether the structure suits the stock is a biological decision ([Do ACL and ALSCL give different answers?](https://fanzhang-lab-shou.github.io/ALSCL/articles/case-compare-assessments.html)).

[Check whether ALSCL suits your data](https://fanzhang-lab-shou.github.io/ALSCL/articles/suitable-data.html) lists the questions the models can answer, models for other data, and published applications, each with its source.

## Installation

```r
install.packages("remotes")
remotes::install_github("FanZhang-LAB-SHOU/ALSCL")  # main branch
# To install this exact release instead
# remotes::install_github("FanZhang-LAB-SHOU/ALSCL@v2.6.1")
```

If you already have the dependencies and a source archive, run `install.packages(file.choose(), repos = NULL, type = "source")` and select the `.tar.gz` file. Restart R and check `packageVersion("ALSCL")`.

ALSCL is distributed through GitHub. It needs R 4.1 or later, TMB 1.9.17 or later and a C++ compiler that matches R: Rtools on Windows, the Xcode Command Line Tools on macOS, and a C++ compiler and make on Linux. With RcppEigen 0.5.0 or later, TMB must be 1.9.25 or later. [Install ALSCL and run a first fit](https://fanzhang-lab-shou.github.io/ALSCL/articles/getting-started.html) explains each step, including what to answer when R offers to install packages from source on R 4.3 and older, and the extra steps on R 4.1 and 4.2. The package check runs on Linux, macOS and Windows with the current R release, on Windows with the previous release, and on Linux with R 4.1, with the current and with the oldest allowed versions of the dependencies.

Windows can run ALSCL directly. If you also use Ubuntu under WSL2, install the Linux toolchain and package separately. See the [two-round comparison with a Mac mini](https://fanzhang-lab-shou.github.io/ALSCL/articles/speed.html#platforms) for fit times and the checks on numerical agreement.

## Quick start

```r
library(ALSCL)
data("YTF_example")                # simulated example: three tables plus settings
x <- YTF_example                   # the input list
a <- run_acl(x, silent = TRUE)     # age-structured model ACL
b <- run_alscl(x, silent = TRUE)   # age- and length-structured model ALSCL
diagnose_model(x$data.CatL, a)     # should print Convergence diagnostics: TRUE
cmp <- compare_models(a, b, x$data.CatL)  # AIC, fit statistics and agreement of the two fits
cmp$comparison
head(extract_estimates(a))         # first estimates with their standard errors
plot_compare_ts(a, b, se = TRUE)   # estimates of the two models
save_assessment(a, file.path(tempdir(), "ytf_acl.rds"), overwrite = TRUE)
```

The first `run_acl()` and `run_alscl()` calls on a computer compile the models and print the commands of the compiler. ALSCL keeps the compiled models, and later sessions use them again ([where they are kept](https://fanzhang-lab-shou.github.io/ALSCL/articles/reproducibility.html#compile)). On an Apple M2 Pro with R 4.6.0, compiling took about 13 s for ACL and 24 s for ALSCL, and the fits of the example about 5 s and 11 s. The last line saves the ACL fit with its settings in the temporary folder of the R session. To keep the file, give a folder of your own.

![Spawning stock biomass, recruitment, total biomass, total abundance and catch in numbers estimated by ACL and ALSCL](docs/figures/ytf/compare_ts.png)

## Read the first fit

Check `cmp$comparison$eligible` before using AIC. If it is `FALSE`, read `cmp$comparison$issues`. For example, if a map fixes recruitment deviations at zero, changing their standard deviation can change AIC even when the predicted survey index stays the same.

`diagnose_model()` first prints the convergence diagnostics:

```text
Optimizer convergence code: 0
Maximum absolute gradient: 5.606 x 10^-9
Positive-definite Hessian: TRUE
Parameter boundary hit: FALSE
Convergence diagnostics: TRUE
Natural-scale boundary: FALSE
Additional Newton steps: gradient_tolerance
Parameters at their limit in practice: 0
Plausibility notes: 0
```

`Convergence diagnostics: TRUE` means that the gradient, the Hessian, the covariance and the bounds passed their criteria and that no parameter is at its limit in practice. Read it before any estimate. A table follows with the errors between observed and fitted survey indices, AIC and BIC, which serve to compare fits of the same data; `compare_models()` says when two fits cannot be compared this way. By default, `extract_estimates()` returns spawning stock biomass `SSB`, recruitment `Rec`, total biomass `B`, abundance `N` and catch in numbers `CN` for each time step, and fishing mortality `F` for each time step and age class (ACL) or length bin (ALSCL), each with its standard error and 95% interval. The first row of `head(extract_estimates(a))` gives the SSB of 2000 as 62.4, with a standard error of 2.15 and an interval from 58.3 to 66.7. These intervals are conditional on the values that the example fixes, among them the growth parameters. [Understand your first fit](https://fanzhang-lab-shou.github.io/ALSCL/articles/first-model.html) explains each line and what to do when a check fails.

<p align="center">
  <a href="docs/PLOT_GALLERY.md"><img src="docs/figures/ytf/CatL_length_TRUE.png" width="32%" alt="Observed and fitted survey indices over time, one panel per length bin"></a>
  <a href="docs/PLOT_GALLERY.md"><img src="docs/figures/ytf/residuals_year.png" width="32%" alt="Log residuals of the survey index, one panel per time step"></a>
  <a href="docs/PLOT_GALLERY.md"><img src="docs/figures/ytf/ridges.png" width="32%" alt="Observed and fitted survey length compositions over time"></a>
</p>

Three of the figures in the [plot gallery](docs/PLOT_GALLERY.md) show the observed and fitted survey indices of each length bin, the log residuals of each time step and the observed and fitted length compositions.

## Example data

Four data sets come with the package, each with a help page. `YTF_example`, used above, is a simulated yellowtail flounder survey with the true values of the simulation, made for demonstration and not the empirical data set of the paper. `whiting_example` is an observed survey index at length of North Sea whiting from 1983 to 2026, from the quarter 1 North Sea International Bottom Trawl Survey (NS-IBTS). The case [What can a fit to a real survey be used for?](https://fanzhang-lab-shou.github.io/ALSCL/articles/case-north-sea-whiting.html) fits both models to it. `YTF` holds the yellowtail flounder parameter values for simulations, and `example_data` holds three anonymous survey tables for practice in checking data.

## Documentation

Start with [Install ALSCL and run a first fit](https://fanzhang-lab-shou.github.io/ALSCL/articles/getting-started.html), [Understand your first fit](https://fanzhang-lab-shou.github.io/ALSCL/articles/first-model.html) and [Prepare your survey data](https://fanzhang-lab-shou.github.io/ALSCL/articles/data-preparation.html). [Model principles](https://fanzhang-lab-shou.github.io/ALSCL/articles/model-theory.html) gives the equations of both models. `?run_acl` opens the help page of a function in R, and `help(package = "ALSCL")` lists all help pages.

| Entry | Contents |
|---|---|
| **[Website](https://fanzhang-lab-shou.github.io/ALSCL/)** (English) · **[中文网站](https://fanzhang-lab-shou.github.io/ALSCL/zh/)** | Installation, first fit, data preparation, fitting settings, diagnostics, plots, simulation, reproducibility, seven worked cases and the reference of all 81 functions |
| [Wiki](https://github.com/FanZhang-LAB-SHOU/ALSCL/wiki) · [Single-page book](docs/BOOK.md) | The same content with Chinese and English side by side, 18 chapters |
| [User guide](docs/USER_GUIDE.md) | Bilingual manual from installation to retrospective analysis |
| [Assessment workflows](docs/ASSESSMENT_WORKFLOWS.md) · [Model validation](docs/MODEL_VALIDATION.md) · [Worked cases](docs/CASES.md) | Result extraction and archives, sensitivity, likelihood profiles, projections, simulation, hindcast cross-validation |
| [Function reference](docs/FUNCTION_REFERENCE.md) · [Plot gallery](docs/PLOT_GALLERY.md) | Every argument and default; 48 figures with their code |
| [Speed guide](docs/SPEED_GUIDE.md) | Compare `run_alscl()` with `algorithm = "original"`, choose the number of cores and set the TMB framework |
| [Terms and their sources](https://fanzhang-lab-shou.github.io/ALSCL/articles/glossary.html) | The meaning of each technical term in ALSCL and the publication that uses it |

## Getting help

Report problems in the [issue tracker](https://github.com/FanZhang-LAB-SHOU/ALSCL/issues) with a small reproducible example, the package version, the input dimensions and the output of `sessionInfo()`. Common problems are covered in [Reproduce results and fix problems](https://fanzhang-lab-shou.github.io/ALSCL/articles/reproducibility.html).

## Development and tests

ALSCL is developed in this repository. Each release is prepared on its own branch, for example `release/2.5.4`, and merged into `main` through a pull request, so `main` holds the latest release. [tests/README.md](tests/README.md) says which test files cover which part of the package. `testthat::test_local()` runs them all when the working directory is a clone of the repository.

## Citation

Cite the model paper and the package. `citation("ALSCL")` prints both references.

Zhang, F. and Cadigan, N. G. (2022). An age- and length-structured statistical catch-at-length model for hard-to-age fisheries stocks. *Fish and Fisheries*, 23(5), 1121-1135. [doi:10.1111/faf.12673](https://doi.org/10.1111/faf.12673)

Lin, H., Zhang, F. and Dong, S. (2026). *ALSCL: Age- and Length-Structured Statistical Catch-at-Length Models*. R package version 2.6.1. [https://github.com/FanZhang-LAB-SHOU/ALSCL](https://github.com/FanZhang-LAB-SHOU/ALSCL)

Dong et al. (2025) estimated total mortality (Z) for Antarctic krill, assuming negligible fishing mortality. In this package you supply natural mortality (M) and the model estimates fishing mortality (F). The two analyses therefore estimate different quantities. [Methods and data sources](docs/ADVANCED_WORKFLOWS.md#sources).

Dong, S., Zhang, F. and Zhu, G. (2025). Length-dependent growth and mortality within each cohort cannot be ignored in stock assessment: a case study of Antarctic krill *Euphausia superba*. *Marine Ecology Progress Series*, 769, 1-22. [doi:10.3354/meps14923](https://doi.org/10.3354/meps14923)

<details>
<summary>BibTeX</summary>

```bibtex
@Article{zhang2022age,
  title={An age- and length-structured statistical catch-at-length model for hard-to-age fisheries stocks},
  author={Zhang, Fan and Cadigan, Noel G},
  journal={Fish and Fisheries}, volume={23}, number={5},
  pages={1121--1135}, year={2022}, doi={10.1111/faf.12673}
}

@Manual{lin2026alscl,
  title={{ALSCL}: Age- and Length-Structured Statistical Catch-at-Length Models},
  author={Lin, Hongyu and Zhang, Fan and Dong, Sisong},
  note={R package version 2.6.1}, year={2026},
  url={https://github.com/FanZhang-LAB-SHOU/ALSCL}
}

@Article{dong2025length,
  title={Length-dependent growth and mortality within each cohort cannot be ignored in stock assessment: a case study of Antarctic krill Euphausia superba},
  author={Dong, Sisong and Zhang, Fan and Zhu, Guoping},
  journal={Marine Ecology Progress Series}, volume={769},
  pages={1--22}, year={2025}, doi={10.3354/meps14923}
}
```

</details>

## Authors

ALSCL is developed at the [Oceanic Fisheries Ecosystem Laboratory](https://github.com/FanZhang-LAB-SHOU), Shanghai Ocean University, by Hongyu Lin ([ORCID 0000-0001-6226-179X](https://orcid.org/0000-0001-6226-179X)), who maintains the package, Fan Zhang ([ORCID 0000-0003-0214-1790](https://orcid.org/0000-0003-0214-1790)) and Sisong Dong. Record the package version (`packageVersion("ALSCL")`) and the Git commit with every analysis.

## License

ALSCL is distributed under the GPL-3. [LICENSE.md](LICENSE.md) points to the license text and keeps the MIT copyright and permission notice of code distributed earlier.
