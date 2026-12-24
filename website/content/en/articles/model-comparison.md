# Model comparisons

On this page you compare two fits of the same survey data in figures of the population series, fishing mortality, residuals, growth, survey fits, fit statistics and survey catchability. You need the input list `x` and the fits `a` and `b` of [Understand your first fit](first-model.html). The block below loads ggplot2, which the last section uses, and names the survey table `dat`.

```r
library(ggplot2)
dat <- x$data.CatL
```

A panel or model group containing only one estimate is shown as a point. With `se = TRUE`, an error bar shows the 95% interval (lognormal by default; see the `interval` argument) because a one-point ribbon has no visible width. This applies to population and fishing-mortality plots and to each model separately in `plot_compare_ts()`. Point size follows the global `point_size` setting of `acl_theme_set()` (default 2.5); in `plot_compare_ts()` it follows the global `compare_point_size` setting, or `point_size` when that is `NULL`. A single-model point takes the color of the line of its plot and its error bar the color of the interval. Grid lines follow the `grid` setting of `acl_theme_set()`.

## Population time series comparison

```r
# Draw this figure
plot_compare_ts(a, b, se = TRUE)
```

[![Population time series comparison](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_ts.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_ts.png?raw=true)

Time series of spawning stock biomass (SSB), recruitment, total biomass, total abundance and catch in numbers from two fits, one panel per quantity with its own vertical scale. ACL is the dark blue solid line and ALSCL the orange dashed line (`compare_colors`, `compare_linetypes`), and `se = TRUE` adds each fit's 95% band. In the catch panel the last time step, 2019, is a prediction that no survey observation informs, so the segment into it is dotted and its points are open, as the caption says. Use it to see where the two models disagree. Here the ACL and ALSCL series of total biomass and SSB separate after 2014, and ALSCL SSB is 11% to 16% below ACL SSB from 2015 on; it is also 12% to 16% above ACL SSB in 2000 and in 2010-2011. The free vertical scales make amplitudes comparable within a panel but not across panels.

Catch in numbers (`CN`), catch in weight (`CB`) and recruitment (`Rec`) are totals per model time step. Check the units in the caption. An annual total and a quarterly total cover different periods. The plot leaves both on their original scales. Rounded monthly labels align even if the series start in different months.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_ts)

## Fishing mortality matrices

```r
# Draw this figure
plot_compare_F(a, b)
```

[![Fishing mortality matrices](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F.png?raw=true)

Both `plot_compare_F()` and `plot_compare_F_ts()` require the same time step because F is a rate per time step. Dashed borders enclose predicted F in the heat map. These cells have `extrapolated = TRUE` in the plot data. Before drawing either the heat map or a time series on the original age or length basis, the functions check that all F values are finite. If the check fails, inspect the fit and its convergence diagnostics (gradient, Hessian and covariance matrix, parameter bounds) before comparing the models.

Heat maps of fishing mortality, one per fit, time on the horizontal axis and the fit's own groups on the vertical axis (age classes for ACL, length bins for ALSCL) with one color scale for the fishing mortality rate. Use it to see when and in which groups fishing was heaviest in each model; the rows are different dimensions, so compare the timing of the dark columns (2007 to 2010 here) rather than single cells, and use the summary F figures to compare each model's group maximum or mean, keeping the age and length definitions explicit. The ACL rows show fitted ages, including fractional ages for seasonal data, and the oldest age class, a plus group, is marked with a plus sign ("Age 15+"). For a fit without age coordinates, the rows are labelled "Age bin 1", "Age bin 2" and so on. For a summary of both fits over the same ages, use `plot_compare_F_ts(basis = "age")`. When both fits are ALSCL fits with different length bins, each heat map keeps the length bins of its own fit in order, the shortest at the top.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_F)

## Combined residual diagnostics

```r
# Draw this figure
plot_compare_residuals(a, b, dat)
```

[![Combined residual diagnostics](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_residuals.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_residuals.png?raw=true)

Four panels show the in-sample log residuals of both fits: the distribution of log residuals as a histogram, a normal quantile-quantile plot, the mean log residual by time step with error bars of one standard deviation on each side, and the absolute log residual by length bin as box plots. ACL is dark blue and ALSCL orange. A wider histogram indicates greater dispersion; in the quantile-quantile plot, read curvature and asymmetry of the points as signs of skewness or heavy tails, not the slope, because the residuals are conditional on the fitted random effects. In 48 refits to data simulated from fits of ACL and ALSCL to `YTF_example`, 47 passed the convergence diagnostics, and in each of these 47 the standard deviation of the standardized conditional residuals was below 1 (0.94 to 0.98; [residual-sd-refits.csv](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/residual-sd-refits.csv)). Higher absolute log residuals identify poorly fitted bins, including the 16 cm and 50 cm bins for ALSCL here. The error bars describe residual spread, not confidence intervals for the mean.

A wholly unobserved time step breaks the mean-residual line. Isolated observed time steps remain visible as points. An error bar is drawn only when the time step contains at least two observed length bins; a single observation still contributes its residual point.

The mean-residual panel retains the whole fitted time range, including unobserved first or last time steps. These time steps occupy space on the axis but do not acquire fabricated residuals or error bars.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_residuals)

## Mean length at age of both models

The first block simulates the age readings of the reference curve, and the second draws the figure.

```r
# Simulated age readings, not observations from the paper
set.seed(42)
ref <- data.frame(Age = rep(1:15, each = 5))
ref$Length <- VB_func(60, .2, 1/60, ref$Age) + rnorm(nrow(ref), 0, 2)
head(ref)
```

```r
# Draw this figure
plot_compare_growth(a, b, age_range = c(1, 15), ref_data = ref,
  ref_name = "Simulated age readings",
  nls_start = list(Linf = 60, k = 0.2, t0 = 1/60))
```

[![Mean length at age of both models](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_growth.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_growth.png?raw=true)

The left panel shows the mean length at age of both fits on the same basis, averaged over the time steps (ACL dark blue solid, from its age-length transition matrix; ALSCL orange dashed, from its fitted numbers at length and age), with the dark grey dot-dash reference curve that `nls()` fits to `ref_data` and the grey points of that data. The subtitle states the basis and the time steps, and gives `Linf` and `k` of the reference curve. The right panel shows the probability of length given age of both fits as heat maps on the same basis, with the fitted ages on the horizontal axis and length on the vertical axis, where each cell spans its length bin from border to border; for ALSCL the probability is the proportion of each age class in each length bin from the fitted numbers. In both panels the oldest age, a plus group, is marked 15+. The left panel does not draw curves from the growth parameters of the fits. In ACL, `Linf`, `k` and `t0` are the parameters of a curve of mean length at age; in ALSCL they set the growth increment at length and the mean length of recruits, so the parameters of the two models have different meanings. The figure uses the default `basis = "population"`. `compare_models(a, b, dat)$length_at_age` gives mean length at age as a table on the survey basis (column `Basis`), with the numbers at length multiplied by the survey catchability at length, so its values are those of `plot_compare_growth(a, b, basis = "survey")`. The lines of the two fits level off near 50 cm because the last length bin, which holds all fish above 49 cm, is represented by its midpoint. The reference lengths are not assigned to length bins, so the reference curve continues to rise.

`observed` adds mean length at age from age readings as points, with an optional standard deviation or interval, for example `plot_compare_growth(a, b, observed = readings, basis = "survey")` with the `readings` of [Growth, mortality and residuals](growth-mortality.html). Use `basis = "survey"` for readings of fish caught in the survey. Omit `age_range` to draw all age classes of both fits; an explicit range must contain two finite increasing ages and selects the age classes within it. `years` selects the time steps of the mean.

Fitting the reference curve requires complete age and length pairs at three or more distinct ages. The curve starts at the greater of the fitted `t0` and the lower limit of `age_range`, and ends at its upper limit. By default, these limits span the age classes of both fits. If the default starting values fail, the function uses the observed ages and lengths to choose new starting values and fits the reference curve once more. If the curve cannot be fitted, check that `Age` and `Length` in `ref_data` use the same units as the fits. To try other starting values, give `nls_start` a named list or numeric vector, as in the example. If the upper limit is at or below the fitted `t0`, extend `age_range` to include older ages. The model estimates and observed points can still be plotted when the reference curve is omitted.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_growth)

## Survey fits from both models

```r
# Draw this figure
plot_compare_CatL(a, b, dat, years = c(2000, 2005, 2010, 2015))
```

[![Survey fits from both models](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_CatL.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_CatL.png?raw=true)

Survey index against length for the selected time steps (`years`; omit it for all), one panel per time step. Grey points ("Observed") are the observed index, the dark blue solid curve the ACL fit and the orange dashed curve the ALSCL fit, both as `exp(Elog_index)` medians, and zero and missing observations are left out of the points. Use it to see which model follows the observed length composition; both follow the mode near 20 cm here, and the ALSCL curve has more local variation. Examine length-specific F and alternative settings to investigate that variation.

The vertical label comes from `ylab$survey` and reads Survey index by default; set `acl_theme_set(ylab = list(survey = "Survey index (relative units)"))` to relabel every survey-fit plot at once, and single-model log-scale plots add the prefix Log. `ylab$catch` labels the catch plots only.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_CatL)

## Fit metric comparison

```r
# Draw this figure
plot_compare_metrics(a, b, dat)
```

[![Fit metric comparison](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_metrics.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_metrics.png?raw=true)

Bars show the in-sample fit statistics of `diagnostic_metrics()`, which are the root mean squared error and the mean absolute error of the survey index, R-squared, the mean absolute percentage error, the Akaike and Bayesian information criteria, the negative log-likelihood and the number of estimated parameters. ACL is dark blue and ALSCL orange. Read each statistic according to its definition. Lower errors and higher R-squared describe closer fits to these observations, whereas AIC and BIC also penalize parameter count. Compare information criteria only for compatible likelihoods fitted to the same observations. ACL has the better values in this example; one simulated dataset does not establish a general advantage or identify its cause.

The bars use the same calculation as `diagnostic_metrics()`. Only finite positive observations enter, a nonfinite prediction at an observed cell or a dimension mismatch is an error, and an undefined measure such as R-squared for constant observations has no bar and is shown as `NA` at the start of its row. Run `compare_models()` first to check that the two fits are comparable.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_metrics)

## Fixed survey catchability

```r
# Draw this figure
plot_compare_selectivity(a, b)
```

[![Fixed survey catchability](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_selectivity.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_selectivity.png?raw=true)

Survey catchability `q` at length from the input of each fit (`sel_L50` and `sel_L95`, or `survey_q`), as lines with points for ACL (dark blue solid) and ALSCL (orange dashed). Use it to confirm which catchability curve each fit used; the curves coincide here because both fits took the same input, and the values are fixed inputs, not an estimated selectivity, so a difference between two fits means different inputs. When `survey_q` was supplied by length and time step, one line is drawn for each distinct curve and a caption says so. A survey selectivity at age (`survey_q_age`) is not shown.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_selectivity)

## Maximum fishing mortality by time step

```r
# Draw this figure
plot_compare_F_ts(a, b, method = "apical",
  title = "Maximum fishing mortality rate by time step")
```

[![Maximum fishing mortality by time step](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F_apical.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F_apical.png?raw=true)

With `method = "apical"`, each point is the maximum F within one time step. By default, ACL takes apical F, the maximum F over ages, and ALSCL the maximum F over length bins. Since F at age combines survival across lengths, the maxima can differ even for the same stock. Compare their trends. The dotted segment and open points mark 2019, the last step, where the F process supplies a prediction. See [apical F in the BAM model, Equation 14b](https://repository.library.noaa.gov/view/noaa/4847/noaa_4847_DS1.pdf#page=11).

Use `basis = "age"` to compare F over ages and time steps shared by both fits. For ALSCL, the function fills in the plus group and final time step. With constant M it uses numbers at length and age (`report$NLA`) and total mortality at length (`report$ZL`). If `report$M_LAY` is present, it uses `report$NLA`, fishing mortality at length (`report$FL`) and natural mortality by length, age and time step (`report$M_LAY`). Without `report$NLA`, the comparison omits the plus group and last step from both series.

F is an instantaneous rate per model time step, so a rate per quarter and a rate per year cannot share one axis. With either basis the two fits must use the same step length, or the function stops; plot each fit with `plot_fishing_mortality()` instead, or fit both with the same `growth_step`. For quarterly fits the vertical axis shows quarterly rates.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_F_ts)

## Mean fishing mortality by time step

```r
# Draw this figure
plot_compare_F_ts(a, b, method = "mean",
  title = "Mean fishing mortality rate by time step")
```

[![Mean fishing mortality by time step](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F_mean.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F_mean.png?raw=true)

Mean fishing mortality, the unweighted average of `F` over the groups at each time step, for both fits in the same styling, with the prediction for the last time step dotted and open as in the previous figure. Use it when the whole selection pattern matters more than its peak; the mean depends on how many low-F groups a model has (15 ages against 23 length bins here), so read the time pattern, which both fits share with a 2008 peak, rather than the level.

[Arguments and defaults](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_F_ts)

## Simulated values and conditional estimates

```r
# Align the true values and the fitted reports
years <- a$year
truth <- data.frame(Year=rep(years,3),
  Quantity=rep(c("B","SSB","Rec"),each=length(years)),
  Truth=c(x$truth$TB,x$truth$SSB,x$truth$Rec))
estimates <- rbind(
  data.frame(Year=rep(years,3),Quantity=truth$Quantity,
    Value=c(a$report$B,a$report$SSB,a$report$Rec),Model="ACL"),
  data.frame(Year=rep(years,3),Quantity=truth$Quantity,
    Value=c(b$report$B,b$report$SSB,b$report$Rec),Model="ALSCL"))
head(estimates, 3)
```

```r
# Draw this figure
quantity_names <- c(B = "Total biomass", SSB = "Spawning stock biomass (SSB)",
                    Rec = "Recruitment")
series <- rbind(estimates, data.frame(Year = truth$Year, Quantity = truth$Quantity,
                                      Value = truth$Truth, Model = "Simulated value"))
series$Quantity <- factor(quantity_names[series$Quantity], levels = quantity_names)
series$Model <- factor(series$Model, levels = c("ACL", "ALSCL", "Simulated value"))
ggplot(series, aes(Year, Value, color = Model, linetype = Model)) + geom_line() +
  expand_limits(y = 0) +
  # label the first and the last year, as the package plots do
  scale_x_continuous(breaks = c(seq(2000, 2016, by = 2), 2019)) +
  scale_color_manual(values = c(setNames(acl_theme("compare_colors"), c("ACL", "ALSCL")),
                                "Simulated value" = "black")) +
  scale_linetype_manual(values = c(ACL = "solid", ALSCL = "solid",
                                   "Simulated value" = "dashed")) +
  facet_wrap(~Quantity, scales = "free_y", ncol = 1) + theme_acl() +
  labs(x = "Year", y = "Estimate", color = NULL, linetype = NULL,
       title = "Estimated and simulated population of YTF_example")
```

[![Simulated values and conditional estimates](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/truth.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/truth.png?raw=true)

Total biomass, SSB and recruitment of the generating simulation ("Simulated value", black dashed) and of the ACL (dark blue) and ALSCL (orange) fits, one panel per quantity in that order. The first code block constructs `truth` and `estimates` from `x$truth` and the two reports. ACL follows the simulated values closely here, while ALSCL total biomass and SSB fall below them after 2013. This is one realization from the age-based operating model under the stated fitting settings. Repeated simulations under alternative generating assumptions are needed to assess how performance depends on model structure.

