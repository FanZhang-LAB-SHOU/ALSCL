# Methods and data sources

Use this guide to trace a calculation to its source. The meaning and the source of each technical term are listed in [Terms and their sources](glossary.html). The [model equations](model-theory.html) describe how the package implements each assumption. When reporting an assessment, identify the inputs and constraints you chose for your stock.

<h2 id="models">Population models and growth</h2>

[Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673) describe ALSCL in section 2.1 and ACL in Appendix S1B. Compare equations 6-8 and 11 with the package settings for growth, process variation and initial numbers at age. By default, the initial log-number-at-age deviations in the package accumulate across ages. The paper specifies separate deviations by age.

[Dong et al. (2025)](https://doi.org/10.3354/meps14923) modelled total mortality (Z) in Antarctic krill, assuming negligible fishing mortality. See equation 5 and [supplementary Text S1](https://www.int-res.com/articles/suppl/m769p001_supp.pdf). In an ALSCL package fit, you supply natural mortality (M) and estimate fishing mortality (F).

[Francis (1988)](https://doi.org/10.1139/f88-115) distinguishes growth increments from lengths measured at known ages. To compare ACL and ALSCL with fish aged in the survey, use the means from `length_at_age(fit, "survey")`. The [FAO growth chapter](https://www.fao.org/4/x5685e/x5685e03.htm) defines t₀ as the theoretical age at zero length.

<h2 id="mortality">Natural mortality</h2>

[Lorenzen (2022)](https://doi.org/10.1016/j.fishres.2022.106454), section 4.2, discusses when M varies approximately inversely with length. [Lorenzen et al. (2022)](https://doi.org/10.1016/j.fishres.2022.106327), table 2, estimate a common log-log slope of −0.97 in the pooled data with a separate intercept for each population. The default exponent of −1 in `lorenzen_M()` is an approximation. Check the implied rates for the smallest fish.

[Then et al. (2015)](https://doi.org/10.1093/icesjms/fsu136), table 3, give an empirical estimate of annual M from maximum age in years. [Hamel and Cope (2022)](https://doi.org/10.1016/j.fishres.2022.106477), equation 7, propose a lognormal prior with median 5.40 divided by maximum age. Their value of 0.31 describes the proposed standard deviation of log M under an assumption about estimation error.

<h2 id="survey">Survey catchability and fishing mortality</h2>

[Cook (2013)](https://doi.org/10.1016/j.fishres.2013.01.003) discusses how priors and constraints affect inference from survey indices. [Thompson (1994)](https://doi.org/10.1139/f94-265) shows how natural mortality and the shape of a particular age-based selectivity curve can be confounded. In a length-based analysis, compare plausible catchability curves in a sensitivity analysis.

[Fraser et al. (2007)](https://doi.org/10.1093/icesjms/fsm145), figure 2 and the appendix, describe length-dependent catchability for the North Sea survey in **quarter 3**. In the [quarter 1 whiting case](case-north-sea-whiting.html), the two lengths on the ascending limb, 10 and 14 cm, are assumptions.

[Williams and Shertzer (2015)](https://repository.library.noaa.gov/view/noaa/4847/noaa_4847_DS1.pdf#page=11), equations 14a-15, define apical F, the maximum F over ages, and give the Baranov catch equation. For F at length, ALSCL plots take the maximum F over length bins. Check the grouping before comparing peaks. See [FAO section 3.1.1](https://www.fao.org/4/x8923e/X8923E03.htm) for the distinction between catch, landings and discards.

<h2 id="validation">Fitting and validation</h2>

[Subbey (2018)](https://doi.org/10.1093/icesjms/fsy044) explains why optimizations from several sets of starting values can reach the same local minimum. [Punt (2023)](https://doi.org/10.1016/j.fishres.2023.106642), section 2.3, discusses imprecise estimates of process variance. Inspect the gradient, curvature and bounds, then vary uncertain fixed inputs.

[Deroba et al. (2015)](https://doi.org/10.1093/icesjms/fst237) and [Stock and Miller (2021)](https://doi.org/10.1016/j.fishres.2021.105967), section 2.3 of the latter, describe simulation tests. With `self_test()` the same model generates and fits the data. The test measures recovery under those assumptions. A separate test can examine a different generating model.

[Carvalho et al. (2021)](https://doi.org/10.1016/j.fishres.2021.105959), sections 2.1-2.4, discuss model diagnostics and prediction. In the [validation example](case-model-validation.html), `hindcast_model()` compares predictions on a log scale against a [naïve forecast](https://otexts.com/fpp3/toolbox.html) that repeats the last positive training observation in each length bin.

<h2 id="computation">Computation</h2>

[Kristensen et al. (2016)](https://arxiv.org/abs/1509.00660) describe TMB, which computes the Laplace approximation of the marginal likelihood, its derivatives and the delta-method standard errors. [Speed settings](speed.html#sources) lists the source of each calculation that shortens a fit and says which parts are specific to ALSCL.

<h2 id="data">Example datasets</h2>

The [yellowtail flounder](https://www.fisheries.noaa.gov/species/yellowtail-flounder) example uses **simulated** observations. For measured survey indices, see the [North Sea whiting case](case-north-sea-whiting.html). [ICES WGNSSK (2026), chapter 22](https://doi.org/10.17895/ices.pub.32676345.v2), tables 22.14 and 22.15, give maturity and natural mortality by age. [Assessment 22488](https://standardgraphs.ices.dk/ViewSourceData.aspx?key=22488) supplies the annual comparison series.

Consult the [ICES Data Policy (2025)](https://doi.org/10.17895/ices.pub.8883) and the [data record](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/data-raw/whiting_example/SOURCE.txt) for attribution, extraction dates, age groups and transformations. The fitted examples are analyses by the package authors.
