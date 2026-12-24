# Growth, mortality and residuals

On this page you plot the growth, the fishing mortality, the fixed natural mortality and survey catchability, the residuals, the deviations of recruitment and fishing mortality, and the length compositions of a fit. You need the fits `a` and `b` of [Understand your first fit](first-model.html). The block below loads ggplot2 and patchwork, which some sections use.

```r
library(ggplot2)
library(patchwork)
```

## Mean length at age

```r
# Simulated age readings, not observations from the paper
set.seed(42)
ref <- data.frame(Age = rep(1:15, each = 5))
ref$Length <- VB_func(60, .2, 1/60, ref$Age) + rnorm(nrow(ref), 0, 2)
# Assign each length to its model length bin before averaging
ref$Mid <- b$len_mid[findInterval(ref$Length, b$len_border) + 1]
readings <- data.frame(age = 1:15,
  mean_length = as.numeric(tapply(ref$Mid, ref$Age, mean)),
  sd_length = as.numeric(tapply(ref$Mid, ref$Age, sd)))
# Draw this figure
plot_VB(b, observed = readings, parameter_curve = TRUE)
```

[![Mean length at age](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/VB.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/VB.png?raw=true)

For an ALSCL fit, `plot_VB()` shows mean length at age calculated from the fitted numbers at length and age and averaged over the time steps (solid line; the values of `length_at_age()`). In ALSCL, `Linf` and `k` set the growth increment at length, and `Linf`, `k` and `t0` set the mean length of recruits, so they are not the parameters of a von Bertalanffy curve of mean length at age ([Model principles](model-theory.html#paper-differences)). The default figure, `plot_VB(b)`, shows the solid line only and has no annotation of `Linf` and `k`. `parameter_curve = TRUE` adds the curve computed from `Linf`, `k` and `t0` as a dashed grey line, named "Curve from the growth parameters" in the legend and in the annotation that gives `Linf` and `k`; with the original structure this curve gives the mean length at age in the first time step and the mean length of recruits in every time step. `observed` adds mean length at age from age readings as points ("Age readings"), here with error bars of one standard deviation on each side. For an ACL fit, `plot_VB(a)` shows the von Bertalanffy curve, which is the mean length at age of that model, with the annotation of `Linf` and `k`.

Each length bin is represented by its midpoint. The last length bin of this example holds all fish above 49 cm and has the midpoint 50 cm, so the mean length of the older age classes levels off at 50 cm, below the dashed curve. For a comparison with age readings, assign the lengths of the aged fish to the length bins of the model, as the code above does, so that both means are calculated in the same way. Use `basis = "survey"` to compare with age readings of fish caught in the survey; the numbers at length are then multiplied by the survey catchability at length. `years` selects the time steps of the mean.

`se = TRUE` draws the 95% interval of the curve computed from `Linf`, `k` and `t0`, which is the curve of the figure for an ACL fit and the dashed curve for an ALSCL fit. All three parameters are fixed in this example, so the curve has no interval, and `se = TRUE` gives a warning and draws the figure without an interval. The model reports no standard error for mean length at age from the fitted numbers, so `se = TRUE` without the dashed curve also gives a warning and no interval. If the growth covariance is unavailable or unusable, the function also warns and draws no interval, keeping the labels, text sizes, breaks and theme you passed.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_VB)

## Mean length at age by time step

```r
# Draw this figure
plot_length_at_age(b, ages = c(2, 5, 8, 11))
```

[![Mean length at age by time step](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/length_at_age.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/length_at_age.png?raw=true)

Each panel shows the mean length of one age class in each time step, from `length_at_age()`. In the first time step of an ALSCL fit with the original structure, every age class has the length distribution given by `Linf`, `k` and `t0`. In later time steps the lengths follow from the growth increments and from mortality at length, so the mean length changes during the first years and then varies with recruitment and fishing. An ACL fit uses one age-length transition matrix and gives horizontal lines. When each panel has its own vertical axis, as with the default `facet_scales = "free"` or with `"free_y"`, the axis of such a panel spans the value plus or minus 5% and has one label, at the value; with `facet_scales = "fixed"` or `"free_x"`, the panels share one vertical axis, labelled as usual. `observed` takes mean length at age by time step from age readings (columns `year`, `age` and `mean_length`, optionally `sd_length`) and draws it as points in the panel of its age class; use `basis = "survey"` for readings of fish caught in the survey. `ages` and `years` select age classes and time steps, and `facet_by = "none"` draws all age classes in one panel.

For a monthly fit, selecting January, April, July and October keeps the monthly time scale. Enter ages in years. With monthly age classes, `ages = 0.083` and an age of 0.083 in `observed` both select the one-month class when it is present.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_length_at_age)

## Distribution of length at age

```r
# Draw this figure
plot_pla(b)
```

[![Distribution of length at age](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/pla.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/pla.png?raw=true)

Each column of the static `pla` matrix gives length-bin probabilities for one age class and sums to one. ACL uses this matrix to convert numbers at age to numbers at length in every time step. ALSCL uses its first column for the lengths of recruits in every time step; subsequent length distributions follow growth and survival. In the first time step of an ALSCL fit with the original structure, every age class takes its own column. With `structure = list(initial_length = "growth")`, part of `structure = "von_bertalanffy"`, only the first column is used, each older age class is the previous one after survival and one growth step, and the model uses no other column of the figure. To obtain the length distribution of an age class at a time step of an ALSCL fit, divide its length vector in `report$NLA` by its sum. It can differ from the figure: in a test with fixed parameters and `initial_length = "growth"`, the mean length of the plus group in the first time step was 37.9 from `pla` and 45.4 from `NLA`. The color shows the probability in each bin, and the last bin includes the upper tail. The horizontal axis shows the fitted ages, and the oldest age, a plus group, is marked "15+". A result saved without age metadata is plotted against the position of the age class, and its axis label reads Age bin.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_pla)

A panel or model group containing only one estimate is shown as a point. With `se = TRUE`, an error bar shows the 95% interval (lognormal by default; see the `interval` argument) because a one-point ribbon has no visible width. This applies to population and fishing-mortality plots and to each model separately in `plot_compare_ts()`. Point size follows the global `point_size` setting of `acl_theme_set()` (default 2.5); in `plot_compare_ts()` it follows the global `compare_point_size` setting, or `point_size` when that is `NULL`. A single-model point takes the color of the line of its plot and its error bar the color of the interval. Grid lines follow the `grid` setting of `acl_theme_set()`.

## ACL fishing mortality over time by age class

`plot_fishing_mortality()` takes its title, axis labels, `x_breaks` and `x_expand` from `acl_theme_set()`, with the title keys `F_year`, `F_age` and `F_length` (`_se` added for interval plots) and the labels `xlab$year`, `xlab$age` or `xlab$length` and `ylab$F`. In age mode the horizontal axis shows the fitted ages, and the plus group is marked as in "15+"; an ALSCL plot with intervals (`se = TRUE`) shows the ages before the plus group. A result saved without age metadata is plotted against the position of the age class, and its default label reads Age bin unless you set `xlab$age`. The default `ylab$F` label states the time basis of the rate, for example "Fishing mortality rate (per year)"; labels and breaks given in the call take precedence. `base_theme` accepts a theme name such as `"theme_bw"` or `"bw"`, a ggplot2 theme object, or `NULL` for the global setting, and the grid lines follow the `grid` setting in every case.

```r
# Draw this figure
plot_fishing_mortality(a, type = "year", se = TRUE)
```

[![ACL fishing mortality over time by age class](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ACL_year.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ACL_year.png?raw=true)

Each panel shows the estimated instantaneous fishing mortality rate (`F`) for one ACL age class, with its approximate 95% interval. F is expressed per model time step. The time step is one year here and one quarter in a quarterly fit. Each line ends in an open point at the last time step, 2019, because no survey observation informs F in that time step; in these narrow panels the dashed segment into it is too short to show its dashes.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_fishing_mortality)

## ACL fishing mortality at age by time step

```r
# Draw this figure
plot_fishing_mortality(a, type = "age", se = TRUE)
```

[![ACL fishing mortality at age by time step](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ACL_age.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ACL_age.png?raw=true)

Each panel shows the same ACL estimates for one time step, with the fitted ages on the horizontal axis (the plus group is marked "15+") and approximate 95% intervals. In most years of this example the profiles are nearly flat, which indicates similar estimated fishing mortality across ages; from 2007 to 2010 the estimates are higher at the younger ages. The line of the 2019 panel is dashed, because F in the last time step is a prediction that no survey observation informs.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_fishing_mortality)

## ALSCL fishing mortality over time by length bin

```r
# Draw this figure
plot_fishing_mortality(b, type = "year", se = TRUE)
```

[![ALSCL fishing mortality over time by length bin](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_year.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_year.png?raw=true)

Each panel shows how fishing mortality at length (`FL`) changes over time for one length bin, with an approximate 95% interval. The estimated peak around 2008 is most pronounced at intermediate lengths. Each line ends in an open point at the last time step, 2019, because no survey observation informs F in that time step; in these narrow panels the dashed segment into it is too short to show its dashes.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_fishing_mortality)

## ALSCL fishing mortality at age by time step

```r
# Draw this figure
plot_fishing_mortality(b, type = "age", se = TRUE)
```

[![ALSCL fishing mortality at age by time step](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_age.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_age.png?raw=true)

For each age, ALSCL divides the total number surviving across lengths by the number present at the start of the step. With constant M, as in this example, `FA = -log(survival proportion) - M`.

Each panel shows one time step. With `se = TRUE`, the figure shows ages 1 to 14 in 2000 to 2018 with approximate 95% intervals. These are the cells of `report$FA` that have standard errors. `report$ZA` holds the corresponding total mortality at age.

With `se = FALSE`, the plot also shows the plus group (15+) and the last time step. For constant M, the function fills these cells using numbers at length and age (`report$NLA`) and total mortality at length (`report$ZL`). When the fit includes `report$M_LAY`, it uses `report$NLA`, fishing mortality at length (`report$FL`) and natural mortality by length, age and time step (`report$M_LAY`). It subtracts the mean M at each age, weighted by numbers at length, from total mortality at that age. F at age is a summary; survival and catch in the model use F at length. With M that varies with length, F at age can be negative, and the panels then go below zero ([Model principles](model-theory.html#growth)).

The dashed line in the final panel marks a prediction from the F process. No subsequent survey observes survival through that step. `extract_estimates(b, "FA")` returns every age and time step, with `NA` standard errors for the plus group and the final step.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_fishing_mortality)

## ALSCL fishing mortality at length by time step

```r
# Draw this figure
plot_fishing_mortality(b, type = "length", se = TRUE)
```

[![ALSCL fishing mortality at length by time step](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_length.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_length.png?raw=true)

Each panel shows fishing mortality at length for one time step, with an approximate 95% interval. Length-bin midpoints (`len_mid`) are plotted at their actual spacing. In this example, estimated fishing mortality is higher at intermediate lengths, around 20 to 35 cm. The line of the 2019 panel is dashed, because F in the last time step is a prediction that no survey observation informs.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_fishing_mortality)

## Natural mortality rate and survey catchability used in the fit

```r
# Draw this figure
(plot_natural_mortality(b, title = "Natural mortality rate") +
   expand_limits(y = 0)) |
  plot_survey_catchability(b, point_size = 1.5,
    title = "Survey catchability at length")
```

[![Natural mortality rate and survey catchability used in the fit](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/inputs.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/inputs.png?raw=true)

Both panels show inputs that you supplied, not estimates. `plot_natural_mortality()` follows the form of `M`. A single value is a horizontal line (as here, with the subtitle "One value for all age classes and time steps"), a rate by age class is drawn against age or, when it changes over time, against the time step with one panel per age class, and a rate by length (ALSCL) is drawn against length. `plot_survey_catchability()` shows the catchability at length from `sel_L50` and `sel_L95` or from `survey_q`. When `survey_q` differs among time steps, it draws one line for each distinct curve and names the time steps of each, and `type = "age"` shows the survey selectivity at age (`survey_q_age`). The survey index does not inform the split of total mortality into fishing and natural mortality or the level of catchability, so the level of F, catch and abundance depends on these inputs ([Choose the fitting settings](fitting-controls.html)). Show them next to the estimates in a report.

Long lists of years in the legend wrap across lines so that the years assigned to each curve remain visible.

The plot groups curves whose values agree to 15 significant digits and draws the first curve in each group. This keeps rounding differences such as `0.1 + 0.2` versus `0.3` out of the legend. The model uses the supplied values.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_natural_mortality)

## Log residuals by length bin

```r
# Draw this figure
plot_residuals(b, facet_by = "length")
```

[![Log residuals by length bin](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/residuals_length.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/residuals_length.png?raw=true)

Log residuals, the observed minus the fitted log survey index, one panel per length bin with time on the horizontal axis. The dark blue line joins the residuals, the grey line is zero and the dashed teal curve is a smoother. Use it to find bins the model misfits (zero and missing observations have no residual); residuals of one sign over many years, as in the 16 cm bin (positive) and the 20 cm bin (negative) here, mean a systematic misfit, and a trend at the end of the series, as in the 50 cm bin, points to a change the model misses.

Within each facet, a missing or excluded observation breaks the residual line and its trend. A single observed value is drawn as a point. Each consecutive run of 2-5 observations has a linear trend, and a run of 6 or more uses loess.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_residuals)

## Log residuals by time step

```r
# Draw this figure
plot_residuals(b, facet_by = "year")
```

[![Log residuals by time step](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/residuals_year.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/residuals_year.png?raw=true)

The same residuals arranged by length, with one panel per time step, length on the horizontal axis, a zero line and a smoother. Look for length ranges with residuals persistently above or below zero. The positive spikes in the largest bin from 2015 onward indicate observed indices above the fitted values in those years. Repeated changes in sign can suggest length-dependent misfit; the smoother crossing zero at a particular length is not itself evidence of bias at that length.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_residuals)

## Log recruitment deviations

```r
# Draw this figure
plot_deviance(b, type = "R", log = TRUE, se = TRUE, point_size = 1.2)
```

[![Log recruitment deviations](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_R_TRUE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_R_TRUE.png?raw=true)

The points are estimated log recruitment deviations and the bars are approximate 95% intervals. Zero corresponds to the median recruitment of the fitted process, `exp(mean_log_R)`. A negative estimate indicates recruitment below that median.

A dashed line marks predictions after the last time step with a positive survey index. In this example, recruitment is informed through 2019. The same rule applies to the ratios below.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_deviance)

## Recruitment relative to its median

```r
# Draw this figure
plot_deviance(b, type = "R", log = FALSE, se = TRUE, point_size = 1.2)
```

[![Recruitment relative to its median](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_R_FALSE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_R_FALSE.png?raw=true)

With `log = FALSE`, each point is recruitment divided by its median, `exp(mean_log_R)`. A ratio of 1.77, as in 2012, means that estimated recruitment was 77% above that median. The interval endpoints are exponentiated from the log scale.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_deviance)

## Log fishing mortality deviations

```r
# Draw this figure
plot_deviance(b, type = "F", log = TRUE, se = TRUE, point_size = 1.2)
```

[![Log fishing mortality deviations](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_F_TRUE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_F_TRUE.png?raw=true)

Points and approximate 95% intervals show log fishing mortality deviations over time. Zero corresponds to the median of the F process, `exp(mean_log_F)`, on the original scale. ALSCL shows one panel per length bin, ACL one per age class. A fit with shared F has one panel, labelled "All length bins" (ALSCL) or "All age classes" (ACL).

F affects the stock at the next time step. The dashed segment therefore starts one step earlier than for recruitment, leading into the last time step with a positive survey index. The 2019 point is a prediction, so its error bar is dashed as well. In the plot data, `extrapolated` marks predicted values on both scales.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_deviance)

## Fishing mortality rate relative to its median

```r
# Draw this figure
plot_deviance(b, type = "F", log = FALSE, se = TRUE, point_size = 1.2)
```

[![Fishing mortality rate relative to its median](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_F_FALSE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_F_FALSE.png?raw=true)

Each point is the fishing mortality rate divided by its median, `exp(mean_log_F)`. A ratio of 0.5 means fishing mortality was half that median. The error bars show the approximate 95% intervals after exponentiation. The dashed segment and the dashed error bar mark the prediction for 2019.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_deviance)

## Length composition ridges

```r
# Draw this figure
plot_ridges(b) # Default blue gradient
```

[![Length composition ridges](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/ridges.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/ridges.png?raw=true)

Each ridge shows the relative survey index across lengths in one time step, with observations on the left and the fit on the right. `plot_ridges()` returns a patchwork object with one figure title and a title on each panel; `p[[1]]` and `p[[2]]` extract the observed and the fitted panel. The time axis shows years for annual fits and quarters, as in "2000 Q2", for quarterly fits. After 2013 the compositions hold more fish at larger lengths than in 2010-2012, although the peak stays near 20 to 22 cm in most years. Compare the position and spread of the distributions. A step with no observations has no observed ridge, and a partially observed step is normalized over the observed bins only.

Missing or excluded length bins break the observed outline and fill. An isolated observed bin is drawn as a point at its scaled composition height; normalization still uses all positive observations in that time step. Both panels keep the same time positions, vertical range and time colors, including time steps without observations. Brewer palettes such as `spectral` also support results with two time steps.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_ridges)

Both ridge panels retain the full model length range, even when the shortest or longest bins are unobserved or all observations are missing. Custom `x_breaks` and global `x_expand` apply to both panels. `ridges_scale` must be `NULL` (automatic height) or one finite positive number; zero, negative values, missing values, infinity and vectors are rejected.

## Missing boundary length bins

This synthetic illustration has no observations in the two smallest and the two largest length bins, and no observations in the first time step. Both panels still span 10-90 length units and keep all four time positions. The observed composition uses the remaining bins; the fitted composition uses all bins, so their normalizing totals differ. Blank areas are not zero observations.

```r
# Synthetic display example with missing boundary length bins.
lengths <- seq(10, 90, 10)
years <- 2000:2003
log_index <- outer(lengths, seq(35, 50, 5),
  function(length, center) -((length - center) / 18)^2)
ridge_example <- list(year = years, len_mid = lengths,
  observations = exp(log_index), report = list(Elog_index = log_index))
ridge_example$observations[c(1, 2, 8, 9), ] <- NA_real_
ridge_example$observations[, 1L] <- NA_real_
plot_ridges(ridge_example, ridges_scale = 1,
  x_breaks = seq(10, 90, 20))
```

![Missing boundary length bins](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/sparse-panels/ridges-missing-edges.png?raw=true)
