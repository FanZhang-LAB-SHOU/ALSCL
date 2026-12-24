# YTF 绘图图谱 · YTF plot gallery

**48 张图，覆盖 27 个公开绘图函数及主要类型。48 figures covering all 27 public plotting functions and major variants.**

图 11 和图 35 之后另附两个未编号的示例，分别绘制单个估计值和含缺测的数据；连同它们，图谱共有 50 张图。27 个公开绘图函数不包括 `plot_compare_F_ts()` 已弃用的旧名。 / Two unnumbered examples, after figures 11 and 35, show a single estimate and missing observations; with them the gallery has 50 figures. The 27 public plotting functions do not include the deprecated former name of `plot_compare_F_ts()`.

全部 48 张编号图使用当前绘图函数以默认样式从对内置数据 `YTF_example` 的两次拟合生成，`acl_theme_set(style = "classic")` 恢复 2.4.5 的颜色和线型；BL/SBL 图包含可用的近似 95% 区间。 / All 48 numbered figures are drawn with the current plotting functions from the two fits to the built-in data `YTF_example` in the default style; `acl_theme_set(style = "classic")` brings back the colors and line forms of 2.4.5. The BL/SBL figures include the available approximate 95% intervals.

[使用指南 / Guide](USER_GUIDE.md) · [完整参数 / API](FUNCTION_REFERENCE.md) · [可运行脚本 / R workflow](../scripts/ytf_workflow.R)

先运行[指南第 4 节](USER_GUIDE.md#builtin)，得到输入列表 `x` 和拟合结果 `a`、`b`；再定义 `dat <- x$data.CatL`，并加载 `ggplot2`、`patchwork`。回溯图使用[指南第 8 节](USER_GUIDE.md#retrospective)的 `ra` 和 `rb`。所有拟合都使用同一套模拟 YTF 数据，以及固定部分生物参数的条件设置。

Run [section 4 of the guide](USER_GUIDE.md#builtin) to create the input list `x` and the fits `a` and `b`. Then define `dat <- x$data.CatL` and load ggplot2 and patchwork. Retrospective plots use `ra` and `rb` from [section 8](USER_GUIDE.md#retrospective). Every fit uses the same synthetic YTF data and conditional fixed-biology settings.

代码中的额外主题、刻度及组合布局仅调整显示。图像可点击放大；保存时用 `acl_save_plot(p, "figure.png")`，它按图的版面选择尺寸，分辨率为 300 dpi。绘制本页图像的脚本指定了图 22、28、36、39、40、45、46 和边界体长组缺测示例的高度（`acl_save_plot(p, file, height = ...)`），所以按默认尺寸保存时，这些图的高度可能与本页所示的不同。图 48 和两个未编号的示例用默认主题绘制，不使用下面的共用主题。 / Extra theme, scale and layout calls affect presentation only. Click figures to enlarge; save a figure with `acl_save_plot(p, "figure.png")`, which chooses the size from the layout of the figure and saves at 300 dpi. The scripts that draw the figures on this page set the height of figures 22, 28, 36, 39, 40, 45 and 46 and of the example with missing boundary length bins (`acl_save_plot(p, file, height = ...)`), so at the default size these figures can differ in height from those shown here. Figure 48 and the two unnumbered examples are drawn with the default theme, without the shared theme below.

```r
# 全图共用主题 / Shared gallery theme
acl_theme_set(font_family="sans", title_size=12,
  axis_title_size=10, axis_text_size=9, strip_text_size=9)
```

## 图目录 / Figure index

- [1. 各体长组的调查丰度指数（对数尺度） / Survey index by length bin (log scale)](#CatL_length_FALSE)
- [2. 各体长组的调查丰度指数（原尺度） / Survey index by length bin (original scale)](#CatL_length_TRUE)
- [3. 各时间步的调查丰度指数（对数尺度） / Survey index by time step (log scale)](#CatL_year_FALSE)
- [4. 各时间步的调查丰度指数（原尺度） / Survey index by time step (original scale)](#CatL_year_TRUE)
- [5. 丰度 N / Abundance N](#plot_abundance_N)
- [6. 丰度 NA / Abundance NA](#plot_abundance_NA)
- [7. 丰度 NL / Abundance NL](#plot_abundance_NL)
- [8. 生物量 B / Biomass B](#plot_biomass_B)
- [9. 生物量 BA / Biomass BA](#plot_biomass_BA)
- [10. 生物量 BL / Biomass BL](#plot_biomass_BL)
- [11. 产卵生物量 SSB / Spawning stock biomass SSB](#plot_SSB_SSB)
- [12. 产卵生物量 SBA / Spawning stock biomass SBA](#plot_SSB_SBA)
- [13. 产卵生物量 SBL / Spawning stock biomass SBL](#plot_SSB_SBL)
- [14. 渔获尾数 CN / Catch in numbers CN](#plot_catch_CN)
- [15. 渔获尾数 CNA / Catch in numbers CNA](#plot_catch_CNA)
- [16. 渔获尾数 CNL / Catch in numbers CNL](#plot_catch_CNL)
- [17. 渔获量除以其均值 / Catch divided by its mean](#relative_catch)
- [18. 补充量 / Recruitment](#recruitment)
- [19. 产卵生物量与补充量 / Spawning stock biomass and recruitment](#SSB_Rec)
- [20. 各年龄组的平均体长 / Mean length at age](#VB)
- [21. 各时间步各年龄组的平均体长 / Mean length at age by time step](#length_at_age)
- [22. 年龄-体长转换矩阵 / Age-length transition matrix](#pla)
- [23. ACL 各年龄组捕捞死亡系数随时间的变化 / ACL fishing mortality over time by age class](#F_ACL_year)
- [24. ACL 各时间步各年龄组的捕捞死亡系数 / ACL fishing mortality at age by time step](#F_ACL_age)
- [25. ALSCL 各体长组捕捞死亡系数随时间的变化 / ALSCL fishing mortality over time by length bin](#F_ALSCL_year)
- [26. ALSCL 各时间步的各年龄组捕捞死亡系数 / ALSCL fishing mortality at age by time step](#F_ALSCL_age)
- [27. ALSCL 各时间步各体长组的捕捞死亡系数 / ALSCL fishing mortality at length by time step](#F_ALSCL_length)
- [28. 拟合所用的自然死亡系数和调查可捕系数 / Natural mortality rate and survey catchability used in the fit](#inputs)
- [29. 按体长组分面的对数残差 / Log residuals by length bin](#residuals_length)
- [30. 按时间步分面的对数残差 / Log residuals by time step](#residuals_year)
- [31. 补充量的对数偏差 / Log recruitment deviations](#deviation_R_TRUE)
- [32. 补充量与其中位数之比 / Recruitment relative to its median](#deviation_R_FALSE)
- [33. 捕捞死亡系数的对数偏差 / Log fishing mortality deviations](#deviation_F_TRUE)
- [34. 捕捞死亡系数与其中位数之比 / Fishing mortality rate relative to its median](#deviation_F_FALSE)
- [35. 体长组成山脊图 / Length composition ridges](#ridges)
- [36. 种群时间序列比较 / Population time series comparison](#compare_ts)
- [37. 捕捞死亡系数矩阵比较 / Fishing mortality matrices](#compare_F)
- [38. 残差联合诊断 / Combined residual diagnostics](#compare_residuals)
- [39. 两模型各年龄组的平均体长 / Mean length at age of both models](#compare_growth)
- [40. 两模型调查拟合 / Survey fits from both models](#compare_CatL)
- [41. 拟合指标比较 / Fit metric comparison](#compare_metrics)
- [42. 固定调查可捕系数 / Fixed survey catchability](#compare_selectivity)
- [43. 每个时间步捕捞死亡系数的最大值 / Maximum fishing mortality by time step](#compare_F_apical)
- [44. 每个时间步的平均捕捞死亡系数 / Mean fishing mortality by time step](#compare_F_mean)
- [45. ACL 回溯性分析 / ACL retrospective analysis](#retro_ACL)
- [46. ALSCL 回溯性分析 / ALSCL retrospective analysis](#retro_ALSCL)
- [47. 模拟值与条件估计 / Simulated values and conditional estimates](#truth)
- [48. 自检的相对误差 / Relative errors of a self-test](#self_test)

<a id="plot_CatL"></a>

<a id="CatL_length_FALSE"></a>
## 1. 各体长组的调查丰度指数（对数尺度） / Survey index by length bin (log scale)

```r
# 绘制本图 / Draw this figure
plot_CatL(b, facet_by = "length", exp_transform = FALSE,
  point_size = 1, ylab = "Log survey index")
```

[![各体长组的调查丰度指数（对数尺度） / Survey index by length bin (log scale)](figures/ytf/CatL_length_FALSE.png)](figures/ytf/CatL_length_FALSE.png)

每个体长组一个面板，横轴为时间，纵轴为对数调查指数：橙色点为观测的对数指数，深蓝色曲线为拟合的 `Elog_index`。用它逐组检查拟合；点连续偏在曲线一侧（如本例的 16 cm 组和 50 cm 组）说明该组被系统低估或高估，对数尺度让大小体长组的偏离同样可读。

One panel per length bin, time on the horizontal axis and the log survey index on the vertical axis: orange points are the observed log index and the dark blue curve is the fitted `Elog_index`. Use it to judge the fit bin by bin; a run of points on one side of the curve, as in the 16 cm and 50 cm bins here, marks a bin the model under- or over-predicts, and the log scale shows this equally well in small and large bins.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_CatL)

<a id="CatL_length_TRUE"></a>
## 2. 各体长组的调查丰度指数（原尺度） / Survey index by length bin (original scale)

```r
# 绘制本图 / Draw this figure
plot_CatL(b, facet_by = "length", exp_transform = TRUE,
  point_size = 1, ylab = "Survey index")
```

[![各体长组的调查丰度指数（原尺度） / Survey index by length bin (original scale)](figures/ytf/CatL_length_TRUE.png)](figures/ytf/CatL_length_TRUE.png)

同样的面板改为原尺度：深蓝色曲线为 `exp(Elog_index)`，即拟合对数正态分布的中位数，橙色点为观测指数。用它按指数单位读取偏差；误差是乘性的，高值处看似很大的差距与低值处的小差距可能是相同的相对偏差。

The same panels on the original scale: the dark blue curve is `exp(Elog_index)`, the median of the fitted lognormal distribution, and the orange points are the observed index. Use it to read the misfit in index units; the error is multiplicative, so a gap that looks large at high values can be the same relative misfit as a small gap at low values.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_CatL)

<a id="CatL_year_FALSE"></a>
## 3. 各时间步的调查丰度指数（对数尺度） / Survey index by time step (log scale)

```r
# 绘制本图 / Draw this figure
plot_CatL(b, facet_by = "year", exp_transform = FALSE,
  line_size1 = 0.6, line_size2 = 0.4,
  ylab = "Log survey index")
```

[![各时间步的调查丰度指数（对数尺度） / Survey index by time step (log scale)](figures/ytf/CatL_year_FALSE.png)](figures/ytf/CatL_year_FALSE.png)

按年份分面时，`line_size1` 设置拟合线宽，`line_size2` 设置观测线宽。遇到缺测会断开观测线，孤立的观测以点显示，大小由 `point_size` 控制。 / In year facets, `line_size1` sets the fitted line width and `line_size2` the observed line width. Gaps split the observed line. An isolated observation appears as a point sized by `point_size`.

每个时间步一个面板，横轴为体长，纵轴为对数调查指数：细橙色线为观测对数指数随体长的变化，粗深蓝线为拟合的 `Elog_index`。用它检查同一时间步内的拟合形状；深蓝线没有跟上的突起（如本例后几年最大体长组处）就是拟合未能解释的体长结构。

One panel per time step, length on the horizontal axis and the log survey index on the vertical axis: the thin orange curve is the observed log index across lengths and the thick dark blue curve is the fitted `Elog_index`. Use it to check the shape of the fit within a time step; a bump the dark blue curve misses, as at the largest bin in the later years here, is length structure the fit leaves unexplained.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_CatL)

<a id="CatL_year_TRUE"></a>
## 4. 各时间步的调查丰度指数（原尺度） / Survey index by time step (original scale)

```r
# 绘制本图 / Draw this figure
plot_CatL(b, facet_by = "year", exp_transform = TRUE,
  line_size1 = 0.6, line_size2 = 0.4,
  ylab = "Survey index")
```

[![各时间步的调查丰度指数（原尺度） / Survey index by time step (original scale)](figures/ytf/CatL_year_TRUE.png)](figures/ytf/CatL_year_TRUE.png)

按年份分面时，`line_size1` 设置拟合线宽，`line_size2` 设置观测线宽。遇到缺测会断开观测线，孤立的观测以点显示，大小由 `point_size` 控制。 / In year facets, `line_size1` sets the fitted line width and `line_size2` the observed line width. Gaps split the observed line. An isolated observation appears as a point sized by `point_size`.

曲线表示调查指数在原尺度上的拟合中位数 `exp(Elog_index)`，观测值按体长组显示。比较观测指数和拟合指数峰值所在的体长组，再查看这些体长组的残差。

The curves show fitted survey-index medians on the original scale, `exp(Elog_index)`, with the observed index in each length bin. Compare the lengths at which the observed and fitted indices peak, then examine the residuals for those bins.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_CatL)

<a id="plot_abundance"></a>

<a id="plot_abundance_N"></a>
## 5. 丰度 N / Abundance N

面板或模型组只有一个估计值时显示为点。设置 `se = TRUE` 后，以误差线显示 95% 区间（默认为对数正态区间，见 `interval` 参数），因为只有一个点的带状区间没有可见宽度。该规则适用于种群与捕捞死亡系数图，也分别适用于 `plot_compare_ts()` 中的每个模型。点的大小取 `acl_theme_set()` 的全局 `point_size` 设置（默认 2.5）；`plot_compare_ts()` 中取全局 `compare_point_size` 设置，该设置为 `NULL` 时取 `point_size`。单模型图的点取该图线条的颜色，误差线取区间的颜色。网格线由 `acl_theme_set()` 的 `grid` 设置决定。

A panel or model group containing only one estimate is shown as a point. With `se = TRUE`, an error bar shows the 95% interval (lognormal by default; see the `interval` argument) because a one-point ribbon has no visible width. This applies to population and fishing-mortality plots and to each model separately in `plot_compare_ts()`. Point size follows the global `point_size` setting of `acl_theme_set()` (default 2.5); in `plot_compare_ts()` it follows the global `compare_point_size` setting, or `point_size` when that is `NULL`. A single-model point takes the color of the line of its plot and its error bar the color of the interval. Grid lines follow the `grid` setting of `acl_theme_set()`.

```r
# 绘制本图 / Draw this figure
plot_abundance(b, type = "N", se = TRUE)
```

[![丰度 N / Abundance N](figures/ytf/plot_abundance_N.png)](figures/ytf/plot_abundance_N.png)

总丰度是每个时间步各组估计尾数之和。阴影为近似 95% 区间，默认是对数正态区间 `exp(log(estimate) +/- 1.96 * SE / estimate)`，其中 SE 是估计值的标准误。该区间不会低于零；`interval = "wald"` 绘制早期版本使用的对称区间 `estimate +/- 1.96 * SE`。本例总丰度在 2012 年上升，同年估计补充量达到峰值。

Total abundance sums the estimated numbers across all groups in each time step. Shading shows the approximate 95% interval, which is lognormal by default: `exp(log(estimate) +/- 1.96 * SE / estimate)`, where SE is the standard error of the estimate. This interval cannot fall below zero; `interval = "wald"` draws the symmetric interval `estimate +/- 1.96 * SE` used by earlier versions. The rise in abundance in 2012 coincides with a peak in estimated recruitment.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_abundance)

<a id="plot_abundance_NA"></a>
## 6. 丰度 NA / Abundance NA

```r
# 绘制本图 / Draw this figure
plot_abundance(b, type = "NA", se = TRUE)
```

[![丰度 NA / Abundance NA](figures/ytf/plot_abundance_NA.png)](figures/ytf/plot_abundance_NA.png)

每个面板显示一个年龄组的估计尾数和近似 95% 区间。面板用拟合年龄标注，最大的年龄组是附加年龄组（plus group），用加号标出（“Age 15+”）。追踪同一世代时，将某个时间步该年龄组的尾数与下一个时间步相邻较高年龄组的尾数对照。各面板使用各自的纵轴尺度。

Each panel shows numbers at one age with an approximate 95% interval. Panels are labelled with the fitted ages, and the oldest age class, a plus group, is marked with a plus sign ("Age 15+"). To follow a cohort, compare its abundance in one age class with abundance one time step later in the next age class. Read the vertical scales separately.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_abundance)

<a id="plot_abundance_NL"></a>
## 7. 丰度 NL / Abundance NL

```r
# 绘制本图 / Draw this figure
plot_abundance(b, type = "NL", se = TRUE)
```

[![丰度 NL / Abundance NL](figures/ytf/plot_abundance_NL.png)](figures/ytf/plot_abundance_NL.png)

每个面板显示一个体长组的估计尾数和近似 95% 区间。本例中，小体长组在 2012 年前后先出现峰值，大体长组的峰值出现得较晚。一个体长组可包含多个年龄组的个体。

Each panel shows estimated numbers in one length bin with an approximate 95% interval. In this example the peak in smaller bins around 2012 precedes the peaks in larger bins. Several age classes can contribute to a length bin.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_abundance)

<a id="plot_biomass"></a>

### 模型、输出与区间支持范围

`se = TRUE` 绘制逐点近似 95% 区间，默认为对数正态区间（见 `interval` 参数）；下表列出每个模型哪些量带标准误。某个量或其标准误不可用时报错，只需要估计线时用 `se = FALSE`；解读区间前先通过收敛诊断。

| 函数 | 类型 | ACL | ALSCL |
|---|---|---|---|
| `plot_biomass()` | `B` | 估计 + 区间 | 估计 + 区间 |
| `plot_biomass()` | `BL` | 仅估计 | 估计 + 区间 |
| `plot_biomass()` | `BA` | 不可用 | 估计 + 区间 |
| `plot_SSB()` | `SSB` | 估计 + 区间 | 估计 + 区间 |
| `plot_SSB()` | `SBL` | 仅估计 | 估计 + 区间 |
| `plot_SSB()` | `SBA` | 不可用 | 估计 + 区间 |
| `plot_catch()` | `CN` | 估计 + 区间 | 估计 + 区间 |
| `plot_catch()` | `CNA` | 仅估计 | 估计 + 区间 |
| `plot_catch()` | `CNL` | 不可用 | 估计 + 区间 |

```r
plot_biomass(b, type = "BL", se = TRUE)
plot_SSB(b, type = "SBL", se = TRUE)
plot_catch(a, type = "CNA", se = FALSE)
```

### Model, output and interval support

`se = TRUE` draws pointwise approximate 95% intervals, lognormal by default (see the `interval` argument); the table lists which quantities each model reports with standard errors. An unavailable quantity or standard error is an error, and `se = FALSE` draws the estimate alone; pass the convergence diagnostics before reading an interval.

| Function | Type | ACL | ALSCL |
|---|---|---|---|
| `plot_biomass()` | `B` | Estimate + interval | Estimate + interval |
| `plot_biomass()` | `BL` | Estimate only | Estimate + interval |
| `plot_biomass()` | `BA` | Unavailable | Estimate + interval |
| `plot_SSB()` | `SSB` | Estimate + interval | Estimate + interval |
| `plot_SSB()` | `SBL` | Estimate only | Estimate + interval |
| `plot_SSB()` | `SBA` | Unavailable | Estimate + interval |
| `plot_catch()` | `CN` | Estimate + interval | Estimate + interval |
| `plot_catch()` | `CNA` | Estimate only | Estimate + interval |
| `plot_catch()` | `CNL` | Unavailable | Estimate + interval |

```r
plot_biomass(b, type = "BL", se = TRUE)
plot_SSB(b, type = "SBL", se = TRUE)
plot_catch(a, type = "CNA", se = FALSE)
```

<a id="plot_biomass_B"></a>
## 8. 生物量 B / Biomass B

```r
# 绘制本图 / Draw this figure
plot_biomass(b, type = "B", se = TRUE)
```

[![生物量 B / Biomass B](figures/ytf/plot_biomass_B.png)](figures/ytf/plot_biomass_B.png)

总生物量随时间步变化，带近似 95% 区间。与总丰度对照，可看出平均个体体重如何影响生物量估计。补充个体从进入模型的第一个时间步就贡献生物量，其贡献可随生长增加。生物量不一定比丰度更平滑。

Total biomass by time step with an approximate 95% interval. Compare it with total abundance to see how mean individual weight affects the estimated biomass. Recruits contribute biomass from their first modelled time step; their contribution can increase as they grow. Biomass need not be smoother than abundance.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_biomass)

<a id="plot_biomass_BA"></a>
## 9. 生物量 BA / Biomass BA

```r
# 绘制本图 / Draw this figure
plot_biomass(b, type = "BA", se = TRUE)
```

[![生物量 BA / Biomass BA](figures/ytf/plot_biomass_BA.png)](figures/ytf/plot_biomass_BA.png)

各年龄组的生物量，每个年龄组一个面板，纵轴各自取值，带 95% 区间。用它看生物量集中在哪些年龄；注意各面板的纵轴刻度，自由刻度会让数量很小的老龄组看起来和大的年轻组一样多变。

Biomass at age, one panel per age class with free vertical scales and the 95% band. Use it to see which ages hold the biomass; read the axis of each panel, because the free scales make a small old class look as variable as a large young one.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_biomass)

<a id="plot_biomass_BL"></a>
## 10. 生物量 BL / Biomass BL

```r
# 绘制本图 / Draw this figure
plot_biomass(b, type = "BL", se = TRUE)
```

[![生物量 BL / Biomass BL](figures/ytf/plot_biomass_BL.png)](figures/ytf/plot_biomass_BL.png)

每个面板显示一个体长组的生物量和近似 95% 区间。按各面板纵轴的数值比较体长组对总生物量的贡献。本例中，多个较大体长组的生物量在 2013 年后上升。

Each panel shows biomass in one length bin and its approximate 95% interval. Compare axis values across panels to identify the bins contributing most biomass. Several of the larger bins show an increase after 2013.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_biomass)

<a id="plot_SSB"></a>

<a id="plot_SSB_SSB"></a>
## 11. 产卵生物量 SSB / Spawning stock biomass SSB

```r
# 绘制本图 / Draw this figure
plot_SSB(b, type = "SSB", se = TRUE)
```

[![产卵生物量 SSB / Spawning stock biomass SSB](figures/ytf/plot_SSB_SSB.png)](figures/ytf/plot_SSB_SSB.png)

产卵生物量（SSB）由各组尾数乘以平均体重和成熟比例后求和得到，阴影为近似 95% 区间。本次拟合的 SSB 在 2010 年达到低点，随后回升。用 SSB 判断资源状态时，还需说明所采用的参考点。SSB 的水平取决于拟合时给定的调查可捕系数。要与使用各年龄组的性成熟比例的评估比较趋势，请用 `ssb_at_age()` 按各年龄组的性成熟比例计算产卵生物量。

Spawning stock biomass (SSB) sums numbers multiplied by mean weight and the proportion mature across groups. The shading gives an approximate 95% interval. In this fit, SSB reached a low in 2010 and subsequently increased. Assessing stock status also requires a stated reference point. The level of SSB depends on the survey catchability supplied to the fit. To compare the trend with an assessment that uses maturity at age, compute spawning stock biomass from a maturity ogive by age with `ssb_at_age()`.

`plot_SSB(b, maturity_at_age = ogive)` 把按各年龄组的性成熟比例算出的 SSB（`ssb_at_age()`）加画为虚线，与模型按各体长组的性成熟比例算出的 SSB 并列；`ogive` 给出每个年龄组的成熟比例（[评估工作流](ASSESSMENT_WORKFLOWS.md#assessment-workflows-outputs)）。不给这个参数时图形不变。

同时绘制两种成熟比例对应的 SSB 时，预测段都用点线，颜色区分两条曲线。单个估计值用实心点，预测值用空心点。

`plot_SSB(b, maturity_at_age = ogive)` adds the SSB calculated from a maturity ogive by age (`ssb_at_age()`) as a dashed line next to the SSB of the model, which uses maturity at length; `ogive` holds one proportion mature per age class ([Assessment workflows](ASSESSMENT_WORKFLOWS.md#assessment-workflows-outputs)). Without this argument the figure is unchanged.

When both maturity schedules are shown, colors distinguish the two SSB series even where both prediction lines are dotted. A single estimate appears as a filled point and a prediction as an open point.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_SSB)


### 显示一个已保存的估计值 / Displaying a single saved estimate

此列表仅用于显示 `b` 最后一个时间步的产卵生物量及其标准误，不表示只用一个观测拟合了模型，也不能作为模拟或预测的输入。点与近似 95% 区间均保持可见，不改变原估计值。

This display-only list contains the last estimate of spawning stock biomass from `b` and its standard error. It is not a model fitted to one observation and is not an input for simulation or forecasting. The point and approximate 95% interval remain visible without changing the estimate.

```r
# Display one saved estimate without refitting.
ssb_rows <- which(rownames(b$est_std) == "SSB")
one_period <- list(
  model_type = b$model_type,
  year = tail(b$year, 1L),
  report = list(SSB = tail(b$report$SSB, 1L)),
  est_std = b$est_std[tail(ssb_rows, 1L), , drop = FALSE]
)
plot_SSB(one_period, se = TRUE, x_breaks = one_period$year) +
  ggplot2::coord_cartesian(xlim = one_period$year + c(-0.5, 0.5))
```

![Displaying a single saved estimate](figures/sparse-panels/single-period-SSB.png)

<a id="plot_SSB_SBA"></a>
## 12. 产卵生物量 SBA / Spawning stock biomass SBA

```r
# 绘制本图 / Draw this figure
plot_SSB(b, type = "SBA", se = TRUE)
```

[![产卵生物量 SBA / Spawning stock biomass SBA](figures/ytf/plot_SSB_SBA.png)](figures/ytf/plot_SSB_SBA.png)

各年龄组的产卵生物量，每个年龄组一个面板，带 95% 区间。用它看产卵来自哪些年龄；最小的几个年龄组接近零，因为成熟比例表几乎不给它们成熟个体，比较面板时看纵轴数值而不是曲线形状。

Spawning stock biomass at age, one panel per age class with the 95% band. Use it to see which ages spawn; the youngest classes sit near zero because the maturity table gives them almost no mature fish, so compare panels by their axis values rather than by the shape of the curves.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_SSB)

<a id="plot_SSB_SBL"></a>
## 13. 产卵生物量 SBL / Spawning stock biomass SBL

```r
# 绘制本图 / Draw this figure
plot_SSB(b, type = "SBL", se = TRUE)
```

[![产卵生物量 SBL / Spawning stock biomass SBL](figures/ytf/plot_SSB_SBL.png)](figures/ytf/plot_SSB_SBL.png)

各体长组的产卵生物量，每个体长组一个面板，带 95% 区间。用它看产卵来自哪些体长；小体长组同样接近零，30 以上的成熟组走势与总产卵生物量一致。

Spawning stock biomass at length, one panel per length bin with the 95% band. Use it to see which lengths spawn; the small bins sit near zero for the same reason, and the mature bins above 30 follow the total spawning stock biomass.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_SSB)

<a id="plot_catch"></a>

<a id="plot_catch_CN"></a>
## 14. 渔获尾数 CN / Catch in numbers CN

```r
# 绘制本图 / Draw this figure
plot_catch(b, type = "CN", se = TRUE)
```

[![渔获尾数 CN / Catch in numbers CN](figures/ytf/plot_catch_CN.png)](figures/ytf/plot_catch_CN.png)

模型推导的渔获尾数（`CN`）按时间步画成柱，误差线为近似 95% 区间；`geom = "line"` 改画带阴影区间带的线。最后一个时间步（2019 年）的柱颜色较浅、轮廓为虚线，因为该时间步的 F 没有调查观测提供信息，其渔获量是预测值，图注说明了这一点。`CN` 根据丰度和捕捞死亡系数计算；`YTF_example` 是模拟数据，不含实测渔获量。与独立渔获资料比较前，须统一量的定义、单位、丰度尺度、时期和区域。上岸量可能不包括丢弃的渔获，还需核对其涵盖的捕捞移除量（[FAO 定义](https://www.fao.org/4/x8923e/X8923E03.htm)）。区间较宽表示给定拟合假设下不确定性较大；仅凭宽度不能确定其原因。只拟合调查指数时渔获量的水平无法确定，它取决于给定的自然死亡系数和调查可捕系数。`relative_catch()` 返回渔获量除以其在各时间步上的均值，用于与上报渔获量比较趋势。

Model-derived catch in numbers (`CN`) by time step, drawn as bars with approximate 95% error bars; `geom = "line"` draws a line with a shaded band. The bar of the last time step, 2019, is light with a dashed outline, because no survey observation informs F in that time step and its catch is a prediction, as the caption says. `CN` is computed from abundance and fishing mortality; `YTF_example` is simulated and includes no observed fishery catch. Compare it with independent catch data only after matching the quantity, units, abundance scale, period and area. Landings may omit discarded fish, so their coverage of fishing removals also needs checking ([FAO definitions](https://www.fao.org/4/x8923e/X8923E03.htm)). A wide interval indicates substantial uncertainty under the fitted assumptions; its width alone does not identify the cause. A fit to a survey index alone does not determine the level of catch, which depends on the supplied natural mortality rate and survey catchability. `relative_catch()` returns catch divided by its mean over the time steps, for a comparison of trends with reported catch.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_catch)

<a id="plot_catch_CNA"></a>
## 15. 渔获尾数 CNA / Catch in numbers CNA

```r
# 绘制本图 / Draw this figure
plot_catch(b, type = "CNA", se = TRUE)
```

[![渔获尾数 CNA / Catch in numbers CNA](figures/ytf/plot_catch_CNA.png)](figures/ytf/plot_catch_CNA.png)

每个面板显示一个年龄组的估计渔获尾数和近似 95% 区间。每条线的最后一个时间步画成空心点，因为它的渔获量是没有调查观测提供信息的预测值；这些面板较窄，通向该点的虚线段太短，看不出是虚线。本例中，较年轻的年龄组渔获尾数较高。比较时请看各面板纵轴的数值。

Each panel shows estimated catch in numbers for one age class, with an approximate 95% interval. Each line ends in an open point at the last time step, because the catch of that time step is a prediction that no survey observation informs; in these narrow panels the dashed segment into it is too short to show its dashes. In this example, catches are largest in the younger age classes. Read the values against the vertical scale of each panel.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_catch)

<a id="plot_catch_CNL"></a>
## 16. 渔获尾数 CNL / Catch in numbers CNL

```r
# 绘制本图 / Draw this figure
plot_catch(b, type = "CNL", se = TRUE)
```

[![渔获尾数 CNL / Catch in numbers CNL](figures/ytf/plot_catch_CNL.png)](figures/ytf/plot_catch_CNL.png)

每个面板显示一个体长组的预期渔获尾数和近似 95% 区间。每条线的最后一个时间步画成空心点，因为它的渔获量是没有调查观测提供信息的预测值；这些面板较窄，通向该点的虚线段太短，看不出是虚线。设组内期初尾数为 N，F 和 M 分别为每个时间步的瞬时捕捞死亡系数和自然死亡系数。按 Baranov 渔获方程，`C = N × (F/Z) × (1 − exp(−Z))`，其中 `Z = F + M`。ALSCL 将同一体长组各年龄的渔获尾数相加。[Baranov 渔获方程，式（15）](https://repository.library.noaa.gov/view/noaa/4847/noaa_4847_DS1.pdf#page=11)。

Each panel shows the expected catch in numbers for one length bin, with an approximate 95% interval. Each line ends in an open point at the last time step, because the catch of that time step is a prediction that no survey observation informs; in these narrow panels the dashed segment into it is too short to show its dashes. For a group with starting abundance N and instantaneous mortality rates F and M per time step, the Baranov catch equation gives `C = N × (F/Z) × (1 − exp(−Z))`, where `Z = F + M`. ALSCL sums these catches across ages within each length bin. [Baranov catch equation, eq. 15](https://repository.library.noaa.gov/view/noaa/4847/noaa_4847_DS1.pdf#page=11).

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_catch)

<a id="plot_relative_catch"></a>

<a id="relative_catch"></a>
## 17. 渔获量除以其均值 / Catch divided by its mean

```r
# 绘制本图 / Draw this figure
plot_relative_catch(b,
  observed = data.frame(year = b$year, catch = x$truth$CB),
  type = "weight", observed_name = "Simulated catch")
```

[![渔获量除以其均值 / Catch divided by its mean](figures/ytf/relative_catch.png)](figures/ytf/relative_catch.png)

线是模型渔获重量除以它在各时间步上的均值，数值来自 `relative_catch()`。点是生成 `YTF_example` 的模拟中的渔获重量，除以它在同样时间步上的均值。用自己的数据时，把上报渔获量作为 `observed` 传入，它是含 `year` 和 `catch` 两列的数据框，单位不限。只拟合调查指数时，渔获量的绝对水平无法确定，它取决于假定的自然死亡系数和调查可捕系数，所以本图只比较趋势：纵轴标签写明数值是相对值，点线标出均值。上报序列只覆盖部分时间步时，均值取两条序列共有的时间步，`years` 可进一步限定。最后一个时间步的渔获量是预测值，因为该时间步的 F 没有观测提供信息，所以通向它的一段线画成虚线，该时间步画成空心点，图注说明了这一点。

The line is the model catch in weight divided by its mean over the time steps, from `relative_catch()`. The points are the catch in weight of the simulation that generated `YTF_example`, divided by its mean over the same time steps. With your own data, pass the reported catch as `observed`, a data frame with the columns `year` and `catch` in any unit. A fit to a survey index alone has no information on the absolute level of catch, which depends on the assumed natural mortality rate and survey catchability, so the figure compares trends only: the y-axis label states that the values are relative, and the dotted line marks the mean. When the reported series covers part of the time steps, the mean is taken over the time steps that both series have, and `years` restricts it further. The catch in the last time step is a prediction, because no observation informs F in that time step, so the line into it is dashed, the time step has an open point and the caption says so.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_relative_catch)

<a id="plot_recruitment"></a>

<a id="recruitment"></a>
## 18. 补充量 / Recruitment

```r
# 绘制本图 / Draw this figure
plot_recruitment(b, se = TRUE)
```

[![补充量 / Recruitment](figures/ytf/recruitment.png)](figures/ytf/recruitment.png)

补充量表示每个时间步进入最小年龄组的估计尾数。柱为估计值，误差线为近似 95% 区间；`geom = "line"` 改画带阴影区间带的线。本例估计补充量在 2012 年达到峰值。`rec.age` 指定个体进入模型的年龄。

Recruitment is the estimated number entering the youngest age class per time step. The bars show the estimates and the error bars the approximate 95% intervals; `geom = "line"` draws a line with a shaded band. Estimated recruitment peaks in 2012 in this example. The age at entry is set by `rec.age`.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_recruitment)

<a id="plot_SSB_Rec"></a>

<a id="SSB_Rec"></a>
## 19. 产卵生物量与补充量 / Spawning stock biomass and recruitment

`age_at_recruitment` 的单位是年，默认 NULL 取最小拟合年龄（没有年龄元数据的结果用 1 年）。`plot_SSB_Rec()` 把给定的值除以拟合的 `growth_step`，要求在规则时间网格上对应整数个时间步。季度数据中，0.25 表示滞后一个季度，1 表示滞后四个季度。允许零滞后；拒绝负值、非有限值及非整数步滞后。没有 `growth_step` 的结果使用规则年份间隔；两类时间元数据都没有时沿用年度步长。

`age_at_recruitment` is in years, and the default NULL uses the youngest fitted age (1 year for a result saved without age metadata). `plot_SSB_Rec()` divides a supplied value by the fit's `growth_step` and requires an integer lag on a regular time grid. With quarterly data, 0.25 means one step and 1 means four steps. Zero lag is allowed; negative, nonfinite and fractional-step lags are rejected. Results without `growth_step` use their regular time spacing, or an annual step when `year` is missing as well.

```r
# 绘制本图 / Draw this figure
plot_SSB_Rec(b, age_at_recruitment = 1)
```

[![产卵生物量与补充量 / Spawning stock biomass and recruitment](figures/ytf/SSB_Rec.png)](figures/ytf/SSB_Rec.png)

每个点把产卵生物量与 `age_at_recruitment` 年后的补充量配对。默认 `age_at_recruitment = NULL` 使用最小拟合年龄：本例的年度拟合为 1 年，`rec.age = 0.25` 的季度拟合为一个季度。散点显示拟合序列中两者的关联。评估模型用 AR(1) 过程描述补充量的对数偏差，绘图函数只绘制配对值，不拟合亲体-补充量关系曲线。

Each point pairs spawning stock biomass with recruitment `age_at_recruitment` years later. The default, `age_at_recruitment = NULL`, uses the youngest fitted age: 1 year for this annual fit and one quarter for a quarterly fit with `rec.age = 0.25`. The scatter shows the association in the fitted series. The assessment models log recruitment deviations as an AR(1) process, and the plotting function draws the pairs without fitting a stock-recruitment curve.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_SSB_Rec)

<a id="plot_VB"></a>

<a id="VB"></a>
## 20. 各年龄组的平均体长 / Mean length at age

```r
# 模拟的年龄鉴定资料，并非论文实测 / Simulated age readings, not observations of the paper
set.seed(42)
ref <- data.frame(Age = rep(1:15, each = 5))
ref$Length <- VB_func(60, .2, 1/60, ref$Age) + rnorm(nrow(ref), 0, 2)
# 先把每个体长归入模型的体长组，再求均值 / Assign each length to its model length bin before averaging
ref$Mid <- b$len_mid[findInterval(ref$Length, b$len_border) + 1]
readings <- data.frame(age = 1:15,
  mean_length = as.numeric(tapply(ref$Mid, ref$Age, mean)),
  sd_length = as.numeric(tapply(ref$Mid, ref$Age, sd)))
# 绘制本图 / Draw this figure
plot_VB(b, observed = readings, parameter_curve = TRUE)
```

[![各年龄组的平均体长 / Mean length at age](figures/ytf/VB.png)](figures/ytf/VB.png)

对 ALSCL 拟合，`plot_VB()` 画由拟合的体长和各年龄组的尾数算出的各年龄平均体长，并取各时间步的均值（实线，数值与 `length_at_age()` 相同）。在 ALSCL 中，`Linf` 和 `k` 决定各体长组的生长增量，`Linf`、`k` 和 `t0` 决定补充个体的平均体长，所以它们不是各年龄平均体长的 von Bertalanffy 曲线的参数（[模型原理](USER_GUIDE.md#model-theory-paper-differences)）。默认图 `plot_VB(b)` 只画实线，不标注 `Linf` 和 `k`。`parameter_curve = TRUE` 把由 `Linf`、`k` 和 `t0` 计算的曲线加画为灰色虚线，图例和给出 `Linf`、`k` 的标注中称为“Curve from the growth parameters”；原始结构下，它是第一个时间步各年龄的平均体长，也是各时间步补充个体的平均体长，图注也这样说明。`observed` 把年龄鉴定得到的各年龄平均体长加画为点，本例带一个标准差的线段。对 ACL 拟合，`plot_VB(a)` 画 von Bertalanffy 曲线，它就是该模型的各年龄平均体长，并标注 `Linf` 和 `k`。

For an ALSCL fit, `plot_VB()` shows mean length at age calculated from the fitted numbers at length and age and averaged over the time steps (solid line; the values of `length_at_age()`). In ALSCL, `Linf` and `k` set the growth increment at length, and `Linf`, `k` and `t0` set the mean length of recruits, so they are not the parameters of a von Bertalanffy curve of mean length at age ([Model principles](USER_GUIDE.md#model-theory-paper-differences)). The default figure, `plot_VB(b)`, shows the solid line only and has no annotation of `Linf` and `k`. `parameter_curve = TRUE` adds the curve computed from `Linf`, `k` and `t0` as a dashed grey line, named "Curve from the growth parameters" in the legend and in the annotation that gives `Linf` and `k`; with the original structure it is the mean length at age in the first time step and the mean length of recruits in every time step, as the caption states. `observed` adds mean length at age from age readings as points, here with bars of one standard deviation. For an ACL fit, `plot_VB(a)` shows the von Bertalanffy curve, which is the mean length at age of that model, with the annotation of `Linf` and `k`.

每个体长组用其中点代表。本例最后一个体长组包含 49 cm 以上的全部个体，中点为 50 cm，所以高龄组的平均体长在 50 cm 处持平，低于虚线。与年龄鉴定资料比较时，请像上面的代码那样，先把鉴定个体的体长归入模型的体长组，两者才按同样的方法计算。与调查中采集的鉴定资料比较时用 `basis = "survey"`，此时各体长组的尾数先乘以各体长组的调查可捕系数。`years` 选择求均值的时间步。

Each length bin is represented by its midpoint. The last length bin of this example holds all fish above 49 cm and has the midpoint 50 cm, so the mean length of the older age classes levels off at 50 cm, below the dashed curve. For a comparison with age readings, assign the lengths of the aged fish to the length bins of the model, as the code above does, so that both means are calculated in the same way. Use `basis = "survey"` to compare with age readings of fish caught in the survey: the numbers at length are then multiplied by the survey catchability at length. `years` selects the time steps of the mean.

`se = TRUE` 画由 `Linf`、`k` 和 `t0` 计算的曲线的 95% 区间：对 ACL 拟合是图中曲线的区间，对 ALSCL 拟合是由生长参数计算的虚线的区间。三个参数都固定时（如本例），曲线没有区间，`se = TRUE` 会给出警告。模型不报告由拟合尾数算出的平均体长的标准误，所以不设 `parameter_curve = TRUE` 而设 `se = TRUE` 时，函数也给出警告。生长参数的协方差不可用或无法使用时，函数同样给出警告。这些情况下都不画区间，图中保留各条线和点，以及传入的标签、字号、刻度和主题。

`se = TRUE` draws the 95% interval of the curve computed from `Linf`, `k` and `t0`: for an ACL fit the interval of the plotted curve, and for an ALSCL fit the interval of the dashed curve from the growth parameters. When all three are fixed, as in this example, the curve has no interval, and `se = TRUE` gives a warning. The model reports no standard error for mean length at age from the fitted numbers, so `se = TRUE` without `parameter_curve = TRUE` also gives a warning. The function also warns when the growth covariance is unavailable or unusable. In each case no interval is drawn, and the figure keeps its lines and points and the labels, text sizes, breaks and theme you passed.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_VB)

<a id="plot_length_at_age"></a>

<a id="length_at_age"></a>
## 21. 各时间步各年龄组的平均体长 / Mean length at age by time step

```r
# 绘制本图 / Draw this figure
plot_length_at_age(b, ages = c(2, 5, 8, 11))
```

[![各时间步各年龄组的平均体长 / Mean length at age by time step](figures/ytf/length_at_age.png)](figures/ytf/length_at_age.png)

每个面板显示一个年龄组在各时间步的平均体长，数值来自 `length_at_age()`。原始结构的 ALSCL 拟合中，第一个时间步各年龄组的体长分布由 `Linf`、`k` 和 `t0` 给出。之后各时间步的体长由生长增量和各体长组的死亡决定，所以平均体长在最初几年发生变化，随后随补充和捕捞而波动。ACL 拟合只用一个年龄-体长转换矩阵，得到水平线。各面板有各自的纵轴时（默认的 `facet_scales = "free"` 或 `"free_y"`），这样的面板纵轴范围为该值上下各 5%，只在该值处有一个刻度标签；`facet_scales = "fixed"` 或 `"free_x"` 时，各面板共用一个纵轴，刻度照常标注。`observed` 接受年龄鉴定得到的各时间步、各年龄平均体长（列 `year`、`age` 和 `mean_length`，可加 `sd_length`），画成所属年龄组面板中的点；与调查中采集的鉴定资料比较时用 `basis = "survey"`。`ages` 和 `years` 选择年龄组和时间步，`facet_by = "none"` 把全部年龄组画在一个面板中。

Each panel shows the mean length of one age class in each time step, from `length_at_age()`. In the first time step of an ALSCL fit with the original structure, every age class has the length distribution given by `Linf`, `k` and `t0`. In later time steps the lengths follow from the growth increments and from mortality at length, so the mean length changes during the first years and then varies with recruitment and fishing. An ACL fit uses one age-length transition matrix and gives horizontal lines. When each panel has its own vertical axis, as with the default `facet_scales = "free"` or with `"free_y"`, the axis of such a panel spans the value plus or minus 5% and has one label, at the value; with `facet_scales = "fixed"` or `"free_x"`, the panels share one vertical axis, labelled as usual. `observed` takes mean length at age by time step from age readings (columns `year`, `age` and `mean_length`, optionally `sd_length`) and draws it as points in the panel of its age class; use `basis = "survey"` for readings of fish caught in the survey. `ages` and `years` select age classes and time steps, and `facet_by = "none"` draws all age classes in one panel.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_length_at_age)

<a id="plot_pla"></a>

<a id="pla"></a>
## 22. 年龄-体长转换矩阵 / Age-length transition matrix

```r
# 绘制本图 / Draw this figure
plot_pla(b)
```

[![年龄-体长转换矩阵 / Age-length transition matrix](figures/ytf/pla.png)](figures/ytf/pla.png)

静态矩阵 `pla` 的每一列给出一个年龄组的体长组概率，列内概率之和为 1。ACL 在每个时间步用它将各年龄组的尾数转换为各体长组的尾数。ALSCL 用它初始化种群并分配补充个体的体长，后续体长分布由生长和存活过程决定。要得到 ALSCL 某年龄、某时间步的实际体长分布，应将 `NLA` 中对应的体长向量归一化。颜色表示各组概率，最后一个体长组包含分布的上尾。横轴显示拟合年龄，最大的年龄是附加年龄组（plus group），标为“15+”。保存时没有年龄元数据的结果按年龄组的位置绘制，横轴标签为“Age bin”。

Each column of the static `pla` matrix gives length-bin probabilities for one age class and sums to one. ACL uses this matrix to convert numbers at age to numbers at length in every time step. ALSCL uses it to initialize the population and assign lengths to recruits; subsequent length distributions follow growth and survival. To obtain the realized distribution at a given age and time in ALSCL, normalize the corresponding length vector in `NLA`. The color shows the probability in each bin, and the last bin includes the upper tail. The horizontal axis shows the fitted ages, and the oldest age, a plus group, is marked "15+". A result saved without age metadata is plotted against the position of the age class, and its axis label reads "Age bin".

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_pla)

<a id="plot_fishing_mortality"></a>

<a id="F_ACL_year"></a>
## 23. ACL 各年龄组捕捞死亡系数随时间的变化 / ACL fishing mortality over time by age class

每个面板只有一个估计值时显示为点，带状区间改用误差线；已选择 `se_type = "errorbar"` 时不会重复添加区间。

A panel with one estimate uses a point and an error bar in place of a ribbon. Choosing `se_type = "errorbar"` does not add a duplicate interval.

`plot_fishing_mortality()` 从 `acl_theme_set()` 取标题、坐标轴标签、`x_breaks` 和 `x_expand`：标题键为 `F_year`、`F_age`、`F_length`，区间图加 `_se`；标签为 `xlab$year`、`xlab$age` 或 `xlab$length` 以及 `ylab$F`。年龄模式的横轴显示拟合年龄，附加年龄组标为“15+”这样的形式；带区间（`se = TRUE`）的 ALSCL 图只显示附加年龄组之前的年龄。保存时没有年龄元数据的结果按年龄组的位置绘制，未设置 `xlab$age` 时默认标签为“Age bin”。默认的 `ylab$F` 标签注明捕捞死亡系数的时间基准，例如“Fishing mortality rate (per year)”；调用中给出的标签和刻度优先。`base_theme` 接受 `"theme_bw"`、`"bw"` 等主题名、ggplot2 主题对象或 `NULL`（全局设置），各种情况下网格线都由 `grid` 设置决定。

`plot_fishing_mortality()` takes its title, axis labels, `x_breaks` and `x_expand` from `acl_theme_set()`: title keys `F_year`, `F_age` and `F_length`, with `_se` added for interval plots, and labels `xlab$year`, `xlab$age` or `xlab$length` and `ylab$F`. In age mode the horizontal axis shows the fitted ages, and the plus group is marked as in "15+"; an ALSCL plot with intervals (`se = TRUE`) shows the ages before the plus group. A result saved without age metadata is plotted against the position of the age class, and its default label reads "Age bin" unless you set `xlab$age`. The default `ylab$F` label states the time basis of the rate, for example "Fishing mortality rate (per year)"; labels and breaks given in the call take precedence. `base_theme` accepts a theme name such as `"theme_bw"` or `"bw"`, a ggplot2 theme object, or `NULL` for the global setting, and the grid lines follow the `grid` setting in every case.

```r
# 绘制本图 / Draw this figure
plot_fishing_mortality(a, type = "year", se = TRUE)
```

[![ACL 各年龄组捕捞死亡系数随时间的变化 / ACL fishing mortality over time by age class](figures/ytf/F_ACL_year.png)](figures/ytf/F_ACL_year.png)

每个面板显示 ACL 一个年龄组的瞬时捕捞死亡系数（`F`）及其近似 95% 区间。F 的时间单位由模型时间步决定，本例为一年，季度拟合则为一个季度。每条线的最后一个时间步（2019 年）画成空心点，因为该时间步的 F 没有调查观测提供信息；这些面板较窄，通向该点的虚线段太短，看不出是虚线。

Each panel shows the estimated instantaneous fishing mortality rate (`F`) for one ACL age class, with its approximate 95% interval. F is expressed per model time step. The time step is one year here and one quarter in a quarterly fit. Each line ends in an open point at the last time step, 2019, because no survey observation informs F in that time step; in these narrow panels the dashed segment into it is too short to show its dashes.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_fishing_mortality)

<a id="F_ACL_age"></a>
## 24. ACL 各时间步各年龄组的捕捞死亡系数 / ACL fishing mortality at age by time step

```r
# 绘制本图 / Draw this figure
plot_fishing_mortality(a, type = "age", se = TRUE)
```

[![ACL 各时间步各年龄组的捕捞死亡系数 / ACL fishing mortality at age by time step](figures/ytf/F_ACL_age.png)](figures/ytf/F_ACL_age.png)

每个面板显示 ACL 在一个时间步的估计值及其近似 95% 区间，横轴为拟合年龄（附加年龄组标为“15+”）。本例中多数年份的曲线较平，表示各年龄组的估计捕捞死亡系数相近；2007 至 2010 年低龄组的估计值较高。2019 年面板的线为虚线，因为最后一个时间步的 F 是没有调查观测提供信息的预测值。

Each panel shows the same ACL estimates for one time step, with the fitted ages on the horizontal axis (the plus group is marked "15+") and approximate 95% intervals. In most years of this example the profiles are nearly flat, which indicates similar estimated fishing mortality across ages; from 2007 to 2010 the estimates are higher at the younger ages. The line of the 2019 panel is dashed, because F in the last time step is a prediction that no survey observation informs.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_fishing_mortality)

<a id="F_ALSCL_year"></a>
## 25. ALSCL 各体长组捕捞死亡系数随时间的变化 / ALSCL fishing mortality over time by length bin

```r
# 绘制本图 / Draw this figure
plot_fishing_mortality(b, type = "year", se = TRUE)
```

[![ALSCL 各体长组捕捞死亡系数随时间的变化 / ALSCL fishing mortality over time by length bin](figures/ytf/F_ALSCL_year.png)](figures/ytf/F_ALSCL_year.png)

每个面板显示一个体长组的捕捞死亡系数（`FL`）随时间的变化及其近似 95% 区间。本例在 2008 年前后的高值以中等体长组最为明显。每条线的最后一个时间步（2019 年）画成空心点，因为该时间步的 F 没有调查观测提供信息；这些面板较窄，通向该点的虚线段太短，看不出是虚线。

Each panel shows how fishing mortality at length (`FL`) changes over time for one length bin, with an approximate 95% interval. The estimated peak around 2008 is most pronounced at intermediate lengths. Each line ends in an open point at the last time step, 2019, because no survey observation informs F in that time step; in these narrow panels the dashed segment into it is too short to show its dashes.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_fishing_mortality)

<a id="F_ALSCL_age"></a>
## 26. ALSCL 各时间步的各年龄组捕捞死亡系数 / ALSCL fishing mortality at age by time step

```r
# 绘制本图 / Draw this figure
plot_fishing_mortality(b, type = "age", se = TRUE)
```

[![ALSCL 各时间步的各年龄组捕捞死亡系数 / ALSCL fishing mortality at age by time step](figures/ytf/F_ALSCL_age.png)](figures/ytf/F_ALSCL_age.png)

ALSCL 将同一年龄组各体长组的存活尾数相加，再除以该年龄组的期初尾数，得到存活比例。本例中 M 为常数，各年龄组的捕捞死亡系数为 `FA = -log(存活比例) - M`。

每个面板显示一个时间步。设置 `se = TRUE` 时，图中显示 2000 至 2018 年 1 至 14 龄的估计值及近似 95% 区间。它们对应 `report$FA` 中有标准误的单元格。`report$ZA` 保存相应的各年龄组总死亡系数。

设置 `se = FALSE` 时，图中还显示附加年龄组（15+）和最后一个时间步。M 为常数时，函数用体长和各年龄组的尾数（`report$NLA`）及各体长组的总死亡系数（`report$ZL`）补算这些值。拟合报告含有 `report$M_LAY` 时，函数使用 `report$NLA`、各体长组的捕捞死亡系数（`report$FL`）和按体长、年龄及时间步给出的自然死亡系数（`report$M_LAY`）。计算各年龄组的 F 时，从该年龄组的总死亡系数中减去按各体长组尾数加权的平均 M。

最后一个面板用虚线表示 F 过程的预测值，因为没有后续调查观测这一时间步的存活情况。`extract_estimates(b, "FA")` 返回所有年龄和时间步的估计值，附加年龄组和最后一个时间步的标准误为 `NA`。

For each age, ALSCL divides the total number surviving across lengths by the number present at the start of the step. With constant M, as in this example, `FA = -log(survival proportion) - M`.

Each panel shows one time step. With `se = TRUE`, the figure shows ages 1 to 14 in 2000 to 2018 with approximate 95% intervals. These are the cells of `report$FA` that have standard errors. `report$ZA` holds the corresponding total mortality at age.

With `se = FALSE`, the plot also shows the plus group (15+) and the last time step. For constant M, the function fills these cells using numbers at length and age (`report$NLA`) and total mortality at length (`report$ZL`). When the fit includes `report$M_LAY`, it uses `report$NLA`, fishing mortality at length (`report$FL`) and natural mortality by length, age and time step (`report$M_LAY`). It subtracts the mean M at each age, weighted by numbers at length, from total mortality at that age.

The dashed line in the final panel marks a prediction from the F process. No subsequent survey observes survival through that step. `extract_estimates(b, "FA")` returns every age and time step, with `NA` standard errors for the plus group and the final step.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_fishing_mortality)

<a id="F_ALSCL_length"></a>
## 27. ALSCL 各时间步各体长组的捕捞死亡系数 / ALSCL fishing mortality at length by time step

```r
# 绘制本图 / Draw this figure
plot_fishing_mortality(b, type = "length", se = TRUE)
```

[![ALSCL 各时间步各体长组的捕捞死亡系数 / ALSCL fishing mortality at length by time step](figures/ytf/F_ALSCL_length.png)](figures/ytf/F_ALSCL_length.png)

每个面板显示一个时间步各体长组的捕捞死亡系数及其近似 95% 区间。横轴按体长组中点（`len_mid`）的实际间距绘制。本例中，体长约 20 至 35 的组估计捕捞死亡系数较高。2019 年面板的线为虚线，因为最后一个时间步的 F 是没有调查观测提供信息的预测值。

Each panel shows fishing mortality at length for one time step, with an approximate 95% interval. Length-bin midpoints (`len_mid`) are plotted at their actual spacing. In this example, estimated fishing mortality is higher at intermediate lengths, around 20 to 35. The line of the 2019 panel is dashed, because F in the last time step is a prediction that no survey observation informs.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_fishing_mortality)

<a id="plot_natural_mortality"></a>

<a id="plot_survey_catchability"></a>

<a id="inputs"></a>
## 28. 拟合所用的自然死亡系数和调查可捕系数 / Natural mortality rate and survey catchability used in the fit

```r
# 绘制本图 / Draw this figure
(plot_natural_mortality(b, title = "Natural mortality rate") +
    expand_limits(y = 0)) |
  plot_survey_catchability(b, point_size = 1.5,
    title = "Survey catchability at length")
```

[![拟合所用的自然死亡系数和调查可捕系数 / Natural mortality rate and survey catchability used in the fit](figures/ytf/inputs.png)](figures/ytf/inputs.png)

两个面板显示的都是你给定的输入，不是估计值。`plot_natural_mortality()` 的图形随 `M` 的形式而定：单个数值画成水平线（如本例）；按年龄组给定时画 M 随年龄的变化，随时间变化时改为画 M 随时间步的变化，每个年龄组一个面板；按体长给定（ALSCL）时画 M 随体长的变化。`plot_survey_catchability()` 显示由 `sel_L50` 和 `sel_L95` 或由 `survey_q` 给出的各体长组可捕系数。`survey_q` 各时间步不同时，每条不同的曲线画一条线并标出其适用的时间步；`type = "age"` 显示各年龄组的调查选择性（`survey_q_age`）。调查指数不能确定总死亡中捕捞死亡和自然死亡各占多少，也不能确定可捕系数的水平，所以 F、渔获量和丰度的水平取决于这两项输入（[选择拟合设置](USER_GUIDE.md#fitting)）。报告中请把它们与估计值一并给出。

当图例列出的年份较多时，年份会分行显示，便于查阅每条曲线对应的调查年份。

Both panels show inputs that you supplied, not estimates. `plot_natural_mortality()` follows the form of `M`: a single value is a horizontal line (as here), a rate by age class is drawn against age or, when it changes over time, against the time step with one panel per age class, and a rate by length (ALSCL) is drawn against length. `plot_survey_catchability()` shows the catchability at length from `sel_L50` and `sel_L95` or from `survey_q`. When `survey_q` differs among time steps, it draws one line for each distinct curve and names the time steps of each, and `type = "age"` shows survey selectivity at age (`survey_q_age`). The survey index does not inform the split of total mortality into fishing and natural mortality or the level of catchability, so the level of F, catch and abundance depends on these inputs ([Choose the fitting settings](USER_GUIDE.md#fitting)). Show them next to the estimates in a report.

Long lists of years in the legend wrap across lines so that the years assigned to each curve remain visible.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_natural_mortality) · [`plot_survey_catchability()`](FUNCTION_REFERENCE.md#plot_survey_catchability)

<a id="plot_residuals"></a>

<a id="residuals_length"></a>
## 29. 按体长组分面的对数残差 / Log residuals by length bin

```r
# 绘制本图 / Draw this figure
plot_residuals(b, facet_by = "length")
```

[![按体长组分面的对数残差 / Log residuals by length bin](figures/ytf/residuals_length.png)](figures/ytf/residuals_length.png)

对数残差，即观测对数调查指数减拟合值，每个体长组一个面板，横轴为时间：深蓝线连接残差，灰线为零，青绿色虚线为平滑线。用它找模型拟合不好的体长组（零值和缺失观测没有残差）；多年同号的残差（如本例 16 cm 组为正、20 cm 组为负）说明系统性偏差，序列末端的趋势（如 50 cm 组）提示模型没有跟上的变化。

每个分面内，缺失或排除的观测会断开残差线和趋势线。单个有效观测画成点。连续 2 至 5 个观测用直线拟合趋势，连续至少 6 个观测用 loess。

Log residuals, the observed minus the fitted log survey index, one panel per length bin with time on the horizontal axis: the dark blue line joins the residuals, the grey line is zero and the dashed teal curve is a smoother. Use it to find bins the model misfits (zero and missing observations have no residual); residuals of one sign over many years, as in the 16 cm bin (positive) and the 20 cm bin (negative) here, mean a systematic misfit, and a trend at the end of the series, as in the 50 cm bin, points to a change the model misses.

Within each facet, a missing or excluded observation breaks the residual line and its trend. A single observed value is drawn as a point. Each consecutive run of 2-5 observations has a linear trend, and a run of 6 or more uses loess.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_residuals)

<a id="residuals_year"></a>
## 30. 按时间步分面的对数残差 / Log residuals by time step

```r
# 绘制本图 / Draw this figure
plot_residuals(b, facet_by = "year")
```

[![按时间步分面的对数残差 / Log residuals by time step](figures/ytf/residuals_year.png)](figures/ytf/residuals_year.png)

同一组残差按体长排列：每个时间步一个面板，横轴为体长，带零线和平滑线。观察哪些体长范围的残差持续高于或低于零。本例 2015 年起最大体长组的正尖峰表示那几年的观测指数高于拟合值。重复出现的符号变化可提示偏差随体长变化；平滑线在某个体长穿过零线，本身不表示该体长存在偏差。

The same residuals arranged by length: one panel per time step, with length on the horizontal axis, a zero line and a smoother. Look for length ranges with residuals persistently above or below zero. The positive spikes in the largest bin from 2015 onward indicate observed indices above the fitted values in those years. Repeated changes in sign can suggest length-dependent misfit; the smoother crossing zero at a particular length is not itself evidence of bias at that length.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_residuals)

<a id="plot_deviance"></a>

<a id="deviation_R_TRUE"></a>
## 31. 补充量的对数偏差 / Log recruitment deviations

```r
# 绘制本图 / Draw this figure
plot_deviance(b, type = "R", log = TRUE, se = TRUE,
  point_size = 1.2)
```

[![补充量的对数偏差 / Log recruitment deviations](figures/ytf/deviation_R_TRUE.png)](figures/ytf/deviation_R_TRUE.png)

点表示估计的补充量对数偏差，误差线表示近似 95% 区间。对数偏差为零时，补充量等于拟合过程的中位数 `exp(mean_log_R)`。负值表示该时间步的补充量低于这个中位数。

The points are estimated log recruitment deviations and the bars are approximate 95% intervals. Zero corresponds to the median recruitment of the fitted process, `exp(mean_log_R)`. A negative estimate indicates recruitment below that median.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_deviance)

<a id="deviation_R_FALSE"></a>
## 32. 补充量与其中位数之比 / Recruitment relative to its median

```r
# 绘制本图 / Draw this figure
plot_deviance(b, type = "R", log = FALSE, se = TRUE,
  point_size = 1.2)
```

[![补充量与其中位数之比 / Recruitment relative to its median](figures/ytf/deviation_R_FALSE.png)](figures/ytf/deviation_R_FALSE.png)

设置 `log = FALSE` 后，每个点表示该时间步的补充量与过程中位数之比。2012 年的比值为 1.77，表示估计补充量比中位数高 77%。区间端点由对数尺度的端点取指数得到。

With `log = FALSE`, each point is recruitment divided by the process median. A ratio of 1.77, as in 2012, means that estimated recruitment was 77% above that median. The interval endpoints are exponentiated from the log scale.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_deviance)

<a id="deviation_F_TRUE"></a>
## 33. 捕捞死亡系数的对数偏差 / Log fishing mortality deviations

```r
# 绘制本图 / Draw this figure
plot_deviance(b, type = "F", log = TRUE, se = TRUE,
  point_size = 1.2)
```

[![捕捞死亡系数的对数偏差 / Log fishing mortality deviations](figures/ytf/deviation_F_TRUE.png)](figures/ytf/deviation_F_TRUE.png)

点和近似 95% 区间表示各时间步捕捞死亡系数的对数偏差。偏差为零对应原尺度上的过程中位数 `exp(mean_log_F)`。ALSCL 按体长组分面，ACL 按年龄组分面。各组共用 F 时只有一个面板。

Points and approximate 95% intervals show log fishing mortality deviations over time. Zero corresponds to the process median, `exp(mean_log_F)`, on the original scale. ALSCL shows one panel per length bin, ACL one per age class. A fit with shared F has one panel.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_deviance)

<a id="deviation_F_FALSE"></a>
## 34. 捕捞死亡系数与其中位数之比 / Fishing mortality rate relative to its median

```r
# 绘制本图 / Draw this figure
plot_deviance(b, type = "F", log = FALSE, se = TRUE,
  point_size = 1.2)
```

[![捕捞死亡系数与其中位数之比 / Fishing mortality rate relative to its median](figures/ytf/deviation_F_FALSE.png)](figures/ytf/deviation_F_FALSE.png)

每个点表示估计捕捞死亡系数与过程中位数之比。比值为 0.5 表示该时间步该组的捕捞死亡系数为中位数的一半。误差线为对数尺度区间端点取指数后得到的近似 95% 区间。

Each point is the fitted fishing mortality rate divided by the process median. A ratio of 0.5 means fishing mortality was half that median. The error bars show the approximate 95% intervals after exponentiation.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_deviance)

<a id="plot_ridges"></a>

<a id="ridges"></a>
## 35. 体长组成山脊图 / Length composition ridges

山脊图的两个面板均保留模型的完整体长范围，包括最小或最大体长组缺测以及全部观测缺失的情况。自定义 `x_breaks` 和全局 `x_expand` 同时作用于两个面板。`ridges_scale` 必须为 `NULL`（自动高度）或一个有限正数；零、负数、缺失值、无穷大和向量均会报错。

Both ridge panels retain the full model length range, even when the shortest or longest bins are unobserved or all observations are missing. Custom `x_breaks` and global `x_expand` apply to both panels. `ridges_scale` must be `NULL` (automatic height) or one finite positive number; zero, negative values, missing values, infinity and vectors are rejected.

```r
# 绘制本图 / Draw this figure
plot_ridges(b) # 默认蓝色渐变 / Default blue gradient
```

[![体长组成山脊图 / Length composition ridges](figures/ytf/ridges.png)](figures/ytf/ridges.png)

每条曲线表示一个时间步各体长组调查指数的相对组成，左面板为观测值，右面板为拟合值。`plot_ridges()` 返回 patchwork 对象，整张图有一个总标题，两个面板各有标题；`p[[1]]` 和 `p[[2]]` 分别取出观测面板和拟合面板。时间轴在年度拟合中显示年份，在季度拟合中显示季度（如“2000 Q2”）。2013 年之后，体长组成中较大体长的个体比 2010-2012 年多，但多数年份的峰值仍在 20 到 22 附近。可比较两个面板的峰值位置和分布宽度。某个时间步全部缺测时不绘制该时间步的观测曲线，部分缺测时仅用有观测的体长组计算观测比例。

Each ridge shows the relative survey index across lengths in one time step, with observations on the left and the fit on the right. `plot_ridges()` returns a patchwork object with one figure title and a title on each panel; `p[[1]]` and `p[[2]]` extract the observed and the fitted panel. The time axis shows years for annual fits and quarters, as in "2000 Q2", for quarterly fits. After 2013 the compositions hold more fish at larger lengths than in 2010-2012, although the peak stays near 20 to 22 in most years. Compare the position and spread of the distributions. A step with no observations has no observed ridge, and a partially observed step is normalized over the observed bins only.

缺失或被排除的体长组会断开观测轮廓和填色。孤立的观测体长组在缩放后的组成高度处画为点；归一化仍使用该时间步的全部正观测。左右面板使用相同的时间位置、纵轴范围和时间配色，包括完全缺测的时间步。`spectral` 等 Brewer 配色也支持只有两个时间步的结果。

Missing or excluded length bins break the observed outline and fill. An isolated observed bin is drawn as a point at its scaled composition height; normalization still uses all positive observations in that time step. Both panels keep the same time positions, vertical range and time colors, including time steps without observations. Brewer palettes such as `spectral` also support results with two time steps.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_ridges)


### 边界体长组缺测 / Missing boundary length bins

这个合成绘图示例的最小两个和最大两个体长组均缺测，第一个时间步也全部缺测。两个面板仍显示 10 至 90 个长度单位的范围，并保留四个时间步的位置。观测组成用剩余体长组归一化，拟合组成用全部体长组归一化，两者的归一化总量不同。空白区域不代表零观测。

This synthetic illustration has no observations in the two smallest or two largest length bins, and no observations in the first time step. Both panels still span 10-90 length units and keep all four time positions. The observed composition uses the remaining bins; the fitted composition uses all bins, so their normalizing totals differ. Blank areas are not zero observations.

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

![Missing boundary length bins](figures/sparse-panels/ridges-missing-edges.png)

<a id="plot_compare_ts"></a>

<a id="compare_ts"></a>
## 36. 种群时间序列比较 / Population time series comparison

每个模型分别判断是否只有一个估计值；单点用点与误差线，有多个时间步的结果仍用曲线与带状区间。

Each model is handled separately: a single estimate uses a point and error bar, while a series of several time steps retains its line and ribbon.

```r
# 绘制本图 / Draw this figure
plot_compare_ts(a, b, se = TRUE)
```

[![种群时间序列比较 / Population time series comparison](figures/ytf/compare_ts.png)](figures/ytf/compare_ts.png)

两次拟合的产卵生物量、补充量、总生物量、总丰度和渔获尾数时间序列，每个量一个面板，纵轴各自取值：ACL 为深蓝实线，ALSCL 为橙色虚线（`compare_colors`、`compare_linetypes`），`se = TRUE` 时加上各自的 95% 区间。渔获尾数面板中，最后一个时间步（2019 年）是没有调查观测提供信息的预测值，所以通向它的一段画成点线，该时间步的点为空心，图注说明了这一点。用它看两个模型在哪里分歧；本例生物量和产卵生物量在 2014 年后分开，自由纵轴使振幅只能在面板内比较，不能跨面板比较。

渔获尾数（`CN`）、渔获重量（`CB`）和补充量（`Rec`）均为每个模型时间步的总量。请查看图注中的单位。年度总量与季度总量对应的时长不同，图中保留各自的原始尺度。即使两组月数据的起始月份不同，经过舍入的月份也会对齐。

Time series of spawning stock biomass (SSB), recruitment, total biomass, total abundance and catch in numbers from two fits, one panel per quantity with its own vertical scale: ACL is the dark blue solid line and ALSCL the orange dashed line (`compare_colors`, `compare_linetypes`), and `se = TRUE` adds each fit's 95% band. In the catch panel the last time step, 2019, is a prediction that no survey observation informs, so the segment into it is dotted and its points are open, as the caption says. Use it to see where the two models disagree; the ACL and ALSCL series separate after 2014 in biomass and SSB here, and the free vertical scales make amplitudes comparable within a panel but not across panels.

Catch in numbers (`CN`), catch in weight (`CB`) and recruitment (`Rec`) are totals per model time step. Check the units in the caption. An annual total and a quarterly total cover different periods. The plot leaves both on their original scales. Rounded monthly labels align even if the series start in different months.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_compare_ts)

<a id="plot_compare_F"></a>

<a id="compare_F"></a>
## 37. 捕捞死亡系数矩阵比较 / Fishing mortality matrices

```r
# 绘制本图 / Draw this figure
plot_compare_F(a, b)
```

[![捕捞死亡系数矩阵比较 / Fishing mortality matrices](figures/ytf/compare_F.png)](figures/ytf/compare_F.png)

两次拟合各一张捕捞死亡系数热图，横轴为时间，纵轴为各自的组（ACL 为年龄组，ALSCL 为体长组），共用一个 `F` 色标。用它看每个模型中捕捞在何时、哪些组最重；两图的行是不同维度，所以比较深色列的时间（本例 2007 至 2010 年）而不是逐格比较，F 汇总图可比较各模型的组间最大值或均值，解读时须区分年龄组和体长组的定义。ACL 热图按拟合使用的年龄标示各行，季度数据可显示小数年龄；最大的年龄组是附加年龄组（plus group），用加号标出（“Age 15+”）。旧拟合缺少年龄坐标时，行标签为“Age bin 1”这样的年龄组序号。要在相同年龄上汇总两次拟合，使用 `plot_compare_F_ts(basis = "age")`。

F 是每个时间步的捕捞死亡系数，因此 `plot_compare_F()` 和 `plot_compare_F_ts()` 都要求两个模型的时间步长相同。热图用虚线框标出预测的 F，对应图中数据的 `extrapolated = TRUE`。

Heat maps of fishing mortality, one per fit, time on the horizontal axis and the fit's own groups on the vertical axis (age classes for ACL, length bins for ALSCL) with one color scale for `F`. Use it to see when and in which groups fishing was heaviest in each model; the rows are different dimensions, so compare the timing of the dark columns (2007 to 2010 here) rather than single cells, and use the summary F figures to compare each model's group maximum or mean, keeping the age and length definitions explicit. The ACL rows show fitted ages, including fractional ages for seasonal data, and the oldest age class, a plus group, is marked with a plus sign ("Age 15+"). For an older fit without age coordinates, the rows are labelled with numbered age bins, such as "Age bin 1". For a summary of both fits over the same ages, use `plot_compare_F_ts(basis = "age")`.

Both `plot_compare_F()` and `plot_compare_F_ts()` require the same time step because F is a rate per time step. Dashed borders enclose predicted F in the heat map. These cells have `extrapolated = TRUE` in the plot data.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_compare_F)

<a id="plot_compare_residuals"></a>

<a id="compare_residuals"></a>
## 38. 残差联合诊断 / Combined residual diagnostics

平均残差面板保留拟合使用的全部时间步，包括第一个或最后一个时间步全部缺测的情况。这些时间步保留横轴位置，但不会补造残差或误差线。

The mean-residual panel keeps every time step of the fit, including unobserved first or last time steps. These time steps occupy space on the axis but do not acquire fabricated residuals or error bars.

```r
# 绘制本图 / Draw this figure
plot_compare_residuals(a, b, dat)
```

[![残差联合诊断 / Combined residual diagnostics](figures/ytf/compare_residuals.png)](figures/ytf/compare_residuals.png)

四个面板显示两次拟合的样本内对数残差：直方图、正态分位数-分位数图、各时间步的平均对数残差及加减一个标准差的误差线，以及各体长组绝对残差的箱线图。ACL 为深蓝，ALSCL 为橙色。直方图较宽表示离散程度较大；分位数-分位数图中看点的弯曲和不对称，它们提示偏斜或重尾，不要看斜率，因为这些残差以拟合的随机效应为条件。从 ACL 和 ALSCL 对 `YTF_example` 的拟合模拟数据并重新拟合 48 次，其中 47 次通过收敛诊断，这 47 次的标准化条件残差的标准差都小于 1（0.94 到 0.98；[重新拟合记录](results/residual-sd-refits.csv)）。绝对残差较大的体长组拟合较差，例如本例 ALSCL 的 16 cm 组和 50 cm 组。标准差误差线表示残差的离散程度，不是均值的置信区间。

Four panels show the in-sample log residuals of both fits: a histogram, a normal quantile-quantile plot, the mean log residual by time step with bars of plus or minus one standard deviation, and box plots of absolute residuals by length bin. ACL is dark blue and ALSCL orange. A wider histogram indicates greater dispersion; in the quantile-quantile plot, read curvature and asymmetry of the points as signs of skewness or heavy tails, not the slope, because the residuals are conditional on the fitted random effects. In 48 refits to data simulated from fits of ACL and ALSCL to `YTF_example`, 47 passed the convergence diagnostics, and in each of these 47 the standard deviation of the standardized conditional residuals was below one (0.94 to 0.98; [record of the refits](results/residual-sd-refits.csv)). Higher absolute residuals identify poorly fitted bins, including the 16 cm and 50 cm bins for ALSCL here. The standard-deviation bars describe residual spread, not confidence intervals for the mean.

某个时间步全部缺测会断开平均残差线，孤立的有观测时间步仍显示为点。只有该时间步至少有两个观测体长组时才绘制标准差误差线；仅有一个观测时仍保留残差点。

A wholly unobserved time step breaks the mean-residual line. Isolated observed time steps remain visible as points. A standard deviation bar is drawn only when the time step contains at least two observed length bins; a single observation still contributes its residual point.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_compare_residuals)

<a id="plot_compare_growth"></a>

<a id="compare_growth"></a>
## 39. 两模型各年龄组的平均体长 / Mean length at age of both models

参考数据 / Reference data:

```r
# 模拟的年龄鉴定资料，并非论文实测 / Simulated age readings, not observations of the paper
set.seed(42)
ref <- data.frame(Age = rep(1:15, each = 5))
ref$Length <- VB_func(60, .2, 1/60, ref$Age) + rnorm(nrow(ref), 0, 2)
```

```r
# 绘制本图 / Draw this figure
plot_compare_growth(a, b, age_range = c(1, 15), ref_data = ref,
  ref_name = "Simulated age readings",
  nls_start = list(Linf = 60, k = 0.2, t0 = 1/60))
```

[![两模型各年龄组的平均体长 / Mean length at age of both models](figures/ytf/compare_growth.png)](figures/ytf/compare_growth.png)

左图：两次拟合按同一口径计算、并取各时间步均值的各年龄平均体长（ACL 深蓝实线，来自年龄-体长转换矩阵；ALSCL 橙色虚线，来自拟合的体长和各年龄组的尾数），另有 `nls()` 对 `ref_data` 拟合的深灰色点划线参考曲线及该数据的灰点。副标题给出口径和时间步，以及参考曲线的 `Linf` 和 `k`。右图：两次拟合按同一口径算出的各年龄体长概率分布热图，横轴为拟合年龄，纵轴为体长组中点；两图都把最大的年龄组（附加年龄组）标为 15+；ALSCL 的热图是拟合尾数中各年龄组在各体长组的比例。左图不画由两次拟合的生长参数计算的曲线。在 ACL 中，`Linf`、`k` 和 `t0` 是各年龄平均体长曲线的参数；在 ALSCL 中，它们决定各体长组的生长增量和补充个体的平均体长，所以两个模型的参数含义不同。`compare_models(a, b, dat)$length_at_age` 的表格采用调查口径，数值与 `plot_compare_growth(a, b, basis = "survey")` 的左图相同；本图采用默认的种群口径。两次拟合的线在 50 cm 附近持平，因为最后一个体长组包含 49 cm 以上的全部个体，并用其中点代表。参考数据的体长没有归入体长组，所以参考曲线继续上升。

Left: mean length at age of both fits on the same basis, averaged over the time steps (ACL dark blue solid, from its age-length transition matrix; ALSCL orange dashed, from its fitted numbers at length and age), with the dark grey dot-dash reference curve that `nls()` fits to `ref_data` and the grey points of that data. The subtitle states the basis and the time steps, and gives `Linf` and `k` of the reference curve. Right: the probability of length given age of both fits as heat maps on the same basis, with the fitted ages on the horizontal axis and the length-bin midpoints on the vertical axis; in both panels the oldest age, a plus group, is marked 15+; for ALSCL it is the proportion of each age class in each length bin from the fitted numbers. The left panel does not draw curves from the growth parameters of the fits. In ACL, `Linf`, `k` and `t0` are the parameters of a curve of mean length at age; in ALSCL they set the growth increment at length and the mean length of recruits, so the parameters of the two models have different meanings. The table `compare_models(a, b, dat)$length_at_age` is on the survey basis and holds the values of the left panel of `plot_compare_growth(a, b, basis = "survey")`; this figure uses the default population basis. The lines of the two fits level off near 50 cm because the last length bin, which holds all fish above 49 cm, is represented by its midpoint. The reference lengths are not assigned to length bins, so the reference curve continues to rise.

`observed` 把年龄鉴定得到的各年龄平均体长加画为点，可带标准差或区间，例如 `plot_compare_growth(a, b, observed = readings, basis = "survey")`，其中 `readings` 见[图 20](#plot_VB)。与调查中采集的鉴定资料比较时用 `basis = "survey"`。省略 `age_range` 时画两次拟合的全部年龄组；显式范围须为两个有限且递增的年龄，选取其中的年龄组。`years` 选择求均值的时间步。

`observed` adds mean length at age from age readings as points, with an optional standard deviation or interval, for example `plot_compare_growth(a, b, observed = readings, basis = "survey")` with the `readings` of [figure 20](#plot_VB). Use `basis = "survey"` for readings of fish caught in the survey. Omit `age_range` to draw all age classes of both fits; an explicit range must contain two finite increasing ages and selects the age classes within it. `years` selects the time steps of the mean.

拟合参考曲线至少需要三个不同年龄的完整年龄和体长观测对。曲线从拟合的 `t0` 和 `age_range` 下限两者中较大的值开始绘制，止于 `age_range` 的上限。默认上下限取自两次模型拟合的全部年龄组。如果默认初值导致拟合失败，函数会根据观测年龄和体长重新选择初值，再拟合一次参考曲线。如果曲线仍然拟合失败，请核对 `ref_data` 中 `Age` 和 `Length` 的单位是否与模型拟合所用单位一致。要更换初值，可参照示例，通过 `nls_start` 传入命名列表或命名数值向量。如果上限小于或等于拟合的 `t0`，可扩大 `age_range` 以包含更大的年龄。省略参考曲线时，图中仍可显示模型估计和观测点。

Fitting the reference curve requires complete age and length pairs at three or more distinct ages. The curve starts at the greater of the fitted `t0` and the lower limit of `age_range`, and ends at its upper limit. By default, these limits span the age classes of both fits. If the default starting values fail, the function uses the observed ages and lengths to choose new starting values and fits the reference curve once more. If the curve cannot be fitted, check that `Age` and `Length` in `ref_data` use the same units as the fits. To try other starting values, give `nls_start` a named list or numeric vector, as in the example. If the upper limit is at or below the fitted `t0`, extend `age_range` to include older ages. The model estimates and observed points can still be plotted when the reference curve is omitted.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_compare_growth)

<a id="plot_compare_CatL"></a>

<a id="compare_CatL"></a>
## 40. 两模型调查拟合 / Survey fits from both models

```r
# 绘制本图 / Draw this figure
plot_compare_CatL(a, b, dat, years = c(2000, 2005, 2010, 2015))
```

[![两模型调查拟合 / Survey fits from both models](figures/ytf/compare_CatL.png)](figures/ytf/compare_CatL.png)

所选时间步（`years`，省略则显示全部）的调查指数随体长变化，每个时间步一个面板：灰点为观测指数，深蓝实线为 ACL 拟合，橙色虚线为 ALSCL 拟合，均为 `exp(Elog_index)` 中位数，零值和缺失观测不画点。用它看哪个模型跟得上观测的体长组成；本例两者都跟上 20 附近的峰，ALSCL 曲线的局部起伏更多。可结合各体长组的 F 和其他设置检查这些起伏的原因。

Survey index against length for the selected time steps (`years`; omit it for all), one panel per time step: grey points are the observed index, the dark blue solid curve the ACL fit and the orange dashed curve the ALSCL fit, both as `exp(Elog_index)` medians, and zero and missing observations are left out of the points. Use it to see which model follows the observed length composition; both follow the mode near length 20 here, and the ALSCL curve has more local variation. Examine length-specific F and alternative settings to investigate that variation.

纵轴标签来自 `ylab$survey`，默认为 Survey index；用 `acl_theme_set(ylab = list(survey = "Survey index (relative units)"))` 可一次改好所有调查拟合图的标签，单模型对数图会加上前缀 Log。`ylab$catch` 只用于渔获量图。

The vertical label comes from `ylab$survey` and reads Survey index by default; set `acl_theme_set(ylab = list(survey = "Survey index (relative units)"))` to relabel every survey-fit plot at once, and single-model log-scale plots add the prefix Log. `ylab$catch` labels the catch plots only.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_compare_CatL)

<a id="plot_compare_metrics"></a>

<a id="compare_metrics"></a>
## 41. 拟合指标比较 / Fit metric comparison

```r
# 绘制本图 / Draw this figure
plot_compare_metrics(a, b, dat)
```

[![拟合指标比较 / Fit metric comparison](figures/ytf/compare_metrics.png)](figures/ytf/compare_metrics.png)

柱图汇总 `diagnostic_metrics()` 的样本内拟合指标：均方根误差、平均绝对误差、R 平方、平均绝对百分比误差、Akaike 和 Bayesian 信息准则（AIC、BIC）、负对数似然和估计参数个数。ACL 为深蓝，ALSCL 为橙色。按各指标的定义解读：误差指标较低、R 平方较高表示对这些观测的拟合较近；AIC 和 BIC 还惩罚参数数量。信息准则只应在同一观测、相容似然的拟合之间比较。本例 ACL 的指标值较好；一个模拟数据集不能证明普遍优势，也不能确定差异原因。

Bars summarize the in-sample fit metrics from `diagnostic_metrics()`: root mean squared error, mean absolute error, R-squared, mean absolute percentage error, the Akaike and Bayesian information criteria (AIC, BIC), negative log-likelihood and the number of estimated parameters. ACL is dark blue and ALSCL orange. Read each metric according to its definition: lower error metrics and higher R-squared describe closer fits to these observations, whereas AIC and BIC also penalize parameter count. Compare information criteria only for compatible likelihoods fitted to the same observations. ACL has better metric values in this example; one simulated dataset does not establish a general advantage or identify its cause.

R 平方面板的横轴从 0 到 1，刻度为 0、0.2、0.4、0.6、0.8 和 1，右侧留出写数值的空间，1 以上不标刻度；R 平方为负时横轴从 0 以下开始。

The R-squared axis runs from 0 to 1, with ticks at 0, 0.2, 0.4, 0.6, 0.8 and 1, room at the right for the values and no tick label above 1; a negative R-squared starts it below 0.

柱图与 `diagnostic_metrics()` 使用同一计算：只纳入有限的正观测，观测单元处的非有限预测或维度不一致会报错，常数观测的 R 平方等无定义指标显示为 `NA`。先运行 `compare_models()` 核对两次拟合是否可比。

The bars use the same calculation as `diagnostic_metrics()`: only finite positive observations enter, a nonfinite prediction at an observed cell or a dimension mismatch is an error, and an undefined measure such as R-squared for constant observations is shown as `NA`. Run `compare_models()` first to check that the two fits are comparable.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_compare_metrics)

<a id="plot_compare_selectivity"></a>

<a id="compare_selectivity"></a>
## 42. 固定调查可捕系数 / Fixed survey catchability

```r
# 绘制本图 / Draw this figure
plot_compare_selectivity(a, b)
```

[![固定调查可捕系数 / Fixed survey catchability](figures/ytf/compare_selectivity.png)](figures/ytf/compare_selectivity.png)

各拟合输入的各体长组调查可捕系数 `q`（`sel_L50` 和 `sel_L95`，或 `survey_q`），ACL 为深蓝实线加点，ALSCL 为橙色虚线加点。用它确认每次拟合用的可捕系数曲线；本例两条曲线重合，因为输入相同；这些值是固定输入而不是估计的选择性，两次拟合若不同，只说明输入不同。`survey_q` 按体长和时间步给出时，每条不同的曲线各画一条线，并在图注中说明。各年龄组的调查选择性（`survey_q_age`）不显示。

Survey catchability `q` at length from the input of each fit (`sel_L50` and `sel_L95`, or `survey_q`), as lines with points for ACL (dark blue solid) and ALSCL (orange dashed). Use it to confirm which catchability curve each fit used; the curves coincide here because both fits took the same input, and the values are fixed inputs, not an estimated selectivity, so a difference between two fits means different inputs. When `survey_q` was supplied by length and time step, one line is drawn for each distinct curve and a caption says so. A survey selectivity at age (`survey_q_age`) is not shown.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_compare_selectivity)

<a id="plot_compare_F_ts"></a>

<a id="compare_F_apical"></a>
## 43. 每个时间步捕捞死亡系数的最大值 / Maximum fishing mortality by time step

```r
# 绘制本图 / Draw this figure
plot_compare_F_ts(a, b, method = "apical",
  title = "Maximum fishing mortality rate by time step")
```

[![每个时间步捕捞死亡系数的最大值 / Maximum fishing mortality by time step](figures/ytf/compare_F_apical.png)](figures/ytf/compare_F_apical.png)

设置 `method = "apical"` 时，每个点代表一个时间步内最大的 F。默认情况下，ACL 取各年龄组捕捞死亡系数的最大值（apical F），ALSCL 取各体长组捕捞死亡系数的最大值。各年龄组的 F 综合了各体长组的存活情况，因此即使针对同一种群，两个最大值也可能不同。此时宜比较变化趋势。点线和空心点标出最后一个时间步（2019 年），这一年的 F 由 F 过程预测。参见 [BAM 模型中的 apical F，式 14b](https://repository.library.noaa.gov/view/noaa/4847/noaa_4847_DS1.pdf#page=11)。

设置 `basis = "age"` 可按两个拟合共有的年龄组和时间步比较各年龄组的 F。对于 ALSCL，函数会补算附加年龄组和最后一个时间步的 F。M 为常数时，使用体长和各年龄组的尾数（`report$NLA`）和各体长组的总死亡系数（`report$ZL`）。拟合报告含有 `report$M_LAY` 时，使用 `report$NLA`、各体长组的捕捞死亡系数（`report$FL`）和按体长、年龄及时间步给出的自然死亡系数（`report$M_LAY`）。如果缺少 `report$NLA`，两条序列都会排除附加年龄组和最后一个时间步。

F 是每个模型时间步的瞬时率。两个拟合的时间步长必须相同，否则函数会停止。按季度拟合时，纵轴显示每季度的瞬时率。

With `method = "apical"`, each point is the maximum F within one time step. By default, ACL takes apical F, the maximum F over ages, and ALSCL the maximum F over length bins. Since F at age combines survival across lengths, the maxima can differ even for the same stock. Compare their trends. The dotted segment and open points mark 2019, the last step, where the F process supplies a prediction. See [apical F in the BAM model, Equation 14b](https://repository.library.noaa.gov/view/noaa/4847/noaa_4847_DS1.pdf#page=11).

Use `basis = "age"` to compare F over ages and time steps shared by both fits. For ALSCL, the function fills in the plus group and final time step. With constant M it uses numbers at length and age (`report$NLA`) and total mortality at length (`report$ZL`). If `report$M_LAY` is present, it uses `report$NLA`, fishing mortality at length (`report$FL`) and natural mortality by length, age and time step (`report$M_LAY`). Without `report$NLA`, the comparison omits the plus group and last step from both series.

F is an instantaneous rate per model time step. The two fits must use the same step length or the function stops. For quarterly fits the vertical axis shows quarterly rates.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_compare_F_ts)

<a id="compare_F_mean"></a>
## 44. 每个时间步的平均捕捞死亡系数 / Mean fishing mortality by time step

```r
# 绘制本图 / Draw this figure
plot_compare_F_ts(a, b, method = "mean",
  title = "Mean fishing mortality rate by time step")
```

[![每个时间步的平均捕捞死亡系数 / Mean fishing mortality by time step](figures/ytf/compare_F_mean.png)](figures/ytf/compare_F_mean.png)

两次拟合的平均捕捞死亡系数，即每个时间步各组 `F` 的非加权平均，样式同上，最后一个时间步的预测值也与上图一样画成点线和空心点。当关心整个选择模式而不是其峰值时用它；平均值取决于模型有多少低 F 的组（本例 15 个年龄组对 23 个体长组），所以看时间模式（两者都在 2008 年达峰）而不是水平高低。

Mean fishing mortality, the unweighted average of `F` over the groups at each time step, for both fits in the same styling, with the prediction for the last time step dotted and open as in the previous figure. Use it when the whole selection pattern matters more than its peak; the mean depends on how many low-F groups a model has (15 ages against 23 length bins here), so read the time pattern, which both fits share with a 2008 peak, rather than the level.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_compare_F_ts)

<a id="plot_retro"></a>

<a id="retro_ACL"></a>
## 45. ACL 回溯性分析 / ACL retrospective analysis

```r
# 绘制本图 / Draw this figure
plot_retro(ra, rho_digits = 3, rho_size = 3, point_size = 1)
```

[![ACL 回溯性分析 / ACL retrospective analysis](figures/ytf/retro_ACL.png)](figures/ytf/retro_ACL.png)

ACL 拟合的回溯性分析：每个量一个面板（“Total biomass”、“Recruitment”、“Spawning stock biomass (SSB)”和“Total abundance”），横轴为时间，每次拟合一条线，颜色按其最后时间步区分（图例“Terminal year”：使用全部数据的拟合为橙色，各轮截短为灰色；未通过收敛诊断的拟合用虚线绘制），空心点为各拟合的末端估计，每个面板按 `rho_digits` 位小数标出“Mohn's rho = ...”。用它看去掉时间步后末端估计移动多少；各线贴合使用全部数据的拟合、只在末尾几年分开，且 rho 很小（本例绝对值不超过 0.011），说明修正很小；若各量、各轮符号相同，则提示存在回溯模式。

Retrospective analysis of the ACL fit: one panel per quantity ("Total biomass", "Recruitment", "Spawning stock biomass (SSB)" and "Total abundance"), time on the horizontal axis, one line per fit colored by its last time step (legend "Terminal year": the full model in orange and the peels in greys; a fit that failed the convergence diagnostics is drawn with a dashed line), an open point at each fit's terminal estimate, and "Mohn's rho = ..." printed in each panel with `rho_digits` decimals. Use it to see how far the terminal estimates move when time steps are removed; lines that lie on the full model and split only in the last years, with rho no larger than 0.011 in size as here, show small revisions, while the same sign across quantities and peels would point to a retrospective pattern.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_retro)

<a id="retro_ALSCL"></a>
## 46. ALSCL 回溯性分析 / ALSCL retrospective analysis

```r
# 绘制本图 / Draw this figure
plot_retro(rb, rho_digits = 3, rho_size = 3, point_size = 1)
```

[![ALSCL 回溯性分析 / ALSCL retrospective analysis](figures/ytf/retro_ALSCL.png)](figures/ytf/retro_ALSCL.png)

ALSCL 拟合的同一回溯性分析，布局与颜色相同。用它比较两个模型的稳定性；本例生物量（0.022）、丰度（0.016）和产卵生物量（0.010）的 rho 更大，且三者都为正，说明较短的 ALSCL 拟合对这些量的末端估计高于使用全部数据的拟合；补充量的 rho 很小且为负（-0.005）。这种末端估计随时间步增加而略有下调的模式，在正式评估中值得关注。

The same retrospective analysis for the ALSCL fit, with the same layout and colors. Use it to compare the stability of the two models; the rho values are larger here for biomass (0.022), abundance (0.016) and spawning stock biomass (0.010), and all three are positive, so the shorter ALSCL fits end above the full model for these quantities; rho for recruitment is small and negative (-0.005). A mild pattern of this kind, in which the terminal estimates are revised downward as time steps are added, would deserve attention in a real assessment.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_retro)

<a id="truth"></a>
## 47. 模拟值与条件估计 / Simulated values and conditional estimates

```r
# 将真值与报告中的估计对齐 / Align the true values and the fitted reports
years <- a$year
truth <- data.frame(Year=rep(years,3),
  Quantity=rep(c("B","SSB","Rec"),each=length(years)),
  Truth=c(x$truth$TB,x$truth$SSB,x$truth$Rec))
estimates <- rbind(
  data.frame(Year=rep(years,3),Quantity=truth$Quantity,
    Value=c(a$report$B,a$report$SSB,a$report$Rec),Model="ACL"),
  data.frame(Year=rep(years,3),Quantity=truth$Quantity,
    Value=c(b$report$B,b$report$SSB,b$report$Rec),Model="ALSCL"))
```

```r
# 绘制本图 / Draw this figure
# 脚本另用 scripts/plot_helpers.R 中的 tidy_time_axis() 标注时间轴 / The script also labels the time axis with tidy_time_axis() from scripts/plot_helpers.R
quantity_names <- c(B = "Total biomass", SSB = "Spawning stock biomass (SSB)",
  Rec = "Recruitment")
series <- rbind(estimates, data.frame(Year = truth$Year, Quantity = truth$Quantity,
  Value = truth$Truth, Model = "Simulated value"))
series$Quantity <- factor(quantity_names[series$Quantity], levels = quantity_names)
series$Model <- factor(series$Model, levels = c("ACL", "ALSCL", "Simulated value"))
ggplot(series, aes(Year, Value, colour = Model, linetype = Model)) + geom_line() +
  expand_limits(y = 0) +
  scale_colour_manual(values = c(setNames(acl_theme("compare_colors"), c("ACL", "ALSCL")),
    "Simulated value" = "black")) +
  scale_linetype_manual(values = c(ACL = "solid", ALSCL = "solid",
    "Simulated value" = "dashed")) +
  facet_wrap(~Quantity, scales = "free_y", ncol = 1) + theme_acl() +
  labs(x = "Year", y = "Estimate", colour = NULL, linetype = NULL,
    title = "Estimated and simulated population of YTF_example")
```

[![模拟值与条件估计 / Simulated values and conditional estimates](figures/ytf/truth.png)](figures/ytf/truth.png)

生成模拟的总生物量、产卵生物量和补充量（黑色虚线，图例“Simulated value”）与 ACL（深蓝）、ALSCL（橙色）拟合的对照，每个量一个面板。上面的代码由 `x$truth` 和两份报告构造 `truth` 与 `estimates`。本例 ACL 紧贴真值，ALSCL 的生物量和产卵生物量在 2013 年后低于真值。这是年龄结构操作模型的一次模拟及给定设置下的拟合。要评估表现如何随模型结构变化，需要在不同生成假设下开展重复模拟。

Total biomass, spawning stock biomass (SSB) and recruitment used in the simulation (black dashed, legend "Simulated value") and the ACL (dark blue) and ALSCL (orange) fits, one panel per quantity. The code above constructs `truth` and `estimates` from `x$truth` and the two reports. ACL follows the true values closely here, while ALSCL biomass and SSB fall below it after 2013. This is one realization from the age-based operating model under the stated fitting settings. Repeated simulations under alternative generating assumptions are needed to assess how performance depends on model structure.

<a id="plot_self_test"></a>

<a id="self_test"></a>
## 48. 自检的相对误差 / Relative errors of a self-test

```r
# 用 ACL 拟合模拟五套数据并重新拟合 / Simulate five data sets from the ACL fit and refit them
st <- self_test(a, nsim = 5, seed = 20261101)
```

```r
# 绘制本图 / Draw this figure
plot_self_test(st)
```

[![自检的相对误差 / Relative errors of a self-test](figures/workflows/self-test.png)](figures/workflows/self-test.png)

`self_test()` 从 ACL 拟合模拟五套调查数据，用相同设置重新拟合，并把估计值与模拟所用的值比较。上面三个面板给出 SSB、补充量和各年龄平均 F 每年相对误差的中位数（线）和第 10 至第 90 百分位数（带），下面的面板给出估计参数的同样内容，虚线表示误差为零。本例各年份的中位数在真值的 8% 以内；五套数据只演示函数的用法，用于报告的检验需要更多套数据。这种检验只说明模型假设成立时参数能否估计，不能说明自然死亡系数、调查可捕系数或生长形式设错带来的偏差。

`self_test()` simulates five survey data sets from the ACL fit, refits them with the same settings and compares the estimates with the values used to simulate them. The three upper panels show the median relative error of SSB, recruitment and mean F over ages by year (line) and its 10th to 90th percentiles (band); the lower panel shows the same for the estimated parameters, and the dashed lines mark no error. Here the medians stay within 8% of the true values in every year; five data sets show how the function works, and a self-test for a report needs more. A self-test shows only whether the parameters can be estimated when the assumptions of the model hold, not the bias from a wrong natural mortality rate, survey catchability or growth form.

[参数及默认值 / Arguments and defaults](FUNCTION_REFERENCE.md#plot_self_test)
