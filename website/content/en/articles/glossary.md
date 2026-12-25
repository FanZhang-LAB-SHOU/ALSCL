# Terms and their sources

This page lists the technical terms used on this website, in the help pages and in the figures. Each term is taken from the source in the last column, with the place where the source uses it. Where no published name was found, the documentation describes the quantity in words. Names in `code font` are arguments, elements or columns of the package.

<h2 id="terms-population">Population and mortality</h2>

| Term | Meaning in ALSCL | Source |
|---|---|---|
| age-structured model (ACL) | Population model that follows numbers at age; lengths come from the age-length transition matrix | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 1 |
| age- and length-structured model (ALSCL) | Population model that follows numbers by age and length, with growth between length bins | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), title |
| time step | A year, or a shorter period such as a quarter or a month | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1 |
| plus group | The oldest age class; it holds all fish of that age and older | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1 |
| recruitment (`Rec`) | Number of fish entering the first age class in a time step | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1 |
| recruitment deviations | Differences of log recruitment from its mean | [Stock and Miller (2021)](https://doi.org/10.1016/j.fishres.2021.105967), page 3 |
| initial numbers at age | Numbers at age in the first time step | [Miller et al., Space for WHAM](https://repository.library.noaa.gov/view/noaa/71887), section on initial numbers at age |
| spawning stock biomass (`SSB`) | Biomass of the mature part of the population | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.3 |
| fishing mortality rate (`F`) | Instantaneous rate of death from fishing | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1 |
| natural mortality rate (`M`) | Instantaneous rate of death from all other causes; an input of the models | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 4.3 |
| total mortality rate (`Z`) | F plus M | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1 |
| apical F | The largest F among the ages in a time step; the package describes the maximum over length bins in words | [Williams and Shertzer (2015)](https://doi.org/10.7289/V57M05W6), section 2.8 |
| reference point | Value of fishing mortality or biomass against which the state of the stock is judged; ACL and ALSCL do not calculate any | [Punt et al. (2020)](https://doi.org/10.1016/j.fishres.2020.105617), section 8.1 |
| surplus production model | Population model of total biomass, fitted to catches and an index without age or length data | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), page 1127 |
| stock-recruitment relationship | Relation between spawning stock and later recruitment; ACL and ALSCL do not estimate one | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1 |

<h2 id="terms-growth">Growth, length and age</h2>

| Term | Meaning in ALSCL | Source |
|---|---|---|
| length bin | One row of the input tables, an interval of length | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1 |
| growth transition matrix (`G`) | Probabilities that a fish of one length bin moves to each length bin in one time step (ALSCL) | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1, equation 3 |
| age-length transition matrix (`pla`) | Probability of each length bin at each age (ACL); it converts numbers at age to numbers at length | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 1 |
| age-length key | Proportions at age among the aged fish of each length class; used only for the North Sea whiting data and different from `pla` | [NOAA Fisheries Glossary (2006)](https://spo.nmfs.noaa.gov/sites/default/files/tm69.pdf), entry Age-Length Key |
| asymptotic length (`Linf`) | Mean length approached by the growth curve at high age | [FishBase Glossary](https://www.fishbase.se/glossary/Glossary.php?q=asymptotic+length), entry asymptotic length |
| growth rate parameter k (`vbk`) | Parameter that sets how fast mean length approaches `Linf` | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), table 2 |
| t0 | Theoretical age at zero length | [Gulland (1969)](https://www.fao.org/4/x5685e/x5685e03.htm), section 3.1 |
| mean size at recruitment | Mean length of the fish entering the first age class | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.1 |
| age readings | Ages read from otoliths or other hard parts | [Eltink et al. (2000)](https://www.ices.dk/community/Documents/PGCCDBS/Eltink_etal_2000.pdf), section 2.6 |
| maturity ogive (`data.mat`) | Proportion mature by length bin | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 3.2 (maturity at length) |

<h2 id="terms-survey">Survey and selectivity</h2>

| Term | Meaning in ALSCL | Source |
|---|---|---|
| survey index (`data.CatL`) | Relative abundance from the survey, by length bin and time step | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.2 |
| survey catchability (`q`) | Proportion that links the survey index to population abundance | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.2 |
| survey selectivity at age (`survey_q_age`) | Positive values by age that multiply survey catchability at length; the package does not rescale them to a maximum of one | [Allen Akselrud (2017), thesis](https://digital.lib.washington.edu/researchworks/items/ab9e1d5f-ebf3-460f-867d-0cffb646dd9d), appendix 1, equation A.1.23a |
| fishery selectivity | Relative F by length or age | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 3.1 |
| dome-shaped | A curve that rises and then falls with length or age | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 4.1 |
| ascending limb, descending limb | The rising and the falling part of a dome-shaped curve | [Lee et al. (2019)](https://repository.library.noaa.gov/view/noaa/62699), section 2; [Allen Akselrud (2017), thesis](https://digital.lib.washington.edu/researchworks/items/ab9e1d5f-ebf3-460f-867d-0cffb646dd9d), appendix 1 |

<h2 id="terms-estimation">Estimation</h2>

| Term | Meaning in ALSCL | Source |
|---|---|---|
| input list (`x`) | The named list of the three data tables and the settings passed to `run_acl(x)` | [WHAM manual, `prepare_wham_input()`](https://timjmiller.github.io/wham/reference/prepare_wham_input.html), value |
| fixed-effect parameters | Parameters estimated by maximizing the marginal likelihood (`fit$opt$par`); a parameter held at a value by `map` is called fixed | [Cadigan et al. (2024), preprint](https://arxiv.org/abs/2407.04799), page 9 |
| random effects | Deviations of recruitment, F and the initial numbers, integrated out of the likelihood | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.2 |
| process error | Random variation of recruitment and F around their means | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.3 |
| marginal likelihood | Likelihood of the data after integration over the random effects | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.2 |
| marginal standard deviation | Standard deviation of the deviations of an AR(1) process over all time steps; it equals the SD of the new random part of each step divided by sqrt(1 - rho^2), where rho is the correlation of adjacent steps | [Miller et al., Space for WHAM](https://repository.library.noaa.gov/view/noaa/71887), page 15; [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.3 (as stationary variance) |
| `map` | List of factors that fixes parameters or makes them share a value | [TMB manual](https://cran.r-project.org/web/packages/TMB/TMB.pdf), `MakeADFun()` |
| starting values | Values from which an optimization run begins; `nstarts` is the number of sets | [Carvalho et al. (2021)](https://doi.org/10.1016/j.fishres.2021.105959), section 2.1 |
| jitter analysis | Fitting again from different starting values to look for a lower objective | [Karp et al. (2022)](https://spo.nmfs.noaa.gov/sites/default/files/TMSPO240A.pdf), section 3.1 |
| working scale, natural scale | Log or logit scale on which the optimizer changes a parameter; scale on which the parameter has its usual meaning and unit | [hmmTMB manual](https://cran.r-project.org/web/packages/hmmTMB/refman/hmmTMB.html), Dist |
| additional Newton steps | Up to five Newton steps after `nlminb()` that make the gradient smaller (`polish = TRUE`) | [WHAM manual, `fit_tmb()`](https://timjmiller.github.io/wham/reference/fit_tmb.html), argument n.newton |
| delta method | Approximate standard error of a quantity computed from the estimates | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 9 |
| likelihood profile | Objective minimized over the other parameters at fixed values of one parameter | [Karp et al. (2022)](https://spo.nmfs.noaa.gov/sites/default/files/TMSPO240A.pdf), section 3.2 |
| bootstrap t interval | Interval whose critical value comes from refits to data simulated from the model | [Hesterberg (2015)](https://arxiv.org/abs/1411.5279), section 5.5 |

<h2 id="terms-diagnostics">Diagnostics and prediction</h2>

| Term | Meaning in ALSCL | Source |
|---|---|---|
| convergence diagnostics (`numerical_ok`) | Checks of the gradient, the Hessian and covariance matrix, the bounds and parameters at their limit in practice | [Carvalho et al. (2021)](https://doi.org/10.1016/j.fishres.2021.105959), section 2.1 |
| conditional residuals | Observed minus fitted values given the estimated random effects | [Nobre and Singer (2007)](https://doi.org/10.1002/bimj.200610341), page 1 |
| full model | The fit to all time steps in a retrospective analysis | [Carvalho et al. (2021)](https://doi.org/10.1016/j.fishres.2021.105959), section 2.4 |
| retrospective analysis | Refitting after removing the last time steps one by one | [Carvalho et al. (2021)](https://doi.org/10.1016/j.fishres.2021.105959), section 2.3.2 |
| peel | One refit of a retrospective analysis | [Carvalho et al. (2021)](https://doi.org/10.1016/j.fishres.2021.105959), section 2.3.2 |
| Mohn's rho | Mean relative difference between the last estimates of the peels and the full model | [Karp et al. (2022)](https://spo.nmfs.noaa.gov/sites/default/files/TMSPO240A.pdf), section 3.3.4 |
| hindcast cross-validation | Fitting to earlier time steps and predicting the survey observations of later ones | [Punt (2023)](https://doi.org/10.1016/j.fishres.2023.106642), section 4.1 |
| naive forecast | Forecast equal to the last observed value | [Kell et al. (2024)](https://doi.org/10.1371/journal.pone.0302576), page 6 |
| mean absolute scaled error (MASE) | Mean absolute forecast error divided by that of a naive forecast; the package scales by the training time steps | [Carvalho et al. (2021)](https://doi.org/10.1016/j.fishres.2021.105959), section 2.4, equation 3 |
| projection | Calculation of the future stock under stated F and recruitment | [NOAA Fisheries Glossary (2006)](https://spo.nmfs.noaa.gov/sites/default/files/tm69.pdf), entry Projection |
| base model | The fit with which the sensitivity runs are compared | [Karp et al. (2022)](https://spo.nmfs.noaa.gov/sites/default/files/TMSPO240A.pdf), page 1 |

<h2 id="terms-simulation">Simulation</h2>

| Term | Meaning in ALSCL | Source |
|---|---|---|
| operating model | Model that generates the simulated population and survey data | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.3 |
| age-based, length-based operating model | Operating model that follows the population by age, or by length and age | [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), caption of figure 3 |
| true value (`truth`) | Value used to generate a simulated data set | [Stock and Miller (2021)](https://doi.org/10.1016/j.fishres.2021.105967), section 2.3 |
| self-test | Simulating data from a fit and refitting the same model to them | [Deroba et al. (2015)](https://doi.org/10.1093/icesjms/fst237), page 22 |
| original fit | The fit from which data are simulated and refits start | [Stock and Miller (2021)](https://doi.org/10.1016/j.fishres.2021.105967), section 2.3 |
| simulation from the fitted model | Drawing new survey data from a fit | [WHAM example 10](https://timjmiller.github.io/wham/articles/ex10_simulation.html), introduction |
| parametric bootstrap | Refitting to many data sets simulated from the fitted model | [Stock Synthesis user manual](https://nmfs-ost.github.io/ss3-doc/SS330_User_Manual_release.html), section 12.8 |
| relative error, relative bias | (Estimate - true value) / true value, and its mean over the replicates | [Stock and Miller (2021)](https://doi.org/10.1016/j.fishres.2021.105967), section 2.3; [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673), section 2.3 |
| coverage | Proportion of replicates whose interval contains the true value | [Morris et al. (2019)](https://arxiv.org/abs/1712.03198), page 15 |
| root mean squared error (RMSE) | Square root of the mean squared difference | [Carvalho et al. (2021)](https://doi.org/10.1016/j.fishres.2021.105959), section 2.2 |

<h2 id="terms-computation">Computation</h2>

These terms describe how TMB and R compute a fit. The [speed settings](speed.html) use them.

| Term | Meaning in ALSCL | Source |
|---|---|---|
| Laplace approximation | Approximation of the integral over the random effects, with which TMB computes the marginal likelihood | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 3, equation 3 |
| inner optimization | Search for the most likely random effects at given values of the fixed-effect parameters, repeated at every evaluation of the marginal likelihood | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 4 |
| automatic differentiation (AD) | Computation of the derivatives of the likelihood from the algorithm that computes it | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 4 |
| AD library (`framework`) | Software with which TMB computes derivatives, CppAD or TMBad | [TMB manual, `compile()`](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#compile), section "Selecting the AD framework" |
| tape | Record of the operations of the likelihood, from which the AD library computes the derivatives | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 4 |
| Hessian matrix | Matrix of second derivatives of the objective function; its inverse at the estimates gives the covariance matrix of the fixed-effect parameters | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 3, equation 2; page 4, equation 5 |
| ADREPORT quantity | Quantity that the model reports with `ADREPORT()`, so that TMB computes its standard error by the delta method | [TMB manual, `sdreport()`](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#sdreport) |
| parallel, sequential calculation | Calculation on several cores at the same time; calculation of one part after another on one core | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 11; [R manual, `mclapply()`](https://stat.ethz.ch/R-manual/R-devel/library/parallel/html/mclapply.html) |
| forked processes | Copies of the running R session made by the operating system; not available on Windows | [R manual, `mclapply()`](https://stat.ethz.ch/R-manual/R-devel/library/parallel/html/mclapply.html) |
| socket workers | New R processes that run in parallel and exchange data with the main session over sockets | [R manual, `makeCluster()`](https://stat.ethz.ch/R-manual/R-devel/library/parallel/html/makeCluster.html) |
| BLAS library | Library that R calls for calculations with matrices (Basic Linear Algebra Subprograms), for example OpenBLAS | [R Installation and Administration](https://cran.r-project.org/doc/manuals/r-release/R-admin.html#Linear-algebra), section A.3 |
| thread | Part of a process that runs at the same time as its other parts and shares their memory; a BLAS library can share one matrix calculation among several threads | [vignette of the R package parallel](https://stat.ethz.ch/R-manual/R-devel/library/parallel/doc/parallel.pdf), page 1 |
| speed-up | Time taken with one setting divided by the time taken with another; a speed-up of 2 means twice as fast | [Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660), page 14 |

<h2 id="terms-described">Quantities described in words</h2>

No published name was found for the quantities below, or the name found has another meaning. The documentation therefore states what they are:

- the first length bin has no lower bound and the last has no upper bound;
- catch divided by its mean over the time steps (in some data-limited methods, relative catch means catch multiplied by catchability);
- recruitment relative to its median, and F relative to its median, both the exponential of a deviation;
- the maximum F over length bins;
- a fit saved with `save_assessment()`.

<h2 id="terms-chinese">Sources of the Chinese terms</h2>

The Chinese page gives a Chinese source for each Chinese term, mainly the nomenclature approved by the China National Committee for Terminology in Science and Technology and papers in Chinese fisheries journals.
