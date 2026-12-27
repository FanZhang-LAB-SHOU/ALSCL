# Model principles

[Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673) describe ALSCL in the main text and the age-structured comparison model, ACL, in Appendix S1B. The equations below use the package's time units and parameterization. To check the age-length transition matrix and the growth transition matrix in step 1, use the ALSCL fit `b` from [Understand your first fit](first-model.html). Step 2 shows how to convert annual mortality rates to the model time step.

<h2 id="equations">The equations</h2>

<h3 id="dynamics">Population dynamics</h3>

Let $`i=1,\ldots,A`$ index age classes, with actual age $`a_i=a_{rec}+(i-1)\Delta t`$, and let $`t`$ index time steps. ACL advances survivors by age, introduces recruitment in the first class, and retains survivors in the oldest plus group:

```math
N_{1,t}=R_t,\qquad Z_{i,t}=M+F_{i,t},
```

```math
N_{i+1,t+1}=N_{i,t}\exp(-Z_{i,t}),\qquad i=1,\ldots,A-2,
```

```math
N_{A,t+1}=N_{A-1,t}\exp(-Z_{A-1,t})+N_{A,t}\exp(-Z_{A,t}).
```

M and F are instantaneous rates per time step. A quarterly model uses `growth_step=0.25` and quarterly mortality rates; the growth parameter $`k`$ is annual.

The natural mortality rate can also be supplied by age class and time step, as a matrix with one row per age class and one column per time step, or one column that is used for every time step. $`M_{i,t}`$ then replaces $`M`$:

```math
Z_{i,t}=M_{i,t}+F_{i,t}.
```

The survival and plus-group equations keep their form, so in the plus group the fish that enter from age class $`A-1`$ and the fish already in it each die at the rate of their own age class. ACL does not accept M by length. It follows numbers at age only and assigns lengths from the length-at-age distribution in every time step, so fish do not keep their length and a rate by length cannot be applied to them.

<h3 id="fishing">Fishing mortality</h3>

ACL estimates F by age, whereas ALSCL estimates F by length. With $`s`$ denoting the age or length class, both use separable AR(1) × AR(1) deviations in log F:

```math
F_{s,t}=\exp(\mu_F+d_{s,t}),\qquad
\mathrm{Cov}(d_{s,t},d_{s-h,t-j})=\sigma_F^2\phi_S^{|h|}\phi_T^{|j|}.
```

Here $`\sigma_F`$ is the marginal SD in TMB's scaled, separable AR(1) density, and the correlation parameters describe dependence across groups and time. The expression already contains the marginal variance, so it needs no further division by $`1-\phi^2`$ factors, which belong to innovation-variance parameterizations. The natural mortality rate M is not estimated. It is supplied as a single number, as a matrix by age class and time step or, for ALSCL, as a vector by length bin ([Prepare your survey data](data-preparation.html#bundle)).

The survey index of a time step measures abundance at its start, so F of a time step affects the index only from the next time step on, and no later survey observation informs F of the last time step $`T`$. With freely estimated F deviations, as in the default `map`, the estimate of $`d_{s,T}`$ is the AR(1) prediction $`\phi_T d_{s,T-1}`$ from the estimate of the time step before. Its standard error combines the process error of time step $`T`$ with the uncertainty of $`d_{s,T-1}`$ and of the estimated fixed-effect parameters (the parameters other than the deviations), which the data of earlier time steps inform. A `map` that ties $`d_{s,T}`$ to the deviation of an earlier time step gives both one value, which the survey informs through the earlier time step. A `map` that fixes $`d_{s,T}`$ keeps its fixed value. In these two cases F of the last time step is not an AR(1) prediction. `extract_estimates()` marks the last time step as `extrapolated` in every case: the column gives the position in time, not how F was obtained.

In a test with four annual time steps, every parameter except mean log recruitment and the F deviations was fixed. ACL with `F_structure = "year"`, $`\phi_T=0.2`$ and `map$dev_log_F = factor(c(1, 2, 3, 3))` estimated F = 0.640 in time steps 3 and 4, whereas an AR(1) prediction from time step 3 gives 0.349. With the last survey observation set to 1.2 instead of 0.7 times the index expected at the starting values, F in both time steps was 0.160. ALSCL behaved the same way. Without the tie, with $`\phi_T=0.9`$ and the larger last observation, F in time step 4 was 0.197 with a standard error of 0.0785; the process error of time step 4 alone gives 0.0687.

<h3 id="recruitment">Recruitment</h3>

The fitted models use AR(1) log recruitment deviations. The stationary representation with marginal SD $`\sigma_R`$ is:

```math
R_t=\exp(\mu_R+r_t),\qquad
r_1\sim N(0,\sigma_R^2),\qquad
r_{t+1}=\phi_R r_t+\eta_t,\quad
\eta_t\sim N\!\left(0,\sigma_R^2(1-\phi_R^2)\right).
```

$`\exp(\mu_R)`$ is the median recruitment; the arithmetic mean also includes the variance of $`r_t`$. The full `sim_data()` operating model uses Beverton-Holt stock-recruitment with random deviations, a recruitment process of its own.

<h3 id="initial">Initial conditions</h3>

Initial recruitment $`R_1`$ defines the youngest class of the first time step; the other classes follow a recursive decline with an initial mortality rate and the initial log-number-at-age deviations $`u`$:

```math
\log N_{1,1}=\log R_1,\qquad
\log N_{i,1}=\log N_{i-1,1}-Z_{init}+u_{i-1},\quad
u_{i-1}\sim N(0,\sigma_{N0}^2).
```

Therefore $`\log N_{i,1}=\log R_1-(i-1)Z_{init}+\sum_{j=1}^{i-1}u_j`$: the initial log abundance of a class contains the cumulative sum of the deviations of the younger classes, so the total deviations of neighboring classes are correlated. ALSCL allocates these initial numbers across length using the age-length transition matrix. In the original structure, which is the default, the plus group of the first time step holds one cohort. The `structure` argument offers an equilibrium plus group and, for ALSCL, initial lengths at age built from the growth transition matrix ([Choose the fitting settings](fitting-controls.html#structure)). With `structure = list(initial_deviations = "independent")` the deviations are independent by age class, as in Equation 11 of the paper: $`\log N_{i,1}=\log R_1-(i-1)Z_{init}+u_i`$ for every age class $`i`$, the first included, with $`u_i\sim N(0,\sigma_{N0}^2)`$ ([Differences between the package and the paper](#difference-initial)).

<h3 id="pla">Age-length transition matrix (ACL)</h3>

Length conditional on age follows a normal distribution whose mean is defined by the von Bertalanffy curve:

```math
\mu_i=L_\infty\left[1-e^{-k(a_i-t_0)}\right],\qquad
\sigma_i=CV_L\mu_i,
```

```math
p_{l|i}=\Phi\!\left(\frac{UB_l-\mu_i}{\sigma_i}\right)
       -\Phi\!\left(\frac{LB_l-\mu_i}{\sigma_i}\right),\qquad
N_{l,t}=\sum_i p_{l|i}N_{i,t}.
```

`pla` is the age-length transition matrix. It stores the probabilities of each length bin at a given age. Use `plot_pla()` to display them. The bin boundaries must match the survey. Appendix S1A, Equation A2, approximates the integral using a fourth-order Taylor expansion about the bin midpoint. The package takes differences of normal cumulative probabilities, uses upper-tail probabilities for bins in the right tail and normalizes each column.

<h3 id="growth">Growth transition matrix (ALSCL)</h3>

ALSCL retains length, age and time in $`N_{l,i,t}`$. Entry $`G_{j,l}`$ is the probability of moving from source length bin $`l`$ to destination bin $`j`$. Survival and growth for ordinary age classes follow:

```math
N_{j,i+1,t+1}=\sum_l G_{j,l}N_{l,i,t}\exp[-(M+F_{l,t})].
```

The plus group combines survivors and growth from the preceding and oldest age classes. Recruitment enters the youngest class with its length distribution. Columns of G sum to one, shrinkage is excluded, and the largest bin absorbs the right-tail probability.

With M by age class and time step or by length bin, the rate $`M_{l,i,t}`$ of length bin $`l`$, age class $`i`$ and time step $`t`$ replaces $`M`$. A matrix by age and time step gives one rate to all lengths of an age class, and a vector by length gives one rate to all age classes and time steps of a length bin. The ordinary age classes and the plus group then follow:

```math
N_{j,i+1,t+1}=\sum_l G_{j,l}N_{l,i,t}\exp[-(M_{l,i,t}+F_{l,t})],\qquad i=1,\ldots,A-2,
```

```math
N_{j,A,t+1}=\sum_l G_{j,l}\left\{N_{l,A-1,t}\exp[-(M_{l,A-1,t}+F_{l,t})]+N_{l,A,t}\exp[-(M_{l,A,t}+F_{l,t})]\right\}.
```

Growth increments use the following smooth decreasing mean, with SD $`CV_G\mu_{\Delta L}`$:

```math
\mu_{\Delta L}(L)=\frac{\Delta t(1-e^{-k})L_\infty}
{1+\exp\!\left(-\log(19)\frac{L-0.5L_\infty}{0.05L_\infty-0.5L_\infty}\right)}.
```

The default uses the logistic curve in Equation 6 of Zhang and Cadigan (2022). The package sets the [two characteristic lengths](#difference-increment), [scales the increment by the time step](#difference-step) and starts fish at the bin midpoint. With `structure = "von_bertalanffy"`, ALSCL assumes starting lengths are uniform within the bin and uses a von Bertalanffy increment whose remaining growth $`L_\infty-L`$ is smoothed, so that the increment stays positive and differentiable. This option also changes two initial conditions ([Choose the fitting settings](fitting-controls.html#structure)). With $`s=0.01L_\infty`$, the increment is

```math
\mu_{\Delta L}(L)=\left(1-e^{-k\Delta t}\right)s\log\!\left[1+\exp\!\left(\frac{L_\infty-L}{s}\right)\right].
```

The package uses $`L_\infty-L`$ itself when $`(L_\infty-L)/s`$ exceeds 30. At lengths more than 5% of $`L_\infty`$ below $`L_\infty`$, the increment is within 0.2% of the von Bertalanffy increment $`(L_\infty-L)(1-e^{-k\Delta t})`$. Closer to $`L_\infty`$ it is larger, and above $`L_\infty`$ it declines towards zero without becoming negative. With $`L_\infty=60`$, $`k=0.2`$ per year and $`\Delta t=1`$, the increment at $`L=59.4`$ is 0.143 instead of 0.109, and at $`L=60`$ it is 0.075 instead of zero. $`L_\infty`$ is therefore the asymptotic length of the von Bertalanffy curve, not a hard upper limit: in the model, fish can grow slightly beyond it.

`pla` gives the length distribution at a given age. `G` gives the distribution one step later for a given starting length bin. ALSCL reports fishing mortality by length (`FL`) and derives fishing mortality by age (`FA`) from cohort survival.

The reported `FA` and total mortality at age (`ZA`) exclude the plus group and the final time step. Use `extract_estimates(fit, "FA")` for the full series. It fills the remaining cells using numbers at length and age (`NLA`) and mortality at length (`ZL`) when M is constant. When the fit reports `M_LAY`, the calculation uses `NLA`, `FL` and `M_LAY`.

When M varies with age or length, F at age and total mortality at length need a definition, because fish of one age have different lengths and fish of one length have different ages. Total mortality at age (`ZA`) is the decline of the numbers of an age class over the time step, and F at age (`FA`) is that rate minus the mean of M over lengths, weighted by the numbers at length of that age class:

```math
Z^{A}_{i,t}=\log\sum_l N_{l,i,t}-\log\sum_l N_{l,i,t}\exp[-(M_{l,i,t}+F_{l,t})],\qquad
F^{A}_{i,t}=Z^{A}_{i,t}-\frac{\sum_l N_{l,i,t}M_{l,i,t}}{\sum_l N_{l,i,t}}.
```

`FA` is a summary derived from the fit. The population dynamics and the catch use F at length (`FL`), and `FA` enters neither. `FA` can be negative when M varies across the lengths of an age class. Let $`Z^{0}_{i,t}`$ be the rate at which the age class would decline without fishing, and $`F^{S}_{i,t}`$ the rate that compares its survival with and without fishing:

```math
Z^{0}_{i,t}=\log\sum_l N_{l,i,t}-\log\sum_l N_{l,i,t}\exp(-M_{l,i,t}),\qquad
F^{S}_{i,t}=\log\frac{\sum_l N_{l,i,t}\exp(-M_{l,i,t})}{\sum_l N_{l,i,t}\exp[-(M_{l,i,t}+F_{l,t})]}=Z^{A}_{i,t}-Z^{0}_{i,t},
```

```math
F^{A}_{i,t}=F^{S}_{i,t}-\left(\bar M_{i,t}-Z^{0}_{i,t}\right),\qquad
\bar M_{i,t}=\frac{\sum_l N_{l,i,t}M_{l,i,t}}{\sum_l N_{l,i,t}}.
```

$`Z^{0}_{i,t}`$ averages survival over lengths before the logarithm is taken, so it is never larger than the weighted mean $`\bar M_{i,t}`$, and the two are equal when M is the same at all lengths of the age class. $`F^{S}_{i,t}`$ is zero without fishing, is never negative and equals F when F is the same at all these lengths. `FA` is therefore never larger than $`F^{S}_{i,t}`$, and it is negative when $`F^{S}_{i,t}`$ is smaller than $`\bar M_{i,t}-Z^{0}_{i,t}`$.

In a fit of `YTF_example` with `F_structure = "year"` and M by length from `lorenzen_M(mid, M_ref = 0.35, L_ref = 40)`, where `mid` holds the length-bin midpoints, 20 of the 300 values of `FA` were negative, all at age 1. In 2014, F was 0.0149 at all lengths, so $`F^{S}_{i,t}`$ at age 1 was 0.0149. $`Z^{0}_{i,t}`$ was 1.3237 and $`\bar M_{i,t}`$ was 1.3675 per year, and their difference of 0.0438 made `FA` equal to -0.0289. The fit passed the convergence diagnostics (checks of the gradient, the Hessian and covariance matrix, and parameters at a bound or limit); these checks do not make `FA` a fishing mortality rate.

Do not read a negative `FA` as a negative fishing mortality rate, and do not set it to zero. Read `FL` and `M_LAY` to see which lengths cause it. The package does not report $`F^{S}_{i,t}`$. It can be calculated from `NLA`, `FL` and `M_LAY` of the fit, and the standard errors of `FA` do not apply to it.

Total mortality at length (`ZL`) is F at length plus the mean of M over age classes, weighted by the numbers at age of that length bin:

```math
Z^{L}_{l,t}=F_{l,t}+\frac{\sum_i N_{l,i,t}M_{l,i,t}}{\sum_i N_{l,i,t}}.
```

`ZL` summarizes rates over ages. When M varies by age, individual age classes can have different rates from this average. With a single M the definitions reduce to `FA = ZA - M` and `ZL = FL + M`. When supplied by age and time step or by length, M is recorded in `M_LAY` by length bin, age class and time step.

<h3 id="derived">Derived quantities</h3>

Mean individual weight $`w_{l,t}`$ and maturity proportion $`m_{l,t}`$ convert abundance into biomass and spawning stock biomass (SSB) at length and their totals:

```math
b_{l,t}=N_{l,t}w_{l,t},\qquad sb_{l,t}=b_{l,t}m_{l,t},\qquad
B_t=\sum_l b_{l,t},\qquad SSB_t=\sum_l sb_{l,t}.
```

`CN` and `CB` are the derived fishery catch in numbers and catch in weight, distinct from the input survey index. Biomass units depend on the weight units and the abundance scale. The abundance scale is the scale of the survey index divided by the survey catchability used in the fit. With the default logistic curve, catchability has a fixed maximum of 1 (next section), and the scale is that of the index for fully caught lengths. Abundance, biomass, SSB, recruitment, `CN` and `CB` are absolute only when the index is an absolute abundance estimate; with a relative index they are relative values.

Catch follows from the Baranov catch equation with the estimated F, the estimated abundance and the supplied M. No catch data enter the likelihood. Catch is calculated by age class in ACL and by length bin and age class in ALSCL:

```math
C_{i,t}=N_{i,t}\frac{F_{i,t}}{Z_{i,t}}\left(1-e^{-Z_{i,t}}\right),\qquad
C_{l,i,t}=N_{l,i,t}\frac{F_{l,t}}{F_{l,t}+M_{l,i,t}}\left(1-e^{-(F_{l,t}+M_{l,i,t})}\right).
```

`CN` is the sum of catch over the groups of a time step, and `CB` of an ALSCL fit is the sum of catch at length multiplied by weight at length. The level of F and of catch depends on the supplied M and survey catchability ([Survey observations](#survey)). Three functions return quantities for comparison with age readings and with other assessments of the stock. `length_at_age()` returns the mean and standard deviation of length for each age class and time step. `ssb_at_age()` returns SSB from a maturity ogive by age. `relative_catch()` returns catch divided by its mean over the time steps. [Assessment workflows](assessment-workflows.html#outputs) shows how to use them.

<h3 id="survey">Survey observations</h3>

Let $`I_{l,t}`$ denote the survey index and $`N_{l,t}`$ population abundance. Survey observations follow a lognormal model:

```math
\log I_{l,t}=\log q_l+\log N_{l,t}+\epsilon_{l,t},\qquad
\epsilon_{l,t}\sim N(0,\sigma_I^2),
```

```math
q_l=\left[1+\exp\!\left(-\log(19)\frac{L_l-L_{50}}{L_{95}-L_{50}}\right)\right]^{-1}.
```

`sel_L50` and `sel_L95` fix survey catchability at 0.5 and 0.95 at the specified lengths, and catchability approaches 1 for large fish; they describe the survey, and fishery selectivity is a separate quantity. No catchability scale is estimated; multiplying the index by a constant multiplies the abundance, biomass, recruitment and catch estimates by the same constant and leaves fishing mortality unchanged. `exp(report$Elog_index)` is the original-scale median; the arithmetic mean also includes $`\exp(\sigma_I^2/2)`$.

To supply survey catchability directly, set `survey_q` to a vector by length or a matrix by length and time step, for example after a change of survey gear. `survey_q_age` gives survey selectivity at age, $`q^A_i`$. Its values multiply survey catchability at length, may be any positive number and are not rescaled to a maximum of one. Let $`N_{l,i,t}`$ denote numbers at length and age in each time step ($`p_{l\mid i}N_{i,t}`$ in ACL). The observation model then becomes

```math
\log I_{l,t}=\log q_{l,t}+\log\sum_i q^{A}_i N_{l,i,t}+\epsilon_{l,t}.
```

By default $`q_{l,t}=q_l`$ follows the logistic curve and $`q^A_i=1`$. Zhang and Cadigan (2022, Section 2.2) fixed the survey catchability curve to set the abundance scale because the survey alone could not determine both. The package uses supplied values without rescaling. In `survey_catchability()` the logistic curve approaches 1 and the dome-shaped curve has a peak of 1. The largest value at the sampled bin midpoints can be below 1 in either case.

Consider a single cohort before it enters the plus group. Ignore observation error and let its age-specific index be $`I_{i,t}=q_iN_{i,t}`$. The decline in its log index over one time step is

```math
\log(I_{i,t}/I_{i+1,t+1})=Z_{i,t}-\log(q_{i+1}/q_i).
```

If catchability falls with age, assuming it is constant can make mortality appear higher in this example. A length bin can contain several cohorts. The equation for a single cohort cannot predict the direction of bias from a dome-shaped catchability curve in a length-based survey.

[Cook (2013)](https://doi.org/10.1016/j.fishres.2013.01.003) discusses how fishery selectivity, natural mortality and survey catchability can be confounded in survey-only assessments. In the specific age-based model of [Thompson (1994)](https://doi.org/10.1139/f94-265), the shape parameter of the exponential-logistic selectivity curve and M could not be determined separately.

Zhang and Cadigan (2022, Sections 2.2 and 4.3) estimated trends in stock size and catch. They obtained the level of F by separating total mortality into F and an assumed M. Report F together with the assumed M and survey catchability, and test how sensitive the estimates are to both ([Judge whether a fit can be used](diagnostics.html#sensitivity)).

A separate package example illustrates the effect of M. For Norway pout in the first-quarter North Sea International Bottom Trawl Survey, the rank correlation between ALSCL and International Council for the Exploration of the Sea (ICES) estimates of F was 0.24 with constant M and 0.64 with age- and year-specific M from the ICES assessment.

<h3 id="estimation">Estimation and uncertainty</h3>

TMB uses automatic differentiation and a Laplace approximation for the random effects, which are the recruitment deviations, the F deviations and the initial log-number-at-age deviations; R's `nlminb()` optimizes the fixed-effect parameters. `sdreport()` obtains approximate standard errors from local curvature and the delta method. Plotted 95% intervals are pointwise, and only the estimated parameters contribute to them. `YTF_example` fixes growth and some process parameters, so its growth curve has no interval (`plot_VB(se = TRUE)` warns and draws no interval) and the other intervals are conditional on the fixed values. Growth intervals describe the uncertainty of the mean curve; individual fish scatter around it with $`CV_L`$. Read the Hessian, bound and gradient checks before interpreting any interval.

<h2 id="paper-differences">Differences between the package and the paper</h2>

The five comparisons below use the main text and Appendix S1 of [Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673) and the package's TMB templates. Some equations use different parameterizations. Other choices, such as the two lengths in the growth increment, are left open by the paper. The comparison concerns the published model description. The authors' original code was not checked.

The other equations are those of the paper. A [test of the package](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/tests/testthat/test-paper-equations.R) calculates the likelihood of ALSCL in R from Equations 1-3 and 5-12 of the paper, one age class at a time, and that of ACL from Appendix S1B. The compiled models agree with it to rounding, ALSCL with [both algorithms](speed.html#algorithm). In three places where the paper leaves the choice open, the test follows the package: the values of the two lengths in Equation 6, time steps shorter than a year, and no shrinkage (the probability of ending in a smaller length bin is added to the bin of origin). The deviations of the first time step are checked in the form of Equation 11 and in the default form of the package.

<h3 id="difference-sd">Standard deviations of the F and recruitment processes</h3>

In the package, $`\sigma_F`$ and $`\sigma_R`$ are marginal standard deviations of the [log F deviations](#fishing) and [log recruitment deviations](#recruitment). Equation 7 of the paper gives the covariance of log F over length and time in ALSCL. Appendix S1B gives the corresponding form over age and time in ACL. The text after Equation 8 gives the stationary variance for recruitment. With subscript p denoting the paper's innovation scale, the conversion is

```math
\sigma_F^2=\frac{\sigma_{F,p}^2}{(1-\phi_S^2)(1-\phi_T^2)},\qquad
\sigma_R^2=\frac{\sigma_{R,p}^2}{1-\phi_R^2}.
```

$`\phi_S`$ is the lag-one correlation of log F deviations across ages (ACL) or lengths (ALSCL). $`\phi_T`$ and $`\phi_R`$ are the lag-one correlations over time of log F and log recruitment deviations. With `F_structure = "year"`, omit the factor containing $`\phi_S`$.

The parameterizations describe the same covariance when converted consistently. If a correlation changes while a standard deviation is fixed on one scale, its value on the other scale changes. Check bounds and fixed values as well as starting values when comparing fits.

To compare a standard deviation with a value in the paper, multiply an estimate of the package by $`\sqrt{(1-\phi_S^2)(1-\phi_T^2)}`$ for F, or by $`\sqrt{1-\phi_R^2}`$ for recruitment, and divide a value from the paper by the same factor before using it as a starting value or a fixed value. The simulator `sim_data()` takes innovation standard deviations (`F_sd`, `std_logR`). Its F process has the time dimension only, so `F_sd = 0.2` with `F_ar = 0.75` is a marginal standard deviation of 0.2 / sqrt(1 - 0.75^2) = 0.302, the value that `YTF_example` fixes.

<h3 id="difference-sd-fixed">The standard deviation of the F process is fixed by default</h3>

Section 2.1, after Equation 7, lists the variance of the ALSCL log F process among the parameters to estimate. Appendix S1B gives the corresponding process for ACL. Its covariance equation uses an F subscript, although the list of parameters uses Z subscripts for the mean and variance.

The package's default `map` fixes the marginal standard deviation at its starting value in both models (`log_sigma_log_F` in ALSCL and `log_std_log_F` in ACL, stored on the log scale). Without a species preset, `create_parameters()` sets the standard deviation to 1 for ALSCL and 0.8 for ACL. For both models the presets use 0.8 for `"flatfish"`, 0.5 for `"tuna"` and 1 for `"krill"`. `YTF_example` has its own setting of 0.302.

The paper also lists the two correlations of log F among the parameters to estimate. ALSCL estimates them by default. ACL fixes them at their starting value of 0.75 (`logit_log_F_a` and `logit_log_F_y`). Without a stored `map`, `map = list(logit_log_F_a = NULL, logit_log_F_y = NULL)` estimates them.

The default preserves earlier fits. How well the data support estimation of process variances depends on the stock and model, as [Stock and Miller (2021)](https://doi.org/10.1016/j.fishres.2021.105967) found in their WHAM analysis of five stocks. [Punt (2023, Section 2.3)](https://doi.org/10.1016/j.fishres.2023.106642) notes that estimating too many random processes can lead to estimates of zero for some variances. These findings motivate a sensitivity check.

To test this assumption, copy the stored `map` and replace only the relevant entry with a named `NULL`. For ACL, use `cfg <- x$fit_config$acl`, then `cfg$map["log_std_log_F"] <- list(NULL)` and `run_acl(x, map = cfg$map)`. For ALSCL use `x$fit_config$alscl`, `log_sigma_log_F` and `run_alscl()`. A `map` in the call replaces the stored one. Supplying just `map = list(log_std_log_F = NULL)` can therefore remove other constraints.

Compare the objective, convergence diagnostics and stock estimates ([Choose the fitting settings](fitting-controls.html#f-sd)). If the refit fails, report the failed checks and examine starting values, bounds and model assumptions. A single failed fit does not establish that the data cannot determine the standard deviation.

<h3 id="difference-increment">Lengths of the logistic growth increment</h3>

Equation 6 defines $`l_{50}`$ and $`l_{95}`$ as the lengths at which the mean growth increment is 50% and 95% of its maximum. The paper does not specify their values. The package uses $`0.5L_\infty`$ and $`0.05L_\infty`$ respectively ([Growth transition matrix](#growth)). The maturity and survey catchability lengths in Table 2 serve different purposes.

Check the sign when implementing the equation. The text after Equation 6 on page 1123 prints $`(1-e^{k})L_\infty`$ for the maximum increment. This is negative for the positive $`k`$ values in Table 2. The package uses $`(1-e^{-k})L_\infty`$, as in [Dong et al. (2025)](https://doi.org/10.3354/meps14923) after Equation 4.

With an annual time step, the default logistic increment equals the von Bertalanffy increment $`(L_\infty-L)(1-e^{-k})`$ at 5%, 50% and 95% of $`L_\infty`$. At 25% of $`L_\infty`$ the increments are 84% and 75% of the maximum, respectively. At 75% they are 16% and 25%. At $`L_\infty`$ the logistic increment is still 3.7% of its maximum, while the von Bertalanffy increment is zero (0.7% of its maximum with the smoothing of the package). With logistic growth, fish can grow beyond $`L_\infty`$.

The paper chose the logistic form because the von Bertalanffy increment is negative for length bins above $`L_\infty`$. The package keeps the two lengths as part of the original structure. In an ALSCL fit with this structure, do not read $`L_\infty`$ and $`k`$ as the parameters of a von Bertalanffy curve of mean length at age, and do not compare them with a curve fitted to age readings or with an ACL fit. Compare mean length at age from `length_at_age()` ([Assessment workflows](assessment-workflows.html#outputs)). `structure = "von_bertalanffy"` uses the von Bertalanffy increment, smoothed near $`L_\infty`$ ([Growth transition matrix](#growth), [Choose the fitting settings](fitting-controls.html#structure)).

<h3 id="difference-step">Multiplication of the increment by the time step</h3>

The paper uses quarterly steps for bigeye tuna (Section 2.3 and Table 2). It gives $`k`$ per year but no rule for converting Equation 6 to a shorter time step. By default the package multiplies the annual increment by $`\Delta t`$ (`growth_step`). Its scaling factor is $`\Delta t(1-e^{-k})`$. The corresponding von Bertalanffy factor is $`1-e^{-k\Delta t}`$.

For $`k=0.38`$ per year and quarterly steps the factors are 0.079 and 0.091. At a starting length of 76 cm with $`L_\infty=152`$ cm, the two annual increments agree, but the first quarterly increment is 13% smaller under the default. Recalculating the increment at each new length gives 95.9 cm after four quarters, compared with 100.0 cm on the von Bertalanffy curve. This example excludes growth variation and length binning.

With time steps shorter than one year, $`k`$ of the original structure is therefore not the annual growth rate parameter of the von Bertalanffy curve, and values of $`k`$ from fits with different time steps are not comparable. The package keeps the multiplication as part of the original structure. `structure = "von_bertalanffy"` uses the exact conversion $`1-e^{-k\Delta t}`$.

<h3 id="difference-initial">Initial log-number-at-age deviations</h3>

Equation 11 gives initial numbers in age class $`a`$ as recruitment times $`\exp[-Z_{init}(a-1)]`$ times a lognormal factor. The main text specifies independent deviations across ages, including the first class and the plus group. Appendix S1B also uses a multiplicative deviation at each age for ACL.

By default the package calculates log numbers in each older age class from the preceding class, subtracts `init_Z` and adds a deviation ([Initial conditions](#initial)). Each deviation therefore affects that age class and all older classes. The variance contributed by these deviations increases with age.

To use independent deviations in `run_acl()` or `run_alscl()`, set `structure = list(initial_deviations = "independent")`. In `sim_data()`, use `pa$structure` ([Choose the fitting settings](fitting-controls.html#structure)). The default `initial_plus_group = "single_cohort"` follows Equation 11 with this option. With `"equilibrium"` the deviation instead multiplies the sum over older cohorts.

In this configuration, first-step recruitment (`Rec`) includes the initial log-number-at-age deviation of the first age class. Its standard error, `plot_recruitment()`, `plot_SSB_Rec()`, `extract_estimates()` and the true recruitment in `self_test()` use the same definition. This deviation does not enter the density of `dev_log_R`. The paper does not specify its relationship to the recruitment deviation in the same time step.

**Package simulation.** A separate test used the `"flatfish"` preset in `initialize_params()` with 15 age classes, 20 annual steps and no burn-in. The standard deviation of the initial log-number-at-age deviations was set to 0.4. Each form generated 20 data sets with matching draws for recruitment, F and survey error. Both ACL and ALSCL were fitted under each form with growth fixed at the true values and the standard deviation of these deviations estimated.

Changing the form in the fit changed the median absolute relative error by at most 0.01 for recruitment, F and most SSB comparisons. For SSB in the first five years of ALSCL, errors ranged from 0.12 to 0.15. The operating model used age-based growth, unlike ALSCL.

The standard deviation estimate reached zero in 40% to 55% of the fits with cumulative deviations and 25% to 30% of the fits with independent deviations. Those fits failed the convergence diagnostics. The negative log marginal likelihood was lower for the independent form in 75% to 80% of data sets under either operating model. In this test, the lower objective did not reliably identify which form generated the data.

**North Sea refits.** With the standard deviation of these deviations fixed at 0.05, switching to independent deviations changed the objective by 0.01 for Norway pout (*Trisopterus esmarkii*) and 0.15 for dab (*Limanda limanda*). When estimated, the standard deviation reached zero for both stocks under the cumulative form and for dab under the independent form. For Norway pout the independent form gave an estimate of 0.40 and passed the convergence diagnostics. The objective decreased by 0.27, SSB in the first five years increased by 1.6% and recruitment decreased by 2.2%.

For whiting in 1983-2002, the estimated standard deviation was 1.22 with cumulative deviations and 1.05 with independent deviations. The objective fell from 245.56 to 240.10. SSB and recruitment changed by less than 2% in the first and last five years.

**What to check.** The cumulative form remains the default for compatibility with earlier fits. The simulation covered one preset, one standard deviation and 20 data sets per operating model. If the estimated standard deviation reaches zero, refit with independent deviations. Compare convergence diagnostics, objectives and estimates for the first few years. Report material differences. Interpret `init_Z` and the standard deviation in the context of the chosen initial conditions.

<h2 id="matrices">1. Check the age-length and growth transition matrices</h2>

```r
# b is an ALSCL fit
pla <- b$report$pla
G <- b$report$G
range(colSums(pla))
range(colSums(G))
stopifnot(
  all(pla >= 0), max(abs(colSums(pla) - 1)) < 1e-8,
  all(G >= 0), max(abs(colSums(G) - 1)) < 1e-8,
  all(G[upper.tri(G)] == 0)
)
```

|Matrix|Meaning|Check|
|---|---|---|
| `pla` |Length bin (row) given age class (column)|Nonnegative with column sums of 1|
| `G` |Destination bin (row) given starting bin (column)|Nonnegative with column sums of 1 and zeros above the diagonal (no shrinkage)|

Both ranges should be 1 to 1 within rounding error. `stopifnot()` returns silently if all checks pass. If it stops, inspect the convergence diagnostics for `b` before interpreting the fit. Use `plot_pla()` to inspect the length distribution at age. In the tuna example below, each column of `G` shows the probabilities of staying in the same bin or growing into larger bins.

![Growth transition matrix of the tuna case](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/cases/tuna_growth_transition.png?raw=true)

A fish can stay in the same bin although it grew, because the bins are discrete. The largest bin absorbs the right tail. Changing the bin boundaries changes both matrices and the meaning of the states.

<h2 id="units">2. Convert annual rates to the model time step</h2>

```r
rec.age <- .25; nage <- 20; growth_step <- .25
ages <- rec.age + (seq_len(nage) - 1) * growth_step
range(ages) # years
M_quarter <- .8 * growth_step
# Sum four quarterly instantaneous rates
F_quarter <- c(.1, .15, .2, .15)
F_annual <- sum(F_quarter)
```

Ages use the stated step. Growth k is annual; M and F are instantaneous rates per time step, so an annual M of 0.8 becomes a quarterly M of 0.2, and survival over a step is $`\exp[-(M+F)]`$. `range(ages)` prints 0.25 and 5. `plot_compare_F_ts()` does not annualize quarterly values. By default it uses the F that each model estimates, F at age for ACL and F at length for ALSCL. `method = "apical"` takes the maximum F over these groups in each time step: apical F, the maximum F over ages, for ACL and the maximum F over length bins for ALSCL. `method = "mean"` takes the unweighted mean.

<h2 id="next">What next</h2>

| What you want to do | Read |
|---|---|
| See which parameters each model estimates and their transformations | [Estimation parameter lists](estimation-parameters.html) |
| Fix or release parameters, choose the F structure | [Choose the fitting settings](fitting-controls.html) |
| Fit a quarterly survey | [Annual and quarterly time steps](case-studies.html) |
