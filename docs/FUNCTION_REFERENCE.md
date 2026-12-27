# 函数与参数参考 · Function reference

对应 ALSCL 2.6.1，覆盖 **81 个公开函数**。签名和默认值从 R 函数提取，每个参数都有中文说明和英文说明。签名中的 `c(...)` 通常列出可选值，第一项为默认值。选项参数和量的名称不区分大小写，例如 `type = "sbl"` 与 `type = "SBL"` 相同。`NULL` 的含义依函数而异，不一定表示停用。

All **81 exported functions** of ALSCL 2.6.1 are covered. Signatures and defaults are extracted from the R functions, and each argument has a Chinese and an English description. For a choice argument, `c(...)` lists the options and the first is the default. Choice arguments and quantity names accept any letter case, so `type = "sbl"` gives the same as `type = "SBL"`. What `NULL` means depends on the function; it does not always switch a feature off.

[使用指南 / Guide](USER_GUIDE.md) · [图谱 / Gallery](PLOT_GALLERY.md)

## 示例环境 / Example context

用下面的代码载入示例数据。回溯性分析的示例生成 `ra` 和 `rb`，模拟示例依次运行 `initialize_params()`、`sim_cal()` 和 `sim_data()`。计算生物学量的函数不需要拟合结果。

Load the example data with the following code. The retrospective examples define `ra` and `rb`, and the simulation examples run `initialize_params()`, `sim_cal()` and `sim_data()` in that order. Functions that calculate biological quantities need no fit.

```r
library(ALSCL)
library(ggplot2)
library(patchwork)
data(YTF_example)
x <- YTF_example
inputs <- x[c("data.CatL", "data.wgt", "data.mat")]
dat <- x$data.CatL
```

只运行示例用到的拟合。单模型示例只需要下面一行，比较两种模型时运行两行。网站上每个函数的示例都附有相应的准备代码。批量拟合示例默认使用单核，便于直接运行。若环境支持并行工作进程，可将 `ncores` 调高到 `2` 或更多，`nstarts` 保持不变。

Run only the fits the example uses. Choose one line for a single model or both lines for a comparison. Each function page on the website gives the setup for its own example. Batch examples use one core so they can run without socket workers. To run in parallel where workers are available, increase `ncores` to `2` or more and keep `nstarts` unchanged.

```r
a <- run_acl(x, silent = TRUE)
b <- run_alscl(x, silent = TRUE)
```

## 索引 / Index

函数按任务分组，与网站函数参考的分组相同。

The functions are grouped by task, as in the function reference of the website.

### 准备数据与检查参数 / Prepare data and inspect parameters

- [read_survey_csv](#read_survey_csv) · 从三个 CSV 文件读取调查指数表、体重表和成熟比例表 / Read the survey index, weight and maturity tables from three CSV files
- [read_survey_excel](#read_survey_excel) · 从 Excel 工作簿读取调查指数表、体重表和成熟比例表 / Read the survey index, weight and maturity tables from an Excel workbook
- [prepare_alscl_data](#prepare_alscl_data) · 把三张表、三个 CSV 文件或 Excel 工作簿整理为输入列表 / Prepare an input list from three tables, three CSV files or an Excel workbook
- [check_alscl_data](#check_alscl_data) · 在编译或拟合之前检查输入列表和模型设置 / Check an input list and the model settings before compiling or fitting
- [inspect_parameters](#inspect_parameters) · 查看拟合实际使用的参数初值、上下界和 map 设定 / Inspect the starting values, bounds and map settings that a fit uses

### 模型拟合 / Fit models

- [run_acl](#run_acl) · 拟合年龄结构的 ACL 模型 / Fit the age-structured ACL model
- [run_alscl](#run_alscl) · 拟合年龄与体长结构的 ALSCL 模型 / Fit the age- and length-structured ALSCL model
- [alscl_speed](#alscl_speed) · 设置模型拟合的速度选项 / Set the speed options of model fitting
- [alscl_speed_info](#alscl_speed_info) · 查看拟合如何使用速度设置 / Show how fits will use the speed settings
- [create_parameters](#create_parameters) · 建立 ACL 或 ALSCL 参数的初值和上下界 / Create the starting values and bounds of ACL or ALSCL parameters
- [create_parameters_alscl](#create_parameters_alscl) · 建立 ALSCL 参数的初值和上下界 / Create the starting values and bounds of ALSCL parameters
- [generate_map](#generate_map) · 合并 ACL 默认的 map 与自定义的 map / Merge the default ACL map with a custom map
- [lorenzen_M](#lorenzen_M) · 按体长的幂函数计算自然死亡系数 / Calculate the natural mortality rate as a power function of length
- [survey_catchability](#survey_catchability) · 计算 logistic 或钟形（dome-shaped）曲线的各体长组调查可捕系数 / Calculate survey catchability at length for logistic and dome-shaped curves

### 提取、保存与读取结果 / Extract, save and reload results

- [extract_parameters](#extract_parameters) · 提取参数估计值及其尺度和估计状态 / Extract parameter estimates with their scale and estimation status
- [extract_estimates](#extract_estimates) · 提取带时间和年龄或体长坐标的种群估计值 / Extract population estimates with their time and age or length coordinates
- [length_at_age](#length_at_age) · 计算拟合的各年龄组平均体长及其标准差 / Calculate mean length at age and its standard deviation from a fit
- [ssb_at_age](#ssb_at_age) · 按各年龄组的性成熟比例计算产卵生物量 / Calculate spawning stock biomass from maturity at age
- [relative_catch](#relative_catch) · 计算各时间步渔获量与其平均值之比 / Calculate catch divided by its mean for each time step
- [save_assessment](#save_assessment) · 保存拟合结果及重新拟合所需的输入和设置 / Save a fit with the inputs and settings needed to refit it
- [read_assessment](#read_assessment) · 读取用 save_assessment() 保存的拟合 / Read a fit saved with save_assessment()
- [refit_model](#refit_model) · 用保存的输入和设置重新拟合 / Refit a model from its saved inputs and settings

### 诊断与回溯性分析 / Diagnostics and retrospectives

- [check_fit](#check_fit) · 用热图、滞后相关和 QQ 图检查调查丰度指数的条件残差 / Check the conditional residuals of the survey index with a heat map, lag correlations and a QQ plot
- [diagnose_model](#diagnose_model) · 汇总拟合的收敛诊断结果 / Summarize the convergence diagnostics of a fit
- [diagnostic_metrics](#diagnostic_metrics) · 计算调查丰度指数拟合的样本内误差和信息准则 / Calculate in-sample errors of the survey-index fit and information criteria
- [compare_models](#compare_models) · 比较同一调查数据的两个拟合 / Compare two fits of the same survey data
- [retro_model](#retro_model) · 对 ACL 或 ALSCL 拟合做回溯性分析 / Run a retrospective analysis of an ACL or ALSCL fit
- [retro_acl](#retro_acl) · 对 ACL 拟合做回溯性分析 / Run a retrospective analysis of an ACL fit
- [retro_alscl](#retro_alscl) · 对 ALSCL 拟合做回溯性分析 / Run a retrospective analysis of an ALSCL fit
- [plot_retro](#plot_retro) · 绘制回溯性分析中使用全部数据的拟合与各轮拟合的估计值 / Plot the estimates of the full model (the fit to all time steps) and of each peel of a retrospective analysis

### 敏感性、剖面似然与情景投影 / Sensitivity, profiles and projections

- [fit_scenarios](#fit_scenarios) · 在同一组观测上拟合具名的敏感性情景 / Fit named sensitivity scenarios to the same observations
- [profile_model](#profile_model) · 把一个自由估计的固定效应参数依次固定在各网格值并重新优化其余参数 / Fix one free fixed-effect parameter at each grid value and reoptimize the other parameters
- [project_model](#project_model) · 从拟合的最后一个时间步出发推演给定假设下的确定性种群情景 / Project deterministic population scenarios under stated assumptions from the last time step of a fit

### 模拟与后向预报检验 / Simulation and prediction checks

- [simulate_fit](#simulate_fit) · 从拟合模型模拟调查数据 / Simulate survey datasets from a fitted model
- [self_test](#self_test) · 用从拟合模拟的数据重新拟合同一模型并比较估计值与模拟所用的值 / Refit a model to data simulated from its fit and compare the estimates with the values used to simulate
- [plot_self_test](#plot_self_test) · 绘制 self_test() 所得估计值的相对误差 / Plot the relative errors of a self-test
- [hindcast_model](#hindcast_model) · 用较早的时间步拟合并评价对留出时间步调查丰度指数的预测 / Fit earlier time steps and score the survey-index predictions for the time steps left out
- [sim_model](#sim_model) · 用 ACL 或 ALSCL 拟合保存的模拟重复 / Fit saved simulation replicates with ACL or ALSCL
- [sim_acl](#sim_acl) · 用 ACL 拟合模拟重复 / Fit simulation replicates with ACL
- [sim_alscl](#sim_alscl) · 用 ALSCL 拟合模拟重复 / Fit simulation replicates with ALSCL
- [summarize_simulations](#summarize_simulations) · 汇总模拟的偏差、RMSE、区间覆盖率、拟合失败和耗时 / Summarize the bias, RMSE, interval coverage, fitting failures and run time of simulations

### 生物参数与操作模型模拟 / Biology and operating-model simulations

- [VB_func](#VB_func) · 用 von Bertalanffy 生长方程计算平均体长 / Calculate mean length from the von Bertalanffy growth function
- [mat_func](#mat_func) · 用 logistic 曲线计算成熟比例 / Calculate the proportion mature from a logistic curve
- [initialize_params](#initialize_params) · 建立操作模型模拟的参数 / Create the parameters of an operating-model simulation
- [sim_cal](#sim_cal) · 从模拟参数计算生物数组 / Calculate the biological arrays of a simulation from its parameters
- [sim_data](#sim_data) · 运行完整的随机种群模拟 / Run the full stochastic population simulation
- [simulation_to_tables](#simulation_to_tables) · 把一个模拟重复转换为拟合用的三张表 / Convert one simulated replicate to the tables used for fitting
- [simulate_example_data](#simulate_example_data) · 生成用于演示的小型年度模拟数据 / Generate small annual simulated datasets for demonstration

### 调查与种群绘图 / Survey and population plots

- [plot_CatL](#plot_CatL) · 绘制各体长组调查丰度指数的观测值与拟合值 / Plot observed and fitted survey indices at length
- [plot_abundance](#plot_abundance) · 绘制丰度随时间的变化 / Plot abundance over time
- [plot_biomass](#plot_biomass) · 绘制生物量随时间的变化 / Plot biomass over time
- [plot_SSB](#plot_SSB) · 绘制产卵生物量随时间的变化 / Plot spawning stock biomass over time
- [plot_catch](#plot_catch) · 绘制总渔获尾数及各年龄组或各体长组的渔获尾数 / Plot catch in numbers in total and at age or length
- [plot_relative_catch](#plot_relative_catch) · 绘制各时间步渔获量与其平均值之比 / Plot catch divided by its mean for each time step
- [plot_recruitment](#plot_recruitment) · 绘制补充量随时间的变化 / Plot recruitment over time
- [plot_SSB_Rec](#plot_SSB_Rec) · 绘制产卵生物量与补充量的关系 / Plot recruitment against spawning stock biomass

### 生长、死亡与残差 / Growth, mortality and residuals

- [plot_VB](#plot_VB) · 绘制 von Bertalanffy 曲线或拟合尾数给出的各年龄组平均体长 / Plot mean length at age from the von Bertalanffy curve or the fitted numbers
- [plot_length_at_age](#plot_length_at_age) · 绘制各时间步各年龄组的平均体长 / Plot mean length at age by time step
- [plot_pla](#plot_pla) · 绘制给定年龄的体长概率 / Plot the probability of length given age
- [plot_fishing_mortality](#plot_fishing_mortality) · 按年龄或体长绘制捕捞死亡系数 / Plot fishing mortality by age or length
- [plot_natural_mortality](#plot_natural_mortality) · 绘制拟合所用的自然死亡系数 / Plot the natural mortality rate used in a fit
- [plot_survey_catchability](#plot_survey_catchability) · 绘制拟合所用的调查可捕系数 / Plot the survey catchability used in a fit
- [plot_residuals](#plot_residuals) · 按时间步或体长组绘制调查丰度指数的对数残差 / Plot log residuals of the survey index by time step or length bin
- [plot_deviance](#plot_deviance) · 绘制补充量偏差和捕捞死亡系数偏差 / Plot the recruitment and fishing mortality deviations
- [plot_ridges](#plot_ridges) · 绘制各时间步观测与拟合的调查体长组成 / Plot observed and fitted survey length compositions by time step

### 模型比较绘图 / Compare models visually

- [plot_compare_ts](#plot_compare_ts) · 比较两个拟合的种群时间序列 / Compare the population time series of two fits
- [plot_compare_CatL](#plot_compare_CatL) · 比较两个拟合的各体长组调查丰度指数 / Compare the fitted survey indices at length of two fits
- [plot_compare_F](#plot_compare_F) · 比较两个拟合的捕捞死亡系数热图 / Compare the fishing mortality heat maps of two fits
- [plot_compare_F_ts](#plot_compare_F_ts) · 比较两个拟合各时间步的捕捞死亡系数 / Compare fishing mortality by time step between two fits
- [plot_compare_growth](#plot_compare_growth) · 比较两个拟合的各年龄组平均体长 / Compare mean length at age between two fits
- [plot_compare_selectivity](#plot_compare_selectivity) · 比较给定的各体长组调查可捕系数 / Compare supplied survey catchability at length
- [plot_compare_residuals](#plot_compare_residuals) · 比较两个拟合的残差诊断 / Compare the residual diagnostics of two fits
- [plot_compare_metrics](#plot_compare_metrics) · 比较两个拟合的拟合指标 / Compare the fit statistics of two fits
- [plot_compare_annual_F](#plot_compare_annual_F) · 已弃用，改用 plot_compare_F_ts() / Deprecated, use plot_compare_F_ts()

### 绘图样式 / Plot appearance

- [acl_theme](#acl_theme) · 读取 ALSCL 绘图主题的设置 / Read the ALSCL plot theme settings
- [acl_theme_set](#acl_theme_set) · 设置 ALSCL 绘图主题 / Set the ALSCL plot theme
- [acl_theme_reset](#acl_theme_reset) · 把 ALSCL 绘图主题恢复为默认设置 / Reset the ALSCL plot theme to its defaults
- [theme_acl](#theme_acl) · 用于自己的 ggplot 的 ALSCL 绘图主题 / Theme of the ALSCL plots for your own ggplots
- [acl_palette](#acl_palette) · ALSCL 绘图的颜色 / Colors of the ALSCL plots
- [acl_figure_size](#acl_figure_size) · 保存图时建议的尺寸 / Recommended size of a saved figure
- [acl_save_plot](#acl_save_plot) · 按建议尺寸保存图 / Save a plot at its recommended size

<a id="acl_palette"></a>
## `acl_palette()`

ALSCL 绘图的颜色 / Colors of the ALSCL plots

返回当前调色板或指定调色板的分类颜色，或绘图中各角色所用的颜色，使自己的图与软件包的图一致。

Returns the categorical colors of the active palette, or of a named one, or the colors that the plots use for each role, so that figures of your own match the package plots.

```r
acl_palette (n = NULL, palette = NULL, role = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `n` | `NULL` | 颜色个数。NULL 返回调色板的原有颜色；多于调色板颜色数时在调色板颜色之间插值。 | Integer or NULL. Number of colors. NULL returns the native colors of the palette; more colors than the palette holds are interpolated between its colors. |
| `palette` | `NULL` | "default"、"npg"、"aaas"、"nejm"、"lancet" 或 "jama"；NULL 使用 `acl_theme_set()` 设定的调色板。名称可用唯一的缩写，例如用 "lan" 表示 "lancet"；其他值会报错。不区分大小写。 | Character or NULL. "default", "npg", "aaas", "nejm", "lancet" or "jama"; NULL uses the palette set with `acl_theme_set()`. A unique abbreviation is accepted, such as "lan" for "lancet"; any other value is an error. Letter case does not matter. |
| `role` | `NULL` | 颜色角色名，可为 "stock"、"F"、"recruitment"、"catch"（四个量）、"primary"（线和点）、"accent"（观测值）、"smooth"（平滑线）和 "reference"（参考线）。`palette = NULL` 时取当前设置中的颜色，没有自己颜色的量取主色（角色 "primary"）；给出调色板名时取该调色板的默认颜色。此时忽略 `n`。不区分大小写。 | Character vector or NULL. Names of color roles, "stock", "F", "recruitment", "catch" (the quantity families), "primary" (lines and points), "accent" (observations), "smooth" (smoothers) and "reference" (reference lines). With `palette = NULL` the colors are those of the current settings; a quantity without its own color uses the primary color. With a palette name they are the defaults of that palette. `n` is ignored. Letter case does not matter. |

**返回 / Returns:** 颜色字符向量；给出 `role` 时按角色命名。

A character vector of colors, named by role when `role` is given.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
acl_palette()
acl_palette(3)
acl_palette(12, palette = "npg")
acl_palette(role = c("stock", "F", "recruitment", "catch", "primary", "accent"))
```

![示例图 / Example figure: `for (p in c("default", "npg", "aaas", "nejm", "lancet", "jama")) scales::show_col(acl_palette(palette = p))`](figures/palettes/palettes.png)

<a id="acl_theme"></a>
## `acl_theme()`

读取 ALSCL 绘图主题的设置 / Read the ALSCL plot theme settings

所有 ALSCL 绘图函数（包括模型比较图）的全局设置。默认样式为 `style = "default"`；`style = "classic"` 使用 npg 调色板、居中的普通标题和灰色分面标签条，并把所有序列都画成线。`theme_acl()` 和 `acl_palette()` 让你自己的 ggplot 具有同样的外观。

Global settings for all ALSCL plot functions, including model comparison plots. The default style is `style = "default"`; `style = "classic"` uses the npg palette, centered plain titles, lines for every series and grey facet strips. `theme_acl()` and `acl_palette()` give your own ggplots the same look.

```r
acl_theme (what = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `what` | `NULL` | NULL 返回全部全局主题设置；给出一个设置名称（如 "titles"、"font_family" 或 "compare_colors"）则返回该项。不区分大小写。 | Character or NULL. NULL returns all global theme settings; the name of one setting, such as "titles", "font_family" or "compare_colors", returns that setting. Letter case does not matter. |

**返回 / Returns:** `what = NULL` 时返回完整的设置列表，否则返回指定的设置项。

The complete list of settings when `what = NULL`, or the requested setting otherwise.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
acl_theme()
acl_theme("line_color")
```

![示例图 / Example figure: `b <- run_alscl(YTF_example, silent = TRUE); for (p in c("default", "npg", "aaas", "nejm", "lancet", "jama")) { acl_theme_set(palette = p, stock_color = NULL); print(plot_SSB(b, se = TRUE)) }`](figures/palettes/ssb_by_palette.png)

<a id="acl_theme_reset"></a>
## `acl_theme_reset()`

把 ALSCL 绘图主题恢复为默认设置 / Reset the ALSCL plot theme to its defaults

```r
acl_theme_reset ()
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|

**返回 / Returns:** 把每项主题设置恢复为软件包的默认值，即默认样式（`style = "default"`），并给出提示信息（可用 `suppressMessages()` 关闭），然后不可见地返回 NULL。要使用 classic 样式，用 `acl_theme_set(style = "classic")`。

Restores every theme setting to the package default, the default style (`style = "default"`), and reports this with a message, which `suppressMessages()` silences. Returns NULL, invisibly. Use `acl_theme_set(style = "classic")` for the classic style.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
acl_theme_set(line_color = "navy")
acl_theme("line_color")
acl_theme_reset()
acl_theme("line_color")
```

<a id="acl_theme_set"></a>
## `acl_theme_set()`

设置 ALSCL 绘图主题 / Set the ALSCL plot theme

保存 `old <- acl_theme()`，再用 `do.call(acl_theme_set, old)` 完整恢复设置。显式 `x_breaks = NULL` 恢复自动刻度，`ylab = list(survey = NULL)` 清除调查标签覆盖值；省略参数保留当前值。

Save `old <- acl_theme()` and restore the settings with `do.call(acl_theme_set, old)`. Explicit `x_breaks = NULL` restores automatic breaks and `ylab = list(survey = NULL)` clears a survey-label override; omitted arguments leave current values unchanged.

绘图调用没有给出 `line_size` 或 `se_alpha` 时，使用 `acl_theme_set()` 设定的值（默认样式下为 1 和 0.3，"classic" 为 1.5 和 0.2）；绘图调用中给出的值优先。比较曲线使用 `linetypes` 和 `compare_linetypes`，残差和指标组合图的标题以及 F 面板的标签使用全局字体设置。

`style` 是所有图外观的预设。默认样式 `"default"` 让每个量有自己的颜色，总补充量和总渔获量画成柱，种群大小、补充量、渔获量和 F 图的纵轴包含零，标题为黑色粗体、左对齐，分面标签不带框，图例在下方；两种样式都不画网格线。`acl_theme_set(style = "classic")` 一次调用即改用 npg 调色板、居中的普通标题、随数据变化的纵轴和灰色分面标签条，并把所有序列都画成线；图中的默认文字、分面列数和刻度标签的规则在两种样式下相同。设置样式会替换 palette、grid、title_face、title_hjust、title_color、四个量的颜色、bars、y_zero、se_alpha、compare_se_alpha、strip、legend_position、axis_color、line_size、compare_line_size 以及由调色板派生的颜色；同一调用中的其他参数在样式之后生效。单独设置一项只改变该项，例如用 `acl_theme_set(grid = "y")` 加上水平网格线。

A plot call without `line_size` or `se_alpha` uses the values set with `acl_theme_set()` (1 and 0.3 under the default style, 1.5 and 0.2 under "classic"); values given in the plot call take priority. Comparison curves follow `linetypes` and `compare_linetypes`, and the titles of the combined residual and metric plots and the labels of the F panels use the global typography.

`style` is a preset of the look of all plots. The default, `"default"`, gives each quantity its own color, draws total recruitment and total catch as bars, includes zero on the y axes of stock size, recruitment, catch and F plots, makes titles black, bold and left aligned, and draws facet labels without a box and legends at the bottom; neither style draws grid lines. `acl_theme_set(style = "classic")` gives in one call the npg palette, centered plain titles, lines for every series, y axes that follow the data and grey facet strips; the default texts in the figures, the number of facet columns and the rules for tick labels are the same under both styles. Setting a style replaces palette, grid, title_face, title_hjust, title_color, the four quantity colors, bars, y_zero, se_alpha, compare_se_alpha, strip, legend_position, axis_color, line_size, compare_line_size and the palette-derived colors; other arguments of the same call are applied after the preset. Setting a single key changes only that key, for example `acl_theme_set(grid = "y")` for horizontal grid lines.

```r
acl_theme_set (base_theme = NULL, font_family = NULL, title_size = NULL, title_hjust = NULL, 
    axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, 
    x_breaks = NULL, x_expand = NULL, line_color = NULL, line_size = NULL, point_size = NULL, 
    se_color = NULL, se_alpha = NULL, compare_colors = NULL, compare_linetypes = NULL, 
    compare_line_size = NULL, compare_point_size = NULL, compare_se_alpha = NULL, 
    compare_legend_pos = NULL, compare_facet_ncol = NULL, compare_facet_scales = NULL, 
    titles = NULL, xlab = NULL, ylab = NULL, palette = NULL, point_color = NULL, 
    observed_color = NULL, smooth_color = NULL, hline_color = NULL, low_col = NULL, 
    high_col = NULL, style = NULL, grid = NULL, title_face = NULL, title_color = NULL, 
    stock_color = NULL, F_color = NULL, recruitment_color = NULL, catch_color = NULL, 
    bars = NULL, y_zero = NULL, strip = NULL, legend_position = NULL, axis_color = NULL, 
    ..., interval = NULL, show_title = NULL, x_angle = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，可为 "bw"、"minimal"、"classic"、"gray"、"grey"、"light"、"linedraw"、"dark" 或 "void"，可带 "theme_" 前缀；其他取值报错。不区分大小写。 | Character. Name of the base ggplot2 theme, one of "bw", "minimal", "classic", "gray", "grey", "light", "linedraw", "dark" and "void", with or without the "theme_" prefix. Any other value is an error. Letter case does not matter. |
| `font_family` | `NULL` | 所有文字的字体，须为本机已安装的字体（默认 "sans"）；"" 使用图形设备的默认字体。 | Character. Font family of all text, which must be installed on the computer (default "sans"); "" uses the default font of the graphics device. |
| `title_size` | `NULL` | 图标题的字号（pt，默认 14）。 | Numeric. Size of the plot titles in pt (default 14). |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；样式设定其值，"default" 为 0，"classic" 为 0.5。 | Numeric. Horizontal position of the titles, 0 for left, 0.5 for centered and 1 for right. The style sets it to 0 under "default" and 0.5 under "classic". |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt，默认 12）。 | Numeric. Size of the axis titles in pt (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt，默认 10）。 | Numeric. Size of the axis tick labels in pt (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt，默认 10）。 | Numeric. Size of the panel labels in pt (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt，默认 10）。 | Numeric. Size of the legend text in pt (default 10). |
| `x_breaks` | `NULL` | 横轴刻度向量或 NULL。同一设置用于时间、年龄和体长坐标轴，所以图只在与这些数值相符的坐标轴上使用它。时间轴在至少一个刻度落在轴上时使用它，年龄轴和体长轴在落在轴上的刻度至少跨越轴长一半时使用它，否则该图自动选择刻度。`plot_pla()` 例外：只要全局设置的所有取值都是年龄组的位置，它就使用该设置。因此按年份设置的刻度不会清空年龄轴或体长轴，1、3、5 这样的年龄刻度也不会标在 5 到 49 的体长轴上。该设置从不用于数值轴，例如 `plot_SSB_Rec()` 的产卵生物量轴；绘图调用中给出的刻度按原样使用。显式传入 NULL 恢复自动刻度；省略该参数则保留当前设置。 | Numeric vector or NULL. Custom x-axis breaks. One setting serves time, age and length axes, so a plot uses it only on an axis of the kind its values fit. A time axis takes it when at least one break lies on the axis, and an age or length axis when the breaks on the axis span at least half of it; otherwise the plot chooses its breaks automatically. `plot_pla()` is the exception: it uses the setting whenever all values of the setting are positions of age classes. Calendar-year breaks therefore do not blank age or length axes, and age breaks such as 1, 3, 5 do not label a length axis from 5 to 49. The setting is never used on an axis of values, such as the SSB axis of `plot_SSB_Rec()`, and breaks given in a plot call are used as given. Pass NULL explicitly to restore automatically selected breaks; omitting the argument leaves the current setting unchanged. |
| `x_expand` | `NULL` | 横轴两端各加的留白占坐标轴范围的比例，为两个不小于零的数（默认 c(0.01, 0.01)）。 | Numeric vector of two numbers of zero or more, the share of the axis range added at each end of the x axis (default c(0.01, 0.01)). |
| `line_color` | `NULL` | 单模型图的默认线条颜色。 | Character. Default line color of single-model plots. |
| `line_size` | `NULL` | 单模型图的默认线宽（默认样式为 1，"classic" 为 1.5）。面板多的图自动用较细的线，除非绘图调用给出 line_size。 | Numeric. Default line width of single-model plots (1 under the default style, 1.5 under "classic"). Figures with many panels use thinner lines unless a plot call gives line_size. |
| `point_size` | `NULL` | 所有画点的图的默认点大小（2.5）；`compare_point_size` 可为比较图另设点大小。保持默认值时，`plot_deviance()` 与其线一样，在 5 到 12 个面板的分面中把点画成该值的三分之二，在更多面板的分面中画成一半；在此设置的其他值按原值使用。 | Numeric. Default point size of all plots that draw points (2.5); `compare_point_size` can set another size for the comparison plots. While it keeps the default value, `plot_deviance()` draws its points, like its lines, at two thirds of it in facets of 5 to 12 panels and at half of it in facets of more panels; another value set here is used as given. |
| `se_color` | `NULL` | 区间阴影和误差线的默认颜色；NA 绘制不着色的区间，与绘图调用中的 `se_color = NA` 相同。 | Character. Default color of interval ribbons and error bars. NA draws intervals without a color, as `se_color = NA` does in a plot call. |
| `se_alpha` | `NULL` | 区间阴影的默认透明度（默认样式为 0.3，"classic" 为 0.2）。绘图参数为 NULL 时继承该值，显式给出的透明度优先。误差线默认不透明，除非绘图调用给出 se_alpha。 | Numeric. Default transparency of interval ribbons (0.3 under the default style, 0.2 under "classic"). Plot arguments set to NULL inherit this value; explicit alpha takes priority. Error bars are drawn opaque unless a plot call supplies se_alpha. |
| `compare_colors` | `NULL` | 两种颜色，第一种用于 model1，第二种用于 model2；名称可有可无，例如 c("blue", "red")、c(ACL = "blue", ALSCL = "red") 或 c("M=0" = "steelblue", "M=0.5" = "tomato")。 | Character vector of two colors, the first for model1 and the second for model2, with or without names, for example c("blue", "red"), c(ACL = "blue", ALSCL = "red") or c("M=0" = "steelblue", "M=0.5" = "tomato"). |
| `compare_linetypes` | `NULL` | 两种线型，第一种用于 model1，第二种用于 model2；名称可有可无。 | Character vector of two line types, the first for model1 and the second for model2, with or without names. |
| `compare_line_size` | `NULL` | 比较图的线宽（默认样式为 0.9，"classic" 为 1.2）。 | Numeric. Line width for comparison plots (0.9 under the default style, 1.2 under "classic"). |
| `compare_point_size` | `NULL` | 比较图的点大小；显式传入 NULL 清除该设置，比较图随之继承 point_size。 | Numeric or NULL. Point size of the comparison plots. An explicit NULL clears it, and the comparison plots then inherit point_size. |
| `compare_se_alpha` | `NULL` | 比较图区间阴影的透明度（默认样式为 0.25，"classic" 为 0.15）。 | Numeric. Transparency of the interval ribbons of comparison plots (0.25 under the default style, 0.15 under "classic"). |
| `compare_legend_pos` | `NULL` | 比较图的图例位置，可为 "bottom"（默认）、"top"、"left"、"right"、"none" 或 "inside"（放在面板区域内，默认在其中央，可用 `theme(legend.position.inside = )` 另定位置；`plot_compare_residuals()` 和 `plot_compare_metrics()` 的各面板共用一个图例，这时图例的位置与 "bottom" 相同）。不区分大小写。 | Character. Legend position of the comparison plots, "bottom" (default), "top", "left", "right", "none" or "inside" (in the panel area, at its center unless `theme(legend.position.inside = )` gives another place; `plot_compare_residuals()` and `plot_compare_metrics()`, whose panels share one legend, place it as for "bottom"). Letter case does not matter. |
| `compare_facet_ncol` | `NULL` | 比较图的分面列数。NULL（默认）与单模型图一样按面板数选择列数；显式传入 NULL 恢复该默认。 | Integer or NULL. Facet columns of comparison plots. NULL (default) chooses the columns from the number of panels, as the single-model plots do; pass NULL explicitly to restore it. |
| `compare_facet_scales` | `NULL` | 带分面的比较图的分面尺度，包括 `plot_compare_F()` 和 `plot_compare_growth()` 的热图；默认 "free_y"。不区分大小写。 | Character. Facet scales of the comparison plots with panels, including the heat maps of `plot_compare_F()` and `plot_compare_growth()`; "free_y" by default. Letter case does not matter. |
| `titles` | `NULL` | 以图名为键的标题列表，用于全局覆盖。键见 `acl_theme("titles")`，包括 `check_fit()` 三个面板的 `check_residuals`、`check_lag` 和 `check_qq`。某个键设为 "" 或 NA 时只去掉该图的标题。 | Named list. Override specific titles. The keys are listed in `acl_theme("titles")`, including `check_residuals`, `check_lag` and `check_qq` for the three panels of `check_fit()`. A key set to "" or NA removes the title of that plot only. |
| `xlab` | `NULL` | 命名列表，覆盖指定的横轴标签。 | Named list. Override specific x-axis labels. |
| `ylab` | `NULL` | 命名列表，覆盖指定的纵轴标签。默认的捕捞死亡系数标签会加上拟合的时间基准，例如 "(per year)" 或 "(per quarter)"；自定义的 `F` 标签原样使用。 | Named list. Override specific y-axis labels. The default fishing mortality label gains the time basis of the fit, for example "(per year)" or "(per quarter)"; a customized `F` label is used verbatim. |
| `palette` | `NULL` | 分类调色板，可为 "default"（默认样式的调色板）或 ggsci 调色板 "npg"、"aaas"、"nejm"、"lancet"、"jama"。切换调色板会重设由调色板派生的颜色（线、区间、点、观测、平滑线、比较图和热图颜色），四个量的颜色（stock_color、F_color、recruitment_color、catch_color）不变；把它们设为 NULL，这些量即取调色板的线条颜色。同一调用中显式给出的颜色优先。不带参数调用不改变设置；用 acl_theme_reset() 恢复默认。名称可用唯一的缩写，例如用 "lan" 表示 "lancet"；其他值会报错。不区分大小写。 | Character or NULL. Categorical palette, "default" (the palette of the default style) or one of the ggsci palettes "npg", "aaas", "nejm", "lancet" and "jama". Changing it resets the colors derived from the palette (line, interval, point, observation, smoother, comparison and heat map colors) and leaves the four quantity colors (stock_color, F_color, recruitment_color, catch_color) unchanged; set those to NULL to give the quantities the line color of the palette. Explicit color arguments in the same call take precedence. A call without arguments leaves the settings unchanged; use acl_theme_reset() to reset. A unique abbreviation is accepted, such as "lan" for "lancet"; any other value is an error. Letter case does not matter. |
| `point_color` | `NULL` | 点的默认颜色。 | Character or NULL. Default color of points. |
| `observed_color` | `NULL` | 观测值的默认颜色。 | Character or NULL. Default color of observations. |
| `smooth_color` | `NULL` | 平滑线和趋势线的默认颜色。 | Character or NULL. Default color of smoothers and trend lines. |
| `hline_color` | `NULL` | 参考线的默认颜色，例如残差图的零线。 | Character or NULL. Default color of reference lines, such as the zero line of residual plots. |
| `low_col` | `NULL` | 连续热图低值端的颜色。 | Character or NULL. Color of the low end of continuous heat maps. |
| `high_col` | `NULL` | 连续热图高值端的颜色。 | Character or NULL. Color of the high end of continuous heat maps. |
| `style` | `NULL` | 所有图外观的预设，可为 "default"（默认）或 "classic"。"classic" 使用 npg 调色板、居中的普通标题、不强制包含零的纵轴和灰色分面标签条，并把所有序列都画成线。设置样式会用预设值替换 palette、grid、title_face、title_hjust、title_color、四个量的颜色、bars、y_zero、se_alpha、compare_se_alpha、strip、legend_position、axis_color、line_size、compare_line_size 以及由调色板派生的颜色。同一调用中的其他参数在预设之后生效。单独设置一项只改变该项，所以两种样式可以混合。不区分大小写。 | Character or NULL. A preset of the look of all plots, "default" or "classic". "classic" uses the npg palette, centered plain titles, lines for every series, y axes not forced to include zero and grey facet strips. Setting a style replaces palette, grid, title_face, title_hjust, title_color, the four quantity colors, bars, y_zero, se_alpha, compare_se_alpha, strip, legend_position, axis_color, line_size, compare_line_size and the palette-derived colors with the values of the preset. Other arguments of the same call are applied after the preset and win. Setting a single key changes only that key, so styles can be mixed. Letter case does not matter. |
| `grid` | `NULL` | "none"（不画网格线，两种样式的默认值）或 "y"（只画水平主网格线）。热图从不显示网格线。不区分大小写。 | Character or NULL. "none" (no grid lines, the default of both styles) or "y" (horizontal major grid lines only). Heat maps never show grid lines. Letter case does not matter. |
| `title_face` | `NULL` | 标题的字体样式，可为 "bold"（"default"）、"plain"（"classic"）、"italic" 或 "bold.italic"。不区分大小写。 | Character or NULL. Face of plot titles, "bold" ("default"), "plain" ("classic"), "italic" or "bold.italic". Letter case does not matter. |
| `title_color` | `NULL` | 标题颜色，两种样式均为 "black"。"quantity" 让种群大小、捕捞死亡系数、补充量或渔获量图的标题取其线或柱的默认颜色，即该量的全局颜色；该颜色为 NULL 时（如 "classic" 样式下）取 line_color。必要时加深，使其与白色的对比度不低于 4.5 比 1（线和柱保持原色）。绘图调用中给出的 line_color 不改变标题。其他图的标题保持黑色；其他颜色名或颜色代码按原样使用。不区分大小写。 | Character or NULL. Color of plot titles, "black" in both styles. "quantity" gives the title of a plot of stock size, fishing mortality, recruitment or catch the default color of its line or bars: the global color of that quantity, or line_color when that color is NULL (as under "classic"), darkened where needed to a contrast ratio of at least 4.5 to 1 with white (lines and bars keep the exact color). A line_color given in a plot call does not change the title. Titles of other plots stay black; any other color name or code is used as given. Letter case does not matter. |
| `stock_color` | `NULL` | 种群大小（plot_SSB()、plot_biomass()、plot_abundance()）的线或柱颜色。默认样式为 "#047c6c"；NULL（"classic"）使用 line_color。区间带取其线条的颜色，除非 se_color 设成了与调色板区间颜色不同的颜色。显式传入 NULL 清除该颜色。 | Character or NULL. Line or bar color of stock size (plot_SSB(), plot_biomass(), plot_abundance()). The default style uses "#047c6c"; NULL ("classic") uses line_color. Interval bands take the color of their line unless se_color is set to a color other than the band color of the palette. Pass NULL explicitly to clear a color. |
| `F_color` | `NULL` | 捕捞死亡系数（plot_fishing_mortality()、plot_deviance() 的 F 偏差）的颜色。默认样式为 "#ed5f26"；NULL（"classic"）使用 line_color。 | Character or NULL. Color of fishing mortality (plot_fishing_mortality(), the F deviations of plot_deviance()). The default style uses "#ed5f26"; NULL ("classic") uses line_color. |
| `recruitment_color` | `NULL` | 补充量（plot_recruitment()、plot_deviance() 的补充量偏差）的颜色。默认样式为 "#28b3e8"；NULL（"classic"）使用 line_color。 | Character or NULL. Color of recruitment (plot_recruitment(), the recruitment deviations of plot_deviance()). The default style uses "#28b3e8"; NULL ("classic") uses line_color. |
| `catch_color` | `NULL` | 渔获量（plot_catch()、plot_relative_catch() 的拟合序列）的颜色。默认样式为 "#002b5f"；NULL（"classic"）使用 line_color。 | Character or NULL. Color of catch (plot_catch(), the fitted series of plot_relative_catch()). The default style uses "#002b5f"; NULL ("classic") uses line_color. |
| `bars` | `NULL` | 把总补充量和总渔获量画成柱（TRUE，"default"）或线（FALSE，"classic"）。plot_recruitment() 和 plot_catch() 的 geom 参数可逐次选择。 | Logical or NULL. Draw total recruitment and total catch as bars (TRUE, "default") or lines (FALSE, "classic"). The geom argument of plot_recruitment() and plot_catch() chooses per call. |
| `y_zero` | `NULL` | 种群大小、补充量、渔获量和捕捞死亡系数图以及 plot_compare_ts() 和 plot_compare_F_ts() 的纵轴包含零：没有负值时从零开始且零以下不留空（TRUE，"default"），或随数据变化（FALSE，"classic"）。 | Logical or NULL. Include zero on the y axis of stock size, recruitment, catch and fishing mortality plots, and of plot_compare_ts() and plot_compare_F_ts(): the axis starts at zero with no gap below it unless the plotted values are negative (TRUE, "default"), or follows the data (FALSE, "classic"). |
| `strip` | `NULL` | 分面标签的样式，"plain"（不带框、左对齐的黑色粗体文字，"default"）或 "box"（基础主题的标签条，"classic"）。不区分大小写。 | Character or NULL. Style of the panel labels, "plain" (bold, left aligned black text without a box, "default") or "box" (the strips of the base theme, "classic"). Letter case does not matter. |
| `legend_position` | `NULL` | 有图例的图的图例位置，可为 "bottom"（"default"）、"top"、"left"、"right" 或 "none"。NULL（"classic"）保留各图自己的位置。比较图使用 compare_legend_pos。不区分大小写。 | Character or NULL. Position of the legend of plots that have one, "bottom" ("default"), "top", "left", "right" or "none". NULL ("classic") keeps the position of each plot. Comparison plots use compare_legend_pos. Letter case does not matter. |
| `axis_color` | `NULL` | 使用默认基础主题（"theme_bw"）时，面板边框、坐标轴文字和刻度的颜色，面板为白色（"default" 为 "black"）。NULL（"classic"）保留基础主题的设置。 | Character or NULL. With the default base theme ("theme_bw"), the color of the panel border, axis text and ticks, on a white panel ("black" under "default"). NULL ("classic") keeps the base theme. |
| `...` | 可选 / optional | 旧参数名 compare_linewidth，仍可使用但会给出警告。 | The former argument name compare_linewidth, accepted with a warning. |
| `interval` | `NULL` | 正值量（丰度、生物量、产卵生物量、补充量、渔获量和捕捞死亡系数）默认的 95% 区间，"lognormal"（默认）或 "wald"。公式见 `plot_abundance()`。不区分大小写。 | Character. Default 95% interval of positive quantities (abundance, biomass, spawning stock biomass, recruitment, catch and fishing mortality), "lognormal" (default) or "wald". See `plot_abundance()` for the formulas. Letter case does not matter. |
| `show_title` | `NULL` | 是否画默认标题（TRUE，两种样式的默认值）。FALSE 去掉所有图的默认标题；绘图调用中以字符串给出的标题照常画出，多面板图中为各面板命名的标题也保留。 | Logical or NULL. Draw the default titles of the plots (TRUE, the default of both styles). FALSE removes them from every plot; a title given as a character string in a plot call is still drawn, and the titles of the panels of multi-panel figures stay because they name the panels. |
| `x_angle` | `NULL` | 多面板图时间轴刻度标签的角度（度）。NULL（默认）在标签能以清楚的间隔放下时水平显示，否则倾斜 45 度；0 保持水平并减少标签；其他数值使用该角度。单面板图保持水平，除非设为 0 以外的数值。用 `+ ggplot2::theme()` 加上的 `axis.text.x` 优先。 | Numeric or NULL. Angle in degrees of the tick labels of time axes in multi-panel figures. NULL (default) draws them horizontal when they fit the width of the panels with a clear gap and at 45 degrees when they do not; 0 keeps them horizontal and thins them instead; another number uses that angle. Single-panel figures keep horizontal labels unless a number other than 0 is set. An `axis.text.x` element added with `+ ggplot2::theme()` wins. |

**返回 / Returns:** 不可见地返回调用前的设置，即 `acl_theme()` 给出的完整列表，用 `do.call(acl_theme_set, old)` 可恢复；调用本身更新全局设置。不支持的设置（例如未知的基础主题、少于两种颜色的 `compare_colors`、"lognormal" 和 "wald" 以外的 `interval`）会报错，不改动当前设置。

Invisibly, the settings before the call, the full list that `acl_theme()` returns; `do.call(acl_theme_set, old)` restores them. The call updates the global settings. An unsupported setting, such as an unknown base theme, a `compare_colors` vector with fewer than two colors or an `interval` other than "lognormal" and "wald", is an error and leaves the current settings unchanged.

两种样式的取值 / Values of the two styles:

| 设置 / Setting | `style = "default"` | `style = "classic"` |
|---|---|---|
| palette | "default" | "npg" |
| grid | "none" | "none" |
| title_face | "bold" | "plain" |
| title_hjust | 0 | 0.5 |
| title_color | "black" | "black" |
| stock_color | "#047c6c" | NULL（取 line_color / uses line_color） |
| F_color | "#ed5f26" | NULL（取 line_color / uses line_color） |
| recruitment_color | "#28b3e8" | NULL（取 line_color / uses line_color） |
| catch_color | "#002b5f" | NULL（取 line_color / uses line_color） |
| bars | TRUE | FALSE |
| y_zero | TRUE | FALSE |
| se_alpha | 0.3 | 0.2 |
| compare_se_alpha | 0.25 | 0.15 |
| strip | "plain" | "box" |
| legend_position | "bottom" | NULL |
| axis_color | "black" | NULL |
| line_size | 1 | 1.5 |
| compare_line_size | 0.9 | 1.2 |
| line_color, se_color, point_color | "#002b5f" | "#3C5488FF" |
| observed_color | "#eb5c24" | "#E64B35FF" |
| smooth_color | "#00b29d" | "#00A087FF" |
| compare_colors | c("#002b5f", "#eb5c24") | c("#3C5488FF", "#E64B35FF") |
| low_col, high_col | "#ffffff", "#002b5f" | "#F7F9FC", "#3C5488FF" |

其他设置不随样式改变，例如 `show_title`（TRUE）、`x_angle`（NULL）和 `compare_facet_ncol`（NULL）。

The other settings do not change with the style, for example `show_title` (TRUE), `x_angle` (NULL) and `compare_facet_ncol` (NULL).

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
acl_theme_set(base_theme = "bw", line_color = "navy")
acl_theme("line_color")
acl_theme_reset()
```

![示例图 / Example figure: `for (p in c("default", "npg", "aaas", "nejm", "lancet", "jama")) scales::show_col(acl_palette(palette = p))`](figures/palettes/palettes.png)

<a id="theme_acl"></a>
## `theme_acl()`

用于自己的 ggplot 的 ALSCL 绘图主题 / Theme of the ALSCL plots for your own ggplots

返回在当前 `acl_theme_set()` 设置下 ALSCL 绘图函数所加的主题图层，包括基础主题、字体与字号、网格线、标题、分面标签和当前样式的图例位置。把它加到任何 ggplot 上，自己的图就与软件包的图外观相同。之后再调用 `acl_theme_set()`，再次调用 `theme_acl()` 时会采用新的设置。

Returns the theme layers that the ALSCL plot functions add under the current `acl_theme_set()` settings, which are the base theme, font and text sizes, grid lines, title, facet strips and legend position of the active style. Add it to any ggplot to give a figure of your own the look of the package plots. It follows later calls to `acl_theme_set()` when it is called again.

```r
theme_acl (font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, 
    strip_text_size = NULL, legend_text_size = NULL, base_theme = NULL, title_hjust = NULL, 
    quantity = NULL, x_angle = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `font_family` | `NULL` | 字体；NULL 使用全局设置，与绘图函数相同。 | Character or NULL. Font family; NULL uses the global setting, as in the plot functions. |
| `title_size` | `NULL` | 标题字号（pt）；NULL 使用全局设置。 | Numeric or NULL. Size of the title in pt; NULL uses the global setting, as in the plot functions. |
| `axis_title_size` | `NULL` | 坐标轴标题字号（pt）；NULL 使用全局设置。 | Numeric or NULL. Size of the axis titles in pt; NULL uses the global setting, as in the plot functions. |
| `axis_text_size` | `NULL` | 坐标轴刻度文字字号（pt）；NULL 使用全局设置。 | Numeric or NULL. Size of the axis tick labels in pt; NULL uses the global setting, as in the plot functions. |
| `strip_text_size` | `NULL` | 分面标签字号（pt）；NULL 使用全局设置。 | Numeric or NULL. Size of the panel labels in pt; NULL uses the global setting, as in the plot functions. |
| `legend_text_size` | `NULL` | 图例文字字号（pt）；NULL 使用全局设置。 | Numeric or NULL. Size of the legend text in pt; NULL uses the global setting, as in the plot functions. |
| `base_theme` | `NULL` | 基础 ggplot2 主题名称；NULL 使用全局设置。不区分大小写。 | Character or NULL. Base ggplot2 theme name; NULL uses the global setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置（0 为左对齐，0.5 为居中，1 为右对齐）；NULL 使用全局设置。 | Numeric or NULL. Horizontal position of the title (0 for left, 0.5 for centered, 1 for right); NULL uses the global setting. |
| `quantity` | `NULL` | 在 `acl_theme_set(title_color = "quantity")` 下，标题取所给量的颜色，可为 "stock"、"F"、"recruitment" 或 "catch"；该量的颜色为 NULL 时（如 "classic" 样式下）取 line_color。默认 `title_color = "black"` 下标题为黑色，NULL 也给出黑色标题。不区分大小写。 | Character or NULL. Under `acl_theme_set(title_color = "quantity")`, the title takes the color of the quantity named, "stock", "F", "recruitment" or "catch", or line_color when the color of the quantity is NULL (as under "classic"). Under the default `title_color = "black"` the title is black, and NULL also gives a black title. Letter case does not matter. |
| `x_angle` | `NULL` | 横轴刻度标签的角度（度），从 -90 到 90；角度为正时，倾斜的标签以刻度线为终点，角度为负时以刻度线为起点；竖直的标签（90 或 -90）以刻度线为中心。NULL 使用全局 x_angle 设置（如有），否则不改变标签。 | Numeric or NULL. Angle in degrees of the x tick labels, from -90 to 90; slanted labels end at their tick mark for positive angles and start at it for negative angles, and vertical labels (90 or -90) are centered on it. NULL uses the global x_angle setting when one is set, and otherwise leaves the labels unchanged. |

**返回 / Returns:** 由 ggplot2 主题图层组成的列表，用 `+` 加到 ggplot 上。

A list of ggplot2 theme layers, to be added to a ggplot with `+`.

在默认样式下，种群大小、补充量、渔获量和捕捞死亡系数图以及 `plot_compare_ts()` 和 `plot_compare_F_ts()` 还让纵轴包含零（`acl_theme_set()` 的 `y_zero` 设置），这一点属于标度而不是主题；在自己的图中可加 `ggplot2::expand_limits(y = 0)`。

Under the default style the plots of stock size, recruitment, catch and fishing mortality, `plot_compare_ts()` and `plot_compare_F_ts()` also include zero on the y axis (the `y_zero` setting of `acl_theme_set()`), which is a scale and not part of the theme; add `ggplot2::expand_limits(y = 0)` to a figure of your own.

**示例 / Example:**

```r
# 与软件包的图一样，标出第一年和最后一年，纵轴从零开始 / The first and the last year are labelled and the y axis starts at zero, as in the package plots
d <- data.frame(year = 2001:2010, value = c(3, 5, 4, 6, 8, 7, 9, 8, 10, 11))
ggplot2::ggplot(d, ggplot2::aes(year, value)) +
  ggplot2::geom_line(color = acl_palette(role = "primary")) +
  ggplot2::scale_x_continuous(breaks = c(2001, 2004, 2007, 2010)) +
  ggplot2::expand_limits(y = 0) +
  ggplot2::labs(title = "My series") +
  theme_acl()
```

<a id="acl_figure_size"></a>
## `acl_figure_size()`

保存图时建议的尺寸 / Recommended size of a saved figure

根据面板的行数和列数、标题、副标题和图注、倾斜的年份标签以及面板下方的图例，计算保存时便于阅读的宽和高（英寸）。单条时间序列约 8 × 4.5 英寸；带分面的图和多面板图宽约 10 英寸，每行面板高 1.5 到 1.9 英寸；一个量对另一个量的图（如 `plot_SSB_Rec()` 和分位数-分位数图）接近正方形；热图的格子不会过扁或过高。图例在面板左侧或右侧时，图宽增加图例本身的宽度，使面板与图例在下方时一样宽。函数自己选择的宽和高在 3 到 14 英寸之间。给出 `width` 时按原值使用，并返回按该宽度计算的高度。

Computes the width and height in inches at which a plot reads well when saved, from the rows and columns of panels, the title, subtitle and caption, slanted year labels and a legend below the panels. A single time series gets about 8 × 4.5 inches; faceted plots and multi-panel figures about 10 inches of width and 1.5 to 1.9 inches of height per row of panels; plots of one quantity against another, such as `plot_SSB_Rec()` and quantile-quantile plots, a near-square shape; and heat maps cells that are neither very flat nor very tall. A legend at the left or the right of the panels widens the figure by its own width, so that the panels are as wide as with a legend below them. Sizes that the function chooses lie between 3 and 14 inches. A `width` given in the call is used as given, and the height is computed for it.

```r
acl_figure_size (plot, width = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `plot` | `必填 / required` | ggplot 或 patchwork 对象，例如软件包绘图函数的结果。 | A ggplot or patchwork object, such as the result of a plot function of the package. |
| `width` | `NULL` | 宽度（英寸）。NULL 按版面选择宽度；给出的数值按原值使用，并返回按该宽度计算的高度。 | Numeric or NULL. Width in inches. NULL chooses the width from the layout; a number is used as given, and the height is computed for it. |

**返回 / Returns:** 命名数值向量 `c(width = , height = )`，单位为英寸。函数自己选择的尺寸在 3 到 14 英寸之间；调用中给出的宽度按原值使用，返回值保留两位小数。

A named numeric vector `c(width = , height = )` in inches. Sizes that the function chooses lie between 3 and 14 inches; a width given in the call is used as given and returned rounded to two decimals.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
p <- plot_SSB(a, se = TRUE)
acl_figure_size(p)
acl_figure_size(p, width = 6)
```

<a id="acl_save_plot"></a>
## `acl_save_plot()`

按建议尺寸保存图 / Save a plot at its recommended size

用 `ggplot2::ggsave()` 保存图。没有给出的宽或高取自 `acl_figure_size()`。两者都不给时使用建议尺寸，只给宽度时取按该宽度计算的高度。默认分辨率为 300 dpi，背景为白色。`run_acl()` 和 `run_alscl()` 在 `output = TRUE` 时也用它保存图。

Saves a plot with `ggplot2::ggsave()`. A width or height that is not given comes from `acl_figure_size()`. With both missing the recommended size is used, and a given width gets the height computed for it. The default resolution is 300 dots per inch and the background is white. `run_acl()` and `run_alscl()` save their figures with it when `output = TRUE`.

```r
acl_save_plot (plot, filename, width = NULL, height = NULL, dpi = 300, units = "in", ...)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `plot` | `必填 / required` | ggplot 或 patchwork 对象。 | A ggplot or patchwork object. |
| `filename` | `必填 / required` | 要写入的文件；扩展名决定格式，与 `ggplot2::ggsave()` 相同。 | Character. File to write; the extension chooses the format, as in `ggplot2::ggsave()`. |
| `width` | `NULL` | 宽度，单位由 `units` 决定（默认英寸）；NULL 取 `acl_figure_size()` 的值。 | Numeric or NULL. Width in `units` (inches by default). NULL takes the value of `acl_figure_size()`. |
| `height` | `NULL` | 高度，单位由 `units` 决定（默认英寸）；NULL 取 `acl_figure_size()` 的值。 | Numeric or NULL. Height in `units` (inches by default). NULL takes the value of `acl_figure_size()`. |
| `dpi` | `300` | 位图格式的分辨率（每英寸点数），默认 300。 | Numeric. Resolution of raster formats in dots per inch, 300 by default. |
| `units` | `"in"` | 宽和高的单位，可为 `"in"`（英寸，默认）、`"cm"`、`"mm"` 或 `"px"`（按 `dpi` 计算的像素）。不区分大小写。 | Character. Unit of width and height, `"in"` (inches, the default), `"cm"`, `"mm"` or `"px"` (pixels at `dpi`). Letter case does not matter. |
| `...` | 可选 / optional | `ggplot2::ggsave()` 的其他参数，如 `device`、`path` 或 `bg`（默认 `"white"`）。 | Further arguments of `ggplot2::ggsave()`, such as `device`, `path` or `bg` (default `"white"`). |

**返回 / Returns:** 不可见地返回文件名。

The file name, invisibly.

函数检查文件是否已写入，未写入时报错。在不使用 UTF-8 的 R 会话中（例如以 `LC_ALL=C` 启动的会话），ragg 软件包的 PNG、JPEG 和 TIFF 设备无法打开含非 ASCII 字符（如带重音的字母或中文字符）的路径，也不写出文件；安装了 ragg 时，`ggplot2::ggsave()` 使用这些设备。请以 UTF-8 区域设置启动 R，保存到只含 ASCII 字符的路径，或传入 grDevices 的设备，例如 PNG 文件用 `device = grDevices::png`。

The function checks that the file was written and stops with an error when it was not. In an R session that does not use UTF-8, such as one started with `LC_ALL=C`, the PNG, JPEG and TIFF devices of the ragg package, which `ggplot2::ggsave()` uses when ragg is installed, cannot open a path with non-ASCII characters, such as accented letters or Chinese characters, and write no file. Start R with a UTF-8 locale, save to a path of ASCII characters, or pass a device of grDevices, for example `device = grDevices::png` for a PNG file.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
files <- tempfile(fileext = c(".png", ".pdf"))
acl_save_plot(plot_SSB(a, se = TRUE), files[1])
acl_save_plot(plot_compare_ts(a, b), files[2], width = 8)
file.exists(files)
```

<a id="alscl_speed"></a>
## `alscl_speed()`

设置模型拟合的速度选项 / Set the speed options of model fitting

```r
alscl_speed (sd_cores = getOption("ALSCL.sd_cores", "auto"), framework = getOption("ALSCL.framework", 
    "auto"))
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `sd_cores` | `getOption("ALSCL.sd_cores", "auto")` | 单次拟合中计算标准误所用的核数，结果与顺序计算逐位相同。选择进程复制（fork）时，优化结束后再做的牛顿（Newton）迭代计算 Hessian 所用的核数也受此限制。每个会话第一次并行计算之前，ALSCL 用一个小模型把并行计算与 `TMB::sdreport()` 比较；结果不逐位相同或比较失败时，该模型的标准误在本会话中改为顺序计算。"auto" 最多使用 4 个核并保留 1 个，在 R 能区分物理核与逻辑核的系统（macOS 和 Windows）上按物理核计数，并且不超过 Slurm（`SLURM_CPUS_PER_TASK`）或 `options(mc.cores = )` 分配给任务的核数；macOS、Linux 终端中用复制出的子进程计算 Hessian 与 delta 方法，在 Windows、图形界面（R.app、RGui、RStudio、Positron）及 Apple Accelerate BLAS 下改用 socket 进程计算 delta 方法，这时提速较小（测试中最多快 1.1 倍；在有两个物理核的 Windows 计算机上，两个 socket 进程几乎省不下时间）；ALSCL 在拟合期间把 OpenBLAS 限制为一个线程；使用其他可能运行 OpenMP 线程的 BLAS 库（Intel MKL、BLIS）时不复制进程，除非其线程数限制为 1（例如设置环境变量 `OMP_NUM_THREADS=1`）。在并行 socket 工作进程上运行的拟合（例如 `ncores` 大于 1 的 `retro_model()`、`sim_acl()` 或 `fit_scenarios()`）各用一个核；同样的函数在 `ncores = 1` 时在主进程中拟合并使用本设置。在自己的并行循环中运行拟合时设 `sd_cores = 1`。不区分大小写。 | "auto" or a positive integer. Cores used within one fit to compute standard errors; results are identical to the sequential calculation. It also limits the workers that compute the Hessian of the additional Newton steps after `nlminb()` when forked processes are used. Before the first parallel calculation of a session, ALSCL compares it with `TMB::sdreport()` on a small model; if the results are not identical or the comparison fails, the standard errors of that model are computed sequentially for the rest of the session. "auto" uses up to four cores and keeps one free. It counts physical cores where R can tell them from logical cores (macOS and Windows) and does not exceed the number of cores given to the job by Slurm (`SLURM_CPUS_PER_TASK`) or by `options(mc.cores = )`; forked processes compute the Hessian and the delta method on macOS and Linux, and socket workers compute the delta method on Windows, in GUI front-ends and with Apple's Accelerate BLAS. The gain with socket workers is smaller, at most 1.1 times in the tests; on Windows computers with two physical cores, two socket workers saved little or no time. ALSCL limits OpenBLAS to one thread during a fit. With another BLAS library that may run OpenMP threads (Intel MKL, BLIS), forking is avoided unless the number of its threads is limited to one, for example with the environment variable `OMP_NUM_THREADS=1`. Fits that run on parallel socket workers (for example `retro_model()`, `sim_acl()` or `fit_scenarios()` with `ncores` greater than 1) use one core each. The same functions with `ncores = 1` fit in the main process and use this setting. Set `sd_cores = 1` when you run fits in your own parallel loop. Letter case does not matter. |
| `framework` | `getOption("ALSCL.framework", "auto")` | TMB 编译模型所用的自动微分库。"auto"（默认）对 ALSCL 用 TMBad，对 ACL 用 CppAD；"CppAD" 或 "TMBad" 对两个模型用同一个库。CppAD 是 TMB 的默认库，TMBad 是 TMB 中较新的库（见 `TMB::compile()` 的参数 `framework`）。在 Apple M2 Pro 上，与 CppAD 相比，TMBad 使 ALSCL 拟合快 1.5-3.1 倍，使 ACL 拟合快 1.4-1.6 倍。提速幅度取决于数据和处理器。在多数非 Apple 处理器的计算机上，2.6.0 版的 ACL 拟合用 TMBad 反而更慢（见 [SPEED.md](SPEED.md)）。两个库的结果不逐位相同：在通过收敛诊断的 ALSCL 拟合中，估计值和标准误的相对差最大为 1.2 × 10⁻⁸。TMB 低于 1.9.18 时，"auto" 对两个模型都用 CppAD，因为那时 `TMB::sdreport()` 与 TMBad 一起使用时很慢。更改从下一次拟合起生效；`refit_model()`、`profile_model()` 和 `self_test()` 沿用原拟合的库。只为某一次调用选择库时，用 `run_acl()`、`run_alscl()`、`retro_model()` 或 `sim_model()` 的参数 `framework`，它优先于这里的设置。不区分大小写。 | Character. Automatic-differentiation library that TMB compiles the models with. "auto" (default) uses TMBad for ALSCL and CppAD for ACL; "CppAD" and "TMBad" use the same library for both models. CppAD is the default library of TMB, and TMBad is its newer one (argument `framework` of `TMB::compile()`). On an Apple M2 Pro, TMBad made ALSCL fits 1.5-3.1 times faster than CppAD and ACL fits 1.4-1.6 times faster. The gain depends on the data and on the processor. On most computers without an Apple processor ACL fits took longer with TMBad when we timed version 2.6.0 ([SPEED.md](SPEED.md)). The results of the two libraries are not identical: in ALSCL fits that passed the convergence diagnostics, estimates and standard errors differed by at most 1.2 × 10⁻⁸ (relative). With TMB before 1.9.18, "auto" uses CppAD for both models, because `TMB::sdreport()` was then slow with TMBad. A change takes effect at the next fit; `refit_model()`, `profile_model()` and `self_test()` keep the library of the original fit. To choose the library for one call, use the argument `framework` of `run_acl()`, `run_alscl()`, `retro_model()` or `sim_model()`, which comes before this setting. Letter case does not matter. |

**返回 / Returns:** 不可见地返回原 `ALSCL.sd_cores` 与 `ALSCL.framework` 选项，可用 `options(old)` 恢复。

The previous `ALSCL.sd_cores` and `ALSCL.framework` options, returned invisibly; `options(old)` restores them.

优化结束后再做的牛顿（Newton）迭代（`polish = TRUE`）需要计算 Hessian 时，共用 `sd_cores` 的核数上限，进程数不超过自由固定效应参数的个数。只有使用进程复制（fork），并且本会话与 `TMB::sdreport()` 的比较结果逐位相同时，才并行计算；只有一个自由参数的拟合和使用 socket 进程的会话顺序计算。进程复制失败时给出警告并改为顺序计算。`fit$refinement$hessian_calculations` 记录每个已计算 Hessian 的方法、核数和回退情况。空表表示没有返回 Hessian；`fit$refinement$status` 说明是没有做这些牛顿迭代还是求值失败。

When the additional Newton steps after `nlminb()` (`polish = TRUE`) need a Hessian, its calculation shares the `sd_cores` limit, with at most one process per free fixed-effect parameter. It runs in parallel only with forked processes, and only if the comparison of the session with `TMB::sdreport()` found identical results; fits with one free parameter and sessions with socket workers compute it sequentially. If forking fails, a warning is given and the Hessian is computed sequentially. `fit$refinement$hessian_calculations` records the method, the cores and any fallback for each Hessian computed. An empty table means that no Hessian was returned; `fit$refinement$status` tells whether the additional Newton steps were skipped or an evaluation failed.

用 TMBad 拟合时，随机效应的 Hessian 占用大部分内存。预计超过 8 GB 时，拟合改用 TMB 的压缩形式，所需内存少得多，但耗时是原来的 2-3 倍。`options(ALSCL.hessian_memory = 4)` 把这个上限改为 4 GB；设为 `0` 时总是使用压缩形式，设为 `Inf` 时从不使用。同时运行的几个拟合（`ncores`）各自需要这么多内存。`fit$hessian_info` 记录预计的内存、上限和所用的形式。实测值见 [SPEED.md](SPEED.md#memory-of-a-fit-with-tmbad)。

The Hessian of the random effects takes most of the memory of a fit with TMBad. When it would need more than 8 GB, the fit uses a compressed form of TMB, which needs much less memory and makes the fit take 2-3 times as long. `options(ALSCL.hessian_memory = 4)` sets this limit to 4 GB, `0` always uses the compressed form and `Inf` never does. Fits that run at the same time (`ncores`) need their memory each. `fit$hessian_info` records the expected memory, the limit and the form. [SPEED.md](SPEED.md#memory-of-a-fit-with-tmbad) gives measured values.

每个模型第一次拟合时要编译它的 C++ 代码。ALSCL 把编译好的模型保存在 R 为软件包缓存文件提供的文件夹 `tools::R_user_dir("ALSCL", "cache")` 中，以后的会话直接读取。模型代码、R、TMB、RcppEigen、编译设置或自动微分库改变时重新编译。新模型存入这个文件夹时，90 天没有用过的模型会被删除。`options(ALSCL.tmb.cache = path)` 改用另一个文件夹，`options(ALSCL.tmb.cache = tempdir())` 只保留到会话结束。文件夹无法写入时，以及运行 `R CMD check` 时，使用会话的临时文件夹。

The first fit of a model compiles its C++ code. ALSCL keeps the compiled model in `tools::R_user_dir("ALSCL", "cache")`, the folder that R provides for the cache files of a package, and later sessions load it from there. A model is compiled again when its code, R, TMB, RcppEigen, the compiler settings or the automatic-differentiation library change. When a new model is added to this folder, compiled models that were not used for 90 days are removed. `options(ALSCL.tmb.cache = path)` selects another folder, and `options(ALSCL.tmb.cache = tempdir())` keeps the models only until the end of the session. The temporary folder of the session is used when the folder cannot be written and during `R CMD check`.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
old <- alscl_speed(sd_cores = 1)
alscl_speed(framework = "CppAD")
alscl_speed_info()
options(old)
```

<a id="alscl_speed_info"></a>
## `alscl_speed_info()`

查看拟合如何使用速度设置 / Show how fits will use the speed settings

```r
alscl_speed_info ()
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|

**返回 / Returns:** alscl_speed_info 类的两列数据框，item 为设置或说明项目，value 为其值。内容包括 sd_cores 设置、计算标准误的核数、计算方式及原因、优化结束后再做的牛顿（Newton）迭代中 Hessian 的计算方式、与 `TMB::sdreport()` 比较的结果、两个模型各用的自动微分库、随机效应 Hessian 的内存上限、存放编译好的模型的文件夹、TMB 版本，以及估计值在不同软件包版本之间可能有数值精度上差异的说明。

A data frame of class alscl_speed_info with the columns item (a setting or information item) and value. It reports the sd_cores setting, the number of cores for standard errors, how they are computed and why, how the Hessian of the additional Newton steps after `nlminb()` is computed, the result of the comparison with `TMB::sdreport()`, the automatic-differentiation library of each model, the memory limit for the Hessian of the random effects, the folder for compiled models, the TMB version, and a note that estimates can differ at numerical precision between package versions.

拟合前调用以确认本会话能获得预期的加速，并可与结果一同记录。拟合后，`fit$sd_info` 记录实际的计算方式、核数和耗时。

Call it before fitting to check that a session gets the expected speed-up, and record its output with results. After a fit, `fit$sd_info` records what was actually done (method, cores, seconds).

优化结束后再做的牛顿（Newton）迭代（`polish = TRUE`）需要计算 Hessian 时，共用 `sd_cores` 的核数上限，进程数不超过自由固定效应参数的个数。只有使用进程复制（fork），并且本会话与 `TMB::sdreport()` 的比较结果逐位相同时，才并行计算；只有一个自由参数的拟合和使用 socket 进程的会话顺序计算。进程复制失败时给出警告并改为顺序计算。`fit$refinement$hessian_calculations` 记录每个已计算 Hessian 的方法、核数和回退情况。空表表示没有返回 Hessian；`fit$refinement$status` 说明是没有做这些牛顿迭代还是求值失败。

When the additional Newton steps after `nlminb()` (`polish = TRUE`) need a Hessian, its calculation shares the `sd_cores` limit, with at most one process per free fixed-effect parameter. It runs in parallel only with forked processes, and only if the comparison of the session with `TMB::sdreport()` found identical results; fits with one free parameter and sessions with socket workers compute it sequentially. If forking fails, a warning is given and the Hessian is computed sequentially. `fit$refinement$hessian_calculations` records the method, the cores and any fallback for each Hessian computed. An empty table means that no Hessian was returned; `fit$refinement$status` tells whether the additional Newton steps were skipped or an evaluation failed.

此处显示并行设置。请查看 `fit$sd_info` 核对实际使用的方法和核数。启动 socket 工作进程的时间阈值 `ALSCL.sd_socket_min_seconds` 必须是单个非负有限数。设为 0 仅取消适用计算的时间限制。

The settings describe the requested resources. Read `fit$sd_info` for the method and core count actually used. The time threshold for starting socket workers (`ALSCL.sd_socket_min_seconds`) must be one finite nonnegative number. Zero removes this threshold only for calculations eligible to use sockets.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
alscl_speed_info()
```

<a id="compare_models"></a>
## `compare_models()`

比较同一调查数据的两个拟合 / Compare two fits of the same survey data

```r
compare_models (model1, model2, data.CatL, model1_name = NULL, model2_name = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model1` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果，作为参照模型。 | A fit from `run_acl()` or `run_alscl()`, the reference model. |
| `model2` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果，作为备选模型。 | A fit from `run_acl()` or `run_alscl()`, the alternative model. |
| `data.CatL` | `必填 / required` | 两次拟合共同使用的调查指数表，用于计算样本内拟合统计量。 | The survey index table that both fits used; the in-sample fit statistics are calculated from it. |
| `model1_name` | `NULL` | model1 在打印的报告和返回的表中的标签；NULL 按拟合的模型类型自动选择，两个标签相同时加上 F 结构或编号以示区别。 | Character or NULL. Label of model1 in the printed report and in the returned tables. NULL takes the model type of the fit; when both labels are the same, the F structure or a number is added to tell them apart. |
| `model2_name` | `NULL` | model2 在打印的报告和返回的表中的标签；NULL 按拟合的模型类型自动选择，两个标签相同时加上 F 结构或编号以示区别。 | Character or NULL. Label of model2 in the printed report and in the returned tables. NULL takes the model type of the fit; when both labels are the same, the F structure or a number is added to tell them apart. |

**返回 / Returns:** 在控制台打印比较报告，并不可见地返回列表。summary 是各列为文本的数据框，给出每个拟合的模型（Model Type，ACL 或 ALSCL），并比较收敛状态（优化器代码和消息）、边界、目标函数、参数个数、观测个数、AIC、BIC、二者与 model1 之差（Delta AIC 和 Delta BIC）、最大绝对梯度（较小时写成 `5.606 x 10^-9` 这样的形式；fit_diagnostics 中保存其数值）和耗时之比（model2 除以 model1）。growth 按模型分块列出参数，列为 Model、Parameter（Linf、k、t0、cv_len、ALSCL 的 cv_grow，以及对数调查丰度指数观测误差的标准差 sigma_index）、Estimate 和 Meaning；取一个模型的参数用 `subset(cmp$growth, Model == "ALSCL")`。ACL 和 ALSCL 的生长参数不是同一种量，所以不并排放置。length_at_age 含 Age、Basis 和每个模型一列，给出各年龄的平均体长（对各时间步取平均），生长的比较看这张表；两次拟合的调查可捕系数都可用时 Basis 为 "survey"（各体长组的尾数乘以各体长组的调查可捕系数），否则为 "population"；两次拟合都缺少所需的量时为 NULL（见 `length_at_age()`）。fit_metrics 以完整精度给出每个模型调查丰度指数拟合的七个样本内统计量，即 MSE、RMSE、MAE、R2（`diagnostic_metrics()` 的 Rsquared）、MAPE 和 SMAPE（计算方法同 `diagnostic_metrics()`），以及 SD_log_resid，即对数残差（观测减拟合的对数调查指数）相对其均值的样本标准差，它不是估计的观测误差标准差（sigma_index）。打印的表保留 4 位有效数字。correlation 为两次拟合都报告的种群时间序列的 Pearson 相关系数和均值比 Ratio_Mean（model2 的均值除以 model1 的均值）；渔获尾数和渔获重量各除以本次拟合在各时间步的均值后再比较（"CN (relative)" 和 "CB (relative)" 两行），只给相关系数，Ratio_Mean 为 NA。fit_diagnostics 为两次拟合的收敛诊断（梯度、Hessian 和协方差矩阵、边界，以及是否有参数实际上已到极限）。comparison 含 data_verified、eligible（两次拟合都通过收敛诊断，且 M、调查可捕系数、随机效应的 map 及受限过程的固定标准差和相关系数相同时为 TRUE，见说明）、preferred、issues（不给出优选的原因）、delta_aic（model2 的 Akaike 信息准则 AIC 减去 model1 的 AIC）、aic_threshold（给出优选所需的最小 AIC 绝对差，为 2）和 reason（没有给出优选的原因；给出优选时为 NA）。只有两次拟合都合格且 AIC 相差至少 2 时，preferred 才给出 AIC 较低的模型，否则为 NULL。model1_name 和 model2_name 为所用的标签。

Prints a comparison report and returns, invisibly, a list. summary, a data frame of text, gives the model of each fit (Model Type, ACL or ALSCL) and compares the convergence (the optimizer code and message), boundary status, objective, number of parameters, number of observations, AIC, BIC, their differences from model1 (Delta AIC and Delta BIC), maximum absolute gradient (a small one written in the form `5.606 x 10^-9`; fit_diagnostics holds it as a number) and the ratio of run times (model2 over model1). growth has one block of rows per model with the columns Model, Parameter (Linf, k, t0, cv_len, cv_grow for ALSCL, and sigma_index, the standard deviation of the observation error of the log survey index), Estimate and Meaning; select one model with `subset(cmp$growth, Model == "ALSCL")`. The growth parameters of ACL and ALSCL are not placed side by side, because they are different quantities. length_at_age has the columns Age, Basis and one column per model with mean length at age, averaged over the time steps; it is the comparison of growth between the two fits. Basis is "survey" (numbers at length multiplied by survey catchability at length) when the survey catchability of both fits is available and "population" otherwise, and the element is NULL when neither fit holds the quantities needed (see `length_at_age()`). fit_metrics holds, for each model and at full precision, seven in-sample statistics of the survey-index fit, MSE, RMSE, MAE, R2 (Rsquared of `diagnostic_metrics()`), MAPE and SMAPE, computed as in `diagnostic_metrics()`, and SD_log_resid, the sample standard deviation of the log residuals (observed minus fitted log index) about their mean, which is not the estimated standard deviation of the observation error (sigma_index). The printed table rounds them to four significant digits. correlation holds the Pearson correlation and Ratio_Mean (the mean of model2 divided by the mean of model1) of the population series that both fits report; catch in numbers and catch in weight are compared after division by their mean over the time steps of each fit (rows "CN (relative)" and "CB (relative)"), with the correlation only and Ratio_Mean NA. fit_diagnostics holds the convergence diagnostics of the two fits (gradient, Hessian and covariance matrix, bounds and parameters at their limit). comparison holds data_verified, eligible (TRUE when both fits pass the convergence diagnostics and use the same M, survey catchability, random-effect maps and fixed standard deviations and correlations for any restricted process, see the notes), preferred, issues (the reasons why no preference is given), delta_aic (the Akaike information criterion, AIC, of model2 minus that of model1), aic_threshold (2, the smallest absolute AIC difference for which a preference is given) and reason (why no preference was given; NA when one is given). preferred names the model with the lower AIC only when both fits are eligible and their AIC values differ by at least 2; otherwise it is NULL. model1_name and model2_name hold the labels used.

`compare_models()` 用 `data.CatL` 核对两个拟合。时间标签、体长组标签及其顺序、正观测值和缺失位置都必须与该表一致，确认不一致时报错。每个正观测按其自身的大小核对，相对容差为 10⁻¹²。例如，把 10⁻¹³ 改成 10⁻²⁰ 会使对数观测相差约 16，比较在计算任何优选之前就报错。请提供两次拟合共同使用的调查表。`data.CatL` 可以是数据框、矩阵或 tibble；保存为数值文本的 factor 列按标签读成观测值，不使用内部的水平编码。

Ratio_Mean 是 model2 的均值除以 model1 的均值，不是逐个时间步比值的平均；delta_aic 是 model2 的 AIC 减去 model1 的 AIC。任一拟合未通过收敛诊断，或用 `save_assessment()` 保存的拟合缺少核对数据所需的记录时，函数发出警告，照常报告 AIC、BIC 和拟合统计量，但不给出优选。两次拟合的随机效应 map（dev_log_R、dev_log_F、dev_log_N0）、自然死亡系数（M）、各体长组的调查可捕系数（survey_q，或 sel_L50 和 sel_L95）或 survey_q_age 不同时，也不给出优选；这些信息保存在拟合的 `fit$recipe` 中。无论 map 如何，目标函数都保留完整随机效应数组的密度，而调查指数不提供 M 和调查可捕系数的信息（见 `run_acl()` 的说明），所以 AIC 不能在这样的拟合之间做选择。这时 AIC 和 BIC 照常报告，eligible 为 FALSE，reason 说明不给出优选的原因，issues 指出不同之处。若 map 固定了某些偏差，或让多个偏差取相同值，两次拟合还须对该过程使用相同的标准差和实际参与计算的相关系数。否则，即使两次拟合预测的调查指数相同，该过程的概率密度也可能使 AIC 不同。若某个过程的偏差均未受限，Laplace 近似会将这些偏差积分掉，因此可以用 AIC 比较固定和估计该过程标准差或相关系数的拟合。常数序列没有变异，因此它与其他序列的相关系数为 `NA`。没有保存输入和设置的拟合也不给出优选，因为读不出这些设置。请查看 `cmp$fit_diagnostics` 和 `cmp$comparison`（`data_verified`、`eligible`、`preferred`、`issues`）。通过收敛诊断只说明可以比较，似然是否可比、生物学假设是否合理仍须判断；AIC 只表示两个拟合之间的相对支持程度。AIC 差小于 2 时 preferred 为 NULL，issues 为空，`cmp$comparison$reason` 记录这一原因；这样的差值并不说明两个模型等价。批量函数的失败记录（例如 `fit_scenarios()$fits` 中含 error 的元素）会被拒绝，并给出其拟合错误。`AIC()`、`BIC()`、`logLik()` 和 `nobs()` 可直接用于拟合结果，给出的值与这里报告的相同。

生长通过各年龄平均体长比较，而不是通过 Linf、k 和 t0。在 ACL 中，它们是各年龄平均体长的 von Bertalanffy 曲线参数。在 ALSCL 中，Linf 和 k 决定一个时间步内平均生长增量随体长的变化，Linf、k 和 t0 决定补充个体的平均体长；更老个体的体长由生长增量和各体长组的死亡系数决定。因此参数按模型分开列出并注明含义，`length_at_age` 给出两次拟合各年龄的平均体长，即 `length_at_age()` 返回的值对各时间步的不加权平均。

只拟合调查数据时，渔获量的绝对水平无法确定，它取决于所假定的自然死亡系数和调查可捕系数（见 `relative_catch()`），所以两次拟合的渔获量序列只比较相关系数。ACL 不报告渔获重量；拟合所用的体重可用时，由各年龄组的渔获尾数和各年龄平均体重算出。

`compare_models()` checks both fits against `data.CatL`. Their time labels, length-bin labels and order, positive observations and missing values must agree with the table, and a known mismatch is an error. Each positive index is checked at its own scale, with a relative tolerance of 10⁻¹². For example, replacing 10⁻¹³ with 10⁻²⁰ changes the log observation by about 16 units, and the comparison stops before any preference is calculated. Give the survey table that both fits used. `data.CatL` can be a data frame, a matrix or a tibble; factor columns that hold numbers as text are read by their labels, not by their internal level codes.

Ratio_Mean divides the mean of model2 by the mean of model1 and is not a mean of ratios by time step; delta_aic subtracts the AIC of model1 from that of model2. When a fit fails its convergence diagnostics, or a fit saved with `save_assessment()` lacks the records needed to check its data, the function warns and reports the AIC, BIC and fit statistics but gives no preference. No preference is given either when the two fits differ in the maps of the random effects (dev_log_R, dev_log_F, dev_log_N0), in the natural mortality rate (M), in survey catchability at length (survey_q, or sel_L50 and sel_L95) or in survey_q_age, all of which are stored in `fit$recipe`. The objective keeps the density of the complete arrays of random effects whatever the map, and the survey index does not inform M or survey catchability (see the notes of `run_acl()`), so AIC cannot choose between such fits. AIC and BIC are still reported, eligible is FALSE, reason says why no preference is given and issues names the difference. If a map fixes deviations or ties them to a common value, both fits must use the same standard deviation and the same active correlations for that process. Otherwise its density can change AIC even when both fits predict the same survey index. When all deviations of a process are free, AIC can compare its fixed and estimated standard deviations or correlations because the Laplace approximation integrates out those deviations. A constant series has no variation, so its correlation with another series is `NA`. A fit without stored inputs and settings gives no preference, because these settings cannot be read. Read `cmp$fit_diagnostics` and `cmp$comparison` (`data_verified`, `eligible`, `preferred`, `issues`). Passing the convergence diagnostics allows a comparison; whether the likelihoods are comparable and the biological assumptions reasonable remains to be judged, and AIC expresses only the relative support for the two fits. With an AIC difference below 2, preferred is NULL, issues is empty and `cmp$comparison$reason` gives this reason; such a difference does not show that the models are equivalent. A failure record from a batch function, such as an element of `fit_scenarios()$fits` that holds an error, is rejected with its fit error. `AIC()`, `BIC()`, `logLik()` and `nobs()` work on a fit and give the values reported here.

Growth is compared through mean length at age, not through Linf, k and t0. In ACL these are the parameters of a von Bertalanffy curve of mean length at age. In ALSCL, Linf and k set the mean growth increment in one time step as a function of length, and Linf, k and t0 set the mean length of recruits; the lengths of older fish follow from the growth increments and from mortality at length. The parameters are therefore listed in a separate block for each model, with their meaning, and `length_at_age` holds mean length at age of both fits as an unweighted mean over the time steps of the values that `length_at_age()` returns.

A fit to survey data alone has no information on the absolute level of catch, which depends on the assumed natural mortality rate and the assumed survey catchability (see `relative_catch()`). The catch series of the two fits are therefore compared by their correlation only. ACL does not report catch in weight; it is calculated from catch in numbers at age and mean weight at age when the weights used in the fit are available.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
comparison <- compare_models(a, b, dat)
comparison$length_at_age
comparison$growth
comparison$correlation
```

<a id="create_parameters"></a>
## `create_parameters()`

建立 ACL 或 ALSCL 参数的初值和上下界 / Create the starting values and bounds of ACL or ALSCL parameters

`create_parameters(species = "krill", model_type = "acl")` 提供 Linf 初值 90 和边界，不会自动固定 Linf，也不更改 M、nage 或时间步长。需要固定时，显式传入 `map = list(log_Linf = factor(NA))` 和选定初值；生物学设置仍在拟合参数中提供。

`create_parameters(species = "krill", model_type = "acl")` supplies a starting value of 90 for Linf and its bounds, but does not fix Linf or change M, nage or the time step. To fix it, explicitly pass `map = list(log_Linf = factor(NA))` with the chosen starting value. Biological settings still belong in the fitting arguments.

```r
create_parameters (model_type = c("acl", "alscl"), species = NULL, parameters = NULL, parameters.L = NULL,
    parameters.U = NULL, bounds = c("default", "wide"))
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_type` | `c("acl", "alscl")` | 模型，"acl" 或 "alscl"，决定参数名称和默认值。不区分大小写。 | Character. "acl" or "alscl", which determines the parameter names and the default values. Letter case does not matter. |
| `species` | `NULL` | 物种预设："flatfish"（类似黄尾鲽的年度操作模型，Linf 初值 60）、"tuna"（类似金枪鱼的季度操作模型，Linf 初值 152）或 "krill"（类似南极磷虾，Linf 初值 ACL 为 90，ALSCL 为 60）；"?" 列出预设。各预设提供取自模拟操作模型的初值和边界，用于其他种群之前应逐项检查。NULL（默认）使用通用的初值和边界。不区分大小写。 | Character or NULL. Species preset, "flatfish" (an annual operating model like yellowtail flounder, starting value of Linf 60), "tuna" (a quarterly operating model like a tuna, starting value of Linf 152) or "krill" (like Antarctic krill, starting value of Linf 90 for ACL and 60 for ALSCL); "?" lists the presets. Each preset supplies starting values and bounds taken from a simulation operating model; inspect them before fitting another stock. NULL (default) uses the generic starting values and bounds. Letter case does not matter. |
| `parameters` | `NULL` | 命名的初值列表，采用优化时使用的变换尺度（对数或 logit 尺度）；只替换列出的参数，其余保留默认值或预设值。 | Named list of starting values on the working scale (log or logit). Only the parameters named replace the default (or preset) values. |
| `parameters.L` | `NULL` | 命名的下界列表，采用优化时使用的变换尺度；只替换列出的参数。 | Named list of lower bounds on the working scale; only the parameters named are replaced. |
| `parameters.U` | `NULL` | 命名的上界列表，采用优化时使用的变换尺度；只替换列出的参数。 | Named list of upper bounds on the working scale; only the parameters named are replaced. |
| `bounds` | `c("default", "wide")` | "default" 使用各模型的标准边界。"wide" 让 ACL 的五个参数采用 ALSCL 的边界（见返回说明之后的表）。对 `model_type = "alscl"` 不起作用。parameters.L 和 parameters.U 中给出的项会替换两种选择下的边界。不区分大小写。 | Character. "default" uses the standard bounds of each model. "wide" gives ACL the bounds that ALSCL has for five parameters (see the table after the return value). It has no effect for `model_type = "alscl"`. Entries of parameters.L and parameters.U replace the bounds of either choice. Letter case does not matter. |

**返回 / Returns:** 包含 parameters（初值）、parameters.L（下界）和 parameters.U（上界）的列表；三个元素均为命名列表，数值采用优化时使用的变换尺度，名称对应所选 TMB 模型参数。

A list with parameters (starting values), parameters.L (lower bounds) and parameters.U (upper bounds). Each is a named list on the working scale, with names matching the selected TMB model.

不选物种预设时，ACL 有五个参数的默认上界低于 ALSCL，用 ACL 拟合黄尾鲽示例以外的种群时常常停在这些边界上。`bounds = "wide"` 让 ACL 的这些参数采用 ALSCL 的边界（自然尺度；死亡系数按模型时间步计，k 按年计）。使用物种预设时，ACL 和 ALSCL 对这些参数的边界相同，`bounds` 不起作用。初值不变。

Without a species preset, the default upper bounds of ACL are lower than those of ALSCL for five parameters, and ACL fits to other stocks than the yellowtail flounder example often stop at them. `bounds = "wide"` gives ACL the ALSCL bounds of these parameters (natural scale; rates are per model time step, k is per year). With a species preset the ACL and ALSCL bounds of these parameters are equal, so `bounds` changes nothing. Starting values are not changed.

| 参数 / Parameter | 含义 / Quantity | 默认边界 / Default bounds | 放宽后的边界 / Wide bounds |
|---|---|---|---|
| log_init_Z | 初始总死亡系数 / initial total mortality rate | 0.01-1 | 0.01-10 |
| mean_log_F | 捕捞死亡系数中位数 / median fishing mortality rate | 0.01-1 | 0.01-2 |
| log_std_log_N0 | 初始年龄结构（各年龄组的初始资源尾数）的标准差（对数尺度） / standard deviation of the initial numbers at age (log scale) | 0-1 | 0-10 |
| log_std_log_R | 补充量的标准差（对数尺度） / standard deviation of recruitment (log scale) | 0.01-1 | 0.01-10 |
| log_vbk | von Bertalanffy 生长系数 k / von Bertalanffy growth rate parameter k | 0.1-1 | 0.05-2 |

拟合并不从这些列表取全部初值。`run_acl()` 和 `run_alscl()` 从数据（调查丰度指数和 M）取 mean_log_R 和 log_init_Z 的初值，从体长组取 Linf 的初值和上下界（ALSCL 总是如此；ACL 在默认值与体长组不相称时如此）；规则见 `run_acl()` 和 `run_alscl()` 的说明。`YTF_example` 这样的输入列表还在 `fit_config` 中保存初值（ACL 的初值在 `x$fit_config$acl$parameters` 中）。把这里返回的完整列表传给 `parameters`、`parameters.L` 和 `parameters.U`，或保存到 `fit_config` 中，会替换上述全部值，包括由数据得到的值和输入列表中保存的初值。只改一个初值时，只给出这一项，例如对输入列表用 `x$fit_config$acl$parameters$log_Linf <- log(65)`，用数据表调用拟合时给出 `parameters = list(log_Linf = log(65))`；其他初值保持输入列表中保存的值、默认值或由数据得到的值。

A fit does not take every starting value from these lists. `run_acl()` and `run_alscl()` take the starting values of mean_log_R and log_init_Z from the data (the survey index and M), and the starting value and bounds of Linf from the length bins (always for ALSCL; for ACL when the defaults do not suit the bins); the Details of `run_acl()` and `run_alscl()` give the rules. An input list such as `YTF_example` also stores starting values in `fit_config` (for ACL in `x$fit_config$acl$parameters`). Passing the complete lists returned here in `parameters`, `parameters.L` and `parameters.U`, or storing them in `fit_config`, replaces all of these: the values taken from the data and the starting values stored in the input list. To change one starting value, assign that entry only, for example `x$fit_config$acl$parameters$log_Linf <- log(65)` for an input list, or give `parameters = list(log_Linf = log(65))` when the fit is called with tables; the other starting values remain those stored in the input list, the defaults or the values taken from the data.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
create_parameters(model_type = "acl", species = "flatfish")
# ACL 采用 ALSCL 的五个参数边界 / ACL with the bounds of ALSCL for five parameters
wide <- create_parameters(model_type = "acl", bounds = "wide")
exp(unlist(wide$parameters.U[c("log_init_Z", "mean_log_F", "log_std_log_N0",
                               "log_std_log_R", "log_vbk")]))
```

<a id="create_parameters_alscl"></a>
## `create_parameters_alscl()`

建立 ALSCL 参数的初值和上下界 / Create the starting values and bounds of ALSCL parameters

`create_parameters_alscl(species = "krill")` 提供 Linf 初值 60 和边界 40 到 70，不固定 Linf，也不更改 M、nage 或时间步长。需要固定时，显式传入 `map = list(log_Linf = factor(NA))` 和选定的初值；生物学设置仍在拟合参数中提供。

`create_parameters_alscl(species = "krill")` supplies a starting value of 60 for Linf with bounds 40 to 70, but does not fix Linf or change M, nage or the time step. To fix it, pass `map = list(log_Linf = factor(NA))` with the chosen starting value. Biological settings still belong in the fitting arguments.

```r
create_parameters_alscl (species = NULL, parameters = NULL, parameters.L = NULL, parameters.U = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `species` | `NULL` | 物种预设："flatfish"（类似黄尾鲽的年度操作模型，Linf 初值 60）、"tuna"（类似金枪鱼的季度操作模型，Linf 初值 152）或 "krill"（类似南极磷虾，Linf 初值 ACL 为 90，ALSCL 为 60）；"?" 列出预设。各预设提供取自模拟操作模型的初值和边界，用于其他种群之前应逐项检查。NULL（默认）使用通用的初值和边界。不区分大小写。 | Character or NULL. Species preset, "flatfish" (an annual operating model like yellowtail flounder, starting value of Linf 60), "tuna" (a quarterly operating model like a tuna, starting value of Linf 152) or "krill" (like Antarctic krill, starting value of Linf 90 for ACL and 60 for ALSCL); "?" lists the presets. Each preset supplies starting values and bounds taken from a simulation operating model; inspect them before fitting another stock. NULL (default) uses the generic starting values and bounds. Letter case does not matter. |
| `parameters` | `NULL` | 命名的初值列表，采用优化时使用的变换尺度（对数或 logit 尺度）；只替换列出的参数，其余保留默认值或预设值。 | Named list of starting values on the working scale (log or logit). Only the parameters named replace the default (or preset) values. |
| `parameters.L` | `NULL` | 命名的下界列表，采用优化时使用的变换尺度；只替换列出的参数。 | Named list of lower bounds on the working scale; only the parameters named are replaced. |
| `parameters.U` | `NULL` | 命名的上界列表，采用优化时使用的变换尺度；只替换列出的参数。 | Named list of upper bounds on the working scale; only the parameters named are replaced. |

**返回 / Returns:** 包含 parameters（初值）、parameters.L（下界）和 parameters.U（上界）的列表；三个元素均为命名列表，数值采用优化时使用的变换尺度，名称对应所选 TMB 模型参数。

A list with parameters (starting values), parameters.L (lower bounds) and parameters.U (upper bounds). Each is a named list on the working scale, with names matching the selected TMB model.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
create_parameters_alscl(species = "flatfish")
```

<a id="diagnose_model"></a>
## `diagnose_model()`

汇总拟合的收敛诊断结果 / Summarize the convergence diagnostics of a fit

```r
diagnose_model (data.CatL, model_result)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `data.CatL` | `必填 / required` | 调查指数表，首列为体长标签，其余各列为时间步。它是第一个参数，拟合结果是第二个；把拟合结果或输入列表作为第一个参数时报错，并给出正确的写法 `diagnose_model(x$data.CatL, fit)`。 | Survey index table, with the length labels in the first column and one column per time step. It comes first and the fit second; a fit or an input list given as the first argument stops with a message that shows the call `diagnose_model(x$data.CatL, fit)`. |
| `model_result` | `必填 / required` | ACL 或 ALSCL 的拟合结果。 | An ACL or ALSCL fit. |

**返回 / Returns:** 先在控制台打印优化器收敛代码、最大绝对梯度（较小时写成 `5.606 x 10^-9` 这样的形式）、Hessian 和边界检查；拟合保存了诊断记录时，还打印收敛诊断结论、自然尺度边界、优化结束后再做的牛顿（Newton）迭代的状态，以及实际上已到极限的参数个数和合理性提示个数；拟合通过收敛诊断而优化器代码不为零时，最后打印 `model_result$diagnostics$notes` 中的说明，它给出 `nlminb()` 的代码和消息，并说明拟合为何通过。然后返回包含 Metric（指标名称）和 Value（数值）两列的数据框，先是 `diagnostic_metrics()` 的样本内拟合统计量，然后是收敛诊断（Parameter boundary hit、Optimizer converged（优化器代码为 0 时为 TRUE）、Maximum absolute gradient、Positive-definite Hessian；有诊断记录时还有 Convergence diagnostics passed、Natural-scale boundary、Covariance condition number 和 Highly correlated parameter pairs；拟合保存了相应记录时，还有 Parameters at their limit in practice 和 Plausibility notes，见 `run_acl()` 的说明和 `model_result$diagnostics`）。Value 为数值，取值为 TRUE 或 FALSE 的检查记为 1 或 0；打印表格时显示为 TRUE 或 FALSE，数值保留 4 位有效数字，较小的最大绝对梯度写成与控制台相同的形式，并在表下说明各拟合统计量。未定义或不可用的指标为 NA。

Prints the optimizer convergence code, the maximum absolute gradient (a small one in the form `5.606 x 10^-9`) and the Hessian and boundary checks and, when the fit stores diagnostics, the verdict of the convergence diagnostics, the natural-scale boundary, the status of the additional Newton steps after `nlminb()` and the numbers of parameters at their limit in practice and of plausibility notes. For a fit that passes the convergence diagnostics with a nonzero optimizer code, the printout ends with the note of `model_result$diagnostics$notes`, which gives the code and the message of `nlminb()` and says why the fit passes. Then returns a data frame with the columns Metric and Value, in which the in-sample fit statistics of `diagnostic_metrics()` are followed by the convergence diagnostics (Parameter boundary hit, Optimizer converged, which is TRUE when the optimizer code is 0, Maximum absolute gradient and Positive-definite Hessian; with stored diagnostics also Convergence diagnostics passed, Natural-scale boundary, Covariance condition number and Highly correlated parameter pairs; for fits that store them, Parameters at their limit in practice and Plausibility notes, see the notes of `run_acl()` and `model_result$diagnostics`). Value is numeric, with 1 or 0 for a check that is TRUE or FALSE; the table prints these as TRUE or FALSE, with values to 4 significant digits, a small maximum absolute gradient in the same form as above, and a legend of the fit statistics. Undefined or unavailable metrics are NA.

拟合统计量在正观测上比较各体长组调查丰度指数的观测值与拟合值。其中 MSE 和 RMSE 为均方误差及其平方根，MAE 为平均绝对误差，MAD 为观测相对其均值的平均绝对偏差，MASE 为 MAE 除以相邻时间步之间观测平均绝对变化，Rsquared 为决定系数，MAPE 和 SMAPE 为平均绝对百分比误差及其对称形式，Explained Variance Score 为 1 减去误差方差与观测方差之比，Max Error 为最大绝对误差，AIC 和 BIC 为 Akaike 和 Bayes 信息准则。

这些样本内指标只使用有限的正调查观测。拟合值是调查指数在原尺度上的中位数 `exp(Elog_index)`（`Elog_index` 为拟合的对数调查指数），未作对数正态均值校正。模型在对数尺度上拟合，所以最大的观测在这些统计量中权重最大，它们对两个拟合的排序可能与似然不同。MASE 把 MAE 除以同一体长组相邻时间步之间观测变化绝对值的均值，只用两个观测都为正的配对。AIC 为 `2 * k + 2 * objective`，BIC 为 `k * log(n) + 2 * objective`，其中 objective 是用 Laplace 近似积分掉随机效应后的负对数似然，k 是自由固定效应参数的个数（包括过程标准差和相关系数），n 是正观测的个数。只在同一组观测的拟合之间比较它们。随机效应（dev_log_R、dev_log_F、dev_log_N0）的 map、自然死亡系数（M）、各体长组的调查可捕系数（survey_q，或 sel_L50 和 sel_L95）或 survey_q_age 不同的拟合不能用 AIC 和 BIC 比较，`compare_models()` 对这些拟合不给出优选。若 map 固定了某些偏差，或让多个偏差取相同值，两次拟合还须对该过程使用相同的标准差和实际参与计算的相关系数。否则，即使两次拟合预测的调查指数相同，该过程的概率密度也可能使 AIC 不同。若某个过程的偏差均未受限，Laplace 近似会将这些偏差积分掉，因此可以用 AIC 比较固定和估计该过程标准差或相关系数的拟合。要评价对未参与拟合的观测的预测，使用 `hindcast_model()`。

表中还报告优化器代码是否为 0（Optimizer converged；代码本身只打印，不保存在表中）、最大绝对梯度、是否有参数碰到优化器边界以及 Hessian 是否正定。收敛诊断结论（Convergence diagnostics passed，即 `model_result$diagnostics$numerical_ok`）不使用优化器代码。它要求最大绝对梯度小于 0.001、Hessian 和协方差矩阵正定、没有参数碰到优化器边界或自然尺度边界，也没有参数实际上已到极限，所以经过这些牛顿迭代（`polish = TRUE`）后梯度已很小的拟合，在代码不为零时也能通过。收敛代码为 0 本身并不说明估计值及其标准误可用。Covariance condition number 为估计的固定效应参数的协方差矩阵（取优化时使用的变换尺度，即对数或 logit 尺度）的最大特征值与最小特征值之比。Highly correlated parameter pairs 为相关系数绝对值达到 0.95 或以上的估计参数对的个数，`high_correlations` 列出这些参数对。

`data.CatL` 可以是数据框、矩阵或 tibble；拟合、诊断和模型比较用同样的方式读取它。保存为数值文本的 factor 列按标签读成观测值，不使用内部的水平编码。观测值、缺失位置、时间标签或体长组顺序与拟合不一致时报错。

The fit statistics compare the observed and the fitted survey index at length over the positive observations. MSE and RMSE are the mean squared error and its square root, MAE the mean absolute error, MAD the mean absolute deviation of the observations from their mean, MASE the MAE divided by the mean absolute change of the observations between adjacent time steps, Rsquared the coefficient of determination, MAPE and SMAPE the mean absolute percentage error and its symmetric form, Explained Variance Score one minus the variance of the errors divided by the variance of the observations, Max Error the largest absolute error, and AIC and BIC the Akaike and Bayesian information criteria.

These in-sample metrics use the finite positive survey observations only. The fitted values are the medians of the survey index on the original scale, `exp(Elog_index)` (where `Elog_index` is the fitted log index), without a lognormal mean correction. The model is fitted on the log scale, so the largest observations weigh most in these statistics, and they can rank two fits differently from the likelihood. MASE divides MAE by the mean absolute change between adjacent time steps within each length bin, over the pairs in which both observations are positive. AIC is `2 * k + 2 * objective` and BIC is `k * log(n) + 2 * objective`, where the objective is the negative log likelihood with the random effects integrated out by the Laplace approximation, k is the number of free fixed-effect parameters (process standard deviations and correlations included) and n is the number of positive observations. Compare them only between fits of the same observations. AIC and BIC cannot compare fits that differ in the maps of the random effects (dev_log_R, dev_log_F, dev_log_N0), in the natural mortality rate (M), in survey catchability at length (survey_q, or sel_L50 and sel_L95) or in survey_q_age; `compare_models()` gives no preference between such fits. If a map fixes deviations or ties them to a common value, both fits must use the same standard deviation and the same active correlations for that process. Otherwise its density can change AIC even when both fits predict the same survey index. When all deviations of a process are free, AIC can compare its fixed and estimated standard deviations or correlations because the Laplace approximation integrates out those deviations. Use `hindcast_model()` to score predictions of observations left out of the fit.

The table also reports whether the optimizer code is 0 (Optimizer converged; the code itself is printed, not stored in the table), the maximum absolute gradient, whether a parameter is at a bound of the optimizer and whether the Hessian is positive definite. The verdict Convergence diagnostics passed (`model_result$diagnostics$numerical_ok`) does not use the optimizer code. It requires a maximum absolute gradient below 0.001, positive-definite Hessian and covariance matrices, no parameter at an optimizer bound or at a natural-scale boundary and no parameter at its limit in practice, so a fit whose additional Newton steps (`polish = TRUE`) reach a small gradient passes with a nonzero code. An optimizer code of 0 alone does not show that the estimates and their standard errors can be used. Covariance condition number is the largest over the smallest eigenvalue of the covariance matrix of the estimated fixed-effect parameters, on the working scale (log or logit). Highly correlated parameter pairs is the number of pairs of estimated parameters with an absolute correlation of 0.95 or more, which `high_correlations` lists.

`data.CatL` can be a data frame, a matrix or a tibble; fitting, diagnostics and comparison read it the same way. Factor columns that hold numbers as text are read by their labels, not by their internal level codes. Observations, missing values, time labels or an order of length bins that differ from those of the fit are an error.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
diagnose_model(dat, b)
```

<a id="diagnostic_metrics"></a>
## `diagnostic_metrics()`

计算调查丰度指数拟合的样本内误差和信息准则 / Calculate in-sample errors of the survey-index fit and information criteria

```r
diagnostic_metrics (data.CatL, model_result)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `data.CatL` | `必填 / required` | 调查指数表，首列为体长标签，其余各列为时间步。它是第一个参数，拟合结果是第二个；把拟合结果或输入列表作为第一个参数时报错，并给出正确的写法 `diagnostic_metrics(x$data.CatL, fit)`。 | Survey index table, with the length labels in the first column and one column per time step. It comes first and the fit second; a fit or an input list given as the first argument stops with a message that shows the call `diagnostic_metrics(x$data.CatL, fit)`. |
| `model_result` | `必填 / required` | ACL 或 ALSCL 的拟合结果。 | An ACL or ALSCL fit. |

**返回 / Returns:** 数据框，列为 Metric（指标名称）和 Value（数值）。指标为 MSE、MAE、MAD、MASE、RMSE、Rsquared、MAPE、SMAPE、Explained Variance Score、Max Error、AIC 和 BIC，定义见 `diagnose_model()`。对这组数据没有定义的指标为 NA。

A data frame with the columns Metric and Value. The metrics are MSE, MAE, MAD, MASE, RMSE, Rsquared, MAPE, SMAPE, Explained Variance Score, Max Error, AIC and BIC; `diagnose_model()` defines them. A metric that is not defined for the data is NA.

这些样本内指标只使用有限的正调查观测。拟合值是调查指数在原尺度上的中位数 `exp(Elog_index)`（`Elog_index` 为拟合的对数调查指数），未作对数正态均值校正。模型在对数尺度上拟合，所以最大的观测在这些统计量中权重最大，它们对两个拟合的排序可能与似然不同。MASE 把 MAE 除以同一体长组相邻时间步之间观测变化绝对值的均值，只用两个观测都为正的配对。AIC 为 `2 * k + 2 * objective`，BIC 为 `k * log(n) + 2 * objective`，其中 objective 是用 Laplace 近似积分掉随机效应后的负对数似然，k 是自由固定效应参数的个数（包括过程标准差和相关系数），n 是正观测的个数。只在同一组观测的拟合之间比较它们。随机效应（dev_log_R、dev_log_F、dev_log_N0）的 map、自然死亡系数（M）、各体长组的调查可捕系数（survey_q，或 sel_L50 和 sel_L95）或 survey_q_age 不同的拟合不能用 AIC 和 BIC 比较，`compare_models()` 对这些拟合不给出优选。若 map 固定了某些偏差，或让多个偏差取相同值，两次拟合还须对该过程使用相同的标准差和实际参与计算的相关系数。否则，即使两次拟合预测的调查指数相同，该过程的概率密度也可能使 AIC 不同。若某个过程的偏差均未受限，Laplace 近似会将这些偏差积分掉，因此可以用 AIC 比较固定和估计该过程标准差或相关系数的拟合。要评价对未参与拟合的观测的预测，使用 `hindcast_model()`。

`data.CatL` 可以是数据框、矩阵或 tibble；拟合、诊断和模型比较用同样的方式读取它。保存为数值文本的 factor 列按标签读成观测值，不使用内部的水平编码。观测值、缺失位置、时间标签或体长组顺序与拟合不一致时报错。

These in-sample metrics use the finite positive survey observations only. The fitted values are the medians of the survey index on the original scale, `exp(Elog_index)` (where `Elog_index` is the fitted log index), without a lognormal mean correction. The model is fitted on the log scale, so the largest observations weigh most in these statistics, and they can rank two fits differently from the likelihood. MASE divides MAE by the mean absolute change between adjacent time steps within each length bin, over the pairs in which both observations are positive. AIC is `2 * k + 2 * objective` and BIC is `k * log(n) + 2 * objective`, where the objective is the negative log likelihood with the random effects integrated out by the Laplace approximation, k is the number of free fixed-effect parameters (process standard deviations and correlations included) and n is the number of positive observations. Compare them only between fits of the same observations. AIC and BIC cannot compare fits that differ in the maps of the random effects (dev_log_R, dev_log_F, dev_log_N0), in the natural mortality rate (M), in survey catchability at length (survey_q, or sel_L50 and sel_L95) or in survey_q_age; `compare_models()` gives no preference between such fits. If a map fixes deviations or ties them to a common value, both fits must use the same standard deviation and the same active correlations for that process. Otherwise its density can change AIC even when both fits predict the same survey index. When all deviations of a process are free, AIC can compare its fixed and estimated standard deviations or correlations because the Laplace approximation integrates out those deviations. Use `hindcast_model()` to score predictions of observations left out of the fit.

`data.CatL` can be a data frame, a matrix or a tibble; fitting, diagnostics and comparison read it the same way. Factor columns that hold numbers as text are read by their labels, not by their internal level codes. Observations, missing values, time labels or an order of length bins that differ from those of the fit are an error.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
diagnostic_metrics(dat, b)
```

<a id="generate_map"></a>
## `generate_map()`

合并 ACL 默认的 map 与自定义的 map / Merge the default ACL map with a custom map

```r
generate_map (map = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `map` | `NULL` | 自定义 map 项的具名列表，或 NULL。factor(NA) 把参数固定在初值；具名的 NULL 项释放 ACL 默认固定的参数。ACL 默认固定 log_std_log_F、logit_log_F_y、logit_log_F_a 和 t0，并估计 log_vbk 和 log_Linf；未列出的项保留默认设置。 | Named list of custom map entries, or NULL. factor(NA) fixes a parameter at its starting value; a named NULL entry releases a parameter that ACL fixes by default. ACL fixes log_std_log_F, logit_log_F_y, logit_log_F_a and t0 by default and estimates log_vbk and log_Linf; entries not named keep their default. |

**返回 / Returns:** ACL 默认 map 与所给设置合并后的具名 TMB map 列表。factor(NA) 固定参数；具名 NULL 项在合并时解除该项默认固定，并从结果中移除。

A named TMB map list that combines the ACL defaults with the supplied entries. factor(NA) fixes a parameter; a named NULL entry releases that default fix and is removed from the result.

`factor(NA)` 把参数固定在所给的初值。具名的 `NULL` 项释放默认固定的参数，未列出的默认设置保留。函数使用 ACL 的默认设置和参数名；ALSCL 的 map（传给 `run_alscl()` 或写在 `x$fit_config$alscl$map` 中）使用 ALSCL 的参数名。名称未知时报错；释放参数时，从 `inspect_parameters(x, model)` 复制该模型的参数名。截取 map 因子的子集后，未使用的水平被去掉，其余元素保持原来的固定或估计状态。

`factor(NA)` fixes a parameter at the supplied starting value. A named `NULL` entry releases a parameter that is fixed by default, and default entries not named are kept. The function uses the ACL defaults and parameter names; an ALSCL map, given to `run_alscl()` or stored in `x$fit_config$alscl$map`, uses the ALSCL names. An unknown name is an error; to release a parameter, copy its exact name from `inspect_parameters(x, model)`. When you subset a map factor, unused levels are dropped and the remaining entries keep their fixed or estimated status.

返回的列表不含 NULL 项，因此不要用 `run_acl(x, map = generate_map(list(t0 = NULL)))` 释放 t0，拟合函数会重新补入缺少的默认项。应直接使用 `run_acl(x, map = list(t0 = NULL))`。`map = NULL` 和 `list()` 都使用模型的默认设置，不会释放全部参数。

The returned list has no NULL entries, so do not use `run_acl(x, map = generate_map(list(t0 = NULL)))` to release t0; the fitting function would add the missing default again. Pass `run_acl(x, map = list(t0 = NULL))` directly. Both `map = NULL` and `list()` use the defaults of the model; neither releases every parameter.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
generate_map(list(log_Linf = factor(NA), logit_log_F_y = NULL))
```

<a id="initialize_params"></a>
## `initialize_params()`

建立操作模型模拟的参数 / Create the parameters of an operating-model simulation

所有参数默认为 NULL，表示取所选物种预设的值；`species = NULL` 时使用 `flatfish` 预设。参数表括号中的默认值是 `flatfish` 预设的值。季度的 `tuna` 预设与之不同，例如 alpha 为 15000、beta 为 150、nage 为 20、growth_step 为 0.25；用 `str(initialize_params(species = "tuna"))` 可查看其全部取值。

Every argument defaults to NULL, which takes the value of the selected species preset; `species = NULL` uses the flatfish preset. The defaults in parentheses in the argument table are those of the flatfish preset. The quarterly tuna preset differs, for example alpha 15000, beta 150, nage 20 and growth_step 0.25; run `str(initialize_params(species = "tuna"))` to see all its values.

```r
initialize_params (nyear = NULL, rec.age = NULL, first.year = NULL, nage = NULL, M = NULL, 
    init_Z = NULL, vbk = NULL, Linf = NULL, t0 = NULL, len_mid = NULL, len_border = NULL, 
    a = NULL, b = NULL, mat_L50 = NULL, mat_L95 = NULL, cv_L = NULL, cv_inc = NULL, 
    std_logR = NULL, std_logN0 = NULL, alpha = NULL, beta = NULL, std_SN = NULL, 
    q_surv_L50 = NULL, q_surv_L95 = NULL, R_init = NULL, F_mean = NULL, F_ar = NULL, 
    F_sd = NULL, R_ar = NULL, species = NULL, growth_step = NULL, burn_in = NULL, 
    observation_error = c("independent", "shared_time"), random_numbers = c("sequential", 
        "by_process"))
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `nyear` | `NULL` | 模拟的总年数，包括预热期（默认 100）。 | Integer. Total simulation years including the burn-in (default 100). |
| `rec.age` | `NULL` | 补充年龄，单位为年（默认 1；季度模拟用 0.25）。 | Numeric. Age of recruitment in years (default 1; use 0.25 for quarterly simulations). |
| `first.year` | `NULL` | 第一个保留观测的年份（默认 2020）；可以是小数年份。 | Numeric. Year of the first retained observation (default 2020); fractional years are allowed. |
| `nage` | `NULL` | 年龄组数，包括附加年龄组（plus group）（默认 15）。 | Integer. Number of age classes including the plus group (default 15). |
| `M` | `NULL` | 每个模型时间步的自然死亡系数（默认 0.2）。模拟器只使用一个死亡系数，给出向量或矩阵时报错。 | Numeric. Natural mortality rate per model time step (default 0.2). The simulator uses a single rate; a vector or a matrix stops with a message. |
| `init_Z` | `NULL` | 构造初始年龄结构所用的每个时间步的总死亡系数（默认 0.5）。 | Numeric. Total mortality per model time step used to construct the initial age distribution (default 0.5). |
| `vbk` | `NULL` | VB 生长系数，单位为每年（默认 0.2）。 | Numeric. Von Bertalanffy k per year (default 0.2). |
| `Linf` | `NULL` | VB 渐近体长，与体长组的单位一致（默认 60）。 | Numeric. Asymptotic length, in the unit of the length bins (default 60). |
| `t0` | `NULL` | VB 生长方程中体长为零时的理论年龄 t0，单位为年（默认 1/60）。 | Numeric. Von Bertalanffy t0 in years (default 1/60). |
| `len_mid` | `NULL` | 体长组中点向量，须为有限的正值并递增，每个中点严格位于其体长组内（默认 `seq(6, 50, 2)`）。 | Numeric vector. Finite, positive and increasing midpoints of the length bins; each midpoint lies strictly inside its bin (default `seq(6, 50, 2)`). |
| `len_border` | `NULL` | 递增的体长组边界，比中点多一个（默认 `seq(5, 51, 2)`）。首尾边界换成 -Inf 和 Inf，使两端的体长组包含分布的尾部。 | Numeric vector. Increasing borders of the length bins, one more than the number of midpoints (default `seq(5, 51, 2)`). The first and last borders become -Inf and Inf, so that the outer bins take the tails of the distribution. |
| `a` | `NULL` | 体长体重关系 W = a * L^b 的系数，须与体长和体重的单位匹配（默认 exp(-12)）。 | Numeric. Coefficient a of the length-weight relationship W = a * L^b, matching the units of length and weight (default exp(-12)). |
| `b` | `NULL` | 体长体重关系 W = a * L^b 的指数（默认 3）。 | Numeric. Exponent b of the length-weight relationship W = a * L^b (default 3). |
| `mat_L50` | `NULL` | 成熟比例为 0.5 的体长（默认 35）。 | Numeric. Length at 50 percent maturity (default 35). |
| `mat_L95` | `NULL` | 成熟比例为 0.95 的体长（默认 40），必须不同于 mat_L50。上升的成熟曲线使用 mat_L95 > mat_L50。 | Numeric. Length at 95 percent maturity (default 40), distinct from mat_L50. An increasing maturity curve uses mat_L95 > mat_L50. |
| `cv_L` | `NULL` | 给定年龄时体长的变异系数（默认 0.2）。须为一个不小于 0 的有限数；取 0 时没有离散。`sim_cal()` 拒绝其他取值。 | Numeric. Coefficient of variation of length at age (default 0.2). One finite number of at least 0; zero gives no spread. `sim_cal()` rejects other values. |
| `cv_inc` | `NULL` | 生长增量的变异系数（默认 0.2），只用于体长结构操作模型（tuna 预设）。须为一个不小于 0 的有限数；取 0 时没有离散。对体长结构操作模型，`sim_cal()` 拒绝其他取值。 | Numeric. Coefficient of variation of the growth increment (default 0.2), used only by the length-based operating model (tuna preset). One finite number of at least 0; zero gives no spread. For the length-based operating model, `sim_cal()` rejects other values. |
| `std_logR` | `NULL` | 对数补充偏差的一阶自回归（AR(1)）过程的新息标准差（默认 0.3）；边缘标准差为 std_logR / sqrt(1 - R_ar^2)。 | Numeric. Innovation SD of the first-order autoregressive (AR(1)) log-recruitment deviations (default 0.3); the marginal SD is std_logR / sqrt(1 - R_ar^2). |
| `std_logN0` | `NULL` | 各年龄组初始资源尾数（取对数）的正态偏差的标准差（默认 0.2）。默认形式下偏差是相邻年龄之间的增量，各年龄的总对数偏差由它们累加得到。在 `sim_data()` 之前设置 `params$structure <- list(initial_deviations = "independent")`，则每个年龄（包括第一个年龄）各有一个独立的偏差（Zhang 和 Cadigan 2022 的式 11）。 | Numeric. SD of the normal deviations of the initial log numbers at age (default 0.2). With the default form the deviations are increments between neighbouring ages, so the total log deviation at each age accumulates them. Set `params$structure <- list(initial_deviations = "independent")` before `sim_data()` to give each age, the first included, one independent deviation (Equation 11 of Zhang and Cadigan 2022). |
| `alpha` | `NULL` | Beverton-Holt 亲体-补充量关系的系数 alpha（默认 400），量纲取决于丰度与生物量的单位。 | Numeric. Coefficient alpha of the Beverton-Holt stock-recruitment relationship (default 400); its units depend on those of abundance and biomass. |
| `beta` | `NULL` | Beverton-Holt 亲体-补充量关系的系数 beta（默认 10），量纲取决于丰度与生物量的单位。 | Numeric. Coefficient beta of the Beverton-Holt stock-recruitment relationship (default 10); its units depend on those of abundance and biomass. |
| `std_SN` | `NULL` | 调查丰度指数对数观测误差的标准差（默认 0.2）。 | Numeric. SD of the log observation errors of the survey index (default 0.2). |
| `q_surv_L50` | `NULL` | 调查可捕系数达到 0.5 的体长（默认 15）。 | Numeric. Length at survey catchability 0.5 (default 15). |
| `q_surv_L95` | `NULL` | 调查可捕系数达到 0.95 的体长（默认 20），必须大于 q_surv_L50。 | Numeric. Length at survey catchability 0.95 (default 20), greater than q_surv_L50. |
| `R_init` | `NULL` | 初始补充尾数（默认 500）。 | Numeric. Initial recruitment in numbers (default 500). |
| `F_mean` | `NULL` | 每个模型时间步的基准捕捞死亡系数（默认 0.3），即乘以选择性之前 F 过程的中位数，不是生成 F 序列的算术平均值。 | Numeric. Baseline fishing mortality per model time step (default 0.3), the median of the F process before selectivity, not the arithmetic mean of the generated F. |
| `F_ar` | `NULL` | 对数 F 偏差的 AR(1) 系数（默认 0.75）。 | Numeric. AR(1) coefficient of the log-F deviations (default 0.75). |
| `F_sd` | `NULL` | 对数 F 偏差 AR(1) 过程的新息标准差（默认 0.2）；边缘标准差为 F_sd / sqrt(1 - F_ar^2)。 | Numeric. Innovation SD of the AR(1) log-F deviations (default 0.2); their marginal SD is F_sd / sqrt(1 - F_ar^2). |
| `R_ar` | `NULL` | 补充偏差的 AR(1) 系数（默认 0.1）。 | Numeric. AR(1) coefficient of the recruitment deviations (default 0.1). |
| `species` | `NULL` | 物种预设 "flatfish"、"tuna" 或 "krill"，"?" 列出各预设。NULL（默认）使用与 flatfish 相同的设置。不区分大小写。 | Character or NULL. Species preset, one of "flatfish", "tuna" and "krill", or "?" to list the presets. NULL (default) uses the same settings as flatfish. Letter case does not matter. |
| `growth_step` | `NULL` | 每个时间步的年数（默认 1；`tuna` 预设为 0.25）。 | Numeric. Length of a time step in years (default 1; 0.25 in the tuna preset). |
| `burn_in` | `NULL` | 返回观测之前舍弃的模拟年数（默认 80；`tuna` 预设为 95），须为 growth_step 的整数倍且小于 nyear。 | Numeric. Simulation years discarded before the observations are returned (default 80; 95 in the tuna preset); a whole multiple of growth_step and smaller than nyear. |
| `observation_error` | `c("independent", "shared_time")` | "independent"（默认）给每个体长组和时间步独立的对数正态误差；"shared_time" 让同一时间步的所有体长组共用一个误差，是刻意设定错误、误差完全相关的情景。不区分大小写。 | "independent" (default) gives each length bin and time step an independent lognormal error; "shared_time" gives all length bins of a time step one shared error, a deliberately misspecified scenario with perfectly correlated errors. Letter case does not matter. |
| `random_numbers` | `c("sequential", "by_process")` | `sim_data()` 抽取一次重复的随机数的方式。"sequential"（默认）让所有过程从同一个随机数流中抽取，因此改变某个过程的设置（例如补充量的相关系数）也会改变 F、初始年龄结构和调查误差的抽样。"by_process" 让补充量、F、初始年龄结构和调查误差各有自己的随机数流，抽取次数固定，因此只在一个过程上不同的情景在其他过程上使用相同的随机数。两种设置对同一重复编号给出不同的数据。不区分大小写。 | How `sim_data()` draws the random numbers of a replicate. "sequential" (default) draws all processes from one stream, so changing a setting of one process (for example the recruitment correlation) also changes the draws of F, the initial numbers at age and the survey errors. "by_process" gives recruitment, F, initial numbers at age and survey errors separate streams with a fixed number of draws each, so that scenarios which differ in one process share the random numbers of the others. The two settings give different data for the same replicate ID. Letter case does not matter. |

**返回 / Returns:** 命名参数列表，包含操作模型类型（`model_type`）、年龄、时间和体长网格，以及生长、死亡系数、补充量、观测和过程的设置（预设值，给出的参数替换相应值）。`years` 结束于最后一个有观测的时间步。要用可选的模型结构模拟，在返回的列表上设置 `structure`（例如 `pa$structure <- list(initial_plus_group = "equilibrium")`），取值与 `run_acl()`、`run_alscl()` 的 `structure` 参数相同；`sim_cal()` 和 `sim_data()` 读取它。

A named parameter list with the type of operating model (`model_type`), the age, time and length grids, and the growth, mortality, recruitment, observation and process settings (the preset values, replaced by any arguments given). `years` ends at the last time step with observations. To simulate with an optional model structure, set `structure` on the returned list (for example `pa$structure <- list(initial_plus_group = "equilibrium")`), with the same values as the `structure` argument of `run_acl()` and `run_alscl()`; `sim_cal()` and `sim_data()` read it.

物种预设决定操作模型的结构，flatfish 和 krill 为 age_based，tuna 为 length_based。age_based 和 length_based 描述操作模型的动态，与估计模型 ACL、ALSCL 不是一回事；模拟器的补充过程也与两个估计模型不同。

`nyear` 是整数年数（至少 2）；`burn_in` 以年为单位，须为 `growth_step` 的整数倍且小于 `nyear`，因此季度模拟可以有半年的预热期，年度模拟不可以。

完整模拟器的 `F_mean` 是每个模型时间步的乘法基准水平，`F_t = F_mean * exp(u_t)`，再乘以渔业选择性。`F_sd` 是对数 F 的 AR(1) 过程 `u_t` 的新息标准差，边缘标准差为 `F_sd / sqrt(1 - F_ar^2)`，因此 `F_mean` 是 F 的中位数而不是所生成 F 序列的算术平均值。`simulate_example_data()` 的 `mean_F` 才是其生成序列的算术平均值。

The species preset selects the structure of the operating model. flatfish and krill are age_based, and tuna is length_based. These names describe the dynamics of the operating model and are not the estimation models ACL and ALSCL; the recruitment process of the simulator also differs from that of both estimation models.

`nyear` is a whole number of years (at least 2). `burn_in` is a duration in years that is a whole number of `growth_step` intervals and smaller than `nyear`, so a half-year burn-in is valid with quarterly steps but not with annual steps.

In the full simulator, `F_mean` is a multiplicative baseline per model time step, `F_t = F_mean * exp(u_t)`, which is then multiplied by fishery selectivity. `F_sd` is the innovation SD of the AR(1) process `u_t` on the log-F scale, and its marginal SD is `F_sd / sqrt(1 - F_ar^2)`. `F_mean` is therefore the median of F, not the arithmetic mean of a generated F trajectory. In `simulate_example_data()`, `mean_F` is the arithmetic mean of the generated F.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
pa <- initialize_params(species = "flatfish", nyear = 100, burn_in = 80)
str(pa)
```

<a id="mat_func"></a>
## `mat_func()`

用 logistic 曲线计算成熟比例 / Calculate the proportion mature from a logistic curve

```r
mat_func (L50, L95, length)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `L50` | `必填 / required` | 比例为 0.5 的体长。 | Length at which the proportion is 0.5. |
| `L95` | `必填 / required` | 比例为 0.95 的体长，必须不同于 L50；下降曲线的 L95 小于 L50。 | Length at which the proportion is 0.95. It must differ from L50 and is below L50 for a descending curve. |
| `length` | `必填 / required` | 计算比例的体长向量。 | Lengths at which to calculate the proportion. |

**返回 / Returns:** 所给体长对应的比例数值向量。

A numeric vector of proportions at the supplied lengths.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
mat_func(L50 = 35, L95 = 40, length = seq(6, 50, 2))
```

<a id="plot_abundance"></a>
## `plot_abundance()`

绘制丰度随时间的变化 / Plot abundance over time

各模式的标题、坐标轴标签、时间轴刻度（`x_breaks`）和留白（`x_expand`）继承全局主题设置。标题键为 N、NA_ 和 NL，区间图在键名后加 `_se`（各年龄组的丰度为 `NA_se`）；坐标轴标签为 `xlab$year` 和 `ylab$abundance`。调用中给出的 `title`、`xlab`、`ylab`、字体和线条参数优先。

Titles, axis labels, time-axis breaks (`x_breaks`) and expansion (`x_expand`) inherit the global theme settings. The title keys are N, NA_ and NL, with `_se` appended for interval plots (`NA_se` for abundance at age), and the axis labels are `xlab$year` and `ylab$abundance`. A `title`, `xlab`, `ylab`, typography or line argument given in the call takes priority.

各组别与时间的矩阵按位置读取；矩阵的行名和列名只用于显示，绘图坐标来自 `model_result$year` 和 `model_result$len_label`。`se = TRUE` 时，每个绘图值都须有有限的估计值和有限、非负的标准误，否则函数报错；只画估计值时用 `se = FALSE`。

Group-by-time matrices are read by position. Their row and column names are only for display; the plotted coordinates come from `model_result$year` and `model_result$len_label`. With `se = TRUE`, every plotted value needs a finite estimate and a finite, nonnegative standard error, otherwise the function stops; use `se = FALSE` to plot the estimates alone.

面板中只有一个估计值时画成点。`se = TRUE` 时，该点用误差线表示 95% 区间（默认为对数正态区间，见 `interval`），因为只经过一个点的区间带没有宽度。点的大小取全局 point_size 设置，点取线条的颜色，误差线取区间的颜色。网格线由 `acl_theme_set()` 的 `grid` 设置决定。

A panel with only one estimate is drawn as a point. With `se = TRUE` an error bar shows its 95% interval (lognormal by default; see `interval`), because a band through one point has no width. The point size follows the global point_size setting; the point takes the color of the line and the error bar the color of the interval. Grid lines follow the `grid` setting of `acl_theme_set()`.

```r
plot_abundance (model_result, line_size = NULL, line_color = NULL, line_type = "solid", 
    se = FALSE, se_color = NULL, se_alpha = NULL, type = c("N", "NA", "NL"), facet_ncol = NULL, 
    facet_scales = "free", return_data = FALSE, title = NULL, xlab = NULL, ylab = NULL, 
    font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, 
    strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, 
    title_hjust = NULL, interval = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果。 | A fit from `run_acl()` or `run_alscl()`. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `line_color` | `NULL` | 线条颜色；NULL 继承全局 stock_color，它为 NULL 时继承 line_color。 | Character or NULL. NULL inherits the global stock_color setting, or line_color when that is NULL. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `se` | `FALSE` | 是否用标准误绘制近似 95% 区间；默认 FALSE。 | Logical. Draw approximate 95% intervals from the standard errors. Default FALSE. |
| `se_color` | `NULL` | 区间颜色；NULL 取线条的颜色；若全局 se_color 设成了与调色板区间颜色不同的颜色，则取全局 se_color。 | Character or NULL. NULL takes the color of the line, or the global se_color when it was set to a color other than the band color of the palette. |
| `se_alpha` | `NULL` | 区间阴影的透明度；NULL 继承全局 se_alpha 设置（默认样式为 0.3，"classic" 为 0.2）。 | Numeric or NULL. Transparency of the interval band. NULL inherits the global se_alpha setting (0.3 under the default style, 0.2 under "classic"). |
| `type` | `c("N", "NA", "NL")` | "N" 为总尾数，"NA" 为各年龄组的尾数，"NL" 为各体长组的尾数。不区分大小写，例如 "na" 与 "NA" 相同。 | Character. "N" (total), "NA" (at age) or "NL" (at length). Default "N". Letter case does not matter, so "na" gives the same as "NA". |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表（见返回值）；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data (see Value). Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，全局 x_breaks 至少有一个值落在该坐标轴上才继承，否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting when at least one of its values lies on this axis; otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `interval` | `NULL` | `se = TRUE` 时绘制的 95% 区间。"lognormal" 为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，不会低于零；"wald" 为 `estimate +/- 1.96 * SE`，可能低于零。NULL 继承全局 `interval` 设置（默认 "lognormal"）。两种区间的点估计相同。不区分大小写。 | Character or NULL. The 95% interval drawn when `se = TRUE`. "lognormal" is `exp(log(estimate) +/- 1.96 * SE / estimate)` and stays above zero. "wald" is `estimate +/- 1.96 * SE` and can fall below zero. NULL inherits the global `interval` setting (default "lognormal"). Point estimates are the same for both. Letter case does not matter. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回包含 `plot` 和绘图数据 `data` 的列表，`data` 的逻辑列 extrapolated 标出预测的时间步。

A ggplot object, or with `return_data = TRUE` a list with `plot` and the plotted values `data`, in which the logical column extrapolated marks the predicted time steps.

最后一个有调查观测的时间步之后的值都是预测值（见 `extract_estimates()`）。图中这些时间步画成虚线，每个时间步画一个空心点，并在图注中说明。`return_data = TRUE` 返回的数据在 extrapolated 列中标出这些时间步。

The values after the last time step with a survey observation are predictions (see `extract_estimates()`). The plot draws these time steps as a dashed line with an open point at each of them, and a caption says so. The data returned with `return_data = TRUE` mark them in the column extrapolated.

`se = TRUE` 时默认绘制对数正态区间。把正估计值的对数视为正态，其标准误为 SE / estimate（delta 方法），区间为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，因此不会低于零。估计值及其标准误（SE）取自 `model_result$est_std`。`interval = "wald"` 或 `acl_theme_set(interval = "wald")` 给出对称区间 `estimate +/- 1.96 * SE`。使用对数正态区间时，恰为零的估计值取 Wald 上限，下限为零。如果拟合本身没有可靠地确定估计值，两种区间都不能弥补；使用区间前先检查拟合诊断。

With `se = TRUE` the default interval is lognormal. The log of a positive estimate is treated as normal with standard error SE / estimate (delta method), so the bounds are `exp(log(estimate) +/- 1.96 * SE / estimate)` and cannot fall below zero. The estimate and its standard error (SE) are those stored in `model_result$est_std`. `interval = "wald"`, or `acl_theme_set(interval = "wald")`, gives the symmetric interval `estimate +/- 1.96 * SE`. With the lognormal interval, an estimate of exactly zero gets the Wald upper bound and a lower bound of zero. Neither interval corrects for a poorly determined fit; inspect the fit diagnostics before using the intervals.

年龄面板用 `model_result$age` 中的拟合年龄标注。最大的年龄组是附加年龄组（plus group），用加号标出，例如 "Age 15+"。没有年龄元数据的拟合结果使用位置标签 "Age bin 1"、"Age bin 2" 等。

Age panels are labelled with the fitted ages in `model_result$age`. The oldest age class is a plus group and is marked with a plus sign, for example "Age 15+". A fit without age metadata gets the position labels "Age bin 1", "Age bin 2" and so on.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_abundance(b, type = "N", se = TRUE)
```

![示例图 / Example figure: `plot_abundance(b, type = "N", se = TRUE)`](figures/ytf/plot_abundance_N.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_abundance)。

<a id="plot_biomass"></a>
## `plot_biomass()`

绘制生物量随时间的变化 / Plot biomass over time

各模式的标题、坐标轴标签、时间轴刻度（`x_breaks`）和留白（`x_expand`）继承全局主题设置。标题键为 B、BL 和 BA，区间图在键名后加 `_se`；坐标轴标签为 `xlab$year` 和 `ylab$biomass`。调用中给出的 `title`、`xlab`、`ylab`、字体和线条参数优先。

Titles, axis labels, time-axis breaks (`x_breaks`) and expansion (`x_expand`) inherit the global theme settings. The title keys are B, BL and BA, with `_se` appended for interval plots, and the axis labels are `xlab$year` and `ylab$biomass`. A `title`, `xlab`, `ylab`, typography or line argument given in the call takes priority.

ALSCL 报告 B、BL 和 BA 及其标准误；ACL 报告 B 及其标准误和 BL 的估计值，不报告 BA。所请求的量或标准误不存在时函数报错。各组别与时间的矩阵按位置读取；矩阵的行名和列名只用于显示，绘图坐标来自 `model_result$year` 和 `model_result$len_label`。`se = TRUE` 时，每个绘图值都须有有限的估计值和有限、非负的标准误，否则函数报错；只画估计值时用 `se = FALSE`。

ALSCL reports B, BL and BA with standard errors. ACL reports B with standard errors and BL estimates only; BA is unavailable. A missing quantity or a missing standard error stops the function with an error. Group-by-time matrices are read by position. Their row and column names are only for display; the plotted coordinates come from `model_result$year` and `model_result$len_label`. With `se = TRUE`, every plotted value needs a finite estimate and a finite, nonnegative standard error, otherwise the function stops; use `se = FALSE` to plot the estimates alone.

面板中只有一个估计值时画成点。`se = TRUE` 时，该点用误差线表示 95% 区间（默认为对数正态区间，见 `interval`），因为只经过一个点的区间带没有宽度。点的大小取全局 point_size 设置，点取线条的颜色，误差线取区间的颜色。网格线由 `acl_theme_set()` 的 `grid` 设置决定。

A panel with only one estimate is drawn as a point. With `se = TRUE` an error bar shows its 95% interval (lognormal by default; see `interval`), because a band through one point has no width. The point size follows the global point_size setting; the point takes the color of the line and the error bar the color of the interval. Grid lines follow the `grid` setting of `acl_theme_set()`.

```r
plot_biomass (model_result, line_size = NULL, line_color = NULL, line_type = "solid", 
    se = FALSE, se_color = NULL, se_alpha = NULL, type = c("B", "BL", "BA"), facet_ncol = NULL, 
    facet_scales = "free", return_data = FALSE, title = NULL, xlab = NULL, ylab = NULL, 
    font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, 
    strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, 
    title_hjust = NULL, interval = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果。 | A fit from `run_acl()` or `run_alscl()`. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `line_color` | `NULL` | 线条颜色；NULL 继承全局 stock_color，它为 NULL 时继承 line_color。 | Character or NULL. NULL inherits the global stock_color setting, or line_color when that is NULL. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `se` | `FALSE` | 是否用标准误绘制近似 95% 区间；默认 FALSE。 | Logical. Draw approximate 95% intervals from the standard errors. Default FALSE. |
| `se_color` | `NULL` | 区间颜色；NULL 取线条的颜色；若全局 se_color 设成了与调色板区间颜色不同的颜色，则取全局 se_color。 | Character or NULL. NULL takes the color of the line, or the global se_color when it was set to a color other than the band color of the palette. |
| `se_alpha` | `NULL` | 区间阴影的透明度；NULL 继承全局 se_alpha 设置（默认样式为 0.3，"classic" 为 0.2）。 | Numeric or NULL. Transparency of the interval band. NULL inherits the global se_alpha setting (0.3 under the default style, 0.2 under "classic"). |
| `type` | `c("B", "BL", "BA")` | "B" 为总生物量，"BL" 为各体长组的生物量，"BA" 为各年龄组的生物量。不区分大小写，例如 "bl" 与 "BL" 相同。 | Character. "B" (total), "BL" (at length) or "BA" (at age). Default "B". Letter case does not matter, so "bl" gives the same as "BL". |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表（见返回值）；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data (see Value). Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，全局 x_breaks 至少有一个值落在该坐标轴上才继承，否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting when at least one of its values lies on this axis; otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `interval` | `NULL` | `se = TRUE` 时绘制的 95% 区间。"lognormal" 为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，不会低于零；"wald" 为 `estimate +/- 1.96 * SE`，可能低于零。NULL 继承全局 `interval` 设置（默认 "lognormal"）。两种区间的点估计相同。不区分大小写。 | Character or NULL. The 95% interval drawn when `se = TRUE`. "lognormal" is `exp(log(estimate) +/- 1.96 * SE / estimate)` and stays above zero. "wald" is `estimate +/- 1.96 * SE` and can fall below zero. NULL inherits the global `interval` setting (default "lognormal"). Point estimates are the same for both. Letter case does not matter. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回包含 `plot` 和绘图数据 `data` 的列表，`data` 的逻辑列 extrapolated 标出预测的时间步。

A ggplot object, or with `return_data = TRUE` a list with `plot` and the plotted values `data`, in which the logical column extrapolated marks the predicted time steps.

最后一个有调查观测的时间步之后的值都是预测值（见 `extract_estimates()`）。图中这些时间步画成虚线，每个时间步画一个空心点，并在图注中说明。`return_data = TRUE` 返回的数据在 extrapolated 列中标出这些时间步。

The values after the last time step with a survey observation are predictions (see `extract_estimates()`). The plot draws these time steps as a dashed line with an open point at each of them, and a caption says so. The data returned with `return_data = TRUE` mark them in the column extrapolated.

`se = TRUE` 时默认绘制对数正态区间。把正估计值的对数视为正态，其标准误为 SE / estimate（delta 方法），区间为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，因此不会低于零。估计值及其标准误（SE）取自 `model_result$est_std`。`interval = "wald"` 或 `acl_theme_set(interval = "wald")` 给出对称区间 `estimate +/- 1.96 * SE`。使用对数正态区间时，恰为零的估计值取 Wald 上限，下限为零。如果拟合本身没有可靠地确定估计值，两种区间都不能弥补；使用区间前先检查拟合诊断。

With `se = TRUE` the default interval is lognormal. The log of a positive estimate is treated as normal with standard error SE / estimate (delta method), so the bounds are `exp(log(estimate) +/- 1.96 * SE / estimate)` and cannot fall below zero. The estimate and its standard error (SE) are those stored in `model_result$est_std`. `interval = "wald"`, or `acl_theme_set(interval = "wald")`, gives the symmetric interval `estimate +/- 1.96 * SE`. With the lognormal interval, an estimate of exactly zero gets the Wald upper bound and a lower bound of zero. Neither interval corrects for a poorly determined fit; inspect the fit diagnostics before using the intervals.

年龄面板用 `model_result$age` 中的拟合年龄标注。最大的年龄组是附加年龄组（plus group），用加号标出，例如 "Age 15+"。没有年龄元数据的拟合结果使用位置标签 "Age bin 1"、"Age bin 2" 等。

Age panels are labelled with the fitted ages in `model_result$age`. The oldest age class is a plus group and is marked with a plus sign, for example "Age 15+". A fit without age metadata gets the position labels "Age bin 1", "Age bin 2" and so on.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_biomass(b, type = "B", se = TRUE)
```

![示例图 / Example figure: `plot_biomass(b, type = "B", se = TRUE)`](figures/ytf/plot_biomass_B.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_biomass)。

<a id="plot_catch"></a>
## `plot_catch()`

绘制总渔获尾数及各年龄组或各体长组的渔获尾数 / Plot catch in numbers in total and at age or length

各模式的标题、坐标轴标签、时间轴刻度（`x_breaks`）和留白（`x_expand`）继承全局主题设置。标题键为 CN、CNA 和 CNL，区间图在键名后加 `_se`；坐标轴标签为 `xlab$year` 和 `ylab$catch`。调用中给出的 `title`、`xlab`、`ylab`、字体和线条参数优先。

Titles, axis labels, time-axis breaks (`x_breaks`) and expansion (`x_expand`) inherit the global theme settings. The title keys are CN, CNA and CNL, with `_se` appended for interval plots, and the axis labels are `xlab$year` and `ylab$catch`. A `title`, `xlab`, `ylab`, typography or line argument given in the call takes priority.

ALSCL 报告 CN、CNA 和 CNL 及其标准误；ACL 报告 CN 及其标准误和 CNA 的估计值，不报告 CNL。所请求的量或标准误不存在时函数报错。各组别与时间的矩阵按位置读取；矩阵的行名和列名只用于显示，绘图坐标来自 `model_result$year` 和 `model_result$len_label`。`se = TRUE` 时，每个绘图值都须有有限的估计值和有限、非负的标准误，否则函数报错；只画估计值时用 `se = FALSE`。

ALSCL reports CN, CNA and CNL with standard errors. ACL reports CN with standard errors and CNA estimates only; CNL is unavailable. A missing quantity or a missing standard error stops the function with an error. Group-by-time matrices are read by position. Their row and column names are only for display; the plotted coordinates come from `model_result$year` and `model_result$len_label`. With `se = TRUE`, every plotted value needs a finite estimate and a finite, nonnegative standard error, otherwise the function stops; use `se = FALSE` to plot the estimates alone.

面板中只有一个估计值时画成点。`se = TRUE` 时，该点用误差线表示 95% 区间（默认为对数正态区间，见 `interval`），因为只经过一个点的区间带没有宽度。点的大小取全局 point_size 设置，点取线条的颜色，误差线取区间的颜色。网格线由 `acl_theme_set()` 的 `grid` 设置决定。

A panel with only one estimate is drawn as a point. With `se = TRUE` an error bar shows its 95% interval (lognormal by default; see `interval`), because a band through one point has no width. The point size follows the global point_size setting; the point takes the color of the line and the error bar the color of the interval. Grid lines follow the `grid` setting of `acl_theme_set()`.

```r
plot_catch (model_result, line_size = NULL, line_color = NULL, line_type = "solid", 
    se = FALSE, se_color = NULL, se_alpha = NULL, facet_ncol = NULL, facet_scales = "free", 
    type = c("CN", "CNA", "CNL"), return_data = FALSE, title = NULL, xlab = NULL, 
    ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, 
    strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, 
    title_hjust = NULL, interval = NULL, geom = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果。 | A fit from `run_acl()` or `run_alscl()`. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `line_color` | `NULL` | 线或柱的颜色；NULL 继承全局 catch_color，它为 NULL 时继承 line_color。 | Character or NULL. Line or bar color. NULL inherits the global catch_color setting, or line_color when that is NULL. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `se` | `FALSE` | 是否用标准误绘制近似 95% 区间；默认 FALSE。 | Logical. Draw approximate 95% intervals from the standard errors. Default FALSE. |
| `se_color` | `NULL` | 区间带的颜色；NULL 取线条的颜色；若全局 se_color 设成了与调色板区间颜色不同的颜色，则取全局 se_color。柱上的误差线为深灰色，带浅色描边，除非给出 se_color。 | Character or NULL. Ribbon color. NULL takes the color of the line, or the global se_color when it was set to a color other than the band color of the palette. Error bars on bars are dark grey with a light outline unless se_color is given. |
| `se_alpha` | `NULL` | 区间阴影的透明度；NULL 继承全局 se_alpha 设置（默认样式为 0.3，"classic" 为 0.2）。柱上的误差线不透明，除非给出 se_alpha。 | Numeric or NULL. Transparency of the interval band. NULL inherits the global se_alpha setting (0.3 under the default style, 0.2 under "classic"). Error bars on bars are opaque unless se_alpha is given. |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `type` | `c("CN", "CNA", "CNL")` | "CN" 为总渔获尾数，"CNA" 为各年龄组的渔获尾数，"CNL" 为各体长组的渔获尾数。不区分大小写，例如 "cnl" 与 "CNL" 相同。 | Character. "CN" (total), "CNA" (at age) or "CNL" (at length). Default "CN". Letter case does not matter, so "cnl" gives the same as "CNL". |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表（见返回值）；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data (see Value). Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，全局 x_breaks 至少有一个值落在该坐标轴上才继承，否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting when at least one of its values lies on this axis; otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `interval` | `NULL` | `se = TRUE` 时绘制的 95% 区间。"lognormal" 为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，不会低于零；"wald" 为 `estimate +/- 1.96 * SE`，可能低于零。NULL 继承全局 `interval` 设置（默认 "lognormal"）。两种区间的点估计相同。不区分大小写。 | Character or NULL. The 95% interval drawn when `se = TRUE`. "lognormal" is `exp(log(estimate) +/- 1.96 * SE / estimate)` and stays above zero. "wald" is `estimate +/- 1.96 * SE` and can fall below zero. NULL inherits the global `interval` setting (default "lognormal"). Point estimates are the same for both. Letter case does not matter. |
| `geom` | `NULL` | 总渔获量（`type = "CN"`）的画法。"bar" 画成宽 0.8 个时间步的柱，`se = TRUE` 时带误差线；"line" 画成线，`se = TRUE` 时带区间带。NULL（默认）跟随全局 bars 设置，默认样式下为柱，"classic" 下为线。各年龄组和各体长组的渔获量始终画成线。不区分大小写。 | Character or NULL. Form of total catch (`type = "CN"`). "bar" draws bars 0.8 of a time step wide, with error bars when `se = TRUE`; "line" draws a line, with a band when `se = TRUE`. NULL (default) follows the global bars setting, which gives bars under the default style and a line under "classic". Catch at age and at length are always lines. Letter case does not matter. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回包含 `plot` 和绘图数据 `data` 的列表，`data` 的逻辑列 extrapolated 标出预测的时间步。

A ggplot object, or with `return_data = TRUE` a list with `plot` and the plotted values `data`, in which the logical column extrapolated marks the predicted time steps.

`se = TRUE` 时默认绘制对数正态区间。把正估计值的对数视为正态，其标准误为 SE / estimate（delta 方法），区间为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，因此不会低于零。估计值及其标准误（SE）取自 `model_result$est_std`。`interval = "wald"` 或 `acl_theme_set(interval = "wald")` 给出对称区间 `estimate +/- 1.96 * SE`。使用对数正态区间时，恰为零的估计值取 Wald 上限，下限为零。如果拟合本身没有可靠地确定估计值，两种区间都不能弥补；使用区间前先检查拟合诊断。

With `se = TRUE` the default interval is lognormal. The log of a positive estimate is treated as normal with standard error SE / estimate (delta method), so the bounds are `exp(log(estimate) +/- 1.96 * SE / estimate)` and cannot fall below zero. The estimate and its standard error (SE) are those stored in `model_result$est_std`. `interval = "wald"`, or `acl_theme_set(interval = "wald")`, gives the symmetric interval `estimate +/- 1.96 * SE`. With the lognormal interval, an estimate of exactly zero gets the Wald upper bound and a lower bound of zero. Neither interval corrects for a poorly determined fit; inspect the fit diagnostics before using the intervals.

年龄面板用 `model_result$age` 中的拟合年龄标注。最大的年龄组是附加年龄组（plus group），用加号标出，例如 "Age 15+"。没有年龄元数据的拟合结果使用位置标签 "Age bin 1"、"Age bin 2" 等。最后一个时间步的 F 没有调查观测提供信息，所以该时间步的渔获量，以及从最后一个有调查观测的时间步起每个时间步的渔获量，都是预测值（见 `extract_estimates()`）。图中这些时间步画成虚线，每个时间步画一个空心点，或画成颜色较浅、轮廓为虚线的柱，并在图注中说明。`return_data = TRUE` 返回的数据在 extrapolated 列中标出这些时间步。

Age panels are labelled with the fitted ages in `model_result$age`. The oldest age class is a plus group and is marked with a plus sign, for example "Age 15+". A fit without age metadata gets the position labels "Age bin 1", "Age bin 2" and so on. No survey observation informs F in the last time step, so the catch of that time step, and of every time step from the last one with a survey observation on, is a prediction (see `extract_estimates()`). The plot draws these time steps as a dashed line with an open point at each of them, or as light bars with a dashed outline, and a caption says so. The data returned with `return_data = TRUE` mark them in the column extrapolated.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_catch(b, type = "CN", se = TRUE)
```

![示例图 / Example figure: `plot_catch(b, type = "CN", se = TRUE)`](figures/ytf/plot_catch_CN.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_catch)。

<a id="plot_CatL"></a>
## `plot_CatL()`

绘制各体长组调查丰度指数的观测值与拟合值 / Plot observed and fitted survey indices at length

`facet_by = "length"`（默认）每个体长组一个面板，横轴为时间，观测画成点，拟合值画成线。`facet_by = "year"` 每个时间步一个面板，横轴为体长，观测和拟合值都画成线，`line_size1` 设置拟合线宽，`line_size2` 设置观测线宽；缺测会断开观测线，孤立的观测画成点，大小由 `point_size` 控制。图下方的图例标出观测和拟合两条序列；`facet_by = "year"` 时观测序列的图标与面板中的画法一致，为线、点或两者，所有观测都孤立时也保留在图例中。`facet_by = "length"` 时第一个体长组没有下限，最后一个体长组没有上限，它们的面板标签给出与相邻体长组的边界，例如 "Length bin <17.5"，取自 `model_result$len_border`。

With `facet_by = "length"` (default) each length bin has a panel with time on the x axis; the observations are points and the fitted values a line. With `facet_by = "year"` each time step has a panel with length on the x axis, and both are lines. `line_size1` sets the width of the fitted line and `line_size2` that of the observed line. Gaps split the observed line, and an isolated observation is drawn as a point sized by `point_size`. A legend below the panels names the observed and the fitted series; with `facet_by = "year"` the key of the observed series is a line, a point or both, as the panels draw it, and stays in the legend when every observation is isolated. With `facet_by = "length"` the first length bin has no lower bound and the last has no upper bound, and their panel labels give the border they share with the next bin, for example "Length bin <17.5", read from `model_result$len_border`.

线宽取主题默认值时，面板多的图中线会变细，4 个面板以内为原宽度，5 到 12 个面板为三分之二，更多面板为一半。例如 20 个面板时 `line_size1` 和 `line_size2` 的默认值为 0.6 和 0.33。调用中给出的线宽，以及与样式默认值不同的全局 line_size，保持不变。

Line widths that come from the theme default are thinner in plots with many panels, at full width up to 4 panels, two thirds for 5 to 12 panels and half beyond. With 20 panels, for example, the defaults of `line_size1` and `line_size2` are 0.6 and 0.33. A width given in the call, or a global line_size other than the value of the style, is kept.

```r
plot_CatL (model_result, point_size = NULL, point_color = NULL, point_shape = 16, 
    line_size = NULL, line_color = NULL, line_type = "solid", line_size1 = NULL, 
    line_color1 = NULL, line_type1 = "solid", line_alpha1 = 1, line_size2 = NULL, 
    line_color2 = NULL, line_type2 = "solid", line_alpha2 = 0.6, facet_ncol = NULL, 
    facet_scales = "free", facet_by = c("length", "year"), exp_transform = FALSE, 
    return_data = FALSE, title = NULL, xlab = NULL, ylab = NULL, font_family = NULL, 
    title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, 
    legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, title_hjust = NULL, 
    ...)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | 包含 `report$Elog_index`（拟合的自然对数调查指数）、调查观测以及时间和体长元数据的拟合结果。 | A fit that contains `report$Elog_index` (the fitted natural-log survey indices), the survey observations and the time and length metadata. |
| `point_size` | `NULL` | 观测点的大小（`facet_by = "length"`）及孤立观测点的大小（`facet_by = "year"`）；NULL 继承全局 point_size 设置（默认 2.5）。 | Numeric or NULL. Size of the observed points with `facet_by = "length"` and of isolated observations with `facet_by = "year"`. NULL inherits the global point_size setting (default 2.5). |
| `point_color` | `NULL` | `facet_by = "length"` 时观测点的颜色；NULL 继承全局 observed_color 设置。 | Character or NULL. Color of the observed points with `facet_by = "length"`. NULL inherits the global observed_color setting. |
| `point_shape` | `16` | 观测点的形状编号，如 1（空心圆）、15（方形）、16（实心圆，默认）或 17（三角形）。 | Numeric. Shape of the observed points, such as 1 (open circle), 15 (square), 16 (filled circle, default) or 17 (triangle). |
| `line_size` | `NULL` | `facet_by = "length"` 时拟合线的线宽；NULL 继承全局 line_size 设置。 | Numeric or NULL. Width of the fitted line with `facet_by = "length"`. NULL inherits the global line_size setting. |
| `line_color` | `NULL` | `facet_by = "length"` 时拟合线的颜色；NULL 继承全局 line_color 设置。 | Character or NULL. Color of the fitted line with `facet_by = "length"`. NULL inherits the global line_color setting. |
| `line_type` | `"solid"` | `facet_by = "length"` 时拟合线的线型；默认 "solid"。 | Character. Line type of the fitted line with `facet_by = "length"`. Default "solid". |
| `line_size1` | `NULL` | `facet_by = "year"` 时拟合线的线宽；NULL 使用全局 line_size 的 1.2 倍。 | Numeric or NULL. Width of the fitted line with `facet_by = "year"`. NULL uses 1.2 times the global line_size setting. |
| `line_color1` | `NULL` | `facet_by = "year"` 时拟合线的颜色；NULL 继承全局 line_color 设置。 | Character or NULL. Color of the fitted line with `facet_by = "year"`. NULL inherits the global line_color setting. |
| `line_type1` | `"solid"` | `facet_by = "year"` 时拟合线的线型；默认 "solid"。 | Character. Line type of the fitted line with `facet_by = "year"`. Default "solid". |
| `line_alpha1` | `1` | `facet_by = "year"` 时拟合线的透明度，0 到 1；默认 1。 | Numeric. Transparency of the fitted line with `facet_by = "year"`, from 0 to 1. Default 1. |
| `line_size2` | `NULL` | `facet_by = "year"` 时观测线的线宽；NULL 使用全局 line_size 的三分之二。 | Numeric or NULL. Width of the observed line with `facet_by = "year"`. NULL uses two thirds of the global line_size setting. |
| `line_color2` | `NULL` | `facet_by = "year"` 时观测线和孤立观测点的颜色；NULL 继承全局 observed_color 设置。 | Character or NULL. Color of the observed line and of isolated observations with `facet_by = "year"`. NULL inherits the global observed_color setting. |
| `line_type2` | `"solid"` | `facet_by = "year"` 时观测线的线型；默认 "solid"。 | Character. Line type of the observed line with `facet_by = "year"`. Default "solid". |
| `line_alpha2` | `0.6` | `facet_by = "year"` 时观测线和孤立观测点的透明度，0 到 1；默认 0.6。 | Numeric. Transparency of the observed line and of isolated observations with `facet_by = "year"`, from 0 to 1. Default 0.6. |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `facet_by` | `c("length", "year")` | 面板的划分方式。"length" 每个体长组一个面板，横轴为时间；"year" 每个时间步一个面板，横轴为体长。不区分大小写。 | Character. "length" (default) draws one panel per length bin with time on the x axis; "year" draws one panel per time step with length on the x axis. Letter case does not matter. |
| `exp_transform` | `FALSE` | TRUE 把对数观测值和拟合值取指数，回到调查指数的原尺度，拟合曲线为条件中位数；FALSE 保留对数尺度。 | Logical. TRUE exponentiates the logged observations and fitted values to the original survey-index scale, where the fitted curves are conditional medians. FALSE keeps the log scale. |
| `return_data` | `FALSE` | TRUE 返回包含图、拟合值和观测值的列表（见返回值）；默认 FALSE。 | Logical. TRUE returns a list with the plot, the fitted values and the observations (see Value). Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签，按原样使用。NULL 时原尺度用 Survey index，自然对数尺度用 Log survey index；全局 survey 标签替换 Survey index，在对数尺度上加前缀 Log。 | Character or NULL. Label of the y axis, used as given. NULL uses Survey index on the original scale and Log survey index on the natural-log scale; a global survey label replaces Survey index and takes the prefix Log on the log scale. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，时间轴在全局 x_breaks 至少有一个值落在轴上时继承它，体长轴在落在轴上的值至少跨越轴长一半时继承它（见 `acl_theme_set()`），否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting on the time axis when at least one of its values lies on the axis, and on the length axis when its values on the axis span at least half of it (see `acl_theme_set()`); otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `...` | 可选 / optional | 旧参数名 type（即 facet_by），仍可使用，但会给出警告。 | The former argument name type (for facet_by), accepted with a warning. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回包含 `plot`、拟合值 `data1` 和观测值 `data2` 的列表。

A ggplot object, or with `return_data = TRUE` a list with `plot`, the fitted values `data1` and the observations `data2`.

默认 `exp_transform = FALSE` 绘制自然对数调查指数，并在纵轴标签中注明尺度；`exp_transform = TRUE` 绘制原尺度的调查指数，拟合曲线为条件中位数，不是偏差校正后的算术均值。调用中给出的 `ylab` 替换自动标签。

The default `exp_transform = FALSE` draws natural-log survey indices and says so in the y-axis label. `exp_transform = TRUE` draws the survey indices on their original scale, where the fitted curves are conditional medians, not bias-corrected means. A `ylab` given in the call replaces the automatic label.

观测矩阵和预测矩阵按位置与拟合的时间和体长元数据对齐，矩阵的行名和列名不影响坐标。缺失和为零的观测留空。维度和元数据须一致，预测值须为有限值，取指数后也须如此；取指数会溢出时用 `exp_transform = FALSE`。

The observed and predicted matrices are aligned by position with the fitted time and length metadata; their row and column names do not change the coordinates. Missing and zero observations leave gaps. Dimensions and metadata must agree, and the predictions must be finite, also after the exponential transformation; use `exp_transform = FALSE` when exponentiating would overflow.

纵轴表示调查指数，不是渔业渔获量。`acl_theme_set(ylab = list(survey = "Survey index (per tow)"))` 同时设置单模型和比较调查图的纵轴标签，对数尺度上自动加前缀 Log。未设置 `survey` 时使用自定义的全局 `abundance` 标签，两者都未设置时为 Survey index。`catch` 标签只用于渔获量图。

The y axis shows survey indices, not fishery catch. `acl_theme_set(ylab = list(survey = "Survey index (per tow)"))` labels the single-model and the comparison survey plots together, with the prefix Log on the log scale. When `survey` is not set, a custom global `abundance` label is used; when neither is set, the label is Survey index. The `catch` label is used only by the catch plots.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_CatL(b, facet_by = "length", exp_transform = FALSE,
  point_size = 1, line_size = 0.6,
  ylab = "Log survey index")
```

![示例图 / Example figure: `plot_CatL(b, facet_by = "year", line_size1 = 0.6, line_size2 = 0.4, ylab = "Log survey index")`](figures/ytf/CatL_year_FALSE.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_CatL)。

<a id="plot_compare_annual_F"></a>
## `plot_compare_annual_F()`

已弃用，改用 plot_compare_F_ts() / Deprecated, use plot_compare_F_ts()

```r
plot_compare_annual_F (...)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `...` | 可选 / optional | 传给 `plot_compare_F_ts()` 的参数。 | Arguments passed to `plot_compare_F_ts()`. |

**返回 / Returns:** 与 `plot_compare_F_ts()` 相同的 ggplot 对象。

The ggplot object of `plot_compare_F_ts()`.

`plot_compare_F_ts()` 的旧名，已弃用。函数按模型时间步汇总 F，不把季度值年化，新名称 `plot_compare_F_ts()` 说明了这一点。调用旧名每个会话警告一次，以后的版本将删除旧名。

Deprecated former name of `plot_compare_F_ts()`. The function summarizes F per model time step and does not annualize quarterly values, as the name `plot_compare_F_ts()` says. The former name warns once per session and will be removed in a later release.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_compare_F_ts(a, b, method = "apical")
```

<a id="plot_compare_CatL"></a>
## `plot_compare_CatL()`

比较两个拟合的各体长组调查丰度指数 / Compare the fitted survey indices at length of two fits

```r
plot_compare_CatL (model1, model2, data.CatL, years = NULL, model1_name = NULL, model2_name = NULL, 
    colors = NULL, linetypes = NULL, line_size = NULL, facet_ncol = NULL, facet_scales = NULL, 
    obs_color = "grey40", obs_size = NULL, obs_alpha = 0.6, obs_shape = 16, legend_pos = NULL,
    ..., point_size = NULL, title = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model1` | `必填 / required` | 第一个拟合结果。 | The first fit. |
| `model2` | `必填 / required` | 第二个拟合结果。 | The second fit. |
| `data.CatL` | `必填 / required` | 两个拟合共同使用的调查指数表，首列为体长组，其后每个时间步一列调查指数。 | The survey index table used for both fits, with a length-bin column followed by one column of survey indices per time step. |
| `years` | `NULL` | 要显示的时间步（`data.CatL` 中的年份），例如 `years = c(2000, 2005, 2010, 2015)`；NULL（默认）显示全部时间步。数据中没有的年份给出警告后略去，全部没有时报错。数值与 `model1` 某个时间步之差不超过一个时间步的百分之一时视为该时间步，所以写成三位小数的月份时间（2000.083）也能对上。 | Numeric vector or NULL. Time steps to show, as years of `data.CatL`, for example `years = c(2000, 2005, 2010, 2015)`. NULL (default) shows every time step. Years that do not occur in the data are left out with a warning, and none occurring is an error. A value matches a time step of `model1` to within one hundredth of a time step, so monthly times written with three decimals (2000.083) match. |
| `model1_name` | `NULL` | 第一个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the first fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `model2_name` | `NULL` | 第二个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the second fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `colors` | `NULL` | 两种颜色，按模型名称命名或按模型顺序给出；NULL 使用全局 compare_colors 设置。少于两种颜色时给出警告并使用全局设置。 | Character vector of two colors, named by model or in model order. NULL uses the global compare_colors setting; fewer than two colors give a warning, and the global setting is used. |
| `linetypes` | `NULL` | 两种线型，规则与 `colors` 相同；NULL 使用全局 compare_linetypes 设置。 | Character vector of two line types, with the same rules as `colors`. NULL uses the global compare_linetypes setting. |
| `line_size` | `NULL` | 线宽；NULL 使用全局 compare_line_size 设置。 | Numeric or NULL. Line width. NULL uses the global compare_line_size setting. |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）使用全局 compare_facet_ncol 设置，其默认值按面板数选择列数。 | Integer or NULL. Number of columns of panels. NULL (default) uses the global compare_facet_ncol setting, which by default chooses it from the number of panels. |
| `facet_scales` | `NULL` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"；NULL（默认）使用全局 compare_facet_scales 设置（未修改时为 "free_y"）。不区分大小写。 | Character or NULL. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". NULL (default) uses the global compare_facet_scales setting ("free_y" unless changed). Letter case does not matter. |
| `obs_color` | `"grey40"` | 观测点的颜色；默认 "grey40"。 | Character. Color of the observed points. Default "grey40". |
| `obs_size` | `NULL` | 观测点大小的另一参数名；同时给出时 `point_size` 优先。 | Numeric or NULL. Another name for the size of the observed points; `point_size` takes priority when both are given. |
| `obs_alpha` | `0.6` | 观测点的透明度；默认 0.6。 | Numeric. Transparency of the observed points. Default 0.6. |
| `obs_shape` | `16` | 观测点的形状编号；默认 16。 | Integer. Shape of the observed points. Default 16. |
| `legend_pos` | `NULL` | 图例位置，可为 "bottom"、"top"、"left"、"right"、"none" 或 "inside"（放在面板区域内，默认在其中央，可用 `theme(legend.position.inside = )` 另定位置），不区分大小写。NULL 取 `acl_theme_set()` 的 compare_legend_pos（默认 "bottom"）。 | Character or NULL. Position of the legend: "bottom", "top", "left", "right", "none" or "inside" (in the panel area, at its center unless `theme(legend.position.inside = )` gives another place), in any letter case. NULL takes compare_legend_pos of `acl_theme_set()` (default "bottom"). |
| `...` | 可选 / optional | 旧参数名 linewidth（即 line_size）、ncol（即 facet_ncol）和 scales（即 facet_scales），仍可使用，但会给出警告。 | The former argument names linewidth (for line_size), ncol (for facet_ncol) and scales (for facet_scales), accepted with a warning. |
| `point_size` | `NULL` | 观测点的大小；NULL 时依次使用 `obs_size`、全局 compare_point_size 设置和全局 point_size 设置（默认 2.5）。 | Numeric or NULL. Size of the observed points. NULL uses `obs_size` when it is given, then the global compare_point_size setting, then the global point_size setting (default 2.5). |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |

**返回 / Returns:** ggplot 对象，可继续调整样式，或用 `acl_save_plot()` 保存。

A ggplot object, which can be styled further or saved with `acl_save_plot()`.

本图在调查指数的原尺度上比较调查观测和两个拟合的预测值 exp(Elog_index)，其中 Elog_index 是拟合的自然对数调查指数。预测值是中位数，没有做对数正态的均值校正。

The plot compares the survey observations with the predictions exp(Elog_index) of both fits on the original scale of the index, where Elog_index is the fitted natural-log survey index. The predictions are medians, without a lognormal correction to the mean.

零观测和缺失观测不画成点，与拟合时相同；预测曲线保留所选时间步的每个体长组，且须为有限值。拟合保存了观测时，其正观测值和缺失位置须与 `data.CatL` 一致。用 `save_assessment()` 保存但不含观测的拟合结果仍可绘图，但无法完整核对它与数据的对齐。纵轴使用全局 survey 标签，与 `plot_CatL()` 相同。

Zero and missing observations are left out of the observed points, as in fitting; the prediction curves keep every length bin of each selected time step and must be finite. When the fits store their observations, their positive observations and their pattern of missing data must match `data.CatL`. A fit saved with `save_assessment()` but without stored observations can be plotted, but its alignment with the data cannot be checked in full. The y axis uses the global survey label, as in `plot_CatL()`.

同一模型的两个拟合有不同的默认名称，例如 `ACL (group_year)` 和 `ACL (year)`；用 `model1_name` 和 `model2_name` 可另取名称，两者须不同。匹配观测与预测之前，函数用 `data.CatL` 核对两个拟合的时间和体长元数据，不一致时报错。图上的比较不说明两个拟合的似然或生物学假设可以相互比较。

Two fits of the same model get distinct default names, such as `ACL (group_year)` and `ACL (year)`; `model1_name` and `model2_name` set other names, which must differ. Before matching observations to predictions, the function checks the time and length metadata of both fits against `data.CatL` and stops when they differ. A visual comparison does not show that the likelihoods or the biological assumptions of the two fits are comparable.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_compare_CatL(a, b, dat, years = c(2000, 2005, 2010, 2015))
```

![示例图 / Example figure: `plot_compare_CatL(a, b, dat, years = c(2000, 2005, 2010, 2015))`](figures/ytf/compare_CatL.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_compare_CatL)。

<a id="plot_compare_F"></a>
## `plot_compare_F()`

比较两个拟合的捕捞死亡系数热图 / Compare the fishing mortality heat maps of two fits

ACL 热图按拟合使用的年龄标示各行，季度数据显示小数年龄。最大的年龄组是附加年龄组（plus group），用加号标出，例如 "Age 15+"。没有年龄坐标的拟合结果，行标签为 "Age bin 1" 这样的年龄组序号。ALSCL 的各行对应拟合的体长组。每个面板按各自拟合的顺序排列其行，最小的年龄或最短的体长组在最上方，两个 ALSCL 拟合的体长组不同时也是如此；面板共用纵轴时（compare_facet_scales 设置为 "fixed" 或 "free_x"），同一类的行按年龄或体长组中点排序。第一个体长组没有下限，最后一个体长组没有上限，标签给出它们与相邻体长组的边界，例如 "<17.5"。ACL 拟合与 ALSCL 拟合的行不同，两张热图不能逐行比较；要在相同年龄上汇总两个拟合，使用 `plot_compare_F_ts(basis = "age")`。

The ACL rows show fitted ages, including fractional ages for quarterly data. The oldest age class is a plus group and is marked with a plus sign, for example "Age 15+". For a fit without age coordinates, the rows are labelled with numbered age bins, such as "Age bin 1". ALSCL rows follow the fitted length bins. Each panel shows the rows of its own fit in the order of that fit, the youngest age or the shortest length bin at the top, also when two ALSCL fits have different length bins; when the panels share one y axis (the compare_facet_scales setting "fixed" or "free_x"), rows of one kind are ordered by age or length-bin midpoint. The first length bin has no lower bound and the last has no upper bound, and their labels give the border they share with the next bin, for example "<17.5". An ACL fit and an ALSCL fit have different rows, so their heatmaps cannot be compared row by row. For a summary of both fits over the same ages, use `plot_compare_F_ts(basis = "age")`.

F 是每个时间步的捕捞死亡系数，因此 `plot_compare_F()` 和 `plot_compare_F_ts()` 都要求两个模型的时间步长相同。热图用虚线框标出预测的 F，对应图中数据的 `extrapolated = TRUE`。

Both `plot_compare_F()` and `plot_compare_F_ts()` require the same time step because F is a rate per time step. Dashed borders enclose predicted F in the heat map. These cells have `extrapolated = TRUE` in the plot data.

```r
plot_compare_F (model1, model2, model1_name = NULL, model2_name = NULL, palette = NULL, title = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model1` | `必填 / required` | 第一个拟合结果。 | The first fit. |
| `model2` | `必填 / required` | 第二个拟合结果。 | The second fit. |
| `model1_name` | `NULL` | 第一个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the first fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `model2_name` | `NULL` | 第二个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the second fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `palette` | `NULL` | 热图的填充色。NULL 使用全局 low_col 和 high_col 设置（默认样式下从白色到深蓝）；调色板名（"default"、"npg"、"aaas"、"nejm"、"lancet" 或 "jama"）给出渐变到该调色板主色的颜色。viridis 选项名 "magma"、"inferno"、"plasma"、"viridis"、"cividis"、"rocket"、"mako" 或 "turbo"（或依次对应的字母 "A" 到 "H"）给出相应的 viridis 渐变。名称可用唯一的缩写，例如用 "lan" 表示 "lancet"；"A" 到 "H" 的单个字母是 viridis 选项，所以 "d" 表示 "D"，而不是 "default"。其他值会报错。不区分大小写。 | Character or NULL. Fill colors of the heat maps. NULL uses the global low_col and high_col settings (white to dark blue under the default style). A palette name ("default", "npg", "aaas", "nejm", "lancet" or "jama") gives a gradient to the primary color of that palette. The name of a viridis option, "magma", "inferno", "plasma", "viridis", "cividis", "rocket", "mako" or "turbo" (or a letter from "A" to "H", in this order), gives that viridis color map. A unique abbreviation is accepted, such as "lan" for "lancet"; a single letter from "A" to "H" is a viridis option, so "d" is "D", not "default". Any other value is an error. Letter case does not matter. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |

**返回 / Returns:** ggplot 对象，可继续调整样式，或用 `acl_save_plot()` 保存。

A ggplot object, which can be styled further or saved with `acl_save_plot()`.

同一模型的两个拟合有不同的默认名称，例如 `ACL (group_year)` 和 `ACL (year)`；用 `model1_name` 和 `model2_name` 可另取名称，两者须不同。每个拟合保留自己的时间步，两个拟合可以覆盖不同的年份。图上的比较不说明两个拟合的似然或生物学假设可以相互比较。

Two fits of the same model get distinct default names, such as `ACL (group_year)` and `ACL (year)`; `model1_name` and `model2_name` set other names, which must differ. Each fit keeps its own time steps, so the two fits can cover different years. A visual comparison does not show that the likelihoods or the biological assumptions of the two fits are comparable.

比较捕捞死亡系数前，函数会检查两个模型的输出维度。若有非有限值，请按报错提示核对模型、组别和时间步。

Before comparing fishing mortality, the function checks the dimensions and rejects nonfinite values in either fit. Check the model, group and time step named in the error.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_compare_F(a, b)
```

![示例图 / Example figure: `plot_compare_F(a, b)`](figures/ytf/compare_F.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_compare_F)。

<a id="plot_compare_F_ts"></a>
## `plot_compare_F_ts()`

比较两个拟合各时间步的捕捞死亡系数 / Compare fishing mortality by time step between two fits

默认（`basis = "native"`）ACL 按年龄组、ALSCL 按体长组汇总 F。各年龄组的 F 综合了各体长的存活，因此即使是同一种群，年龄组最大值与体长组最大值也未必相同；这时应读两条线的时间变化，不要比较水平。`basis = "age"` 对两个拟合都使用各年龄组的 F，只汇总两者共有的拟合年龄和时间步。F 是每个时间步的瞬时率，每季度的瞬时率和每年的瞬时率不能共用一个纵轴，所以无论 `basis` 取哪个值，两个拟合的时间步长不同时函数都会停止，此时可用 `plot_fishing_mortality()` 分别绘制每个拟合。`model2` 的时间与 `model1` 某个时间步之差不超过一个时间步的百分之一时视为该时间步。纵轴标签注明捕捞死亡系数的时间基准，图注说明每个汇总量覆盖的组别。最后一个时间步以及从最后一个有调查观测的时间步起的各时间步，F 都没有调查观测提供信息，是预测值（见 `extract_estimates()`）。两个模型已用线型区分，所以这些时间步画成点线和空心点，图注也说明这一点。比较时应同时报告组别和汇总方法。

By default (`basis = "native"`) ACL summarizes F across age groups and ALSCL across length bins. An age-group maximum need not equal a length-bin maximum, even for the same population, because age-specific F combines survival across lengths. Read the time pattern of such a pair, not the difference in level. `basis = "age"` uses F at age for both fits and summarizes only the fitted ages and time steps present in both. F is a rate per time step, so a rate per quarter and a rate per year cannot share one axis: with either basis the function stops when the two fits have different time steps, and each fit can be drawn with `plot_fishing_mortality()`. A time of `model2` that matches a time step of `model1` to within one hundredth of a time step counts as that time step. The y-axis label gives the time basis of the fishing mortality rate and the caption states the groups that each summary covers. Report the grouping and summary method with the comparison. No survey observation informs F in the last time step, nor in any time step from the last one with a survey observation on, so F in these time steps is a prediction (see `extract_estimates()`). They are drawn as dotted lines with open points, because the two models already differ by line type, and the caption says so.

```r
plot_compare_F_ts (model1, model2, model1_name = NULL, model2_name = NULL, method = c("apical", 
    "mean"), colors = NULL, linetypes = NULL, line_size = NULL, ..., point_size = NULL, 
    basis = c("native", "age"), title = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model1` | `必填 / required` | 第一个拟合结果。 | The first fit. |
| `model2` | `必填 / required` | 第二个拟合结果。 | The second fit. |
| `model1_name` | `NULL` | 第一个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the first fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `model2_name` | `NULL` | 第二个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the second fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `method` | `c("apical", "mean")` | 每个时间步内各组 F 的汇总方法，"apical" 取各组的最大值（按年龄组汇总时即 apical F），"mean" 取不加权的算术均值；速率不做年化。ACL 按年龄组、ALSCL 按体长组汇总，两种汇总量都取决于组别。不区分大小写。 | Character. Summary over groups within each time step, "apical" for the maximum F over the groups (apical F when the groups are age classes) and "mean" for the unweighted arithmetic mean. Rates are not annualized. ACL uses age classes and ALSCL length bins, and both summaries depend on that grouping. Letter case does not matter. |
| `colors` | `NULL` | 两种颜色，按模型名称命名或按模型顺序给出；NULL 使用全局 compare_colors 设置。少于两种颜色时给出警告并使用全局设置。 | Character vector of two colors, named by model or in model order. NULL uses the global compare_colors setting; fewer than two colors give a warning, and the global setting is used. |
| `linetypes` | `NULL` | 两种线型，规则与 `colors` 相同；NULL 使用全局 compare_linetypes 设置。 | Character vector of two line types, with the same rules as `colors`. NULL uses the global compare_linetypes setting. |
| `line_size` | `NULL` | 线宽；NULL 使用全局 compare_line_size 设置。 | Numeric or NULL. Line width. NULL uses the global compare_line_size setting. |
| `...` | 可选 / optional | 旧参数名 linewidth（即 line_size），仍可使用，但会给出警告。 | The former argument name linewidth (for line_size), accepted with a warning. |
| `point_size` | `NULL` | 点的大小；NULL 使用全局 compare_point_size 设置，它为 NULL 时使用 point_size（默认 2.5）。 | Numeric or NULL. Point size. NULL uses the global compare_point_size setting, or point_size (default 2.5) when that is NULL. |
| `basis` | `c("native", "age")` | 汇总 F 时所用的组别。"native"（默认）使用各模型估计的 F 矩阵，ACL 为各年龄组的 F，ALSCL 为各体长组的 F。"age" 对两个拟合都使用各年龄组的 F（ACL 的 `report$F` 和 ALSCL 推算的 `report$FA`），只汇总两者共有的拟合年龄和时间步。ALSCL 的各年龄组 F 是按年龄汇总存活得到的量，不是模型实际施加的 F（各体长组的 F）；M 随体长变化时，它可以低于该年龄组所有体长的 F，甚至为负（见 `extract_estimates()`）。函数为 ALSCL 补算附加年龄组（plus group）和最后一个时间步的各年龄组 F。M 为常数时，函数使用按体长和年龄划分的尾数（`report$NLA`）和各体长组的总死亡系数（`report$ZL`）补算各年龄组的 F。报告含有 `report$M_LAY` 时，使用 `report$NLA`、各体长组的捕捞死亡系数（`report$FL`）和按体长、年龄及时间步给出的自然死亡系数（`report$M_LAY`）。若缺少所需数据，两个拟合均排除附加年龄组和最后一个时间步。不区分大小写。 | Character. The groups over which F is summarized. "native" (default) uses the F matrix that each model estimates, F at age for ACL and F at length for ALSCL. "age" uses F at age for both fits (`report$F` for ACL and the derived `report$FA` for ALSCL) and summarizes only the fitted ages and the time steps present in both fits. ALSCL F at age is a summary of survival by age, not the F that the model applies (F at length); when M varies with length it can be lower than F at every length of the age class and can be negative (see `extract_estimates()`). For ALSCL the function fills in the plus group and last time step. For constant M, the function completes F at age using numbers at length and age (`report$NLA`) and total mortality at length (`report$ZL`). If `report$M_LAY` is present, it uses `report$NLA`, fishing mortality at length (`report$FL`) and natural mortality by length, age and time step (`report$M_LAY`). Without the required inputs, it excludes the plus group and last time step from both series. Letter case does not matter. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |

**返回 / Returns:** ggplot 对象，可继续调整样式，或用 `acl_save_plot()` 保存。

A ggplot object, which can be styled further or saved with `acl_save_plot()`.

同一模型的两个拟合有不同的默认名称，例如 `ACL (group_year)` 和 `ACL (year)`；用 `model1_name` 和 `model2_name` 可另取名称，两者须不同。每个拟合保留自己的时间步，两个拟合可以覆盖不同的年份。图上的比较不说明两个拟合的似然或生物学假设可以相互比较。

Two fits of the same model get distinct default names, such as `ACL (group_year)` and `ACL (year)`; `model1_name` and `model2_name` set other names, which must differ. Each fit keeps its own time steps, so the two fits can cover different years. A visual comparison does not show that the likelihoods or the biological assumptions of the two fits are comparable.

比较捕捞死亡系数前，函数会检查两个模型的输出维度。若有非有限值，请按报错提示核对模型、组别和时间步。

Before comparing fishing mortality, the function checks the dimensions and rejects nonfinite values in either fit. Check the model, group and time step named in the error.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_compare_F_ts(a, b, method = "apical",
  title = "Maximum fishing mortality rate by time step")
```

![示例图 / Example figure: `plot_compare_F_ts(a, b, method = "apical", title = "Maximum fishing mortality rate by time step")`](figures/ytf/compare_F_apical.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_compare_F_ts)。

<a id="plot_compare_growth"></a>
## `plot_compare_growth()`

比较两个拟合的各年龄组平均体长 / Compare mean length at age between two fits

左图比较两次拟合的各年龄平均体长，两者按同一口径计算（`length_at_age()`）并取各时间步的均值。ACL 的值来自年龄-体长转换矩阵，ALSCL 的值来自拟合得到的按体长和年龄划分的尾数。右图是同一口径、同样时间步的给定年龄的体长分布热图，单元位于 `model$age` 中的年龄上，并从体长组的下界画到上界（`model$len_border`），所以宽度不等的体长组之间没有空隙也不重叠。第一个体长组没有下限，最后一个体长组没有上限，各自在中点外侧画出与内侧相同的宽度。没有边界的拟合取 `model$len_mid` 中相邻中点的中间值作边界。ACL 在种群口径下的热图就是其年龄-体长转换矩阵（`report$pla`）。ALSCL 的热图是拟合尾数中各年龄组在各体长组的比例；`report$pla` 在 ALSCL 中是补充个体（原始结构下还有第一个时间步各年龄）的体长分布，用 `plot_pla()` 查看。

The left panel compares mean length at age of the two fits, calculated on the same basis for both (`length_at_age()`) and averaged over the time steps. For ACL it comes from the age-length transition matrix, for ALSCL from the fitted numbers at length and age. The right panel shows heatmaps of the probability of length given age on the same basis and for the same time steps, with cells at the ages in `model$age` that span the length bins from border to border (`model$len_border`), so that bins of unequal width meet without gaps or overlaps. The first bin has no lower bound and the last has no upper bound; each is drawn as wide on the outer side of its midpoint as on the inner side. A fit without borders takes the points halfway between the midpoints in `model$len_mid`. For an ACL fit on the population basis, the heatmap is its age-length transition matrix (`report$pla`). For an ALSCL fit it is the proportion of each age class in each length bin from the fitted numbers; `report$pla` of an ALSCL fit is the length distribution of recruits (and, with the original structure, of every age class in the first time step) and is shown by `plot_pla()`.

左图不画由两个模型的生长参数计算的曲线，副标题也不列出它们的 `Linf` 和 `k`，因为这些参数在两个模型中含义不同。在 ACL 中它们是各年龄平均体长曲线的参数，在 ALSCL 中它们决定各体长组的生长增量和补充个体的平均体长。副标题给出口径和求均值的时间步。两个面板都需要每次拟合的年龄、体长组中点和时间步，ALSCL 还需要各时间步按体长和年龄划分的尾数；缺少这些信息的结果会报错。

The left panel draws no curves computed from the growth parameters of the two models, and the subtitle does not list their `Linf` and `k`, because these parameters mean different things in the two models. In ACL they are the parameters of a curve of mean length at age; in ALSCL they set the growth increment at length and the mean length of recruits. The subtitle states the basis and the time steps of the mean. Both panels need the ages, the length-bin midpoints and the time steps of each fit, and an ALSCL fit needs its numbers at length and age in each time step; a result without them is an error.

`observed` 给出年龄鉴定得到的各年龄平均体长，画成点，可带标准差或区间；与调查中采集的鉴定资料比较时用 `basis = "survey"`。`ref_data` 给出个体的年龄和体长，由 `nls()` 拟合一条 VB 参考曲线，副标题给出该曲线的 `Linf` 和 `k`。

`observed` supplies mean length at age from age readings, drawn as points with an optional standard deviation or interval; use `basis = "survey"` for readings of fish caught in the survey. `ref_data` takes individual ages and lengths, to which `nls()` fits a VB reference curve; the subtitle gives `Linf` and `k` of that curve.

拟合参考曲线至少需要三个不同年龄的完整年龄和体长观测对。曲线从拟合的 `t0` 和 `age_range` 下限两者中较大的值开始绘制，止于 `age_range` 的上限。默认上下限取自两次模型拟合的全部年龄组。如果默认初值导致拟合失败，函数会根据观测年龄和体长重新选择初值，再拟合一次参考曲线。如果曲线仍然拟合失败，请核对 `ref_data` 中 `Age` 和 `Length` 的单位是否与模型拟合所用单位一致。要更换初值，可参照示例，通过 `nls_start` 传入命名列表或命名数值向量。如果上限小于或等于拟合的 `t0`，可扩大 `age_range` 以包含更大的年龄。省略参考曲线时，图中仍可显示模型估计和观测点。

Fitting the reference curve requires complete age and length pairs at three or more distinct ages. The curve starts at the greater of the fitted `t0` and the lower limit of `age_range`, and ends at its upper limit. By default, these limits span the age classes of both fits. If the default starting values fail, the function uses the observed ages and lengths to choose new starting values and retries the reference fit once. If the curve cannot be fitted, check that `Age` and `Length` in `ref_data` use the same units as the fits. To try other starting values, give `nls_start` a named list or numeric vector, as in the example. If the upper limit is at or below the fitted `t0`, extend `age_range` to include older ages. The model estimates and observed points can still be plotted when the reference curve is omitted.

省略 `age_range` 时画两次拟合的全部年龄组。显式范围须为两个有限且递增的年龄，选取其中的年龄组；每次拟合至少要有一个年龄组落在范围内。

Omit `age_range` to draw all age classes of both fits. An explicit range must contain two finite increasing ages and selects the age classes within it; each fit needs at least one age class in the range.

每个面板的年龄轴标出该面板所画的第一个和最后一个年龄，两次拟合的年龄组不同或 `ref_data`、`observed` 的点超出拟合年龄时也是如此；两次拟合在该面板所画的每个年龄组处都有刻度线。某次拟合的最大年龄组是其附加年龄组（plus group），标签带加号，例如 "15+"，除非另一次拟合也有这个年龄组和更大的年龄组。

The age axis of each panel labels the first and the last age that the panel draws, also when the two fits have different age classes or the points of `ref_data` or `observed` lie beyond the fitted ages, and has a tick at every age class of the two fits that it draws. The oldest age class of a fit is its plus group, and its label has a plus sign, for example "15+", unless the other fit also has that age class and older ones.

提供 `ref_data` 时，`ref_name` 须为非空字符串，且与两个模型的名称都不同；名称重复时，函数在拟合参考曲线之前报错。

When supplying `ref_data`, use a nonempty `ref_name` that differs from both model names; a repeated name is an error before the reference curve is fitted.

```r
plot_compare_growth (model1, model2, age_range = NULL, model1_name = NULL, model2_name = NULL,
    colors = NULL, linetypes = NULL, line_size = NULL, ref_data = NULL,
    ref_name = "Von Bertalanffy curve from age readings", ref_color = "grey30",
    ref_linetype = "dotdash", show_points = TRUE, point_size = NULL, point_alpha = 0.4,
    nls_start = NULL, ..., observed = NULL, basis = c("population", "survey"), years = NULL,
    observed_name = "Age readings", title = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model1` | `必填 / required` | 第一个拟合结果。 | The first fit. |
| `model2` | `必填 / required` | 第二个拟合结果。 | The second fit. |
| `age_range` | `NULL` | NULL 画两次拟合的全部年龄组；给出时须为两个有限且递增的年龄，选取其中的年龄组。 | Numeric or NULL. NULL draws all age classes of both fits; an explicit pair of finite increasing ages selects the age classes within it. |
| `model1_name` | `NULL` | 第一个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the first fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `model2_name` | `NULL` | 第二个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the second fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `colors` | `NULL` | 两种颜色，按模型名称命名或按模型顺序给出；NULL 使用全局 compare_colors 设置。少于两种颜色时给出警告并使用全局设置。 | Character vector of two colors, named by model or in model order. NULL uses the global compare_colors setting; fewer than two colors give a warning, and the global setting is used. |
| `linetypes` | `NULL` | 两种线型，规则与 `colors` 相同；NULL 使用全局 compare_linetypes 设置。 | Character vector of two line types, with the same rules as `colors`. NULL uses the global compare_linetypes setting. |
| `line_size` | `NULL` | 线宽；NULL 使用全局 compare_line_size 设置。 | Numeric or NULL. Line width. NULL uses the global compare_line_size setting. |
| `ref_data` | `NULL` | 可选数据框。每行给出一尾鱼的年龄（`Age`）和体长（`Length`），两列均为数值，单位与拟合所用单位一致。函数略去缺少任一观测值的行，用完整的观测对拟合 von Bertalanffy 参考曲线。 | Optional data frame with one fish per row. Supply numeric age (`Age`) and length (`Length`) in the units of the fits. Rows with either measurement missing are omitted before fitting the von Bertalanffy reference curve. |
| `ref_name` | `"Von Bertalanffy curve from age readings"` | 参考曲线的名称；给出 `ref_data` 时须非空，且与两个模型的名称都不同。 | Character. Name of the reference curve; with `ref_data` it must be nonempty and differ from both model names. |
| `ref_color` | `"grey30"` | 参考曲线及其数据点的颜色，也是 `observed` 的点的颜色。 | Character. Color for the reference curve and its points, and for the points of `observed`. Default "grey30". |
| `ref_linetype` | `"dotdash"` | 参考曲线的线型；默认 "dotdash"。 | Character. Line type of the reference curve. Default "dotdash". |
| `show_points` | `TRUE` | 是否画出 `ref_data` 的数据点；默认 TRUE。 | Logical. Draw the data points of `ref_data`. Default TRUE. |
| `point_size` | `NULL` | 点的大小；NULL 使用全局 compare_point_size 设置，它为 NULL 时使用 point_size（默认 2.5）。 | Numeric or NULL. Point size. NULL uses the global compare_point_size setting, or point_size (default 2.5) when that is NULL. |
| `point_alpha` | `0.4` | `ref_data` 数据点的透明度，0 到 1；默认 0.4。 | Numeric. Transparency of the data points of `ref_data`, from 0 to 1. Default 0.4. |
| `nls_start` | `NULL` | 参考曲线的初值。默认渐近体长为观测最大体长的 1.1 倍，`k = 0.3`，`t0 = 0`。也可用列表或数值向量给出分别名为 `Linf`、`k` 和 `t0` 的三个有限数，顺序不限。 | Starting values for the reference curve. The defaults are 1.1 times the largest observed length for `Linf`, 0.3 for `k` and 0 for `t0`. A list or numeric vector may supply three finite values named `Linf`, `k` and `t0` in any order. |
| `...` | 可选 / optional | 旧参数名 linewidth（即 line_size），仍可使用，但会给出警告。 | The former argument name linewidth (for line_size), accepted with a warning. |
| `observed` | `NULL` | NULL，或年龄鉴定得到的各年龄平均体长数据框，画成左图中的点。数据框须有 `age`（龄）和 `mean_length` 列，可另有 `sd_length`（或 `sd`）列，画成均值上下各一个标准差的线段，或 `lower` 和 `upper` 列，画成区间线段，以及 `year` 列（时间步）。每行画一个点。给出 `years` 时只画这些时间步的行，没有时间步的行总是画出。 | NULL or a data frame of observed mean length at age from age readings, drawn as points in the left panel. It needs the columns `age` (years) and `mean_length`, and may have `sd_length` (or `sd`), drawn as bars of one standard deviation on each side of the mean, or `lower` and `upper`, drawn as the bars of an interval, and `year` (the time step). Every row is drawn as one point. With `years`, only the rows of those time steps are drawn; rows without a time step are always drawn. |
| `basis` | `c("population", "survey")` | `"population"`（默认）给出种群中的各年龄平均体长和给定年龄的体长分布；`"survey"` 给出调查渔获中的值，即各体长组的尾数先乘以拟合所用的各体长组调查可捕系数。与调查中采集的年龄鉴定资料比较时用 `"survey"`。不区分大小写。 | Character. `"population"` (default) gives mean length at age and the length distribution at age in the population; `"survey"` gives them in the survey catch, with numbers at length multiplied by the survey catchability at length used in each fit. Use `"survey"` to compare with age readings of fish caught in the survey. Letter case does not matter. |
| `years` | `NULL` | NULL（每次拟合的全部时间步），或求均值的时间步，须为两次拟合共有的时间步。`observed` 中一行的 `year` 与其中某个时间步之差不超过两个拟合中较短时间步的百分之一时，视为该时间步。 | NULL (all time steps of each fit) or the time steps over which the values are averaged, which must be time steps of both fits. The `year` of a row of `observed` matches one of them to within one hundredth of the shorter time step of the two fits. |
| `observed_name` | `"Age readings"` | `observed` 的点在图例中的名称，须与两个模型的名称和 `ref_name` 都不同；默认 "Age readings"。 | Character. Name of the points of `observed` in the legend, distinct from both model names and from `ref_name`. Default "Age readings". |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |

**返回 / Returns:** 含两个面板的 patchwork 组合图对象，可直接显示或用 `acl_save_plot()` 保存。

A patchwork object with the two panels, which can be displayed or saved with `acl_save_plot()`.

同一模型的两个拟合有不同的默认名称，例如 `ACL (group_year)` 和 `ACL (year)`；用 `model1_name` 和 `model2_name` 可另取名称，两者须不同。图上的比较不说明两个拟合的似然或生物学假设可以相互比较。

Two fits of the same model get distinct default names, such as `ACL (group_year)` and `ACL (year)`; `model1_name` and `model2_name` set other names, which must differ. A visual comparison does not show that the likelihoods or the biological assumptions of the two fits are comparable.

**示例 / Example:**

```r
# 本例生成参考数据；a 和 b 来自准备代码 / Generate reference data here; a and b come from the setup
set.seed(42)
ref <- data.frame(Age = rep(1:15, each = 5))
ref$Length <- VB_func(60, 0.2, 1/60, ref$Age) + stats::rnorm(nrow(ref), sd = 2)
plot_compare_growth(a, b, age_range = c(1, 15), ref_data = ref,
    ref_name = "Simulated age readings", nls_start = list(Linf = 60, k = 0.2, t0 = 1/60))
```

![示例图 / Example figure: `plot_compare_growth(a, b, age_range = c(1, 15), ref_data = ref, ref_name = "Simulated age readings", nls_start = list(Linf = 60, k = 0.2, t0 = 1/60))`](figures/ytf/compare_growth.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_compare_growth)。

这里的参考点是本例生成的模拟年龄-体长数据，用于演示参考曲线的拟合；实际使用时换成独立采集的年龄-体长观测。

The reference points are age-length data simulated in this example to show the reference curve; replace them with independently collected age-length observations.

<a id="plot_compare_metrics"></a>
## `plot_compare_metrics()`

比较两个拟合的拟合指标 / Compare the fit statistics of two fits

```r
plot_compare_metrics (model1, model2, data.CatL, model1_name = NULL, model2_name = NULL, colors = NULL, 
    metrics = NULL, facet_ncol = NULL, legend_pos = NULL, label_size = 3.2, bar_width = 0.6, 
    bar_alpha = 0.85, ..., title = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model1` | `必填 / required` | 第一个拟合结果。 | The first fit. |
| `model2` | `必填 / required` | 第二个拟合结果。 | The second fit. |
| `data.CatL` | `必填 / required` | 两个拟合共同使用的调查指数表，首列为体长组，其后每个时间步一列调查丰度指数。 | The survey index table used for both fits, with a length-bin column followed by one column of survey indices per time step. |
| `model1_name` | `NULL` | 第一个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the first fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `model2_name` | `NULL` | 第二个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the second fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `colors` | `NULL` | 两种颜色，按模型名称命名或按模型顺序给出；NULL 使用全局 compare_colors 设置。少于两种颜色时给出警告并使用全局设置。 | Character vector of two colors, named by model or in model order. NULL uses the global compare_colors setting; fewer than two colors give a warning, and the global setting is used. |
| `metrics` | `NULL` | 要显示的面板，可选 "error"（均方根误差 RMSE 和平均绝对误差 MAE）、"R2"（决定系数）、"MAPE"（平均绝对百分比误差）、"IC"（AIC、BIC 和负对数似然）和 "npar"（估计参数个数）；NULL（默认）显示全部五个面板，例如 `metrics = c("error", "R2", "IC")`。不区分大小写。 | Character vector or NULL. Panels to show, from "error" (root mean squared error, RMSE, and mean absolute error, MAE), "R2" (coefficient of determination), "MAPE" (mean absolute percentage error), "IC" (Akaike and Bayesian information criteria, AIC and BIC, and the negative log-likelihood) and "npar" (number of estimated parameters). NULL (default) shows all five panels; for example `metrics = c("error", "R2", "IC")`. Letter case does not matter. |
| `facet_ncol` | `NULL` | 面板的列数；NULL 按面板数选择，图例放在空出的格子里。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, and the legend fills an empty cell. |
| `legend_pos` | `NULL` | 各面板共用的图例的位置，可为 "bottom"（最后一行有空出的格子时放在其中，否则放在面板下方）、"top"、"left"、"right" 或 "none"，不区分大小写。"inside"（`acl_theme_set()` 的 compare_legend_pos 也接受这个值）使图例的位置与 "bottom" 相同，因为多个面板共用的图例不能放在其中一个面板内。NULL 取 `acl_theme_set()` 的 compare_legend_pos（默认 "bottom"）。 | Character or NULL. Position of the legend that the panels share: "bottom" (in the empty cell of the last row when there is one, otherwise below the panels), "top", "left", "right" or "none", in any letter case. "inside", which compare_legend_pos of `acl_theme_set()` also takes, places the legend as "bottom" does, because a legend that several panels share cannot be placed inside one of them. NULL takes compare_legend_pos of `acl_theme_set()` (default "bottom"). |
| `label_size` | `3.2` | 柱端数值的字号，单位为 mm（ggplot2 的文字大小）；小于 8 pt（约 2.8 mm）时取 8 pt。默认 3.2。 | Numeric. Size of the values printed beyond the ends of the bars, in mm as for ggplot2 text; a size below 8 pt (about 2.8 mm) is raised to 8 pt. Default 3.2. |
| `bar_width` | `0.6` | 一个指标的一对柱在该行中所占的高度比例；默认 0.6。 | Numeric. Height of the pair of bars of one statistic, as a share of its row. Default 0.6. |
| `bar_alpha` | `0.85` | 柱的透明度；默认 0.85。 | Numeric. Transparency of the bars. Default 0.85. |
| `...` | 可选 / optional | 旧参数名 ncol（即 facet_ncol），仍可使用，但会给出警告。 | The former argument name ncol (for facet_ncol), accepted with a warning. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |

**返回 / Returns:** 每组指标一个面板的 patchwork 组合图对象，可直接显示或用 `acl_save_plot()` 保存。

A patchwork object with one panel per group of statistics, which can be displayed or saved with `acl_save_plot()`.

每个面板中每个指标一行水平柱，第一个拟合在上、第二个在下，每个数值以三位有效数字写在柱端外侧。R² 的坐标轴从 0（R² 为负时从 0 以下）到 1，并留出写数值的空间，1 以上不标刻度。常数观测的 R² 等无定义的指标不画柱，在该行起点写 "NA"。`title` 是整幅图的标题；去掉它时各面板的标题保留，因为它们标明面板内容。

Each panel has one row of horizontal bars per statistic, the first fit above the second, and prints each value with three significant digits just beyond the end of its bar. The R-squared axis runs from 0 (or from below 0 for a negative R-squared) to 1, with room for the values, and has no tick label above 1. An undefined statistic, such as R-squared for constant observations, has no bar, and "NA" is printed at the start of its row. `title` is the title of the whole figure; the panel titles stay when it is removed, because they name the panels.

同一模型的两个拟合有不同的默认名称，例如 `ACL (group_year)` 和 `ACL (year)`；用 `model1_name` 和 `model2_name` 可另取名称，两者须不同。匹配观测与预测之前，函数用 `data.CatL` 核对两个拟合的时间和体长元数据，不一致时报错。图上的比较不说明两个拟合的似然或生物学假设可以相互比较。

Two fits of the same model get distinct default names, such as `ACL (group_year)` and `ACL (year)`; `model1_name` and `model2_name` set other names, which must differ. Before matching observations to predictions, the function checks the time and length metadata of both fits against `data.CatL` and stops when they differ. A visual comparison does not show that the likelihoods or the biological assumptions of the two fits are comparable.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_compare_metrics(a, b, dat)
```

![示例图 / Example figure: `plot_compare_metrics(a, b, dat)`](figures/ytf/compare_metrics.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_compare_metrics)。

<a id="plot_compare_residuals"></a>
## `plot_compare_residuals()`

比较两个拟合的残差诊断 / Compare the residual diagnostics of two fits

平均残差面板的横轴覆盖拟合的全部时间步，包括全部缺测的第一个或最后一个时间步；这些时间步在横轴上留有位置，但没有残差点或误差线。

The axis of the mean-residual panel covers every fitted time step, including a first or last time step without observations; such a time step has its place on the axis but no residual point or error bar.

```r
plot_compare_residuals (model1, model2, data.CatL, model1_name = NULL, model2_name = NULL, colors = NULL, 
    linetypes = NULL, line_size = NULL, point_size = NULL, legend_pos = NULL, bins = 35, 
    qq_alpha = 0.6, errorbar_width = NULL, ..., title = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model1` | `必填 / required` | 第一个拟合结果。 | The first fit. |
| `model2` | `必填 / required` | 第二个拟合结果。 | The second fit. |
| `data.CatL` | `必填 / required` | 两个拟合共同使用的调查指数表，首列为体长组，其后每个时间步一列调查丰度指数。 | The survey index table used for both fits, with a length-bin column followed by one column of survey indices per time step. |
| `model1_name` | `NULL` | 第一个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the first fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `model2_name` | `NULL` | 第二个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the second fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `colors` | `NULL` | 两种颜色，按模型名称命名或按模型顺序给出；NULL 使用全局 compare_colors 设置。少于两种颜色时给出警告并使用全局设置。 | Character vector of two colors, named by model or in model order. NULL uses the global compare_colors setting; fewer than two colors give a warning, and the global setting is used. |
| `linetypes` | `NULL` | 两种线型，规则与 `colors` 相同；NULL 使用全局 compare_linetypes 设置。 | Character vector of two line types, with the same rules as `colors`. NULL uses the global compare_linetypes setting. |
| `line_size` | `NULL` | 线宽；NULL 使用全局 compare_line_size 设置。 | Numeric or NULL. Line width. NULL uses the global compare_line_size setting. |
| `point_size` | `NULL` | QQ 图和平均残差面板中点的大小；NULL 使用全局 compare_point_size 设置，它为 NULL 时使用 point_size（默认 2.5）。 | Numeric or NULL. Size of the points of the QQ plot and of the mean-residual panel. NULL uses the global compare_point_size setting, or point_size (default 2.5) when that is NULL. |
| `legend_pos` | `NULL` | 四个面板共用的图例的位置，可为 "bottom"、"top"、"left"、"right" 或 "none"，不区分大小写。"inside"（`acl_theme_set()` 的 compare_legend_pos 也接受这个值）把图例放在面板下方，与 "bottom" 相同，因为多个面板共用的图例不能放在其中一个面板内。NULL 取 `acl_theme_set()` 的 compare_legend_pos（默认 "bottom"）。 | Character or NULL. Position of the legend that the four panels share: "bottom", "top", "left", "right" or "none", in any letter case. "inside", which compare_legend_pos of `acl_theme_set()` also takes, places the legend below the panels, as "bottom" does, because a legend that several panels share cannot be placed inside one of them. NULL takes compare_legend_pos of `acl_theme_set()` (default "bottom"). |
| `bins` | `35` | 残差直方图的分箱数；默认 35。 | Integer. Number of bins of the residual histogram. Default 35. |
| `qq_alpha` | `0.6` | QQ 图中点的透明度；默认 0.6。 | Numeric. Transparency of the points of the QQ plot. Default 0.6. |
| `errorbar_width` | `NULL` | 各时间步残差标准差误差线的端帽宽度（年）；NULL（默认）取时间步的四分之一。 | Numeric or NULL. Cap width, in years, of the standard deviation bars of the mean residuals. NULL (default) uses a quarter of the time step. |
| `...` | 可选 / optional | 旧参数名 linewidth（即 line_size），仍可使用，但会给出警告。 | The former argument name linewidth (for line_size), accepted with a warning. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |

**返回 / Returns:** 含四个面板的 patchwork 组合图对象（对数残差的分布、正态 QQ 图、各时间步的平均对数残差、各体长组的绝对对数残差），可直接显示或用 `acl_save_plot()` 保存。

A patchwork object with four panels (the distribution of the log residuals, a normal QQ plot, the mean log residual by time step and the absolute log residual by length bin), which can be displayed or saved with `acl_save_plot()`.

这些是样本内残差。时间标签、体长标签、正观测值和缺失位置须与两个拟合一致；零观测和缺失观测与拟合时一样不计入。用 `save_assessment()` 保存但不含观测的拟合结果仍可绘图，但无法完整核对它与数据的对齐。`title` 是整幅图的标题；去掉它时各面板的标题保留，因为它们标明面板内容。

These are in-sample residuals. The time labels, length labels, positive observations and pattern of missing data must match both fits, and zero and missing observations are left out as in fitting. A fit saved with `save_assessment()` but without stored observations can be plotted, but its alignment with the data cannot be checked in full. `title` is the title of the whole figure; the panel titles stay when it is removed, because they name the panels.

同一模型的两个拟合有不同的默认名称，例如 `ACL (group_year)` 和 `ACL (year)`；用 `model1_name` 和 `model2_name` 可另取名称，两者须不同。匹配观测与预测之前，函数用 `data.CatL` 核对两个拟合的时间和体长元数据，不一致时报错。图上的比较不说明两个拟合的似然或生物学假设可以相互比较。

Two fits of the same model get distinct default names, such as `ACL (group_year)` and `ACL (year)`; `model1_name` and `model2_name` set other names, which must differ. Before matching observations to predictions, the function checks the time and length metadata of both fits against `data.CatL` and stops when they differ. A visual comparison does not show that the likelihoods or the biological assumptions of the two fits are comparable.

某个时间步全部缺测会断开平均残差线，孤立的有观测时间步仍显示为点。只有该时间步至少有两个观测体长组时才画标准差误差线；仅有一个观测时只画残差点。

A wholly unobserved time step breaks the mean-residual line. Isolated observed time steps remain visible as points. A standard deviation bar is drawn only when the time step has at least two observed length bins; a single observation is drawn as its residual point.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_compare_residuals(a, b, dat)
```

![示例图 / Example figure: `plot_compare_residuals(a, b, dat)`](figures/ytf/compare_residuals.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_compare_residuals)。

<a id="plot_compare_selectivity"></a>
## `plot_compare_selectivity()`

比较给定的各体长组调查可捕系数 / Compare supplied survey catchability at length

用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果无须重新拟合即可绘图。调查可捕系数由保存的 sel_L50 和 sel_L95 在拟合的体长组中点上重新计算；拟合直接给定各体长组的调查可捕系数时取自其 survey_q。survey_q 按体长和时间步给出时，每条不同的曲线各画一条线，并在图注中说明。各年龄组的调查选择性（survey_q_age）不显示。没有保存输入和设置的拟合使用其 TMB 对象数据中的可捕系数，有按体长和时间步给出的 `log_q_LY` 时取它，否则取 `log_q`，从 0 起的每个值都画出，包括大于 1 的值；缺少这些输入的已保存拟合结果须先用原始输入列表 `x` 重新保存。

A fit saved with `save_assessment()` and read with `read_assessment()` can be plotted without refitting. The survey catchability is calculated again from the stored sel_L50 and sel_L95 at the fitted length-bin midpoints, or taken from survey_q when the fit was given survey catchability at length directly. When survey_q was given by length and time step, one line is drawn for each distinct curve and a caption says so. The survey selectivity at age (survey_q_age) is not shown. A fit without its stored inputs and settings uses the catchability in the data of its live TMB object, `log_q_LY` by length and time step when present and `log_q` otherwise, and draws every value from zero up, including values above one; a saved fit without them must first be saved again with its original input list `x`.

```r
plot_compare_selectivity (model1, model2, model1_name = NULL, model2_name = NULL, colors = NULL, 
    linetypes = NULL, line_size = NULL, ..., point_size = NULL, title = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model1` | `必填 / required` | 第一个拟合结果。 | The first fit. |
| `model2` | `必填 / required` | 第二个拟合结果。 | The second fit. |
| `model1_name` | `NULL` | 第一个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the first fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `model2_name` | `NULL` | 第二个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the second fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `colors` | `NULL` | 两种颜色，按模型名称命名或按模型顺序给出；NULL 使用全局 compare_colors 设置。少于两种颜色时给出警告并使用全局设置。 | Character vector of two colors, named by model or in model order. NULL uses the global compare_colors setting; fewer than two colors give a warning, and the global setting is used. |
| `linetypes` | `NULL` | 两种线型，规则与 `colors` 相同；NULL 使用全局 compare_linetypes 设置。 | Character vector of two line types, with the same rules as `colors`. NULL uses the global compare_linetypes setting. |
| `line_size` | `NULL` | 线宽；NULL 使用全局 compare_line_size 设置。 | Numeric or NULL. Line width. NULL uses the global compare_line_size setting. |
| `...` | 可选 / optional | 旧参数名 linewidth（即 line_size），仍可使用，但会给出警告。 | The former argument name linewidth (for line_size), accepted with a warning. |
| `point_size` | `NULL` | 点的大小；NULL 使用全局 compare_point_size 设置，它为 NULL 时使用 point_size（默认 2.5）。 | Numeric or NULL. Point size. NULL uses the global compare_point_size setting, or point_size (default 2.5) when that is NULL. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |

**返回 / Returns:** ggplot 对象，可继续调整样式，或用 `acl_save_plot()` 保存。

A ggplot object, which can be styled further or saved with `acl_save_plot()`.

同一模型的两个拟合有不同的默认名称，例如 `ACL (group_year)` 和 `ACL (year)`；用 `model1_name` 和 `model2_name` 可另取名称，两者须不同。图上的比较不说明两个拟合的似然或生物学假设可以相互比较。

Two fits of the same model get distinct default names, such as `ACL (group_year)` and `ACL (year)`; `model1_name` and `model2_name` set other names, which must differ. A visual comparison does not show that the likelihoods or the biological assumptions of the two fits are comparable.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_compare_selectivity(a, b)
```

![示例图 / Example figure: `plot_compare_selectivity(a, b)`](figures/ytf/compare_selectivity.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_compare_selectivity)。

<a id="plot_compare_ts"></a>
## `plot_compare_ts()`

比较两个拟合的种群时间序列 / Compare the population time series of two fits

每个请求的量都须是与其拟合的时间元数据一致的有限序列，未知或不可用的量会报错。`se = TRUE` 时，两个拟合的每个请求的量都须有完整、有限的估计值和有限、非负的标准误；没有标准误时用 `se = FALSE`。

Every requested quantity must be a finite series that matches the time metadata of its fit; unknown or unavailable quantities are errors. With `se = TRUE`, both fits need complete, finite estimates and finite, nonnegative standard errors for every requested quantity; use `se = FALSE` when they are not available.

默认比较两个模型都报告且带标准误的 SSB、补充量、B、N 和 CN。CB 须明确请求，且两个拟合都须含有它；ACL 不报告 CB，两个模型都不报告 CB 的标准误。最后一个时间步的 F 没有调查观测提供信息，所以该时间步以及从最后一个有调查观测的时间步起每个时间步的渔获量（CN 和 CB）都是预测值（见 `extract_estimates()`）；最后一个有调查观测的时间步之后的 SSB、补充量、B 和 N 也是预测值。两个模型已用线型区分，所以这些时间步画成点线和空心点，并在图注中说明。`return_data = TRUE` 时数据在 extrapolated 列中标出这些时间步。所画数值全是预测值时，图例图标为点线和空心点。一个图例按参数顺序列出两个模型，`model1` 在前，并给出各自的颜色、线型和区间。`model2` 的时间与 `model1` 某个时间步之差不超过一个时间步的百分之一时，画在该时间步上。捕捞死亡系数用 `plot_compare_F_ts(a, b, method = "apical")` 或 `method = "mean"` 比较，它们在每个时间步取各组的最大值或不加权的均值，不合并时间步，也不给出汇总 F 的区间。

The default quantities are SSB, recruitment, B, N and CN, which both models report with standard errors. CB must be requested explicitly and be present in both fits; ACL does not report CB, and neither model reports its standard errors. No survey observation informs F in the last time step, so catch (CN and CB) in that time step, and in every time step from the last one with a survey observation on, is a prediction (see `extract_estimates()`), and so are SSB, recruitment, B and N after the last time step with a survey observation. These time steps are drawn as dotted lines with open points, because the two models already differ by line type, and a caption says so. With `return_data = TRUE` the data mark them in the column extrapolated. When every value drawn is a prediction, the legend keys are dotted lines with open points. One legend names the models in the order of the arguments, `model1` first, with the color, line type and interval of each. A time of `model2` that matches a time step of `model1` to within one hundredth of a time step is drawn at that time step. For fishing mortality use `plot_compare_F_ts(a, b, method = "apical")` or `method = "mean"`, which take the maximum or the unweighted mean over groups in each time step, do not combine time steps and draw no interval for the summary.

一个拟合在某面板中只有一个估计值时画成点，`se = TRUE` 时加误差线，因为只经过一个点的区间带没有宽度；有多个估计值的拟合仍画成线和区间带。点的大小取全局 compare_point_size 设置，它为 NULL 时取 point_size。全局 y_zero 设置为 TRUE 时（默认样式下如此），每个面板的纵轴包含零；面板中没有负值时从零开始。网格线由 `acl_theme_set()` 的 `grid` 设置决定。

A fit with only one estimate in a panel is drawn as a point, with an error bar when `se = TRUE`, because a band through one point has no width; fits with several estimates keep their lines and bands. The point size follows the global compare_point_size setting, or point_size when that is NULL. With the global y_zero setting (TRUE under the default style) the y axis of every panel includes zero; it starts at zero unless the panel holds negative values. Grid lines follow the `grid` setting of `acl_theme_set()`.

渔获尾数（`CN`）、渔获重量（`CB`）和补充量（`Rec`）均为每个模型时间步的总量。请查看图注中的单位。年度总量与季度总量对应的时长不同，图中保留各自的原始尺度。即使两组月数据的起始月份不同，经过舍入的月份也会对齐。

Catch in numbers (`CN`), catch in weight (`CB`) and recruitment (`Rec`) are totals per model time step. Check the units in the caption. An annual total and a quarterly total cover different periods. The plot leaves both on their original scales. Rounded monthly labels align even if the series start in different months.

```r
plot_compare_ts (model1, model2, quantities = c("SSB", "R", "B", "N", "CN"), se = FALSE, 
    model1_name = NULL, model2_name = NULL, colors = NULL, linetypes = NULL, line_size = NULL, 
    facet_ncol = NULL, facet_scales = NULL, return_data = FALSE, ..., interval = NULL, title = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model1` | `必填 / required` | 第一个拟合结果。 | The first fit. |
| `model2` | `必填 / required` | 第二个拟合结果。 | The second fit. |
| `quantities` | `c("SSB", "R", "B", "N", "CN")` | 要比较的量，可选 "SSB"（产卵生物量）、"R" 或 "Rec"（补充量）、"B" 或 "biomass"（总生物量）、"N" 或 "abundance"（总丰度）、"CN" 或 "catch"（渔获尾数）和 "CB"（渔获重量）；F 用 `plot_compare_F_ts()`。不区分大小写。 | Character vector. Quantities to compare: "SSB" (spawning stock biomass), "R" or "Rec" (recruitment), "B" or "biomass" (total biomass), "N" or "abundance" (total abundance), "CN" or "catch" (catch in numbers) and "CB" (catch in weight). For F use `plot_compare_F_ts()`. Letter case does not matter. |
| `se` | `FALSE` | 是否用标准误绘制两个拟合的近似 95% 区间；默认 FALSE。 | Logical. Draw approximate 95% intervals of both fits from their standard errors. Default FALSE. |
| `model1_name` | `NULL` | 第一个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the first fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `model2_name` | `NULL` | 第二个拟合在图中和默认标题中的名称。NULL 取模型类型（"ACL" 或 "ALSCL"）；两个拟合属于同一模型时，名称后加括号注明 F 结构或 1、2。 | Character or NULL. Name of the second fit in the plot and in the default title. NULL takes the model type ("ACL" or "ALSCL"); when both fits have the same type, the F structure, or 1 and 2, is added in parentheses. |
| `colors` | `NULL` | 两种颜色，按模型名称命名或按模型顺序给出；NULL 使用全局 compare_colors 设置。少于两种颜色时给出警告并使用全局设置。 | Character vector of two colors, named by model or in model order. NULL uses the global compare_colors setting; fewer than two colors give a warning, and the global setting is used. |
| `linetypes` | `NULL` | 两种线型，规则与 `colors` 相同；NULL 使用全局 compare_linetypes 设置。 | Character vector of two line types, with the same rules as `colors`. NULL uses the global compare_linetypes setting. |
| `line_size` | `NULL` | 线宽；NULL 使用全局 compare_line_size 设置。 | Numeric or NULL. Line width. NULL uses the global compare_line_size setting. |
| `facet_ncol` | `NULL` | 面板的列数；NULL 使用全局 compare_facet_ncol 设置，其默认值按面板数选择列数。比较五个量时，图例放在空出的格子里。 | Integer or NULL. Number of columns of panels. NULL uses the global compare_facet_ncol setting, which by default chooses it from the number of panels. With five quantities the legend fills the empty cell. |
| `facet_scales` | `NULL` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"；NULL 使用全局 compare_facet_scales 设置（默认 "free_y"）。不区分大小写。 | Character or NULL. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". NULL uses the global compare_facet_scales setting ("free_y" unless changed). Letter case does not matter. |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表（见返回值）；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data (see Value). Default FALSE. |
| `...` | 可选 / optional | 旧参数名 linewidth（即 line_size）、ncol（即 facet_ncol）和 scales（即 facet_scales），仍可使用，但会给出警告。 | The former argument names linewidth (for line_size), ncol (for facet_ncol) and scales (for facet_scales), accepted with a warning. |
| `interval` | `NULL` | `se = TRUE` 时绘制的 95% 区间。"lognormal" 为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，不会低于零；"wald" 为 `estimate +/- 1.96 * SE`，可能低于零。NULL 继承全局 `interval` 设置（默认 "lognormal"）。两种区间的点估计相同。不区分大小写。 | Character or NULL. The 95% interval drawn when `se = TRUE`. "lognormal" is `exp(log(estimate) +/- 1.96 * SE / estimate)` and stays above zero. "wald" is `estimate +/- 1.96 * SE` and can fall below zero. NULL inherits the global `interval` setting (default "lognormal"). Point estimates are the same for both. Letter case does not matter. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回包含 `plot` 和 `data` 的列表，`data` 是两个拟合的绘图值（列 Year、Value、Model 和 Quantity，以及标出预测时间步的 extrapolated）。

A ggplot object, or with `return_data = TRUE` a list with `plot` and `data`, the plotted values of both fits (columns Year, Value, Model and Quantity, and extrapolated, which marks the predicted time steps).

同一模型的两个拟合有不同的默认名称，例如 `ACL (group_year)` 和 `ACL (year)`；用 `model1_name` 和 `model2_name` 可另取名称，两者须不同。每个拟合保留自己的时间步，两个拟合可以覆盖不同的年份。图上的比较不说明两个拟合的似然或生物学假设可以相互比较。

Two fits of the same model get distinct default names, such as `ACL (group_year)` and `ACL (year)`; `model1_name` and `model2_name` set other names, which must differ. Each fit keeps its own time steps, so the two fits can cover different years. A visual comparison does not show that the likelihoods or the biological assumptions of the two fits are comparable.

`se = TRUE` 时默认绘制对数正态区间。把正估计值的对数视为正态，其标准误为 SE / estimate（delta 方法），区间为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，因此不会低于零。估计值及其标准误（SE）取自各拟合的 `est_std`。`interval = "wald"` 或 `acl_theme_set(interval = "wald")` 给出对称区间 `estimate +/- 1.96 * SE`。使用对数正态区间时，恰为零的估计值取 Wald 上限，下限为零。如果拟合本身没有可靠地确定估计值，两种区间都不能弥补；使用区间前先检查拟合诊断。

With `se = TRUE` the default interval is lognormal. The log of a positive estimate is treated as normal with standard error SE / estimate (delta method), so the bounds are `exp(log(estimate) +/- 1.96 * SE / estimate)` and cannot fall below zero. The estimate and its standard error (SE) are those stored in `est_std` of each fit. `interval = "wald"`, or `acl_theme_set(interval = "wald")`, gives the symmetric interval `estimate +/- 1.96 * SE`. With the lognormal interval, an estimate of exactly zero gets the Wald upper bound and a lower bound of zero. Neither interval corrects for a poorly determined fit; inspect the fit diagnostics before using the intervals.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_compare_ts(a, b, se = TRUE)
```

![示例图 / Example figure: `plot_compare_ts(a, b, se = TRUE)`](figures/ytf/compare_ts.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_compare_ts)。

<a id="plot_deviance"></a>
## `plot_deviance()`

绘制补充量偏差和捕捞死亡系数偏差 / Plot the recruitment and fishing mortality deviations

函数绘制 `report$dev_log_R`（`type = "R"`）或 `report$dev_log_F`（`type = "F"`）随时间的变化。`log = TRUE` 绘制对数偏差，偏差为零表示补充量或 F 等于其中位数 `exp(mean_log_R)` 或 `exp(mean_log_F)`；`log = FALSE` 绘制偏差的指数，即相对于该中位数的比值，参考值为 1。这些量是随机效应，不是似然离差。

The function plots `report$dev_log_R` (`type = "R"`) or `report$dev_log_F` (`type = "F"`) over time. `log = TRUE` shows the log deviations, which are zero where recruitment or F equals its median, `exp(mean_log_R)` or `exp(mean_log_F)`. `log = FALSE` shows their exponentials, the ratios to that median, with a reference value of 1. These are random effects, not likelihood deviances.

`type = "F"` 时，ACL 每个年龄组一个面板，ALSCL 每个体长组一个面板；`F_structure = "year"` 的拟合只有一个共用 F 的面板。ACL 的面板按年龄顺序排列，并用 `model_result$age` 中的拟合年龄标注；最大的年龄组是附加年龄组（plus group），标为 "Age 15+" 这样的形式。标题和纵轴标签取主题中的 `dev_R`、`dev_F`，`log = FALSE` 时取 `dev_R_multiplier`、`dev_F_multiplier`。调用中给出的 `title`、`xlab`、`ylab` 和字体参数替换对应的主题设置。

With `type = "F"`, ACL draws one panel per age class and ALSCL one per length bin; a fit with `F_structure = "year"` has a single panel for the shared F. ACL panels are in age order and labelled with the fitted ages in `model_result$age`; the oldest age class is the plus group, labelled for example "Age 15+". Titles and y-axis labels come from the theme keys `dev_R` and `dev_F`, or `dev_R_multiplier` and `dev_F_multiplier` with `log = FALSE`. A `title`, `xlab`, `ylab` or typography argument given in the call replaces the corresponding theme setting.

`se = FALSE` 使用报告中的偏差，不需要标准误。`se = TRUE` 在对数尺度上绘制偏差加减 1.96 倍标准误的误差线（`log = FALSE` 时取指数），要求标准误完整、有限且非负。

`se = FALSE` uses the reported deviations and needs no standard errors. `se = TRUE` draws error bars at the deviation plus and minus 1.96 standard errors on the log scale (exponentiated with `log = FALSE`) and needs complete, finite, nonnegative standard errors.

```r
plot_deviance (model_result, se = FALSE, point_size = NULL, point_color = "white", point_shape = 21, 
    line_size = NULL, line_color = NULL, line_type = "solid", se_color = NULL, se_width = NULL, 
    facet_ncol = NULL, facet_scales = "free", log = TRUE, type = c("R", "F"), title = NULL, 
    xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, 
    axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, 
    base_theme = NULL, title_hjust = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果。 | A fit from `run_acl()` or `run_alscl()`. |
| `se` | `FALSE` | 是否用标准误绘制近似 95% 区间；默认 FALSE。 | Logical. Draw approximate 95% intervals from the standard errors. Default FALSE. |
| `point_size` | `NULL` | 点的大小；NULL 继承全局 point_size 设置（默认 2.5）。该设置保持默认值时，超过四个面板的分面画较小的点。 | Numeric or NULL. Size of the points. NULL inherits the global point_size setting (default 2.5). While that setting keeps its default value, facets of more than four panels draw smaller points. |
| `point_color` | `"white"` | 点的填充色，形状 21 到 25 使用（轮廓为黑色）；默认 "white"。 | Character. Fill color of the points, used by shapes 21 to 25 (the outline is black). Default "white". |
| `point_shape` | `21` | 点的形状编号，如 16 或 21；默认 21。 | Numeric. Shape code of the points, such as 16 or 21. Default 21. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `line_color` | `NULL` | 线条颜色；NULL 继承全局 recruitment_color（type "R"）或 F_color（type "F"），它为 NULL 时继承 line_color。 | Character or NULL. NULL inherits the global recruitment_color (type "R") or F_color (type "F") setting, or line_color when that is NULL. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `se_color` | `NULL` | 误差线颜色；NULL 取线条的颜色；若全局 se_color 设成了与调色板区间颜色不同的颜色，则取全局 se_color。 | Character or NULL. Error bar color. NULL takes the color of the line, or the global se_color when it was set to a color other than the band color of the palette. |
| `se_width` | `NULL` | 误差线的端帽宽度（年），不改变标准误或区间长度；`NULL`（默认）取时间步的四分之一。 | Numeric or NULL. Width of the error-bar caps in years; does not change the standard errors or interval lengths. NULL (default) uses a quarter of the time step. |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `log` | `TRUE` | TRUE 绘制对数偏差；FALSE 绘制其指数，即相对于中位数的比值，参考值为 1。 | Logical. TRUE plots the log deviations; FALSE plots their exponentials, the ratios to the median, with a reference value of 1. |
| `type` | `c("R", "F")` | "R" 为补充量偏差，"F" 为捕捞死亡系数偏差。不区分大小写。 | Character. "R" for the recruitment deviations, "F" for the fishing mortality deviations. Letter case does not matter. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，全局 x_breaks 至少有一个值落在该坐标轴上才继承，否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting when at least one of its values lies on this axis; otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |

**返回 / Returns:** ggplot 对象，可继续调整样式，或用 `acl_save_plot()` 保存。

A ggplot object, which can be styled further or saved with `acl_save_plot()`.

虚线表示预测。捕捞死亡系数 F 的预测期从最后一个有正调查观测值的时间步开始，补充量的预测期从下一个时间步开始。`se = TRUE` 时，预测值的误差线也画成虚线。设置 `line_type = "blank"` 时不画线，图注会给出预测起点。

Dashed lines mark predictions. For F, the prediction period starts at the last time step with a positive survey observation. For recruitment, it starts one step later. With `se = TRUE` the error bars of predictions are dashed as well. With `line_type = "blank"` the caption gives the starting time and no line is drawn.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_deviance(b, type = "R", log = TRUE, se = TRUE, point_size = 1.2)
```

![示例图 / Example figure: `plot_deviance(b, type = "R", log = TRUE, se = TRUE, point_size = 1.2)`](figures/ytf/deviation_R_TRUE.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_deviance)。

<a id="plot_fishing_mortality"></a>
## `plot_fishing_mortality()`

按年龄或体长绘制捕捞死亡系数 / Plot fishing mortality by age or length

```r
plot_fishing_mortality (model_result, line_size = NULL, line_color = NULL, line_type = "solid", 
    facet_ncol = NULL, facet_scales = "free", se = FALSE, se_color = NULL, se_alpha = NULL, 
    se_type = "ribbon", type = c("year", "age", "length"), return_data = FALSE, x_breaks = NULL, 
    title = NULL, xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, 
    base_theme = NULL, axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, 
    legend_text_size = NULL, title_hjust = NULL, interval = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果。 | A fit from `run_acl()` or `run_alscl()`. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `line_color` | `NULL` | 线条颜色；NULL 继承全局 F_color，它为 NULL 时继承 line_color。 | Character or NULL. NULL inherits the global F_color setting, or line_color when that is NULL. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `se` | `FALSE` | 是否用标准误绘制近似 95% 区间；默认 FALSE。 | Logical. Draw approximate 95% intervals from the standard errors. Default FALSE. |
| `se_color` | `NULL` | 区间颜色；NULL 取线条的颜色；若全局 se_color 设成了与调色板区间颜色不同的颜色，则取全局 se_color。 | Character or NULL. NULL takes the color of the line, or the global se_color when it was set to a color other than the band color of the palette. |
| `se_alpha` | `NULL` | 区间阴影的透明度；NULL 继承全局 se_alpha（默认样式为 0.3，"classic" 为 0.2）。误差线不透明，除非给出 se_alpha。 | Numeric or NULL. Transparency of the interval ribbon; NULL inherits the global se_alpha setting (0.3 under the default style, 0.2 under "classic"). Error bars are opaque unless se_alpha is given. |
| `se_type` | `"ribbon"` | 区间的画法，"ribbon"（带状）或 "errorbar"（误差线）；默认 "ribbon"。不区分大小写。 | Character. Style of the interval, "ribbon" or "errorbar". Default "ribbon". Letter case does not matter. |
| `type` | `c("year", "age", "length")` | 横轴所用的维度。"year"（默认）横轴为时间，每个年龄组（ACL）或体长组（ALSCL）一个面板；"age" 横轴为年龄，每个时间步一个面板；"length"（仅 ALSCL）横轴为 `model_result$len_mid` 中的体长组中点，每个时间步一个面板。ACL 没有各体长组的 F，ACL 的 "length" 绘制各年龄组的 F 并给出警告。时间步面板标为 "Year 2000"，季度拟合标为 "2000 Q2"。不区分大小写。 | Character. The dimension on the x axis. "year" (default) draws time, with one panel per age class (ACL) or length bin (ALSCL); "age" draws age, with one panel per time step; "length" (ALSCL only) draws the length-bin midpoints in `model_result$len_mid`, with one panel per time step. ACL has no F at length, so for ACL "length" draws F at age with a warning. Time-step panels are labelled "Year 2000", or "2000 Q2" for quarterly fits. Letter case does not matter. |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表，结构见返回值；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data, described under the return value. Default FALSE. |
| `x_breaks` | `NULL` | 横轴刻度向量或 NULL。NULL 时，时间轴在全局 x_breaks 至少有一个值落在轴上时继承它，年龄轴和体长轴在落在轴上的值至少跨越轴长一半时继承它（见 `acl_theme_set()`），否则自动选择刻度。留白沿用全局 x_expand。 | Numeric vector or NULL. Custom x-axis breaks. NULL inherits the global x_breaks setting on an axis of the kind its values fit, a time axis when at least one of them lies on the axis and an age or length axis when those on the axis span at least half of it (see `acl_theme_set()`); otherwise the breaks are chosen automatically. Expansion follows global x_expand. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 自定义纵轴标签；NULL 继承全局 ylab$F。默认标签带有拟合的时间基准，例如 "Fishing mortality rate (per year)"。 | Character or NULL. Custom y-axis label; NULL inherits global ylab$F. The default label gains the time basis of the fit, for example "Fishing mortality rate (per year)". |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `base_theme` | `NULL` | 主题名称（如 theme_bw）或 ggplot2 主题对象（如 theme_bw()）；NULL 继承全局。网格线由 `grid` 设置决定。不区分大小写。 | Theme name or ggplot2 theme object; NULL inherits the global base theme. Grid lines follow the `grid` setting. Letter case does not matter. |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `interval` | `NULL` | `se = TRUE` 时绘制的 95% 区间。"lognormal" 为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，不会低于零；"wald" 为 `estimate +/- 1.96 * SE`，可能低于零。NULL 继承全局 `interval` 设置（默认 "lognormal"）。两种区间的点估计相同。估计值为负时用 Wald 区间；估计值恰为零时上限取 Wald 上限，下限取零。ALSCL 的各年龄组 F 由总死亡系数减去自然死亡系数得到，可能出现这两种情况。不区分大小写。 | Character or NULL. The 95% interval drawn when `se = TRUE`. "lognormal" is `exp(log(estimate) +/- 1.96 * SE / estimate)` and stays above zero. "wald" is `estimate +/- 1.96 * SE` and can fall below zero. NULL inherits the global `interval` setting (default "lognormal"). Point estimates are the same for both. A negative estimate keeps the Wald bounds, and an estimate of exactly zero keeps the Wald upper bound with a lower bound of zero. Both can occur for ALSCL F at age, which is total mortality minus natural mortality. Letter case does not matter. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回列表，含图 `plot` 和绘图数据 `data`，`data` 的逻辑列 extrapolated 标出预测的时间步。

A ggplot object; with `return_data = TRUE`, a list with the plot `plot` and the plotted data `data`, in which the logical column extrapolated marks the predicted time steps.

`type = "year"` 绘制 F 随时间的变化，ACL 每个年龄组一个面板，ALSCL 每个体长组一个面板；`type = "age"` 绘制各年龄组的 F，每个时间步一个面板；`type = "length"`（ALSCL）以体长组中点 `len_mid` 为横轴绘制 F，每个时间步一个面板。ACL 按年龄估计 F，没有各体长组的 F，因此 ACL 的 `type = "length"` 绘制各年龄组的 F 并给出警告。ALSCL 计算各年龄组的 F 时，从该年龄组存活比例的负对数中减去平均自然死亡系数。平均值以该年龄组在时间步开始时各体长组的尾数为权重。ALSCL 的各年龄组 F 是由拟合结果推算的汇总量，模型使用各体长组的 F（FL）。自然死亡系数随体长变化时，各年龄组的 F 可以为负（见 `extract_estimates()`）。各组共享 F（`F_structure = "year"`）时，每组的序列相同，`type = "year"` 只画一个面板，ACL 标为 "All age classes"，ALSCL 标为 "All length bins"，返回的数据仍包含每一组。

`type = "year"` draws F over time with one panel per age class (ACL) or length bin (ALSCL); `type = "age"` draws F at age with one panel per time step; `type = "length"` (ALSCL) draws F against the length-bin midpoints `len_mid` with one panel per time step. ACL estimates F by age and has no F at length, so for ACL `type = "length"` draws F at age with a warning. ALSCL calculates F at age by subtracting mean natural mortality from the negative log of the survival proportion at that age. It weights natural mortality by the number in each length bin at the start of the step. ALSCL F at age is a summary; the model applies F at length (FL). With natural mortality that varies with length, F at age can be negative (see `extract_estimates()`). When F is shared across groups (`F_structure = "year"`), every group has the same series, and `type = "year"` draws one panel, labelled "All age classes" for ACL and "All length bins" for ALSCL; the returned data still hold every group.

F 是每个模型时间步的瞬时率，年度拟合为每年，季度拟合为每季度，默认纵轴标签注明这一点，例如 "Fishing mortality rate (per year)"。年龄坐标轴和年龄面板使用 `model_result$age` 中的拟合年龄，有无区间都按年龄顺序排列。ACL 拟合的最大年龄组是附加年龄组（plus group），用加号标出，例如面板标题 "Age 15+" 或刻度标签 "15+"。保存时没有年龄元数据的结果按组序号绘制，未指定标签时年龄轴标为 "Age bin"。`return_data = TRUE` 且 `type = "age"` 时，数据在 `AgeGroup` 中保留组序号，并在 `Age` 中给出拟合年龄。

F is an instantaneous rate per model time step, per year for annual fits and per quarter for quarterly fits; the default y-axis label states this, for example "Fishing mortality rate (per year)". Age axes and age panels use the fitted ages in `model_result$age` and keep age order with or without intervals. The oldest age class of an ACL fit is the plus group, marked with a plus sign, for example the panel title "Age 15+" or the tick label "15+". Results saved without age metadata are plotted against group positions, and their age axis is labelled "Age bin" unless a label is given. With `return_data = TRUE` and `type = "age"`, the data keep the group position in `AgeGroup` and add the fitted age in `Age`.

ALSCL 的 `type = "age"` 不带区间时，绘制每个年龄（包括附加年龄组）在每个时间步的 F。拟合报告（`report$FA`）包含附加年龄组之前的年龄和最后一个时间步之前的各时间步，并带有标准误。M 为常数时，函数使用按体长和年龄划分的尾数（`report$NLA`）和各体长组的总死亡系数（`report$ZL`）补算各年龄组的 F。报告含有 `report$M_LAY` 时，使用 `report$NLA`、各体长组的捕捞死亡系数（`report$FL`）和按体长、年龄及时间步给出的自然死亡系数（`report$M_LAY`）。补算的单元格没有标准误。因此 `se = TRUE` 时该图只绘制附加年龄组之前的年龄和最后一个时间步之前的各时间步。不含按体长和年龄划分的尾数的结果（例如手工构造的列表）只绘制报告中的单元格。没有更晚的调查观测为最后一个时间步的 F 提供信息；从最后一个有调查观测的时间步起，每个时间步的 F 也是如此。F 偏差自由估计时（默认的 map），这些时间步的 F 由 F 过程预测；map 共享或固定这些偏差时情况不同（见 `extract_estimates()`）。图中这些时间步画成虚线，横轴为时间（`type = "year"`）时每个时间步画一个空心点，并在图注中说明；`return_data = TRUE` 返回的数据在 extrapolated 列中标出这些时间步。

For ALSCL, `type = "age"` without intervals shows F at every age, including the plus group, and every time step. The fitted report (`report$FA`) holds the ages before the plus group and the time steps before the last, with standard errors. For constant M, the function completes F at age using numbers at length and age (`report$NLA`) and total mortality at length (`report$ZL`). If `report$M_LAY` is present, it uses `report$NLA`, fishing mortality at length (`report$FL`) and natural mortality by length, age and time step (`report$M_LAY`). The additional cells have no standard errors. With `se = TRUE` this plot therefore shows only the ages before the plus group and the time steps before the last. A result without numbers at length and age, for example a hand-made list, is drawn with the reported cells only. No later survey observation informs F in the last time step, nor in any time step from the last one with a survey observation on. With freely estimated F deviations (the default map), F in these time steps is predicted by the F process; a map that ties or fixes the deviations changes this (see `extract_estimates()`). The plot draws these time steps with dashed lines, with an open point at each of them when the x axis is time (`type = "year"`), and says so in a caption, and the data returned with `return_data = TRUE` mark them in the column extrapolated.

`se = TRUE` 时，每个绘制的单元格都需要有限的估计值和有限、非负的标准误，表不完整时报错；只画估计值时请用 `se = FALSE`。默认区间为对数正态区间（见 `interval`）。只有一个估计值的面板画成点；`se = TRUE` 时其区间画成误差线，因为只经过一个点的区间带没有可见宽度。点取线条的颜色，误差线取区间的颜色。

With `se = TRUE`, every plotted cell needs a finite estimate and a finite nonnegative standard error, and an incomplete table stops with an error; use `se = FALSE` for estimates only. The default interval is lognormal (see `interval`). A panel with a single estimate is drawn as a point. With `se = TRUE` its interval is an error bar, because a one-point ribbon has no visible width; the point takes the color of the line and the error bar the color of the interval.

坐标按矩阵位置和拟合的时间、组别元数据确定，矩阵行列名不会改变坐标。标题取自全局键 `F_year`、`F_age` 或 `F_length`（绘制区间时加 `_se`），坐标轴标签、`x_breaks` 和 `x_expand` 取自主题设置；调用中给出的参数优先。`base_theme` 接受 `"theme_bw"` 等主题名称，也接受 `ggplot2::theme_bw()` 等主题对象，两种方式下网格线都由 `acl_theme_set()` 的 `grid` 设置决定。

Coordinates come from the matrix positions and the fitted time and group metadata, so matrix dimnames do not change them. Titles come from the global keys `F_year`, `F_age` or `F_length` (with `_se` added when intervals are drawn), and axis labels, `x_breaks` and `x_expand` from the theme; arguments given in the call take priority. `base_theme` accepts a theme name such as `"theme_bw"` or a ggplot2 theme object such as `ggplot2::theme_bw()`; grid lines follow the `grid` setting of `acl_theme_set()` in both cases.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_fishing_mortality(b, type = "year", se = TRUE)
```

![示例图 / Example figure: `plot_fishing_mortality(b, type = "year", se = TRUE)`](figures/ytf/F_ALSCL_year.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_fishing_mortality)。

<a id="plot_length_at_age"></a>
## `plot_length_at_age()`

绘制各时间步各年龄组的平均体长 / Plot mean length at age by time step

图中画出拟合模型每个年龄组的平均体长随时间步的变化，数值来自 `length_at_age()`；可加画年龄鉴定得到的各时间步、各年龄平均体长。用它查看模型中各年龄体长随时间的变化，并与年龄鉴定资料比较。`plot_VB()` 画的是这些数值在各时间步上的均值随年龄的变化。

The figure shows the mean length of each age class of a fitted model against the time step, from `length_at_age()`, and optionally the observed mean length at age by time step from age readings. Use it to see how the lengths at age of the model change over time and to compare them with age readings. `plot_VB()` shows the mean of the same values over the time steps against age.

ALSCL 的数值来自估计的各时间步按体长和年龄划分的尾数，随生长、补充和各体长组的死亡而变化。ACL 的数值来自年龄-体长转换矩阵，各时间步相同，因此种群口径下是水平线；调查口径下，只有给定的调查可捕系数随时间变化时才变化。各面板有各自的纵轴时（默认的 `facet_scales = "free"` 或 `"free_y"`），数值不随时间变化的面板（变化范围小于数值大小的 0.1%）纵轴取该值上下 5% 的范围，只在该值处标注一个刻度；`"fixed"` 或 `"free_x"` 时各面板共用一个纵轴，刻度照常标注。每个体长组用其中点代表，所以有较多个体落在第一个或最后一个体长组的年龄组，其平均体长会偏向该组的中点；与鉴定资料比较时，先把鉴定个体的体长归入模型的体长组。只有一个时间步时，模型每个年龄组只有一个值，画成实心圆；`facet_by = "none"` 时观测值画成空心三角，图注为 "Filled circles show the model and open triangles show age readings."，`facet_by = "age"` 时两条序列的图例图标都是点。最大的年龄组是附加年龄组（plus group），用加号标出。标题使用主题键 `length_at_age_time`，坐标轴标签使用 `xlab$year` 和 `ylab$growth`；软件包中没有体长单位，请在 `ylab` 中给出。

For an ALSCL fit the values come from the estimated numbers at length and age in each time step, so they change over time with growth, recruitment and mortality at length. For an ACL fit they come from the age-length transition matrix, which is the same in every time step. The lines are then horizontal on the population basis, and on the survey basis they change only when the supplied survey catchability changes over time. When each panel has its own y axis, as with the default `facet_scales = "free"` or with `"free_y"`, a panel whose values do not change over time (a range below 0.1 percent of their size) spans its value plus or minus 5 percent, with one labelled break at the value; with `"fixed"` or `"free_x"` the panels share one y axis, labelled as usual. Each length bin is represented by its midpoint, so the mean of an age class with a large share of its fish in the first or the last length bin is drawn toward the midpoint of that bin; for a comparison with age readings, first assign the lengths of the aged fish to the length bins of the model. With a single time step the model has one value per age class, drawn as a filled circle; with `facet_by = "none"` the observed values are then open triangles and the caption reads "Filled circles show the model and open triangles show age readings.", and with `facet_by = "age"` the legend keys of both series are points. The oldest age class is a plus group and is marked with a plus sign. The title uses the theme key `length_at_age_time`, and the axis labels use `xlab$year` and `ylab$growth`; the package holds no unit for length, so give it in `ylab`.

```r
plot_length_at_age (fit, observed = NULL, basis = c("population", "survey"), years = NULL, 
    ages = NULL, facet_by = c("age", "none"), line_size = NULL, line_color = NULL, 
    line_type = "solid", point_size = NULL, observed_color = NULL, observed_name = "Age readings", 
    facet_ncol = NULL, facet_scales = "free", return_data = FALSE, title = NULL, xlab = NULL, 
    ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, 
    axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, 
    base_theme = NULL, title_hjust = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`. |
| `observed` | `NULL` | NULL，或年龄鉴定得到的各年龄平均体长数据框，画成点。须有 `age`（拟合的年龄组，取 `fit$age` 中的值）、`mean_length` 和 `year`（时间步，与 `fit$year` 同一刻度）三列，可另有 `sd_length`（或 `sd`），画成均值上下各一个标准差的线段，或 `lower` 和 `upper`，画成区间线段。`length_at_age()` 的输出含有这些列。 | NULL or a data frame of observed mean length at age from age readings, drawn as points. It needs the columns `age` (an age class of the fit, as in `fit$age`), `mean_length` and `year` (the time step, on the scale of `fit$year`), and may have `sd_length` (or `sd`), drawn as bars of one standard deviation on each side of the mean, or `lower` and `upper`, drawn as the bars of an interval. The output of `length_at_age()` has these columns. |
| `basis` | `c("population", "survey")` | `"population"`（默认）为种群口径的各年龄平均体长；`"survey"` 为调查口径，即各体长组的尾数先乘以拟合所用的各体长组调查可捕系数；与调查中采集的年龄鉴定资料比较时用这一口径。不区分大小写。 | Character. `"population"` (default) gives mean length at age in the population, and `"survey"` mean length at age in the survey catch, with numbers at length multiplied by the survey catchability at length used in the fit. Use `"survey"` to compare with age readings of fish caught in the survey. Letter case does not matter. |
| `years` | `NULL` | NULL（全部时间步），或要画的时间步，取 `fit$year` 中的值。数值和 `observed` 的 `year` 与拟合某个时间步之差不超过一个时间步的百分之一时视为该时间步，所以写成三位小数的月份时间（2000.083）也能对上。 | NULL (all time steps) or the time steps to draw, as values of `fit$year`. A value, or a `year` of `observed`, matches a time step of the fit to within one hundredth of a time step, so monthly times written with three decimals (2000.083) match. |
| `ages` | `NULL` | NULL（全部年龄组），或要画的年龄组，取 `fit$age` 中的值。 | NULL (all age classes) or the age classes to draw, as values of `fit$age`. |
| `facet_by` | `c("age", "none")` | `"age"`（默认）每个年龄组一个面板；`"none"` 只有一个面板，每个年龄组一条线，按年龄组着色。不区分大小写。 | Character. `"age"` (default) draws one panel per age class; `"none"` draws one panel with one line per age class, colored by age class. Letter case does not matter. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置。 | Numeric or NULL. Line width. NULL inherits the global line_size setting. |
| `line_color` | `NULL` | `facet_by = "age"` 时的线条颜色；NULL 继承全局 line_color。`facet_by = "none"` 时各线使用全局调色板的颜色。 | Character or NULL. Line color with `facet_by = "age"`; NULL inherits the global line_color setting. With `facet_by = "none"` the lines take the colors of the global palette. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `point_size` | `NULL` | 观测点的大小；NULL 继承全局 point_size（默认 2.5）。 | Numeric or NULL. Size of the observed points; NULL inherits the global point_size setting (default 2.5). |
| `observed_color` | `NULL` | `facet_by = "age"` 时观测点的颜色；NULL 继承全局 observed_color。`facet_by = "none"` 时点的颜色与其年龄组相同。 | Character or NULL. Color of the observed points with `facet_by = "age"`; NULL inherits the global observed_color setting. With `facet_by = "none"` the points take the color of their age class. |
| `observed_name` | `"Age readings"` | 观测点的名称；`facet_by = "age"` 时用于图例，`facet_by = "none"` 时用于图注。默认 "Age readings"，图注中写成小写（"points show age readings"）；给出的名称按原样使用。 | Character. Name of the observed points, in the legend with `facet_by = "age"` and in the caption with `facet_by = "none"`. Default is "Age readings", which the caption writes in lower case ("points show age readings"); a name given is used as written. |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表，结构见返回值；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data, described under the return value. Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，时间轴在全局 x_breaks 至少有一个值落在轴上时继承它，年龄轴和体长轴在落在轴上的值至少跨越轴长一半时继承它（见 `acl_theme_set()`），否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting on an axis of the kind its values fit, a time axis when at least one of them lies on the axis and an age or length axis when those on the axis span at least half of it (see `acl_theme_set()`); otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回含 `plot` 和 `data` 的列表，`data` 每个年龄组和时间步一行，列为 Year、Age、AgeClass（面板标签）、mean_length 和 sd_length。

A ggplot object, or a list with `plot` and `data` when `return_data = TRUE`. `data` has one row per age class and time step, with the columns Year, Age, AgeClass (the panel label), mean_length and sd_length.

选取部分月份时沿用原模型的月份标签。只选 1、4、7 和 10 月不会将估计值按季度汇总。

A subset of months keeps the monthly labels of the fitted model. Selecting January, April, July and October does not aggregate the estimates by quarter.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_length_at_age(b, ages = c(2, 5, 8, 11))
# 调查口径，并加上各时间步的年龄鉴定均值（本例为模拟值） / Survey basis, with mean length at age from age readings by time step (made up here)
readings <- subset(length_at_age(b, basis = "survey"), age %in% c(2, 5) & year %% 2 == 0)
readings$mean_length <- readings$mean_length + rep(c(-1, 1), length.out = nrow(readings))
plot_length_at_age(b, observed = readings, basis = "survey", ages = c(2, 5))
```

![示例图 / Example figure: `plot_length_at_age(b, ages = c(2, 5, 8, 11))`](figures/ytf/length_at_age.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_length_at_age)。

<a id="plot_natural_mortality"></a>
## `plot_natural_mortality()`

绘制拟合所用的自然死亡系数 / Plot the natural mortality rate used in a fit

图中画出 ACL 或 ALSCL 拟合所用的自然死亡系数（M）。M 是用户给定的输入，不是估计值。图形随输入的形式而定。单个数值画成随时间步的水平线；按年龄组给定且各时间步相同时，画 M 随年龄的变化，每个年龄组一个点；按年龄组和时间步给定时，画 M 随时间步的变化，每个年龄组一个面板；按体长给定（仅 ALSCL）时，画 M 随体长组中点的变化，每个体长组一个点。副标题写明输入的形式。

The figure shows the natural mortality rate (M) that a fitted ACL or ALSCL model used. M is an input supplied by the user and is not estimated. The figure follows the form of the input. A single value is drawn as a horizontal line against the time step, and a rate by age class that is the same in every time step against age, with a point at each age class. A rate by age class and time step is drawn against the time step with one panel per age class, and a rate by length (ALSCL only) against the length-bin midpoints, with a point at each length bin. The subtitle names the form.

M 是每个模型时间步的瞬时率，默认纵轴标签注明时间基准，例如 "Natural mortality rate (per year)"。数值读自拟合结果中保存的输入和设置（`fit$recipe`）；没有保存这些内容的结果读自可用的 TMB 对象。调查丰度指数不能确定总死亡中捕捞死亡和自然死亡各占多少，所以估计的捕捞死亡系数和模型渔获量的水平取决于这一输入。标题使用主题键 `natural_mortality`，坐标轴标签使用 `xlab$year`、`xlab$age` 或 `xlab$length` 以及 `ylab$M`。

M is an instantaneous rate per model time step, and the default y-axis label states this time basis, for example "Natural mortality rate (per year)". The rate is read from the inputs and settings stored in the fit (`fit$recipe`), or from the live TMB object of a fit without them. The survey index does not inform the split of total mortality into fishing and natural mortality, so the level of the estimated fishing mortality rate and of the model catch depends on this input. The title uses the theme key `natural_mortality`; the axis labels use `xlab$year`, `xlab$age` or `xlab$length`, and `ylab$M`.

```r
plot_natural_mortality (fit, line_size = NULL, line_color = NULL, line_type = "solid", 
    point_size = NULL, facet_ncol = NULL, facet_scales = "free", return_data = FALSE, 
    title = NULL, xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, 
    axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, 
    legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, title_hjust = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置。 | Numeric or NULL. Line width. NULL inherits the global line_size setting. |
| `line_color` | `NULL` | 线和点的颜色；NULL 继承全局 line_color 设置。 | Character or NULL. Color of the line and points. NULL inherits the global line_color setting. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `point_size` | `NULL` | 年龄组或体长组上的点的大小；NULL 继承全局 point_size 设置（默认 2.5）。 | Numeric or NULL. Size of the points at the age classes or length bins; NULL inherits the global point_size setting (default 2.5). |
| `facet_ncol` | `NULL` | M 按年龄组和时间步给定时的分面列数；NULL 按面板数选择。 | Integer or NULL. Columns of panels, for M by age class and time step; NULL chooses them from the number of panels. |
| `facet_scales` | `"free"` | 按年龄组和时间步给出的 M 各面板坐标轴的尺度，可为 "fixed"、"free_x"、"free_y" 或 "free"（默认）。不区分大小写。 | Character. Facet scales of the panels of M by age class and time step: "fixed", "free_x", "free_y" or "free" (default). Letter case does not matter. |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表，结构见返回值；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data, described under the return value. Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，时间轴在全局 x_breaks 至少有一个值落在轴上时继承它，年龄轴和体长轴在落在轴上的值至少跨越轴长一半时继承它（见 `acl_theme_set()`），否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting on an axis of the kind its values fit, a time axis when at least one of them lies on the axis and an age or length axis when those on the axis span at least half of it (see `acl_theme_set()`); otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回含 `plot` 和绘图数据 `data` 的列表，`data` 随输入形式含 Year、Age 或 Length 列。

A ggplot object; with `return_data = TRUE`, a list with `plot` and the plotted `data`, which has a Year, Age or Length column that follows the form of the input.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_natural_mortality(b)
# 数值，随输入形式给出 Year、Age 或 Length 列 / The values, with a Year, Age or Length column that follows the form of the input
head(plot_natural_mortality(b, return_data = TRUE)$data)
```

![示例图 / Example figure: `(plot_natural_mortality(b, title = "Natural mortality rate") + expand_limits(y = 0)) | plot_survey_catchability(b, point_size = 1.5, title = "Survey catchability at length")`](figures/ytf/inputs.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_natural_mortality)。

<a id="plot_pla"></a>
## `plot_pla()`

绘制给定年龄的体长概率 / Plot the probability of length given age

`pla` 的每一列给出一个年龄的个体落入各体长组的概率，最大的体长组包含该年龄体长分布的上尾。ACL 在每个时间步使用这一不随时间变化的矩阵；ALSCL 在每个时间步用它的第一列设定补充个体的体长，之后的体长分布由生长和存活决定。采用原始结构的 ALSCL 拟合在第一个时间步中每个年龄组使用各自的列；设置 `structure = list(initial_length = "growth")`（属于 `structure = "von_bertalanffy"`）时只使用第一列，每个较大的年龄组由前一个年龄组经过存活和一个生长步得到，模型不使用热图的其他列。ALSCL 某年龄组在某时间步的体长分布，等于 `report$NLA` 中对应的体长向量除以其总和。它可能与热图不同：在一个固定参数、`initial_length = "growth"` 的拟合中，第一个时间步附加年龄组（plus group）的平均体长由 `pla` 计算为 37.85，由 `NLA` 计算为 45.38。

Each column of `pla` gives the probabilities of the length bins at one age; the highest length bin includes the upper tail of that age. ACL uses this matrix, which does not change over time, at every time step. ALSCL uses its first column for the lengths of recruits in every time step, and later length distributions follow growth and survival. In the first time step of an ALSCL fit with the original structure every age class takes its own column; with `structure = list(initial_length = "growth")`, part of `structure = "von_bertalanffy"`, only the first column is used, each older age class is the previous one after survival and one growth step, and the model uses no other column of the heat map. In ALSCL, divide the length vector of an age class and time step in `report$NLA` by its sum to obtain the length distribution of that age class in that time step. It can differ from the heat map: in a fit with fixed parameters and `initial_length = "growth"`, the mean length of the plus group in the first time step was 37.85 from `pla` and 45.38 from `NLA`.

各列用 `model_result$age` 中的拟合年龄标注，最大的年龄组是附加年龄组，用加号标出，例如 "15+"。保存时没有年龄元数据的结果按年龄组的位置标注，横轴标签为 "Age bin"。`plot_pla(b, x_breaks = c(1, 5, 10, 15))` 选择要标注的年龄组位置，不删除热图单元。第一个体长组没有下限，最后一个体长组没有上限，行标签给出它们与相邻体长组的边界，例如 "<17.5" 和 ">52.5"，取自 `model_result$len_border`。

Columns are labelled with the fitted ages in `model_result$age`. The oldest age class is a plus group and is marked with a plus sign, for example "15+". A result saved without age metadata is labelled with the positions of the age classes, and the axis label reads "Age bin". `plot_pla(b, x_breaks = c(1, 5, 10, 15))` selects the positions of the age classes to label without removing heat map cells. The first length bin has no lower bound and the last has no upper bound, and their row labels give the border they share with the next bin, for example "<17.5" and ">52.5", read from `model_result$len_border`.

```r
plot_pla (model_result, low_col = NULL, high_col = NULL, title = NULL, xlab = NULL, 
    ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, 
    strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, 
    title_hjust = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果，须含 `report$pla` 和体长组元数据。 | A fit from `run_acl()` or `run_alscl()` that contains `report$pla` and the length-bin metadata. |
| `low_col` | `NULL` | 概率热图低值端的颜色；NULL 继承全局 low_col 设置。 | Character or NULL. Color of the low end of the probability gradient. NULL inherits the global low_col setting. |
| `high_col` | `NULL` | 概率热图高值端的颜色；NULL 继承全局 high_col 设置。 | Character or NULL. Color of the high end of the probability gradient. NULL inherits the global high_col setting. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局 ylab$length 设置。 | Character or NULL. Label of the y axis. NULL uses the global ylab$length setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 要标注的年龄组位置（1 到年龄组数之间的整数）。只改变刻度标签，不改变热图单元。NULL 时，全局 x_breaks 的值全部是这样的位置才继承；为其他坐标轴设置的全局值（例如年份）被忽略。其他情况下，标签在推荐图宽下放得下时标注每个年龄组；放不下时，每 k 个年龄组标注一个，k 为标签放得下的最小间隔（24 个按月的年龄组为 2，36 个为 3，60 个为 4），第一个和最后一个年龄组总是标注。 | Integer positions of the age classes to label (between 1 and the number of age classes). This changes tick labels only, never the heat map cells. NULL inherits the global x_breaks setting when all of its values are such positions; a global setting meant for another axis, for example calendar years, is ignored. Otherwise every age class is labelled when the labels fit at the recommended figure width; when they do not, one age class in every k is labelled, k being the smallest step at which the labels fit (2 for 24 monthly age classes, 3 for 36, 4 for 60), and the first and the last age class are always labelled. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |

**返回 / Returns:** ggplot 对象，可继续调整样式，或用 `acl_save_plot()` 保存。

A ggplot object, which can be styled further or saved with `acl_save_plot()`.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_pla(b, low_col = "white", high_col = "steelblue")
```

![示例图 / Example figure: `plot_pla(b)`](figures/ytf/pla.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_pla)。

<a id="plot_recruitment"></a>
## `plot_recruitment()`

绘制补充量随时间的变化 / Plot recruitment over time

`se = TRUE` 时，每个时间步都须有有限的估计值和有限、非负的标准误，否则函数报错；只画估计值时用 `se = FALSE`。

With `se = TRUE`, every time step needs a finite estimate and a finite, nonnegative standard error, otherwise the function stops; use `se = FALSE` to plot the estimates alone.

面板中只有一个估计值时画成点。`se = TRUE` 时，该点用误差线表示 95% 区间（默认为对数正态区间，见 `interval`），因为只经过一个点的区间带没有宽度。点的大小取全局 point_size 设置，点取线条的颜色，误差线取区间的颜色。网格线由 `acl_theme_set()` 的 `grid` 设置决定。

A panel with only one estimate is drawn as a point. With `se = TRUE` an error bar shows its 95% interval (lognormal by default; see `interval`), because a band through one point has no width. The point size follows the global point_size setting; the point takes the color of the line and the error bar the color of the interval. Grid lines follow the `grid` setting of `acl_theme_set()`.

```r
plot_recruitment (model_result, line_size = NULL, line_color = NULL, line_type = "solid", 
    se = FALSE, se_color = NULL, se_alpha = NULL, se_type = NULL, return_data = FALSE, 
    title = NULL, xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, 
    axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, 
    x_breaks = NULL, base_theme = NULL, title_hjust = NULL, interval = NULL, geom = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果，或 report 元素含补充量 Rec、year 元素含时间步的任何列表。 | A fit from `run_acl()` or `run_alscl()`, or any list whose report element holds the recruitment Rec and whose year element holds the time steps. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `line_color` | `NULL` | 线或柱的颜色；NULL 继承全局 recruitment_color，它为 NULL 时继承 line_color。 | Character or NULL. Line or bar color. NULL inherits the global recruitment_color setting, or line_color when that is NULL. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `se` | `FALSE` | 是否用标准误绘制近似 95% 区间；默认 FALSE。 | Logical. Draw approximate 95% intervals from the standard errors. Default FALSE. |
| `se_color` | `NULL` | 区间带或线周围误差线的颜色；NULL 取线条的颜色；若全局 se_color 设成了与调色板区间颜色不同的颜色，则取全局 se_color。柱上的误差线为深灰色，带浅色描边，除非给出 se_color。 | Character or NULL. Color of the ribbon or of error bars around a line. NULL takes the color of the line, or the global se_color when it was set to a color other than the band color of the palette. Error bars on bars are dark grey with a light outline unless se_color is given. |
| `se_alpha` | `NULL` | 区间阴影的透明度；NULL 继承全局 se_alpha（默认样式为 0.3，"classic" 为 0.2）。误差线不透明，除非给出 se_alpha。 | Numeric or NULL. Transparency of the interval ribbon; NULL inherits the global se_alpha setting (0.3 under the default style, 0.2 under "classic"). Error bars are opaque unless se_alpha is given. |
| `se_type` | `NULL` | 区间的画法，"ribbon" 为阴影区间带，"errorbar" 为误差线。NULL（默认）在柱上画误差线，在线的周围画区间带。不区分大小写。 | Character or NULL. Form of the interval, "ribbon" for a shaded band or "errorbar" for error bars. NULL (default) draws error bars on bars and a band around a line. Letter case does not matter. |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表（见返回值）；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data (see Value). Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，全局 x_breaks 至少有一个值落在该坐标轴上才继承，否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting when at least one of its values lies on this axis; otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `interval` | `NULL` | `se = TRUE` 时绘制的 95% 区间。"lognormal" 为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，不会低于零；"wald" 为 `estimate +/- 1.96 * SE`，可能低于零。NULL 继承全局 `interval` 设置（默认 "lognormal"）。两种区间的点估计相同。不区分大小写。 | Character or NULL. The 95% interval drawn when `se = TRUE`. "lognormal" is `exp(log(estimate) +/- 1.96 * SE / estimate)` and stays above zero. "wald" is `estimate +/- 1.96 * SE` and can fall below zero. NULL inherits the global `interval` setting (default "lognormal"). Point estimates are the same for both. Letter case does not matter. |
| `geom` | `NULL` | "bar" 把序列画成宽 0.8 个时间步的柱，`se = TRUE` 时带误差线；"line" 画成线，`se = TRUE` 时带区间带。NULL（默认）跟随全局 bars 设置，默认样式下为柱，"classic" 下为线。`se_type` 改变区间的画法。不区分大小写。 | Character or NULL. "bar" draws the series as bars 0.8 of a time step wide, with error bars when `se = TRUE`; "line" draws a line, with a band when `se = TRUE`. NULL (default) follows the global bars setting, which gives bars under the default style and a line under "classic". `se_type` changes the form of the interval. Letter case does not matter. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回包含 `plot` 和绘图数据 `data` 的列表，`data` 的逻辑列 extrapolated 标出预测的时间步。

A ggplot object, or with `return_data = TRUE` a list with `plot` and the plotted values `data`, in which the logical column extrapolated marks the predicted time steps.

最后一个有调查观测的时间步之后的值都是预测值（见 `extract_estimates()`）。图中这些时间步画成虚线，每个时间步画一个空心点，或画成颜色较浅、轮廓为虚线的柱，并在图注中说明。`return_data = TRUE` 返回的数据在 extrapolated 列中标出这些时间步。

The values after the last time step with a survey observation are predictions (see `extract_estimates()`). The plot draws these time steps as a dashed line with an open point at each of them, or as light bars with a dashed outline, and a caption says so. The data returned with `return_data = TRUE` mark them in the column extrapolated.

`se = TRUE` 时默认绘制对数正态区间。把正估计值的对数视为正态，其标准误为 SE / estimate（delta 方法），区间为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，因此不会低于零。估计值及其标准误（SE）取自 `model_result$est_std`。`interval = "wald"` 或 `acl_theme_set(interval = "wald")` 给出对称区间 `estimate +/- 1.96 * SE`。使用对数正态区间时，恰为零的估计值取 Wald 上限，下限为零。如果拟合本身没有可靠地确定估计值，两种区间都不能弥补；使用区间前先检查拟合诊断。

With `se = TRUE` the default interval is lognormal. The log of a positive estimate is treated as normal with standard error SE / estimate (delta method), so the bounds are `exp(log(estimate) +/- 1.96 * SE / estimate)` and cannot fall below zero. The estimate and its standard error (SE) are those stored in `model_result$est_std`. `interval = "wald"`, or `acl_theme_set(interval = "wald")`, gives the symmetric interval `estimate +/- 1.96 * SE`. With the lognormal interval, an estimate of exactly zero gets the Wald upper bound and a lower bound of zero. Neither interval corrects for a poorly determined fit; inspect the fit diagnostics before using the intervals.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_recruitment(b, se = TRUE)
```

![示例图 / Example figure: `plot_recruitment(b, se = TRUE)`](figures/ytf/recruitment.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_recruitment)。

<a id="plot_relative_catch"></a>
## `plot_relative_catch()`

绘制各时间步渔获量与其平均值之比 / Plot catch divided by its mean for each time step

图中画出模型的渔获尾数或渔获重量除以其均值后的序列，数值来自 `relative_catch()`；可加画上报渔获量，它除以自己在同样时间步上的均值。用它比较模型渔获量和上报渔获量的趋势。

The figure shows the model catch in numbers or in weight divided by its mean, from `relative_catch()`, and optionally a reported catch series divided by its mean over the same time steps. Use it to compare the trend of the model catch with reported catch.

ACL 和 ALSCL 只拟合调查丰度指数。这样的拟合不含渔获量或捕捞死亡系数绝对水平的信息，它们取决于假定的自然死亡系数和调查可捕系数（见 `relative_catch()`）。所以只应比较趋势。两条序列都除以各自在同样时间步上的均值，纵轴标签写明数值已除以均值，副标题给出求均值的时间步，水平点线标出数值 1。最后一个时间步的捕捞死亡系数没有观测提供信息，该时间步的模型渔获量是预测值，从最后一个有调查观测的时间步起每个时间步也是如此。图中通过这些时间步的线画成虚线，每个时间步画一个空心点，并在图注中说明；`return_data = TRUE` 时 `extrapolated` 列标出这些时间步。ACL 拟合结果既没有可用的 TMB 对象、也没有保存的输入和设置时，没有渔获重量，`type = "weight"` 会报错。标题使用主题键 `relative_catch`，坐标轴标签使用 `xlab$year` 和 `ylab$relative_catch_number` 或 `ylab$relative_catch_weight`。

ACL and ALSCL are fitted to a survey index alone. Such a fit has no information on the absolute level of catch or of the fishing mortality rate, which depend on the assumed natural mortality rate and the assumed survey catchability (see `relative_catch()`). Only the trend should be compared. Both series are therefore divided by their mean over the same time steps, the y-axis label states that the values are divided by their mean, the subtitle gives the time steps of the mean, and a dotted horizontal line marks the value 1. No observation informs the fishing mortality rate in the terminal time step, so the model catch in that time step is a prediction, as it is in every time step from the last one with a survey observation on. The plot draws the line through these time steps dashed, with an open point at each of them, and says so in a caption, and `return_data = TRUE` marks them in the column `extrapolated`. For an ACL fit with neither a live TMB object nor the stored inputs and settings, catch in weight is unavailable and `type = "weight"` is an error. The title uses the theme key `relative_catch`; the axis labels use `xlab$year` and `ylab$relative_catch_number` or `ylab$relative_catch_weight`.

```r
plot_relative_catch (fit, observed = NULL, type = c("number", "weight"), years = NULL, 
    line_size = NULL, line_color = NULL, line_type = "solid", point_size = NULL, 
    observed_color = NULL, observed_name = "Reported catch", return_data = FALSE, title = NULL, 
    xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, 
    axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, 
    base_theme = NULL, title_hjust = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`. |
| `observed` | `NULL` | NULL，或上报渔获量的数据框，画成点。数据框须有 `year` 列（时间步，取 `fit$year` 中的值）和 `catch` 列（上报的渔获尾数或渔获重量，与 `type` 一致，单位不限）。不在拟合时间步内的行和渔获量缺失的行不画。`year` 与拟合某个时间步之差不超过一个时间步的百分之一时视为该时间步，所以写成三位小数的月份时间（2000.083）也能对上；同一时间步有两行会报错。 | NULL or a data frame of reported catch, drawn as points. It needs the columns `year` (the time step, as in `fit$year`) and `catch` (reported catch in numbers or in weight, to match `type`, in any unit). Rows of time steps that are not in the fit and rows with a missing catch are not drawn. A year matches a time step of the fit to within one hundredth of a time step, so monthly times written with three decimals (2000.083) match; two rows for one time step are an error. |
| `type` | `c("number", "weight")` | `"number"`（默认）为渔获尾数，`"weight"` 为渔获重量。不区分大小写。 | Character. `"number"` (default) for catch in numbers, `"weight"` for catch in weight. Letter case does not matter. |
| `years` | `NULL` | NULL，或计算均值所用的时间步，取 `fit$year` 中的值。NULL 使用拟合的全部时间步；给出 `observed` 时使用其中有上报渔获量的时间步。给出 `observed` 时，`years` 中没有上报渔获量的时间步不计入。数值与 `fit$year` 的匹配方式与 `observed` 的年份相同。 | NULL or the time steps over which the mean is calculated, as values of `fit$year`. NULL uses all time steps of the fit, or, with `observed`, the time steps of the fit that have a reported catch. With `observed`, time steps without a reported catch are left out of `years`. Values are matched to `fit$year` as the years of `observed` are. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置。 | Numeric or NULL. Line width. NULL inherits the global line_size setting. |
| `line_color` | `NULL` | 拟合序列的颜色；NULL 继承全局 catch_color，它为 NULL 时继承 line_color。 | Character or NULL. Color of the fitted series. NULL inherits the global catch_color setting, or line_color when that is NULL. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `point_size` | `NULL` | `observed` 的点的大小；NULL 继承全局 point_size（默认 2.5）。 | Numeric or NULL. Size of the points of `observed`; NULL inherits the global point_size setting (default 2.5). |
| `observed_color` | `NULL` | `observed` 的点的颜色；NULL 继承全局 observed_color。 | Character or NULL. Color of the points of `observed`; NULL inherits the global observed_color setting. |
| `observed_name` | `"Reported catch"` | 上报序列在图例中的名称；默认 "Reported catch"。 | Character. Name of the reported series in the legend. Default "Reported catch". |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表（见返回值）；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data (see Value). Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，时间轴在全局 x_breaks 至少有一个值落在轴上时继承它，年龄轴和体长轴在落在轴上的值至少跨越轴长一半时继承它（见 `acl_theme_set()`），否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting on an axis of the kind its values fit, a time axis when at least one of them lies on the axis and an age or length axis when those on the axis span at least half of it (see `acl_theme_set()`); otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回包含 `plot`、`data` 和 `observed` 的列表。`data` 是模型序列，列为 Year、relative 和 extrapolated；`observed` 是上报序列，列为 Year 和 relative，没有上报序列时为 NULL。

A ggplot object, or with `return_data = TRUE` a list with `plot`, `data` and `observed`. `data` is the model series with the columns Year, relative and extrapolated; `observed` is the reported series with the columns Year and relative, or NULL without a reported series.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_relative_catch(b)
# 与生成数据时的渔获重量比较趋势；实际应用中用上报渔获量 / Compare the trend with the catch in weight of the data-generating simulation; use reported catch in practice
simulated <- data.frame(year = b$year, catch = x$truth$CB)
plot_relative_catch(b, observed = simulated, type = "weight", observed_name = "Simulated catch")
```

![示例图 / Example figure: `plot_relative_catch(b, observed = simulated, type = "weight", observed_name = "Simulated catch")`](figures/ytf/relative_catch.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_relative_catch)。

<a id="plot_residuals"></a>
## `plot_residuals()`

按时间步或体长组绘制调查丰度指数的对数残差 / Plot log residuals of the survey index by time step or length bin

```r
plot_residuals (model_result, f = 0.4, line_color = NULL, smooth_color = NULL, hline_color = NULL, 
    line_size = NULL, facet_scales = "free", facet_ncol = NULL, facet_by = c("length", 
        "year"), resid_cap = NULL, return_data = FALSE, title = NULL, xlab = NULL, 
    ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, 
    strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, 
    title_hjust = NULL, ...)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | run_acl() 或 run_alscl() 的拟合结果，需保存 report 及观测信息。 | A fit from run_acl() or run_alscl(), retaining report and observation information. |
| `f` | `0.4` | loess 趋势线的跨度，为大于 0 且不超过 1 的数，即影响每个位置趋势的观测所占比例，越大越平滑；跨度至少包含五个观测。默认 0.4。 | Numeric greater than 0 and at most 1. Span of the loess trend, the proportion of the observations that influence the trend at each value; larger values smooth more. The span covers at least five observations. Default 0.4. |
| `line_color` | `NULL` | 残差线和点的颜色；NULL 继承全局 line_color 设置。 | Character or NULL. Color of the residual lines and points. NULL inherits the global line_color setting. |
| `smooth_color` | `NULL` | 趋势线（虚线）的颜色；NULL 继承全局 smooth_color 设置。 | Character or NULL. Color of the dashed trend lines. NULL inherits the global smooth_color setting. |
| `hline_color` | `NULL` | 零参考线的颜色；NULL 继承全局 hline_color 设置。 | Character or NULL. Color of the zero reference line. NULL inherits the global hline_color setting. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_by` | `c("length", "year")` | "length"（默认）每个体长组一个面板，横轴为时间；"year" 每个时间步一个面板，横轴为体长。不区分大小写。 | Character. "length" (default) draws one panel per length bin with time on the x axis; "year" draws one panel per time step with length on the x axis. Letter case does not matter. |
| `resid_cap` | `NULL` | 有限正数或 NULL。把画出的残差点和线截断在正负该值之间，并给出消息，说明被截断的残差个数及其体长组；NULL（默认）不截断。趋势线仍按未截断的残差拟合；`return_data = TRUE` 时 residual 列为残差，residual_drawn 列为画出的值。 | Finite positive number or NULL. Caps the residual points and lines drawn at plus and minus this value and prints a message with the number of capped residuals and their length bins; NULL (default) leaves them uncapped. The trend lines are fitted to the residuals as they are, and with `return_data = TRUE` the column residual holds the residuals and residual_drawn the values drawn. |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表，结构见返回值；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data, described under the return value. Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，时间轴在全局 x_breaks 至少有一个值落在轴上时继承它，体长轴在落在轴上的值至少跨越轴长一半时继承它（见 `acl_theme_set()`），否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting on the time axis when at least one of its values lies on the axis, and on the length axis when its values on the axis span at least half of it (see `acl_theme_set()`); otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `...` | 可选 / optional | 旧参数名 type，仍可使用但会给出警告。 | The former argument name type, accepted with a warning. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回列表，含图 `plot` 和绘图数据 `data`（`facet_by = "length"` 时列为 `residual`、`LengthGroup` 和 `year`，`facet_by = "year"` 时列为 `length`、`Year` 和 `residual`）。`residual` 为残差，`residual_drawn` 为画出的值，给出 `resid_cap` 时按它截断。

A ggplot object; with `return_data = TRUE`, a list with the plot `plot` and the plotted data `data` (columns `residual`, `LengthGroup` and `year` for `facet_by = "length"`; `length`, `Year` and `residual` for `facet_by = "year"`). `residual` holds the residuals and `residual_drawn` the values drawn, which are capped at `resid_cap` when it is given.

残差为观测的对数调查指数减去拟合的对数调查指数 `Elog_index`。`facet_by = "length"` 每个体长组一个面板，横轴为时间；`facet_by = "year"` 每个模型时间步一个面板（包括季度时间步），横轴为体长。除残差大小外，还应检查残差在时间和体长上的结构。

Residuals are the observed log survey index minus the fitted log index `Elog_index`. `facet_by = "length"` draws one panel per length bin with time on the x axis; `facet_by = "year"` draws one panel per model time step, including quarterly time steps, with length on the x axis. Look at the structure of the residuals over time and length as well as at their size.

每个面板内，缺失或排除的观测会断开残差线和趋势线，单个有效观测画成点。连续 2-5 个观测用直线拟合趋势，连续至少 6 个观测用 loess。即使 `resid_cap` 截断了画出的点和线，趋势仍按原始残差拟合。没有观测的体长组或时间步，其面板采用有观测面板的横轴范围。

Within each panel, a missing or excluded observation breaks the residual line and its trend, and a single observed value is drawn as a point. A run of 2-5 consecutive observations has a linear trend, and a run of 6 or more a loess trend. The trends are fitted to the residuals as they are, also when `resid_cap` caps the points and lines drawn. A panel of a length bin or time step without observations has the x range of the panels with observations.

图使用保存的 `observations`，因此显示的正观测与拟合时相同；没有 `observations` 的结果从其 TMB 对象 `obj` 的数据中读取观测，保留 `observations` 的结果移除 `obj` 后仍可绘图。缺失值和拟合时排除的零值不会变成观测或零残差，残差图上的空缺不表示拟合良好。

The plot uses the saved `observations`, so it shows the same positive observations as the fit; a fit without `observations` takes them from the data of its TMB object `obj`, and a fit that keeps `observations` can be plotted after `obj` is removed. Missing values and zeros excluded from the fit never become observations or zero residuals, so a gap in the plot is not a good fit.

两种布局都使用调用中给出的 `title`、`xlab`、`ylab` 和 `title_hjust`，例如 `plot_residuals(b, facet_by = "year", title = "Survey residuals", xlab = "Length (cm)", ylab = "Log residual", title_hjust = 0)`。网格线由 `acl_theme_set()` 的 `grid` 设置决定，从不画次网格线。

Both layouts use the `title`, `xlab`, `ylab` and `title_hjust` given in the call, for example `plot_residuals(b, facet_by = "year", title = "Survey residuals", xlab = "Length (cm)", ylab = "Log residual", title_hjust = 0)`. Grid lines follow the `grid` setting of `acl_theme_set()`; minor grid lines are never drawn.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_residuals(b, facet_by = "year")
```

![示例图 / Example figure: `plot_residuals(b, facet_by = "year")`](figures/ytf/residuals_year.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_residuals)。

<a id="plot_retro"></a>
## `plot_retro()`

绘制回溯性分析中使用全部数据的拟合与各轮拟合的估计值 / Plot the estimates of the full model (the fit to all time steps) and of each peel of a retrospective analysis

```r
plot_retro (retro_result, rho_digits = 4, rho_position = "top_right", rho_size = 3.5, 
    line_size = NULL, point_size = NULL, point_shape = 21, facet_scales = "free", 
    facet_ncol = NULL, facet_nrow = NULL, title = NULL, xlab = NULL, ylab = NULL, 
    font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, 
    strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, 
    title_hjust = NULL, palette = NULL, colors = NULL, ...)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `retro_result` | `必填 / required` | `retro_model()`、`retro_acl()` 或 `retro_alscl()` 返回的列表。 | A list returned by `retro_model()`, `retro_acl()` or `retro_alscl()`. |
| `rho_digits` | `4` | Mohn's rho 显示的小数位数，为 0 到 10 的整数，默认 4。 | Integer from 0 to 10. Number of decimals of the Mohn's rho label. Default 4. |
| `rho_position` | `"top_right"` | Mohn's rho 标注的位置，"top_right"（默认）、"top_left"、"bottom_right" 或 "bottom_left"。不区分大小写。 | Character. Position of the Mohn's rho label, "top_right" (default), "top_left", "bottom_right" or "bottom_left". Letter case does not matter. |
| `rho_size` | `3.5` | Mohn's rho 标注的文字大小，默认 3.5。 | Numeric. Text size of the Mohn's rho label. Default 3.5. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `point_size` | `NULL` | 点的大小；NULL 继承全局 point_size 设置（默认 2.5）。 | Numeric or NULL. Size of the points. NULL inherits the global point_size setting (default 2.5). |
| `point_shape` | `21` | 标出各轮最后一个估计值的点的形状编号，默认 21。 | Numeric. Shape of the points that mark the last estimate of each peel. Default 21. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_nrow` | `NULL` | 面板的行数。 | Integer or NULL. Number of rows of panels. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，全局 x_breaks 至少有一个值落在该坐标轴上才继承，否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting when at least one of its values lies on this axis; otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `palette` | `NULL` | 调色板名（"default"、"npg"、"aaas"、"nejm"、"lancet"、"jama"）；NULL 继承 acl_theme()。拟合多于调色板颜色时插值。在默认全局调色板下取 NULL 时，使用全部数据的拟合为橙色，较早的拟合为灰色，第一轮最深。名称可用唯一的缩写，例如用 "lan" 表示 "lancet"；其他值会报错。不区分大小写。 | Character or NULL. Palette name ("default", "npg", "aaas", "nejm", "lancet", "jama"); NULL inherits acl_theme(). The colors of the palette are interpolated when there are more fits than colors. With NULL under the default global palette, the full model is orange and the earlier fits are greys, darkest for the first peel. A unique abbreviation is accepted, such as "lan" for "lancet"; any other value is an error. Letter case does not matter. |
| `colors` | `NULL` | 每条线一种颜色，按数据最后一个时间步降序排列，或以该时间步命名；必须覆盖每条线。给出时不使用 palette。R 不能识别为颜色的值会报错，错误信息列出这些值。 | Character vector or NULL. Colors, one per fit, ordered by descending last time step of the data or named by it; every line needs a color. Given colors override palette. A value that R does not recognize as a color is an error, and the message names it. |
| `...` | 可选 / optional | 旧参数名 facet_col、facet_row，仍可使用但会给出警告。 | The former argument names facet_col and facet_row, accepted with a warning. |

**返回 / Returns:** ggplot 对象，可继续调整样式，或用 `acl_save_plot()` 保存。

A ggplot object, which can be styled further or saved with `acl_save_plot()`.

把每一轮最后的估计值与使用全部数据的拟合在同一时间步的估计值比较，除了平均 rho，也要看各条轨迹。Mohn's rho 的标注使用 `font_family`。

每条线是一次拟合，以其数据的最后一个时间步标识。年度时间步的图例标题为 "Terminal year"，更短的时间步为 "Terminal period"，季度时间步标为 "2019 Q4" 这样的形式，`peel_step` 大于 1 时也是如此（例如按年回溯的季度模型标为 "2004 Q4"）。默认颜色随回溯轮次固定，所以数据止于某个时间步的拟合不论其他拟合是否给出估计值都保持同一颜色。默认样式下使用全部数据的拟合为橙色并画在最上层，各轮为灰色，第一轮最深；其他调色板下按顺序使用该调色板的颜色。未通过收敛诊断（梯度、Hessian 和协方差矩阵、边界，以及是否有参数实际上已到极限）的拟合用虚线绘制，并增加 "Convergence diagnostics" 图例。没有估计值的拟合（例如拟合出错）仍留在图例中，标为 "(no estimates)"。副标题列出这两类拟合，每一行按 `acl_figure_size()` 建议的图宽换行，"2019 Q4" 这样的季度标签不会被拆开。Mohn's rho 不予给出的面板标为 "Mohn's rho not available"，图注说明请求的各轮中有多少轮有效，并提示查看拟合诊断。

Compare the last estimate of each peel with the full model at the same time step, and look at the whole trajectories as well as the mean rho. The Mohn's rho labels use `font_family`.

Each line is one fit and is identified by the last time step of its data. The legend is titled "Terminal year" for annual time steps and "Terminal period" for shorter ones, and quarterly time steps are labelled as in "2019 Q4", also when `peel_step` is above 1 (for example "2004 Q4" for annual peels of a quarterly model). Default colors follow the peel, so the fit with a given last time step has the same color whether or not another fit returned estimates. Under the default style the full model is orange and drawn on top, and the peels are greys, darkest for the first peel; under another palette its colors are used in order. A fit that failed the convergence diagnostics (gradient, Hessian and covariance matrix, bounds and parameters at their limit) is drawn with a dashed line, and a "Convergence diagnostics" legend is added. A requested fit without estimates, for example after a fit error, stays in the legend and is marked "(no estimates)". The subtitle names both kinds of fit; each of its lines is wrapped to fit the width that `acl_figure_size()` recommends, and a quarter label such as "2019 Q4" is not split. A panel whose Mohn's rho is withheld reads "Mohn's rho not available", and the caption states how many requested peels are valid and refers to the fit diagnostics.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_retro(rb, rho_digits = 3, rho_size = 3, point_size = 1)
```

![示例图 / Example figure: `plot_retro(rb, rho_digits = 3, rho_size = 3, point_size = 1)`](figures/ytf/retro_ALSCL.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_retro)

<a id="plot_ridges"></a>
## `plot_ridges()`

绘制各时间步观测与拟合的调查体长组成 / Plot observed and fitted survey length compositions by time step

```r
plot_ridges (model_result, ridges_alpha = 0.8, ridges_scale = NULL, palette = NULL, 
    title = NULL, xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, 
    axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, 
    x_breaks = NULL, base_theme = NULL, title_hjust = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果，或用 `save_assessment()` 保存且保留了观测的拟合结果。绘图使用拟合的对数调查丰度指数 `report$Elog_index`、观测 `observations`、`len_mid` 和 `year`。 | A fit from `run_acl()` or `run_alscl()`, or a fit saved with `save_assessment()` that keeps its observations. The plot uses the fitted log survey index `report$Elog_index`, the observations in `observations`, `len_mid` and `year`. |
| `ridges_alpha` | `0.8` | 山脊的透明度；默认 0.8。 | Numeric. Transparency of the ridges. Default 0.8. |
| `ridges_scale` | `NULL` | 山脊高度的倍数，须为一个有限正数或 NULL。NULL（默认）使最高的峰等于相邻两个时间步间距的 0.8 倍，只有一个观测体长组的时间步不参与这一计算。增大则山脊变高，减小则变平；体长组很多、各组比例很小时可以增大。 | One finite positive number or NULL. Multiplier of the ridge height. NULL (default) scales the ridges so that the tallest peak is 0.8 of the distance between two time steps; time steps with a single observed length bin do not set this scale. Increase it for taller ridges and decrease it for flatter ones, for example when many length bins make each proportion small. |
| `palette` | `NULL` | 按时间顺序的山脊填色。NULL（默认）跟随全局调色板，默认调色板下为由浅蓝到深蓝的渐变（与 `palette = "default"` 相同），其他全局调色板下（包括 "classic" 样式）为 "viridis"。也可给出 "viridis"、"cividis"、"plasma"、"ocean" 等渐变名称，"npg"、"aaas"、"nejm"、"lancet"、"jama" 等调色板名称，或两种及以上颜色组成的向量（插值到时间步的个数）。名称不区分大小写，也不能缩写：其他单个值（例如 "lan" 或一种颜色）给出提示信息，并使用 viridis 调色板。 | Character, character vector or NULL. Fill colors of the ridges, ordered by time. NULL (default) follows the global palette, giving a gradient from light blue to dark blue under the default palette (the same as `palette = "default"`) and "viridis" under any other global palette, including that of the "classic" style. Gradient names such as "viridis", "cividis", "plasma" or "ocean", the palette names "npg", "aaas", "nejm", "lancet" and "jama", or a vector of two or more colors, interpolated to the number of time steps, are also accepted. Letter case does not matter. Names are not abbreviated: any other single value, such as "lan" or one color, gives a message and the viridis palette. |
| `title` | `NULL` | 整张图的总标题。NULL（默认）使用全局 `ridges` 标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。两个面板保留各自的标题（全局键 `CatL_obs_length` 和 `CatL_est_length`），因此观测面板和拟合面板始终有标注。 | Character, FALSE or NULL. One title for the whole figure. NULL (default) uses the global `ridges` title, FALSE, NA or "" draws none, and a character string draws that string. The two panels keep their own titles, from the global `CatL_obs_length` and `CatL_est_length` keys, so observed and fitted panels stay labelled. See acl_theme_set(). |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 体长轴刻度的位置；NULL 时，全局 x_breaks 落在该体长轴上的值至少跨越轴长一半时继承它（见 `acl_theme_set()`），否则自动选择刻度。 | Numeric vector or NULL. Positions of the breaks of the length axis. NULL inherits the global x_breaks setting when its values on this length axis span at least half of it (see `acl_theme_set()`); otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |

**返回 / Returns:** patchwork 对象，包含观测面板和拟合面板，可用 `acl_save_plot()` 保存。用 `p[[1]]` 或 `p[[2]]` 取出单个面板。

A patchwork object holding the observed panel and the fitted panel, which can be saved with `acl_save_plot()`. Extract a panel with `p[[1]]` or `p[[2]]`.

左面板为观测的调查体长组成，右面板为拟合的调查体长组成，每个时间步的组成分别归一化为和等于 1。只有正观测计入，缺失值和拟合时排除的零值仍为缺失，没有观测的时间步不画观测山脊。观测组成只在该时间步有观测的体长组中计算，拟合组成覆盖全部体长组，因此两个面板比较的是分布的位置和离散程度，而不是确切的高度。只有一个观测体长组的时间步，其观测组成按定义为 1，画为位于最高山脊高度的点，不参与自动高度的计算。缺失或被排除的体长组会断开观测轮廓和填色，孤立的观测体长组画为位于其缩放后组成高度的点。

The left panel shows the observed and the right panel the fitted survey length composition of each time step; each composition is normalized to sum to 1 within its time step. Only positive observations count. Missing values and zeros excluded from the fit stay missing, and a time step without observations has no observed ridge. The observed composition of a time step is taken over its observed length bins and the fitted composition over all length bins, so the two panels compare the position and spread of each distribution, not the exact heights. A time step with a single observed length bin has an observed composition of 1 by construction; it is drawn as a point at the height of the tallest ridge and does not set the automatic height. Missing or excluded length bins break the observed outline and fill, and an isolated observed length bin is drawn as a point at its scaled composition height.

两个面板都覆盖模型的完整体长范围，最小或最大的体长组缺测、甚至全部观测缺失时也是如此，并使用相同的时间位置、纵轴范围和时间配色。自定义 `x_breaks` 和全局 `x_expand` 同时作用于两个面板。时间轴在年度拟合中显示整年（"2000"），在季度拟合中显示季度（"2000 Q2"），其他时间步保留小数标签。

Both panels cover the full length range of the model, also when the shortest or longest length bins or all observations are missing, and they share the time positions, the vertical range and the time colors. Custom `x_breaks` and the global `x_expand` apply to both panels. The time axis shows whole years for annual fits ("2000") and quarters for quarterly fits ("2000 Q2"); other time steps keep their decimal labels.

默认的填色渐变表示时间顺序，默认调色板下由浅蓝到深蓝，其他调色板下（包括 "classic" 样式）为 viridis。`"spectral"` 等 Brewer 调色板在只有两个时间步时也可使用。整张图只有一个总标题，取自 `title` 或全局 `ridges` 标题，两个面板保留各自的标题。

The default fill gradient follows time order, from light to dark blue under the default palette and viridis under any other palette, including that of the "classic" style. Brewer palettes such as `"spectral"` also work with two time steps. The figure has one title, from `title` or the global `ridges` title, and the two panels keep their own titles.

保留了 `observations` 和拟合报告的结果不需要活跃的 TMB 对象，移除 `obj` 后也可绘图；没有 `observations` 的结果从其 TMB 对象 `obj` 的数据中读取观测。组成在对数尺度上归一化，因此极大或极小的有限对数预测值也能绘制；非有限的预测值会报错。

A fit that keeps `observations` and its fitted report needs no live TMB object and can be plotted after `obj` is removed; a fit without `observations` takes them from the data of its TMB object `obj`. Compositions are normalized on the log scale, so very large or small finite log predictions are drawn; nonfinite predictions stop with an error.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_ridges(b)
```

![示例图 / Example figure: `plot_ridges(b)`](figures/ytf/ridges.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_ridges)。

<a id="plot_SSB"></a>
## `plot_SSB()`

绘制产卵生物量随时间的变化 / Plot spawning stock biomass over time

各模式的标题、坐标轴标签、时间轴刻度（`x_breaks`）和留白（`x_expand`）继承全局主题设置。标题键为 SSB、SBL 和 SBA，区间图在键名后加 `_se`；坐标轴标签为 `xlab$year` 和 `ylab$ssb`。调用中给出的 `title`、`xlab`、`ylab`、字体和线条参数优先。

Titles, axis labels, time-axis breaks (`x_breaks`) and expansion (`x_expand`) inherit the global theme settings. The title keys are SSB, SBL and SBA, with `_se` appended for interval plots, and the axis labels are `xlab$year` and `ylab$ssb`. A `title`, `xlab`, `ylab`, typography or line argument given in the call takes priority.

ALSCL 报告 SSB、SBL 和 SBA 及其标准误；ACL 报告 SSB 及其标准误和 SBL 的估计值，不报告 SBA。所请求的量或标准误不存在时函数报错。各组别与时间的矩阵按位置读取；矩阵的行名和列名只用于显示，绘图坐标来自 `model_result$year` 和 `model_result$len_label`。`se = TRUE` 时，每个绘图值都须有有限的估计值和有限、非负的标准误，否则函数报错；只画估计值时用 `se = FALSE`。

ALSCL reports SSB, SBL and SBA with standard errors. ACL reports SSB with standard errors and SBL estimates only; SBA is unavailable. A missing quantity or a missing standard error stops the function with an error. Group-by-time matrices are read by position. Their row and column names are only for display; the plotted coordinates come from `model_result$year` and `model_result$len_label`. With `se = TRUE`, every plotted value needs a finite estimate and a finite, nonnegative standard error, otherwise the function stops; use `se = FALSE` to plot the estimates alone.

面板中只有一个估计值时画成点。`se = TRUE` 时，该点用误差线表示 95% 区间（默认为对数正态区间，见 `interval`），因为只经过一个点的区间带没有宽度。点的大小取全局 point_size 设置，点取线条的颜色，误差线取区间的颜色。网格线由 `acl_theme_set()` 的 `grid` 设置决定。

A panel with only one estimate is drawn as a point. With `se = TRUE` an error bar shows its 95% interval (lognormal by default; see `interval`), because a band through one point has no width. The point size follows the global point_size setting; the point takes the color of the line and the error bar the color of the interval. Grid lines follow the `grid` setting of `acl_theme_set()`.

同时绘制两种成熟比例对应的 SSB 时，预测段都用点线，颜色区分两条曲线。单个估计值用实心点，预测值用空心点。

When both maturity schedules are shown, colors distinguish the two SSB series even where both prediction lines are dotted. A single estimate appears as a filled point and a prediction as an open point.

```r
plot_SSB (model_result, line_size = NULL, line_color = NULL, line_type = "solid", 
    se = FALSE, se_color = NULL, se_alpha = NULL, type = c("SSB", "SBL", "SBA"), 
    facet_ncol = NULL, facet_scales = "free", return_data = FALSE, title = NULL, 
    xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, 
    axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, 
    base_theme = NULL, title_hjust = NULL, interval = NULL, maturity_at_age = NULL, 
    weight_at_age = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果。 | A fit from `run_acl()` or `run_alscl()`. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `line_color` | `NULL` | 线条颜色；NULL 继承全局 stock_color，它为 NULL 时继承 line_color。 | Character or NULL. NULL inherits the global stock_color setting, or line_color when that is NULL. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `se` | `FALSE` | 是否用标准误绘制近似 95% 区间；默认 FALSE。 | Logical. Draw approximate 95% intervals from the standard errors. Default FALSE. |
| `se_color` | `NULL` | 区间颜色；NULL 取线条的颜色；若全局 se_color 设成了与调色板区间颜色不同的颜色，则取全局 se_color。 | Character or NULL. NULL takes the color of the line, or the global se_color when it was set to a color other than the band color of the palette. |
| `se_alpha` | `NULL` | 区间阴影的透明度；NULL 继承全局 se_alpha 设置（默认样式为 0.3，"classic" 为 0.2）。 | Numeric or NULL. Transparency of the interval band. NULL inherits the global se_alpha setting (0.3 under the default style, 0.2 under "classic"). |
| `type` | `c("SSB", "SBL", "SBA")` | "SSB" 为总产卵生物量，"SBL" 为各体长组的产卵生物量，"SBA" 为各年龄组的产卵生物量。不区分大小写，例如 "sbl" 与 "SBL" 相同。 | Character. "SSB" (total), "SBL" (at length) or "SBA" (at age). Default "SSB". Letter case does not matter, so "sbl" gives the same as "SBL". |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表（见返回值）；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data (see Value). Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，时间轴在全局 x_breaks 至少有一个值落在轴上时继承它，年龄轴和体长轴在落在轴上的值至少跨越轴长一半时继承它（见 `acl_theme_set()`），否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting on an axis of the kind its values fit, a time axis when at least one of them lies on the axis and an age or length axis when those on the axis span at least half of it (see `acl_theme_set()`); otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `interval` | `NULL` | `se = TRUE` 时绘制的 95% 区间。"lognormal" 为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，不会低于零；"wald" 为 `estimate +/- 1.96 * SE`，可能低于零。NULL 继承全局 `interval` 设置（默认 "lognormal"）。两种区间的点估计相同。不区分大小写。 | Character or NULL. The 95% interval drawn when `se = TRUE`. "lognormal" is `exp(log(estimate) +/- 1.96 * SE / estimate)` and stays above zero. "wald" is `estimate +/- 1.96 * SE` and can fall below zero. NULL inherits the global `interval` setting (default "lognormal"). Point estimates are the same for both. Letter case does not matter. |
| `maturity_at_age` | `NULL` | NULL（默认），或各年龄组的性成熟比例，写法与 `ssb_at_age()` 的 `maturity` 相同，即每个年龄组一个值的向量，或年龄组乘时间步的矩阵。`type = "SSB"` 时，把用这条按年龄给出的成熟曲线算出的 SSB 加画为虚线，并用图例区分两条序列；其他类型下给出会报错。 | NULL (default) or the proportion mature at age, given as `maturity` in `ssb_at_age()`, either a vector with one value per age class or a matrix by age class and time step. With `type = "SSB"`, the SSB from this maturity ogive by age is added as a dashed line, and a legend names the two series. It is an error with the other types. |
| `weight_at_age` | `NULL` | NULL，或各年龄平均体重，写法与 `ssb_at_age()` 的 `weight` 相同，与 `maturity_at_age` 一起使用。 | NULL or mean weight at age, as `weight` in `ssb_at_age()`, used with `maturity_at_age`. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回包含 `plot` 和绘图数据 `data` 的列表，`data` 的逻辑列 extrapolated 标出预测的时间步。

A ggplot object, or with `return_data = TRUE` a list with `plot` and the plotted values `data`, in which the logical column extrapolated marks the predicted time steps.

最后一个有调查观测的时间步之后的值都是预测值（见 `extract_estimates()`）。图中这些时间步画成虚线，每个时间步画一个空心点（给出 `maturity_at_age` 时画成点线，因为加画的序列是虚线），并在图注中说明。`return_data = TRUE` 返回的数据在 extrapolated 列中标出这些时间步。

The values after the last time step with a survey observation are predictions (see `extract_estimates()`). The plot draws these time steps as a dashed line with an open point at each of them (a dotted line with `maturity_at_age`, whose series is dashed), and a caption says so. The data returned with `return_data = TRUE` mark them in the column extrapolated.

模型按各体长组的性成熟比例计算 SSB。给出 `maturity_at_age` 时，图中加画 `ssb_at_age()` 按各年龄组的性成熟比例算出的 SSB（各年龄生物量乘以该年龄成熟比例后求和），用于与采用按年龄给出的成熟曲线的年龄结构评估比较。`se = TRUE` 的区间属于模型的 SSB，加画的序列没有标准误。两条序列的单位都是模型生物量，其水平取决于假定的调查可捕系数。不给 `maturity_at_age` 时只画模型的 SSB。

The models calculate SSB from the proportion mature at length. With `maturity_at_age`, the figure adds the SSB that `ssb_at_age()` calculates from maturity at age (the sum over age classes of biomass at age multiplied by the proportion mature at age), for a comparison with an age-based assessment that uses a maturity ogive by age. The interval of `se = TRUE` belongs to the SSB of the model; the added series has no standard error. Both series are in the unit of model biomass, whose level depends on the assumed survey catchability. Without `maturity_at_age` only the SSB of the model is drawn.

`se = TRUE` 时默认绘制对数正态区间。把正估计值的对数视为正态，其标准误为 SE / estimate（delta 方法），区间为 `exp(log(estimate) +/- 1.96 * SE / estimate)`，因此不会低于零。估计值及其标准误（SE）取自 `model_result$est_std`。`interval = "wald"` 或 `acl_theme_set(interval = "wald")` 给出对称区间 `estimate +/- 1.96 * SE`。使用对数正态区间时，恰为零的估计值（例如没有成熟个体的体长组的产卵生物量）取 Wald 上限，下限为零。如果拟合本身没有可靠地确定估计值，两种区间都不能弥补；使用区间前先检查拟合诊断。

With `se = TRUE` the default interval is lognormal. The log of a positive estimate is treated as normal with standard error SE / estimate (delta method), so the bounds are `exp(log(estimate) +/- 1.96 * SE / estimate)` and cannot fall below zero. The estimate and its standard error (SE) are those stored in `model_result$est_std`. `interval = "wald"`, or `acl_theme_set(interval = "wald")`, gives the symmetric interval `estimate +/- 1.96 * SE`. With the lognormal interval, an estimate of exactly zero, such as spawning stock biomass in a length bin with no mature fish, gets the Wald upper bound and a lower bound of zero. Neither interval corrects for a poorly determined fit; inspect the fit diagnostics before using the intervals.

年龄面板用 `model_result$age` 中的拟合年龄标注。最大的年龄组是附加年龄组（plus group），用加号标出，例如 "Age 15+"。没有年龄元数据的拟合结果使用位置标签 "Age bin 1"、"Age bin 2" 等。

Age panels are labelled with the fitted ages in `model_result$age`. The oldest age class is a plus group and is marked with a plus sign, for example "Age 15+". A fit without age metadata gets the position labels "Age bin 1", "Age bin 2" and so on.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_SSB(b, type = "SSB", se = TRUE)
```

![示例图 / Example figure: `plot_SSB(b, se = TRUE)`](figures/ytf/plot_SSB_SSB.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_SSB)。

<a id="plot_SSB_Rec"></a>
## `plot_SSB_Rec()`

绘制产卵生物量与补充量的关系 / Plot recruitment against spawning stock biomass

```r
plot_SSB_Rec (model_result, age_at_recruitment = NULL, point_size = NULL, point_color = NULL, 
    point_shape = 16, return_data = FALSE, title = NULL, xlab = NULL, ylab = NULL, 
    font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, 
    strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, 
    title_hjust = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | `run_acl()` 或 `run_alscl()` 的拟合结果，其 report 须含 SSB 和 Rec。 | A fit from `run_acl()` or `run_alscl()`; its report must contain SSB and Rec. |
| `age_at_recruitment` | `NULL` | 以年为单位的补充年龄，用于把 SSB 与之后的补充量配对。NULL（默认）取最小拟合年龄 `model_result$age[1]`，`rec.age = 1` 的年度拟合为 1 年，`rec.age = 0.25` 的季度拟合为一个季度；没有年龄元数据的拟合结果用 1 年。给定的值须非负，并且是模型 `growth_step` 的整数倍；0 表示同一时间步配对。 | Numeric or NULL. Recruitment age in years, used to pair SSB with later recruitment. NULL (default) uses the youngest fitted age `model_result$age[1]`, which is 1 year for an annual fit with `rec.age = 1` and one quarter for a quarterly fit with `rec.age = 0.25`; a fit without age metadata uses 1 year. A supplied value must be nonnegative and an exact multiple of the `growth_step` of the model; 0 pairs SSB and recruitment in the same time step. |
| `point_size` | `NULL` | 点的大小；NULL 继承全局 point_size 设置（默认 2.5）。 | Numeric or NULL. Size of the points. NULL inherits the global point_size setting (default 2.5). |
| `point_color` | `NULL` | 点的颜色；NULL 继承全局 point_color 设置。 | Character or NULL. Color of the points. NULL inherits the global point_color setting. |
| `point_shape` | `16` | 点的形状编号，见 base R 的 `?points`；默认 16（实心圆）。 | Numeric. Shape of the points, as in `?points` of base R. Default 16 (filled circle). |
| `return_data` | `FALSE` | TRUE 返回包含图和配对数据的列表（见返回值）；默认 FALSE。 | Logical. TRUE returns a list with the plot and the paired values (see Value). Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 产卵生物量轴刻度的位置，单位与产卵生物量相同；NULL 时自动选择刻度。全局 x_breaks 用于时间、年龄和体长轴，不用于产卵生物量轴。两个坐标轴的标签都使用千位分隔符（"28,000"）；在 `acl_figure_size()` 建议的尺寸下，相邻标签的间距会小于一个数字的宽度时，产卵生物量轴的自动刻度减少。 | Numeric vector or NULL. Positions of the breaks of the SSB axis, in the unit of SSB. NULL chooses the breaks automatically; the global x_breaks setting, which serves time, age and length axes, is not used on the SSB axis. The labels of both axes have thousands separators ("28,000"), and the SSB axis gets fewer automatic breaks when neighbouring labels would be closer than the width of one digit at the size that `acl_figure_size()` recommends. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回包含 `plot` 和 `data` 的列表，`data` 是配对的 SSB 和补充量（列 SSB 和 Rec，以及标出预测补充量的 extrapolated）。

A ggplot object, or with `return_data = TRUE` a list with `plot` and `data`, the paired values of SSB and recruitment (columns SSB and Rec, and extrapolated, which marks predicted recruitment).

最后一个有调查观测的时间步之后的补充量是预测值（见 `extract_estimates()`）。与这样的补充量配对的点画成空心点，并在图注中说明。`return_data = TRUE` 返回的数据在 extrapolated 列中标出这些点。

Recruitment after the last time step with a survey observation is a prediction (see `extract_estimates()`). The points of such recruitment are drawn as open points, and a caption says so. The data returned with `return_data = TRUE` mark them in the column extrapolated.

两个坐标轴的标签都使用千位分隔符，例如 "28,000"。在 `acl_figure_size()` 建议的尺寸下，相邻标签的间距会小于一个数字的宽度时，产卵生物量轴的自动刻度减少；`x_breaks` 给出的刻度按原样使用。

The labels of both axes have thousands separators, as in "28,000". The SSB axis gets fewer automatic breaks when neighbouring labels would be closer than the width of one digit at the size that `acl_figure_size()` recommends; breaks given in `x_breaks` are used as given.

某一时间步的补充量是最小拟合年龄的尾数，所以每个 SSB 值与 `age_at_recruitment` 年之后的补充量配对。默认 NULL 取最小拟合年龄；该年龄不是时间步的整数倍时，取最接近的整数个时间步，并用消息说明。给定的值除以拟合的 `growth_step`，在规则时间网格上须为整数个时间步。季度数据中，0.25 表示滞后一个时间步，1 表示滞后四个时间步。允许零滞后；负值、非有限值和非整数个时间步的滞后会报错。没有 `growth_step` 的拟合结果使用其时间步的间隔，没有时间元数据时用 1 年。

Recruitment in a time step is the number of fish at the youngest fitted age, so each SSB value is paired with the recruitment `age_at_recruitment` years later. The default NULL uses the youngest fitted age; if that age is not a whole number of time steps, the nearest whole number of steps is used and a message says so. A supplied value is divided by the `growth_step` of the fit and must give a whole number of time steps on a regular time grid. With quarterly data, 0.25 means a lag of one time step and 1 a lag of four. A lag of zero is allowed; negative, nonfinite and fractional lags are errors. A fit without `growth_step` uses the spacing of its time steps, and one year when it has no time metadata.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_SSB_Rec(b, age_at_recruitment = 1)
```

![示例图 / Example figure: `plot_SSB_Rec(b, age_at_recruitment = 1)`](figures/ytf/SSB_Rec.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_SSB_Rec)。

<a id="plot_self_test"></a>
## `plot_self_test()`

绘制 self_test() 所得估计值的相对误差 / Plot the relative errors of a self-test

上图按时间序列给出各时间步相对误差的中位数（线）和两个百分位数之间的带，下图给出各估计参数的中位数和同样的百分位数，虚线表示误差为零。相对误差为（估计值 - 真值）/ |真值|，以百分比表示，所以不论真值的符号，正值都表示高估。只画通过收敛诊断（梯度、Hessian 和协方差矩阵、边界，以及是否有参数实际上已到极限）的重新拟合，副标题给出画出的个数。参数取 `extract_parameters()` 的自然尺度，并用文字命名，例如 `log_Linf` 写作 "Asymptotic length (Linf)"；真值为零的参数没有相对误差，不画。`return_data = TRUE` 返回的数据中，`parameter` 列为参数的代码名，`Parameter` 列为文字名称。标题使用主题键 `self_test`，坐标轴标签使用 `xlab$year` 和 `ylab$relative_error`。标题和副标题按整幅图对齐，而不是按面板对齐，只画一部分时也是如此。

The upper panels show, for each time series, the median relative error by time step (line) and a band between two percentiles; the lower panel shows the median and the same percentiles for each estimated parameter. A dashed line marks no error. The relative error is (estimate - true value) / |true value|, in percent, so a positive value is an overestimate whatever the sign of the true value. Only refits that pass the convergence diagnostics (gradient, Hessian and covariance matrix, bounds and parameters at their limit) are drawn, and the subtitle gives their number. Parameters are on the natural scale of `extract_parameters()` and are named in words, for example "Asymptotic length (Linf)" for `log_Linf`; a parameter whose true value is zero has no relative error and is not drawn. In the data returned with `return_data = TRUE`, the column `parameter` holds the code name and `Parameter` the name in words. The title uses the theme key `self_test`; the axis labels use `xlab$year` and `ylab$relative_error`. The title and the subtitle are aligned with the whole figure, not with the panels, also when only one part is drawn.

```r
plot_self_test (x, what = c("both", "series", "parameters"), probs = c(0.1, 0.9), line_size = NULL, 
    line_color = NULL, se_color = NULL, se_alpha = NULL, point_size = NULL, facet_ncol = NULL, 
    facet_scales = "free_y", return_data = FALSE, title = NULL, xlab = NULL, ylab = NULL, font_family = NULL, 
    title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, 
    legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, title_hjust = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `x` | `必填 / required` | `self_test()` 返回的对象。 | An `alscl_self_test` object from `self_test()`. |
| `what` | `c("both", "series", "parameters")` | "both"（默认）把时间序列画在参数之上；"series" 或 "parameters" 只画其中一部分。不区分大小写。 | "both" (default) draws the time series above the parameters; "series" or "parameters" draws one part. Letter case does not matter. |
| `probs` | `c(0.1, 0.9)` | 带的下、上百分位对应的两个概率，默认第 10 和第 90 百分位数。 | Two probabilities, the lower and upper percentiles of the band; default the 10th and 90th percentiles. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置。 | Numeric or NULL. Line width. NULL inherits the global line_size setting. |
| `line_color` | `NULL` | 中位数线和点的颜色；NULL 继承全局 line_color。 | Color of the median line and points; NULL inherits the global line_color setting. |
| `se_color` | `NULL` | 带的颜色；NULL 继承全局 se_color。 | Color of the band; NULL inherits the global se_color setting. |
| `se_alpha` | `NULL` | 带的不透明度；NULL 继承全局 se_alpha。 | Opacity of the band; NULL inherits the global se_alpha setting. |
| `point_size` | `NULL` | 参数中位数点的大小；NULL 继承全局 point_size。 | Size of the median point of each parameter; NULL inherits the global point_size setting. |
| `facet_ncol` | `NULL` | 时间序列分面的列数；NULL 按面板数选择。 | Numeric or NULL. Columns of the time-series panels; NULL chooses them from the number of panels. |
| `facet_scales` | `"free_y"` | 时间序列各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"，默认 "free_y"。不区分大小写。 | Character. Axis scales of the time-series panels, "fixed", "free", "free_x" or "free_y". Default "free_y". Letter case does not matter. |
| `return_data` | `FALSE` | TRUE 同时返回绘图数据，结构见返回值。 | Logical. TRUE also returns the plotted data; see the value. Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 相对误差轴的标签；NULL 使用全局主题设置。 | Character or NULL. Label of the relative-error axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，时间轴在全局 x_breaks 至少有一个值落在轴上时继承它，年龄轴和体长轴在落在轴上的值至少跨越轴长一半时继承它（见 `acl_theme_set()`），否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting on an axis of the kind its values fit, a time axis when at least one of them lies on the axis and an age or length axis when those on the axis span at least half of it (see `acl_theme_set()`); otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |

**返回 / Returns:** ggplot 对象（`what = "both"` 时为 patchwork）；`return_data = TRUE` 时返回列表，含 `plot`、`series` 和 `parameters`（画出的中位数和百分位数，单位为 %）。

A ggplot object (a patchwork for `what = "both"`), or a list with `plot`, `series` and `parameters` (the plotted medians and percentiles, in percent) when `return_data = TRUE`.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
st <- self_test(a, nsim = 5, seed = 20261101)
plot_self_test(st)
plot_self_test(st, what = "series", probs = c(0.05, 0.95))
```

![示例图 / Example figure: `plot_self_test(st)`](figures/workflows/self-test.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_self_test)。

<a id="plot_survey_catchability"></a>
## `plot_survey_catchability()`

绘制拟合所用的调查可捕系数 / Plot the survey catchability used in a fit

图中画出 ACL 或 ALSCL 拟合所用的调查可捕系数，即各体长组的可捕系数（随时间变化时按时间步分线），或给定了各年龄组的调查选择性时的这些选择性数值。调查可捕系数是输入，不是估计值。

The figure shows the survey catchability that a fitted ACL or ALSCL model used, either catchability at length, by time step when it changes over time, or survey selectivity at age when it was supplied. Survey catchability is an input and is not estimated.

各体长组的可捕系数是由 `sel_L50` 和 `sel_L95` 给出的 logistic 曲线，或用 `survey_q` 直接给定的数值，图中把各体长组的数值直接相连。`survey_q` 按体长和时间步给定且各时间步不同时，每条不同的曲线画一条线，图例给出各曲线适用的时间步。没有保存输入和设置的拟合使用其 TMB 对象数据中的可捕系数，有按体长和时间步给出的 `log_q_LY` 时取它，否则取 `log_q`，从 0 起的每个值都画出，包括大于 1 的值。`type = "age"` 画各年龄组的调查选择性（`survey_q_age`）；拟合没有这一输入时报错。某一体长组的调查丰度指数，等于该体长组的可捕系数乘以各年龄组的调查选择性与该体长组中各年龄组尾数之积的和，所以体长组的可捕系数对所有年龄组相同。可捕系数的水平和曲线下降的部分是假设。调查指数不能确定它们，而估计丰度的水平取决于它们。`plot_compare_selectivity()` 把两次拟合的各体长组可捕系数画在一个面板中。标题使用主题键 `survey_q` 和 `survey_q_age`，坐标轴标签使用 `xlab$length` 或 `xlab$age` 以及 `ylab$survey_q` 或 `ylab$survey_q_age`。

Catchability at length is the logistic curve from `sel_L50` and `sel_L95`, or the values supplied as `survey_q`; the values of the length bins are connected directly. When `survey_q` was supplied by length and time step and differs among time steps, one line is drawn for each distinct curve, and the legend gives the time steps of each curve. A fit without stored inputs and settings uses the catchability in the data of its live TMB object, `log_q_LY` by length and time step when present and `log_q` otherwise, and draws every value from zero up, including values above one. `type = "age"` draws survey selectivity at age (`survey_q_age`) and is an error for a fit without this input. The survey index at length is catchability at length multiplied by the sum, over age classes, of the survey selectivity at age times numbers at length and age, so catchability at length is one input for all age classes. The level and the descending limb of the catchability curve are assumptions. The survey index does not inform them, and the level of the estimated abundance depends on them. `plot_compare_selectivity()` draws catchability at length of two fits in one panel. The titles use the theme keys `survey_q` and `survey_q_age`; the axis labels use `xlab$length` or `xlab$age`, and `ylab$survey_q` or `ylab$survey_q_age`.

当图例列出的年份较多时，年份会分行显示，便于查阅每条曲线对应的调查年份。

Long lists of years in the legend wrap across lines so that the years assigned to each curve remain visible.

```r
plot_survey_catchability (fit, type = c("length", "age"), line_size = NULL, line_color = NULL, 
    line_type = "solid", point_size = NULL, return_data = FALSE, title = NULL, xlab = NULL, 
    ylab = NULL, font_family = NULL, title_size = NULL, axis_title_size = NULL, 
    axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, 
    base_theme = NULL, title_hjust = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`. |
| `type` | `c("length", "age")` | `"length"`（默认）画各体长组的调查可捕系数，横轴为体长组中点；`"age"` 画各年龄组的调查选择性（`survey_q_age`），横轴为年龄，拟合没有这一输入时报错。不区分大小写。 | Character. `"length"` (default) draws survey catchability at length against the length-bin midpoints; `"age"` draws survey selectivity at age (`survey_q_age`) against age and is an error for a fit without this input. Letter case does not matter. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置。 | Numeric or NULL. Line width. NULL inherits the global line_size setting. |
| `line_color` | `NULL` | 线和点的颜色；NULL 继承全局 line_color 设置。各体长组的可捕系数随时间变化时，各线使用全局调色板的颜色。 | Character or NULL. Color of the line and points. NULL inherits the global line_color setting. When catchability at length changes over time, the lines take the colors of the global palette. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `point_size` | `NULL` | 体长组或年龄组上的点的大小；NULL 继承全局 point_size 设置（默认 2.5）。 | Numeric or NULL. Size of the points at the length bins or age classes; NULL inherits the global point_size setting (default 2.5). |
| `return_data` | `FALSE` | TRUE 返回包含图和绘图数据的列表，结构见返回值；默认 FALSE。 | Logical. TRUE returns a list with the plot and the plotted data, described under the return value. Default FALSE. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，时间轴在全局 x_breaks 至少有一个值落在轴上时继承它，年龄轴和体长轴在落在轴上的值至少跨越轴长一半时继承它（见 `acl_theme_set()`），否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting on an axis of the kind its values fit, a time axis when at least one of them lies on the axis and an age or length axis when those on the axis span at least half of it (see `acl_theme_set()`); otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |

**返回 / Returns:** ggplot 对象；`return_data = TRUE` 时返回含 `plot` 和绘图数据 `data` 的列表，`data` 含 Length（或 Age）和 Value 列，可捕系数随时间变化时另有 Curve 列。

A ggplot object; with `return_data = TRUE`, a list with `plot` and the plotted `data`, which has the columns Length (or Age) and Value, and Curve when catchability changes over time.

绘图时，函数将调查可捕系数保留 15 位有效数字后再对曲线分组，以免浮点数表示的微小差异导致标签重复。

The function groups curves after rounding catchability to 15 significant digits, so small differences in floating-point representation do not create duplicate labels.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_survey_catchability(b)
# 各体长组的可捕系数数值 / The catchability of each length bin
head(plot_survey_catchability(b, return_data = TRUE)$data)
```

![示例图 / Example figure: `(plot_natural_mortality(b, title = "Natural mortality rate") + expand_limits(y = 0)) | plot_survey_catchability(b, point_size = 1.5, title = "Survey catchability at length")`](figures/ytf/inputs.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_survey_catchability)。

<a id="plot_VB"></a>
## `plot_VB()`

绘制 von Bertalanffy 曲线或拟合尾数给出的各年龄组平均体长 / Plot mean length at age from the von Bertalanffy curve or the fitted numbers

图中画出拟合模型各年龄的平均体长。画什么取决于模型，因为生长参数在 ACL 和 ALSCL 中含义不同。对 ACL 拟合，`Linf`、`vbk` 和 `t0` 是种群各年龄平均体长的 von Bertalanffy（VB）曲线的参数，图中画这条曲线并标注 `Linf` 和 `k`，`t0` 是体长为零时的理论年龄。对 ALSCL 拟合，`Linf` 和 `k` 决定各体长组的平均生长增量，`Linf`、`k` 和 `t0` 决定补充个体的平均体长，它们不是各年龄平均体长曲线的参数。此时图中画由拟合的按体长和年龄划分的尾数算出的各年龄平均体长（`length_at_age()`），取各时间步的均值，不标注 `Linf` 和 `k`。

The figure shows mean length at age of a fitted model. What is drawn depends on the model, because the growth parameters have different meanings in ACL and ALSCL. For an ACL fit, `Linf`, `vbk` and `t0` are the parameters of a von Bertalanffy (VB) curve of mean length at age in the population; the figure shows this curve with an annotation of `Linf` and `k`, and `t0` is the theoretical age at zero length. For an ALSCL fit, `Linf` and `k` set the mean growth increment at length, and `Linf`, `k` and `t0` set the mean length of recruits; they are not the parameters of a curve of mean length at age. The figure then shows mean length at age calculated from the fitted numbers at length and age (`length_at_age()`), averaged over the time steps, without an annotation of `Linf` and `k`.

`basis = "survey"` 改用调查口径（各体长组的尾数乘以拟合所用的各体长组调查可捕系数），与调查中采集的年龄鉴定资料比较时用这一口径；此时 ACL 拟合也按年龄-体长转换矩阵计算各年龄平均体长。`years` 选择求均值的时间步。`observed` 给出年龄鉴定得到的各年龄平均体长，画成点，可带标准差或区间。`parameter_curve = TRUE` 把由 `Linf`、`k` 和 `t0` 计算的曲线画成虚线参考线，图例和图注说明它的含义。原始结构下，它是第一个时间步各年龄的平均体长，也是各时间步补充个体的平均体长。`se = TRUE` 的区间属于这条曲线。模型不报告由拟合尾数算出的平均体长的标准误，所以只要求区间而不画这条曲线时，函数给出警告，不画区间。ALSCL 拟合要画区间时，请加上 `parameter_curve = TRUE`，画出这条曲线及其区间。

`basis = "survey"` uses the survey basis (numbers at length multiplied by the survey catchability at length used in the fit); use it to compare with age readings of fish caught in the survey. An ACL fit then also shows mean length at age from its age-length transition matrix. `years` selects the time steps of the mean. `observed` supplies mean length at age from age readings, drawn as points, with an optional standard deviation or interval. `parameter_curve = TRUE` adds the curve computed from `Linf`, `k` and `t0` as a dashed reference line; the legend and the caption name it. With the original structure, it is the mean length at age in the first time step and the mean length of recruits in every time step. The interval of `se = TRUE` belongs to this curve. The model reports no standard error for mean length at age from the fitted numbers, so a request for an interval without the curve gives a warning and draws no interval. For an ALSCL fit, add `parameter_curve = TRUE` to draw this curve with its interval.

每个体长组用其中点代表，包括没有下限的第一个体长组和没有上限的最后一个体长组。某年龄组有较多个体落在第一个或最后一个体长组时，其平均体长会偏向该组的中点。与年龄鉴定资料比较时，先把鉴定个体的体长归入模型的体长组，再用体长组中点求各年龄平均体长，两者才按同样的方法计算。

Each length bin is represented by its midpoint, including the first bin, which has no lower bound, and the last bin, which has no upper bound. Where a large share of an age class lies in the first or the last length bin, its mean length is drawn toward the midpoint of that bin. For a comparison with age readings, assign the lengths of the aged fish to the length bins of the model and average the bin midpoints, so that both means are calculated in the same way.

对 ACL 的 VB 曲线，`age_range = NULL` 使用拟合年龄范围，没有年龄信息的结果使用 1-25 龄，自动起点不早于 `t0`；显式范围必须是有限、递增且起点不早于 `t0` 的二元向量。对由尾数算出的平均体长，`age_range = NULL` 画全部年龄组，显式范围选取其中的年龄组，起点可以早于 `t0`。参数标注遵守 `text_size`、`text_color` 和 `font_family`。纵轴标签继承 `ylab$growth`；软件包中没有体长单位，请在 `ylab` 中给出，例如 `ylab = "Length (cm)"`。缺少年龄、时间步、体长组中点或按体长和年龄划分的尾数时，ALSCL 结果会报错。

For the VB curve of an ACL fit, `age_range = NULL` uses the fitted age range, or ages 1-25 for results without age metadata, and the automatic lower endpoint is at least `t0`. An explicit range must be a finite increasing pair starting at or after `t0`. For mean length at age from the numbers, `age_range = NULL` draws all age classes and an explicit range selects the age classes within it; it may start before `t0`. The parameter annotation honors `text_size`, `text_color` and `font_family`. The y-axis label inherits `ylab$growth`; the package holds no unit for length, so give it in `ylab`, for example `ylab = "Length (cm)"`. An ALSCL result without ages, time steps, length-bin midpoints or numbers at length and age is an error.

自动选择的年龄轴刻度标出所画的第一个和最后一个年龄，`observed` 中的年龄鉴定资料或 von Bertalanffy 曲线（ACL 拟合的曲线或 `parameter_curve = TRUE` 的参考线）的 `age_range` 超出拟合年龄时也是如此，例如 `plot_VB(a, age_range = c(1, 25))` 标出 1 和 25。

The automatic age axis labels the first and the last age drawn, also when the age readings in `observed`, or the `age_range` of a von Bertalanffy curve (that of an ACL fit, or the reference line of `parameter_curve = TRUE`), reach beyond the fitted ages; `plot_VB(a, age_range = c(1, 25))`, for example, labels 1 and 25.

`ylab` 在所有模式生效；生长参数的协方差不可用或无法使用，或 Linf、k 和 t0 都被固定时，`se = TRUE` 会给出警告，不画区间，图中保留给出的全部标签、坐标轴设置、文字样式和主题选项。

`ylab` is honored in every mode; when the growth covariance is unavailable or unusable, or Linf, k and t0 are all fixed, `se = TRUE` gives a warning and draws no interval; the figure keeps all supplied labels, axis settings, text styles and theme options.

```r
plot_VB (model_result, age_range = NULL, line_size = NULL, line_color = NULL, line_type = "solid", 
    se = FALSE, se_color = NULL, se_alpha = NULL, se_type = c("ribbon", "errorbar"), 
    text_color = "black", text_size = 3.5, title = NULL, xlab = NULL, ylab = NULL, 
    font_family = NULL, title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, 
    strip_text_size = NULL, legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, 
    title_hjust = NULL, observed = NULL, basis = c("population", "survey"), years = NULL, 
    parameter_curve = FALSE, point_size = NULL, observed_color = NULL, 
    observed_name = "Age readings")
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `model_result` | `必填 / required` | ACL 或 ALSCL 的拟合结果。画 VB 曲线只需要 report 中的 Linf、vbk 和 t0；由尾数算平均体长需要 `run_acl()` 或 `run_alscl()` 的结果，或用 `save_assessment()` 保存的拟合结果。 | A fitted ACL or ALSCL result. The von Bertalanffy curve needs a "report" component with "Linf", "vbk" and "t0"; mean length at age from the fitted numbers needs a result of `run_alscl()` or `run_acl()`, or a fit saved with `save_assessment()`. |
| `age_range` | `NULL` | 对 ACL 的 VB 曲线，NULL 采用拟合年龄范围，没有年龄信息的结果使用 1-25 龄，自动起点不早于 t0；显式范围须有限、递增且起点不早于 t0。对由尾数算出的平均体长，NULL 画全部年龄组，显式范围选取其中的年龄组。 | For the von Bertalanffy curve of an ACL fit, NULL uses the fitted ages, or ages 1-25 for results without age metadata, with an automatic lower end no earlier than t0; explicit ranges must be finite increasing pairs starting at or after t0. For mean length at age from the fitted numbers, NULL uses all age classes and an explicit range selects the age classes within it. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `line_color` | `NULL` | 曲线的颜色；NULL 继承全局 line_color 设置。 | Character or NULL. Color of the curve. NULL inherits the global line_color setting. |
| `line_type` | `"solid"` | 线型，如 "solid" 或 "dashed"；默认 "solid"。 | Character. Line type, such as "solid" or "dashed". Default "solid". |
| `se` | `FALSE` | 是否画由 Linf、k 和 t0 计算的曲线的 95% 置信区间（delta 法）。对 ACL 拟合是图中曲线的区间；对 ALSCL 拟合，区间画在 `parameter_curve = TRUE` 的参考线周围。 | Logical. Whether to draw the 95% confidence interval of the curve computed from Linf, k and t0 (delta method). Default FALSE. For an ACL fit it is the interval of the figure; for an ALSCL fit it is drawn around the reference line when `parameter_curve = TRUE`. |
| `se_color` | `NULL` | 区间阴影或误差线的颜色；NULL 继承全局 se_color 设置。 | Character or NULL. Color of the interval ribbon or error bars. NULL inherits the global se_color setting. |
| `se_alpha` | `NULL` | 区间阴影的透明度；NULL 继承全局 se_alpha（默认样式为 0.3，"classic" 为 0.2）。误差线不透明，除非给出 se_alpha。 | Numeric or NULL. Transparency of the interval ribbon; NULL inherits the global se_alpha setting (0.3 under the default style, 0.2 under "classic"). Error bars are opaque unless se_alpha is given. |
| `se_type` | `c("ribbon", "errorbar")` | 区间的画法，"ribbon"（阴影）或 "errorbar"（误差线）。误差线画在 age_range 内的拟合年龄（model_result$age）上；没有年龄元数据的结果，或范围内没有拟合年龄时，画在每个绘图年龄上。不区分大小写。 | Character. Style of the interval, "ribbon" (shaded area) or "errorbar" (error bars). Error bars are drawn at the fitted ages in model_result$age that lie within age_range. Results saved without age metadata, and ranges that contain no fitted age, use every plotted age. Default is "ribbon". Letter case does not matter. |
| `text_color` | `"black"` | 生长参数标注文字的颜色；默认 "black"。 | Character. Color of the growth-parameter annotation. Default "black". |
| `text_size` | `3.5` | 生长参数标注文字的大小，用于所有显示方式；默认 3.5。 | Numeric. Size of the growth-parameter annotation in all display modes. Default 3.5. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 年龄轴刻度的位置；NULL 时，全局 x_breaks 落在该年龄轴上的值至少跨越轴长一半时继承它（见 `acl_theme_set()`），否则自动选择刻度，并标出所画的第一个和最后一个年龄。 | Numeric vector or NULL. Positions of the breaks of the age axis. NULL inherits the global x_breaks setting when its values on this age axis span at least half of it (see `acl_theme_set()`); otherwise the breaks are chosen automatically, and the first and the last age drawn are labelled. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `observed` | `NULL` | NULL，或年龄鉴定得到的各年龄平均体长数据框，画成点。须有 `age`（龄）和 `mean_length` 两列，可另有 `sd_length`（或 `sd`），画成均值上下各一个标准差的线段，或 `lower` 和 `upper`，画成区间线段，以及 `year`（时间步）。每行画一个点。给出 `years` 时只画这些时间步的行，没有时间步的行总是画出。 | NULL or a data frame of observed mean length at age from age readings, drawn as points. It needs the columns `age` (years) and `mean_length`, and may have `sd_length` (or `sd`), drawn as bars of one standard deviation on each side of the mean, or `lower` and `upper`, drawn as the bars of an interval, and `year` (the time step). Every row is drawn as one point. With `years`, only the rows of those time steps are drawn; rows without a time step are always drawn. |
| `basis` | `c("population", "survey")` | `"population"`（默认）为种群口径的各年龄平均体长；`"survey"` 为调查口径，即各体长组的尾数先乘以拟合所用的各体长组调查可捕系数；与调查中采集的年龄鉴定资料比较时用这一口径。此时 ACL 拟合按年龄-体长转换矩阵画各年龄平均体长，不画描述种群的 VB 曲线。不区分大小写。 | Character. `"population"` (default) gives mean length at age in the population, and `"survey"` mean length at age in the survey catch, with numbers at length multiplied by the survey catchability at length used in the fit. Use `"survey"` to compare with age readings of fish caught in the survey. For an ACL fit, `"survey"` draws mean length at age from the age-length transition matrix in place of the von Bertalanffy curve, which describes the population. Letter case does not matter. |
| `years` | `NULL` | NULL（全部时间步），或对由尾数算出的平均体长求均值的时间步，取 `model_result$year` 中的值。不改变 ACL 的 VB 曲线。数值和 `observed` 的 `year` 与拟合某个时间步之差不超过一个时间步的百分之一时视为该时间步，所以写成三位小数的月份时间（2000.083）也能对上。 | NULL (all time steps) or the time steps over which mean length at age from the fitted numbers is averaged, as values of `model_result$year`. It does not change the von Bertalanffy curve of an ACL fit. A value, or a `year` of `observed`, matches a time step of the fit to within one hundredth of a time step, so monthly times written with three decimals (2000.083) match. |
| `parameter_curve` | `FALSE` | 对 ALSCL 拟合，以及 `basis = "survey"` 的 ACL 拟合，是否加画由 Linf、k 和 t0 计算的曲线作为虚线参考线，并在图例和图注中说明。对 ACL 的 VB 曲线没有作用。 | Logical. For an ALSCL fit, and for an ACL fit with `basis = "survey"`, whether to add the curve computed from Linf, k and t0 as a dashed reference line, named in the legend and explained in the caption. It has no effect on the von Bertalanffy curve of an ACL fit. |
| `point_size` | `NULL` | 观测点的大小；NULL 继承全局 point_size（默认 2.5）。 | Numeric or NULL. Size of the observed points; NULL inherits the global point_size setting (default 2.5). |
| `observed_color` | `NULL` | 观测点的颜色；NULL 继承全局 observed_color。 | Character or NULL. Color of the observed points; NULL inherits the global observed_color setting. |
| `observed_name` | `"Age readings"` | 观测点在图例中的名称。 | Character. Name of the observed points in the legend. Default is "Age readings". |

**返回 / Returns:** ggplot 对象，可继续调整样式，或用 `acl_save_plot()` 保存。

A ggplot object, which can be styled further or saved with `acl_save_plot()`.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
plot_VB(b)
# 模拟的年龄鉴定资料；体长先归入模型体长组 / Simulated age readings; each length is assigned to its model length bin
set.seed(42)
ref <- data.frame(Age = rep(1:15, each = 5))
ref$Length <- VB_func(60, 0.2, 1/60, ref$Age) + stats::rnorm(nrow(ref), sd = 2)
ref$Mid <- b$len_mid[findInterval(ref$Length, b$len_border) + 1]
readings <- data.frame(age = 1:15, mean_length = as.numeric(tapply(ref$Mid, ref$Age, mean)),
    sd_length = as.numeric(tapply(ref$Mid, ref$Age, sd)))
plot_VB(b, observed = readings, parameter_curve = TRUE)
```

![示例图 / Example figure: `plot_VB(b, observed = readings, parameter_curve = TRUE)`](figures/ytf/VB.png)

[查看实际 YTF 图和解读 / Rendered YTF examples](PLOT_GALLERY.md#plot_VB)。

<a id="retro_acl"></a>
## `retro_acl()`

对 ACL 拟合做回溯性分析 / Run a retrospective analysis of an ACL fit

```r
retro_acl (nyear = 5, data.CatL, data.wgt, data.mat, rec.age, nage, M, sel_L50, sel_L95, 
    parameters = NULL, parameters.L = NULL, parameters.U = NULL, map = NULL, len_mid = NULL, 
    len_border = NULL, plot = FALSE, line_size = NULL, point_size = NULL, point_shape = 21, 
    facet_scales = "free", facet_ncol = NULL, facet_nrow = NULL, train_times = 1, 
    title = NULL, xlab = NULL, ylab = NULL, font_family = NULL, title_size = NULL, 
    axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL, legend_text_size = NULL, 
    x_breaks = NULL, base_theme = NULL, title_hjust = NULL, rho_digits = 4, rho_position = "top_right", 
    rho_size = 3.5, ncores = 1, ...)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `nyear` | `5` | 回溯的轮数，默认 5。每一轮删除的时间步数由 `retro_model()` 的 peel_step 决定（默认 1）。 | Integer. Number of retrospective peels. Default 5. The number of time steps that each peel removes follows the peel_step argument of `retro_model()` (default 1). |
| `data.CatL` | `必填 / required` | 调查指数表（首列为体长标签，其余各列为时间步），或 `run_acl()`、`run_alscl()` 使用的输入列表，例如 `retro_acl(x, nyear = 3)`。 | Survey index table (length labels followed by one column per time step), or the input list used by `run_acl()` or `run_alscl()`, as in `retro_acl(x, nyear = 3)`. |
| `data.wgt` | `必填 / required` | 体重表，体长组和时间步与调查指数表相同。 | Weight table, with the same length bins and time steps as the survey index table. |
| `data.mat` | `必填 / required` | 成熟比例表，取值在 0 到 1 之间，体长组和时间步与调查指数表相同。 | Maturity table, with values between 0 and 1 and the same length bins and time steps as the survey index table. |
| `rec.age` | `必填 / required` | 补充年龄，单位为年。 | Recruitment age in years. |
| `nage` | `必填 / required` | 年龄组数。附加年龄组（plus group）包括达到或超过该组起始年龄的个体。 | Number of age classes. The last class, the plus group, holds the fish of its starting age and older. |
| `M` | `必填 / required` | 每个模型时间步的自然死亡系数；可取的形式见 `retro_model()`。 | Natural mortality rate per model time step; see `retro_model()` for its forms. |
| `sel_L50` | `必填 / required` | 调查可捕系数达到 0.5 的体长。 | Length at 50 percent survey catchability. |
| `sel_L95` | `必填 / required` | 调查可捕系数达到 0.95 的体长，必须大于 sel_L50。 | Length at 95 percent survey catchability, greater than sel_L50. |
| `parameters` | `NULL` | 命名的参数初值列表，采用优化时使用的变换尺度（对数或 logit 尺度）。 | Named list of starting values on the working scale (log or logit). |
| `parameters.L` | `NULL` | 命名的参数下界列表，采用优化时使用的变换尺度。 | Named list of lower bounds on the working scale. |
| `parameters.U` | `NULL` | 命名的参数上界列表，采用优化时使用的变换尺度。 | Named list of upper bounds on the working scale. |
| `map` | `NULL` | TMB 的 map 列表，用法同 `run_acl()`；NULL 使用模型默认的 map。`dev_log_R` 和 `dev_log_F` 的 map 按完整数据给出，每一轮保留其所留时间步的各项。只有对应过程的标准差和相关系数也被固定时，这两个 map 中的固定项或共享水平才可用；否则拟合失败，调用报错停止。 | Named list of TMB factor maps, as in `run_acl()`; NULL uses the default map of the model. The maps of `dev_log_R` and `dev_log_F` cover the complete data, and each peel keeps the entries of the time steps it retains. Fixed entries or ties in these two maps work only when the standard deviation and correlations of that process are fixed too; otherwise the fits fail and the call stops with an error. |
| `len_mid` | `NULL` | 每个体长组的中点，个数与数据行数相同。 | Midpoints of the length bins, one per row of the data. |
| `len_border` | `NULL` | 体长组的内部边界，比体长组数少一个。 | Interior boundaries of the length bins, one fewer than the number of bins. |
| `plot` | `FALSE` | TRUE 在结果中附带图；没有有限估计值时警告并返回 plot = NULL，fit_diagnostics 和 errors 仍保留。 | Logical. TRUE adds the plot to the result. When no finite estimates are available, plot is NULL and a warning is given; fit_diagnostics and errors remain available. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `point_size` | `NULL` | 点的大小；NULL 继承全局 point_size 设置（默认 2.5）。 | Numeric or NULL. Size of the points. NULL inherits the global point_size setting (default 2.5). |
| `point_shape` | `21` | 标出各轮最后一个估计值的点的形状编号，默认 21。 | Numeric. Shape of the points that mark the last estimate of each peel. Default 21. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_nrow` | `NULL` | 面板的行数。 | Integer or NULL. Number of rows of panels. |
| `train_times` | `1` | 从每组初值出发连续优化的次数；不增加初值的组数。 | Positive integer. Number of successive optimization passes from each set of starting values; it does not add sets of starting values. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，全局 x_breaks 至少有一个值落在该坐标轴上才继承，否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting when at least one of its values lies on this axis; otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `rho_digits` | `4` | 0 到 10 的整数，Mohn's rho 显示的小数位数，默认 4；`plot = TRUE` 时在任何拟合之前检查。 | Integer from 0 to 10. Number of decimals of the Mohn's rho label. Default 4. With `plot = TRUE` it is checked before any fit. |
| `rho_position` | `"top_right"` | Mohn's rho 标注的位置，"top_right"（默认）、"top_left"、"bottom_right" 或 "bottom_left"。不区分大小写。 | Character. Position of the Mohn's rho label, "top_right" (default), "top_left", "bottom_right" or "bottom_left". Letter case does not matter. |
| `rho_size` | `3.5` | Mohn's rho 标注的文字大小，默认 3.5。 | Numeric. Text size of the Mohn's rho label. Default 3.5. |
| `ncores` | `1` | 使用全部数据的拟合和各轮回溯使用的 socket 工作进程数，默认 1。多于一个时，使用全部数据的拟合与各轮在同一批中运行，估计值与单进程相同。输入列表中拟合用的 ncores 不用于回溯，须在调用中给出；每次拟合内部依次从其 nstarts 组初值出发优化。 | Integer. Number of socket workers for the full model (the fit to all time steps) and the peels. Default 1. With more than one worker, the full model and the peels run in one batch, with the same estimates as with one worker. The ncores stored in an input list is not used, so give this argument in the call. Each fit runs the optimization from its nstarts sets of starting values one after another. |
| `...` | 可选 / optional | 传给 `retro_model()` 的其他参数，例如 `retro_end`、`peel_step`、`nstarts`、`framework` 或 `silent`。给出的 model 或 model_type 与本函数的模型相同时被忽略，指向另一个模型时报错。 | Other arguments of `retro_model()`, such as `retro_end`, `peel_step`, `nstarts`, `framework` or `silent`. A model or model_type that names the model of this function is ignored; one that names the other model is an error. |

**返回 / Returns:** 与 `retro_model()` 返回的列表相同，含 results、last_points、rho_by_peel、rho_text、raw_rho_text、fit_diagnostics、errors、model_type、workers、nstarts、peel_step，`plot = TRUE` 时还有 plot；各元素的含义见 `retro_model()`。

The list that `retro_model()` returns, with results, last_points, rho_by_peel, rho_text, raw_rho_text, fit_diagnostics, errors, model_type, workers, nstarts, peel_step and, with `plot = TRUE`, plot; `retro_model()` describes each element.

`retro_acl()` 以 `model_type = "acl"` 调用 `retro_model()`。它接受拟合函数使用的输入列表，例如 `retro_acl(x, nyear = 3)`；这里没有列出的 `retro_model()` 参数，如 `peel_step`、`nstarts`、`silent` 或 `F_structure`，通过 `...` 传入。各轮的截短方式、Mohn's rho 所需的收敛诊断、`fit_diagnostics` 中的记录以及对 `map` 的限制见 `retro_model()`。

使用全部数据的拟合和每一轮都报错时，调用报错停止，并给出各次拟合的报错信息；只要有一次拟合返回结果，就照常返回，失败记录在 `fit_diagnostics` 和 `errors` 中。只有使用全部数据的拟合和每一轮都通过收敛诊断时，`rho_text$Rho` 才给出值。

`retro_acl()` calls `retro_model()` with `model_type = "acl"`. It takes the input list of the fitting functions, as in `retro_acl(x, nyear = 3)`, and passes the arguments of `retro_model()` that are not listed here, such as `peel_step`, `nstarts`, `silent` or `F_structure`, through `...`. `retro_model()` describes how the peels are made, the convergence diagnostics that Mohn's rho requires, the records in `fit_diagnostics` and the restrictions on `map`.

When the full model (the fit to all time steps) and every peel stop with an error, the call stops with an error that quotes their messages; when at least one fit returns, the result is returned with the failures recorded in `fit_diagnostics` and `errors`. `rho_text$Rho` gives a value only when the full model and every peel pass the convergence diagnostics.

在 ACL 中，若 `map` 固定了 `log_Linf`，而 `parameters` 未指定其值，每轮都沿用全部数据的拟合所用的取值。这样即使最大个体只出现在最后一次调查中，渐近体长也保持不变。若释放 `log_Linf`，各轮仍可分别估计它。

In ACL, if `map` fixes `log_Linf` and `parameters` supplies no value for it, every peel uses the value from the full model. The asymptotic length then stays fixed even if the largest fish occur only in the last survey. When `log_Linf` is free, each peel can still estimate its own value.

每一轮的估计参数都采用全部数据的拟合所用的优化器上下界。ACL 中 Linf 的默认上下界可能由调查丰度指数导出；采用全部数据的拟合所用的上下界后，它们不随删除的时间步而改变。拟合由输入导出的其他上下界取决于第一个时间步的 M、年龄或体长组，每一轮都保留这些输入。

Every peel uses the optimizer bounds of the full model for the estimated parameters. In ACL the default bounds of Linf can come from the survey index, and with the bounds of the full model they do not change as time steps are removed. The other bounds that a fit derives from its inputs depend on M in the first time step, the ages or the length bins, which every peel keeps.

默认情况下，使用全部数据的拟合止于最后一个有正调查观测值的时间步。若截去末尾的时间步，函数会发出警告。`fit_diagnostics$positive_removed` 给出每轮比上一轮多移除的正观测值个数。若任一轮没有移除正观测值，默认不报告总体 Mohn’s ρ，可查看 `RawRho`。如需沿用原时间范围并将这些轮次计入计算，请设置 `retro_end = "last_step"`。

By default, the full model ends at the last time step with a positive survey observation. The function warns if it trims trailing steps. `fit_diagnostics$positive_removed` counts the positive observations removed since the preceding peel. If any peel removes none, inspect `RawRho`. The default withholds the overall Mohn’s ρ in that case. To keep the original calendar and include empty peels in the calculation, set `retro_end = "last_step"`.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
ra <- retro_acl(x, nyear = 3)
ra$fit_diagnostics
ra$rho_text
```

![示例图 / Example figure: `plot_retro(retro_acl(x, nyear = 3), rho_digits = 3, rho_size = 3, point_size = 1)`](figures/ytf/retro_ACL.png)

<a id="retro_alscl"></a>
## `retro_alscl()`

对 ALSCL 拟合做回溯性分析 / Run a retrospective analysis of an ALSCL fit

```r
retro_alscl (nyear = 5, data.CatL, data.wgt, data.mat, rec.age, nage, M, sel_L50, sel_L95, 
    growth_step = NULL, ...)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `nyear` | `5` | 回溯的轮数，默认 5。每一轮删除的时间步数由 `retro_model()` 的 peel_step 决定（默认 1）。 | Integer. Number of retrospective peels. Default 5. The number of time steps that each peel removes follows the peel_step argument of `retro_model()` (default 1). |
| `data.CatL` | `必填 / required` | 调查指数表（首列为体长标签，其余各列为时间步），或 `run_acl()`、`run_alscl()` 使用的输入列表，例如 `retro_alscl(x, nyear = 3)`。 | Survey index table (length labels followed by one column per time step), or the input list used by `run_acl()` or `run_alscl()`, as in `retro_alscl(x, nyear = 3)`. |
| `data.wgt` | `必填 / required` | 体重表，体长组和时间步与调查指数表相同。 | Weight table, with the same length bins and time steps as the survey index table. |
| `data.mat` | `必填 / required` | 成熟比例表，取值在 0 到 1 之间，体长组和时间步与调查指数表相同。 | Maturity table, with values between 0 and 1 and the same length bins and time steps as the survey index table. |
| `rec.age` | `必填 / required` | 补充年龄，单位为年。 | Recruitment age in years. |
| `nage` | `必填 / required` | 年龄组数。附加年龄组（plus group）包括达到或超过该组起始年龄的个体。 | Number of age classes. The last class, the plus group, holds the fish of its starting age and older. |
| `M` | `必填 / required` | 每个模型时间步的自然死亡系数；可取的形式见 `retro_model()`。 | Natural mortality rate per model time step; see `retro_model()` for its forms. |
| `sel_L50` | `必填 / required` | 调查可捕系数达到 0.5 的体长。 | Length at 50 percent survey catchability. |
| `sel_L95` | `必填 / required` | 调查可捕系数达到 0.95 的体长，必须大于 sel_L50。 | Length at 95 percent survey catchability, greater than sel_L50. |
| `growth_step` | `NULL` | 每个时间步包含的年数（季度数据为 0.25）；NULL 时，rec.age 小于 1 取 rec.age，否则取 1，与 `run_alscl()` 相同；输入列表给出它自己的值。 | Length of a time step in years (0.25 for quarterly data). NULL uses rec.age when it is below 1, otherwise 1, as in `run_alscl()`; an input list supplies its own value. |
| `...` | 可选 / optional | 传给 `retro_model()` 的其他参数，例如 `retro_end`、`peel_step`、`nstarts`、`framework` 或 `silent`。给出的 model 或 model_type 与本函数的模型相同时被忽略，指向另一个模型时报错。 | Other arguments of `retro_model()`, such as `retro_end`, `peel_step`, `nstarts`, `framework` or `silent`. A model or model_type that names the model of this function is ignored; one that names the other model is an error. |

**返回 / Returns:** 与 `retro_model()` 返回的列表相同，含 results、last_points、rho_by_peel、rho_text、raw_rho_text、fit_diagnostics、errors、model_type、workers、nstarts、peel_step，`plot = TRUE` 时还有 plot；各元素的含义见 `retro_model()`。

The list that `retro_model()` returns, with results, last_points, rho_by_peel, rho_text, raw_rho_text, fit_diagnostics, errors, model_type, workers, nstarts, peel_step and, with `plot = TRUE`, plot; `retro_model()` describes each element.

`retro_alscl()` 以 `model_type = "alscl"` 调用 `retro_model()`。它接受拟合函数使用的输入列表，例如 `retro_alscl(x, nyear = 3)`；这里没有列出的 `retro_model()` 参数，如 `peel_step`、`nstarts`、`silent` 或 `F_structure`，通过 `...` 传入。各轮的截短方式、Mohn's rho 所需的收敛诊断、`fit_diagnostics` 中的记录以及对 `map` 的限制见 `retro_model()`。

使用全部数据的拟合和每一轮都报错时，调用报错停止，并给出各次拟合的报错信息；只要有一次拟合返回结果，就照常返回，失败记录在 `fit_diagnostics` 和 `errors` 中。只有使用全部数据的拟合和每一轮都通过收敛诊断时，`rho_text$Rho` 才给出值。

`retro_alscl()` calls `retro_model()` with `model_type = "alscl"`. It takes the input list of the fitting functions, as in `retro_alscl(x, nyear = 3)`, and passes the arguments of `retro_model()` that are not listed here, such as `peel_step`, `nstarts`, `silent` or `F_structure`, through `...`. `retro_model()` describes how the peels are made, the convergence diagnostics that Mohn's rho requires, the records in `fit_diagnostics` and the restrictions on `map`.

When the full model (the fit to all time steps) and every peel stop with an error, the call stops with an error that quotes their messages; when at least one fit returns, the result is returned with the failures recorded in `fit_diagnostics` and `errors`. `rho_text$Rho` gives a value only when the full model and every peel pass the convergence diagnostics.

默认情况下，使用全部数据的拟合止于最后一个有正调查观测值的时间步。若截去末尾的时间步，函数会发出警告。`fit_diagnostics$positive_removed` 给出每轮比上一轮多移除的正观测值个数。若任一轮没有移除正观测值，默认不报告总体 Mohn’s ρ，可查看 `RawRho`。如需沿用原时间范围并将这些轮次计入计算，请设置 `retro_end = "last_step"`。

By default, the full model ends at the last time step with a positive survey observation. The function warns if it trims trailing steps. `fit_diagnostics$positive_removed` counts the positive observations removed since the preceding peel. If any peel removes none, inspect `RawRho`. The default withholds the overall Mohn’s ρ in that case. To keep the original calendar and include empty peels in the calculation, set `retro_end = "last_step"`.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
rb <- retro_alscl(x, nyear = 3)
rb$fit_diagnostics
rb$rho_text
```

![示例图 / Example figure: `plot_retro(retro_alscl(x, nyear = 3), rho_digits = 3, rho_size = 3, point_size = 1)`](figures/ytf/retro_ALSCL.png)

<a id="retro_model"></a>
## `retro_model()`

对 ACL 或 ALSCL 拟合做回溯性分析 / Run a retrospective analysis of an ACL or ALSCL fit

```r
retro_model (nyear = 5, data.CatL, data.wgt, data.mat, rec.age, nage, M, sel_L50 = NULL,
    sel_L95 = NULL, model_type = c("acl", "alscl"), growth_step = NULL, parameters = NULL,
    parameters.L = NULL, parameters.U = NULL, map = NULL, len_mid = NULL, len_border = NULL,
    len_lower = NULL, len_upper = NULL, train_times = 1, ncores = 1, silent = FALSE,
    plot = FALSE, line_size = NULL, point_size = NULL, point_shape = 21, facet_scales = "free",
    facet_ncol = NULL, facet_nrow = NULL, title = NULL, xlab = NULL, ylab = NULL, font_family = NULL,
    title_size = NULL, axis_title_size = NULL, axis_text_size = NULL, strip_text_size = NULL,
    legend_text_size = NULL, x_breaks = NULL, base_theme = NULL, title_hjust = NULL,
    rho_digits = 4, rho_position = "top_right", rho_size = 3.5, F_structure = c("group_year",
        "year"), polish = TRUE, zero_action = c("missing", "error"), control = list(),
    nstarts = 1, model = NULL, peel_step = 1, structure = list(), start_spread = 0.15,
    t0_lower = 0, survey_q = NULL, survey_q_age = NULL, bounds = c("default", "wide"),
    retro_end = c("last_observed", "last_step"), framework = NULL, ...)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `nyear` | `5` | 回溯轮数，默认 5。每一轮比上一轮多删除 peel_step 个模型时间步；默认 peel_step = 1 时，每轮删除一个时间步（季度数据为一个季度）。 | Integer. Number of retrospective peels. Default is 5. Each successive peel removes peel_step further model time steps. With the default peel_step = 1, one peel removes one model time step (one quarter for quarterly data). |
| `data.CatL` | `必填 / required` | 调查指数表（首列为体长标签，其余各列为时间步），或 `run_acl()`、`run_alscl()` 使用的输入列表，例如 `retro_acl(x, nyear = 3)`。 | Survey index table (length labels followed by one column per time step), or the input list used by `run_acl()` or `run_alscl()`, as in `retro_acl(x, nyear = 3)`. |
| `data.wgt` | `必填 / required` | 体重表，体长组和时间步与调查指数表相同。 | Weight table, with the same length bins and time steps as the survey index table. |
| `data.mat` | `必填 / required` | 成熟比例表，取值在 0 到 1 之间，体长组和时间步与调查指数表相同。 | Maturity table, with values between 0 and 1 and the same length bins and time steps as the survey index table. |
| `rec.age` | `必填 / required` | 补充年龄，单位为年。 | Recruitment age in years. |
| `nage` | `必填 / required` | 年龄组数。附加年龄组（plus group）包括达到或超过该组起始年龄的个体。 | Number of age classes. The last class, the plus group, holds the fish of its starting age and older. |
| `M` | `必填 / required` | 每个模型时间步的自然死亡系数，可取 `run_acl()` 或 `run_alscl()` 接受的任何形式。按年龄和时间步的矩阵按完整数据的时间步每步一列；每一轮使用它所保留的时间步对应的各列。以按体长和时间步的矩阵给出的 survey_q 同样处理。 | Natural mortality rate per model time step, in one of the forms that `run_acl()` or `run_alscl()` accepts. A matrix by age and time step has one column per time step of the complete data; each peel uses the columns of the time steps that it keeps. The same holds for survey_q given as a matrix by length and time step. |
| `sel_L50` | `NULL` | 调查可捕系数达到 0.5 的体长。给出 survey_q 时为 NULL。 | Length at 50 percent survey catchability. NULL when survey_q is supplied. |
| `sel_L95` | `NULL` | 调查可捕系数达到 0.95 的体长，必须大于 sel_L50。给出 survey_q 时为 NULL。 | Length at 95 percent survey catchability. NULL when survey_q is supplied. |
| `model_type` | `c("acl", "alscl")` | 拟合的模型，"acl"（默认）或 "alscl"。不区分大小写。 | Character. Model to fit, "acl" (default) or "alscl". Letter case does not matter. |
| `growth_step` | `NULL` | 每个时间步包含的年数（季度数据为 0.25）；NULL 时，rec.age 小于 1 取 rec.age，否则取 1。 | Length of a time step in years (0.25 for quarterly data). NULL uses rec.age when it is below 1, otherwise 1. |
| `parameters` | `NULL` | 命名的参数初值列表，采用优化时使用的变换尺度（对数或 logit 尺度）。 | Named list of starting values on the working scale (log or logit). |
| `parameters.L` | `NULL` | 命名的参数下界列表，采用优化时使用的变换尺度。 | Named list of lower bounds on the working scale. |
| `parameters.U` | `NULL` | 命名的参数上界列表，采用优化时使用的变换尺度。 | Named list of upper bounds on the working scale. |
| `map` | `NULL` | TMB 的 map 列表，用法同 `run_acl()`；NULL 使用模型默认的 map。`dev_log_R` 和 `dev_log_F` 的 map 按完整数据给出，每一轮保留其所留时间步的各项。只有对应过程的标准差和相关系数也被固定时，这两个 map 中的固定项或共享水平才可用；否则拟合失败，调用报错停止。 | Named list of TMB factor maps, as in `run_acl()`; NULL uses the default map of the model. The maps of `dev_log_R` and `dev_log_F` cover the complete data, and each peel keeps the entries of the time steps it retains. Fixed entries or ties in these two maps work only when the standard deviation and correlations of that process are fixed too; otherwise the fits fail and the call stops with an error. |
| `len_mid` | `NULL` | 每个体长组的中点，个数与数据行数相同。 | Midpoints of the length bins, one per row of the data. |
| `len_border` | `NULL` | 体长组的内部边界，比体长组数少一个。 | Interior boundaries of the length bins, one fewer than the number of bins. |
| `len_lower` | `NULL` | 已弃用，将被移除。ALSCL 每组下界；首项必须为 `-Inf`，其余项须等于 len_border，因此该参数不能改变拟合。 | Deprecated; it will be removed. Optional lower bin boundaries (ALSCL only). The first entry must be `-Inf` and the remaining entries must match len_border, so the argument cannot change a fit. |
| `len_upper` | `NULL` | 已弃用，将被移除。ALSCL 每组上界；末项必须为 `Inf`，其余项须等于 len_border，因此该参数不能改变拟合。 | Deprecated; it will be removed. Optional upper bin boundaries (ALSCL only). The final entry must be `Inf` and the preceding entries must match len_border, so the argument cannot change a fit. |
| `train_times` | `1` | 从每组初值出发连续优化的次数；不增加初值的组数。 | Positive integer. Number of successive optimization passes from each set of starting values; it does not add sets of starting values. |
| `ncores` | `1` | 使用全部数据的拟合和各轮回溯使用的 socket 工作进程数，默认 1。多于一个时，使用全部数据的拟合与各轮在同一批中运行，估计值与单进程相同。输入列表中拟合用的 ncores 不用于回溯，须在调用中给出；每次拟合内部依次从其 nstarts 组初值出发优化。 | Integer. Number of socket workers for the full model (the fit to all time steps) and the peels. Default 1. With more than one worker, the full model and the peels run in one batch, with the same estimates as with one worker. The ncores stored in an input list is not used, so give this argument in the call. Each fit runs the optimization from its nstarts sets of starting values one after another. |
| `silent` | `FALSE` | TRUE 不显示进度信息；收敛诊断的警告仍会给出。默认 FALSE。与 `run_acl()` 相同，C++ 编译器的输出不会被屏蔽，它在编译模型时出现。 | Logical. TRUE suppresses the progress messages; warnings about the convergence diagnostics still appear. Default FALSE. As in `run_acl()`, the output of the C++ compiler is not suppressed; it appears when a model is compiled. |
| `plot` | `FALSE` | TRUE 在结果中附带图；没有有限估计值时警告并返回 plot = NULL，fit_diagnostics 和 errors 仍保留。 | Logical. TRUE adds the plot to the result. When no finite estimates are available, plot is NULL and a warning is given; fit_diagnostics and errors remain available. |
| `line_size` | `NULL` | 线宽；NULL 继承全局 line_size 设置（默认样式为 1，"classic" 为 1.5）。全局设置保持样式的值时，超过四个面板的分面图使用更细的线。 | Numeric or NULL. Line width. NULL inherits the global line_size setting (1 under the default style, 1.5 under "classic"). While that setting keeps the value of the style, facets of more than four panels draw thinner lines. |
| `point_size` | `NULL` | 点的大小；NULL 继承全局 point_size 设置（默认 2.5）。 | Numeric or NULL. Size of the points. NULL inherits the global point_size setting (default 2.5). |
| `point_shape` | `21` | 标出各轮最后一个估计值的点的形状编号，默认 21。 | Numeric. Shape of the points that mark the last estimate of each peel. Default 21. |
| `facet_scales` | `"free"` | 各面板坐标轴的尺度，可为 "fixed"、"free"、"free_x" 或 "free_y"。不区分大小写。 | Character. Axis scales of the panels, "fixed", "free", "free_x" or "free_y". Letter case does not matter. |
| `facet_ncol` | `NULL` | 面板的列数；NULL（默认）按面板数选择，例如 15 个面板排成 5 × 3，23 个排成 6 × 4。 | Integer or NULL. Number of columns of panels. NULL chooses it from the number of panels, for example 5 × 3 for 15 panels and 6 × 4 for 23. |
| `facet_nrow` | `NULL` | 面板的行数。 | Integer or NULL. Number of rows of panels. |
| `title` | `NULL` | NULL（默认）画默认标题；FALSE、NA 或 "" 不画标题；字符串按原样画出。默认标题和 show_title 设置见 `acl_theme_set()`。 | NULL (default) draws the default title, FALSE, NA or "" draws no title, and a character string draws that string; see `acl_theme_set()` for the default titles and the show_title setting. |
| `xlab` | `NULL` | 横轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the x axis. NULL uses the global theme setting. |
| `ylab` | `NULL` | 纵轴标签；NULL 使用全局主题设置。 | Character or NULL. Label of the y axis. NULL uses the global theme setting. |
| `font_family` | `NULL` | 文字的字体，须为本机已安装的字体；NULL 使用全局主题设置（默认 "sans"）。 | Character or NULL. Font family of the text, which must be installed on the computer. NULL uses the global theme setting (default "sans"). |
| `title_size` | `NULL` | 图标题的字号（pt）；NULL 使用全局主题设置（默认 14）。 | Numeric or NULL. Size of the plot title in pt. NULL uses the global theme setting (default 14). |
| `axis_title_size` | `NULL` | 坐标轴标题的字号（pt）；NULL 使用全局主题设置（默认 12）。 | Numeric or NULL. Size of the axis titles in pt. NULL uses the global theme setting (default 12). |
| `axis_text_size` | `NULL` | 坐标轴刻度文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the axis tick labels in pt. NULL uses the global theme setting (default 10). |
| `strip_text_size` | `NULL` | 分面标签的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the panel labels in pt. NULL uses the global theme setting (default 10). |
| `legend_text_size` | `NULL` | 图例文字的字号（pt）；NULL 使用全局主题设置（默认 10）。 | Numeric or NULL. Size of the legend text in pt. NULL uses the global theme setting (default 10). |
| `x_breaks` | `NULL` | 横轴刻度的位置；NULL 时，全局 x_breaks 至少有一个值落在该坐标轴上才继承，否则自动选择刻度。 | Numeric vector or NULL. Positions of the x-axis breaks. NULL inherits the global x_breaks setting when at least one of its values lies on this axis; otherwise the breaks are chosen automatically. |
| `base_theme` | `NULL` | 基础 ggplot2 主题的名称，如 "bw"、"minimal" 或 "theme_bw"；NULL 使用全局主题设置。不区分大小写。 | Character or NULL. Name of the base ggplot2 theme, such as "bw", "minimal" or "theme_bw". NULL uses the global theme setting. Letter case does not matter. |
| `title_hjust` | `NULL` | 标题的水平位置，0 为左对齐，0.5 为居中，1 为右对齐；NULL 使用全局主题设置。 | Numeric or NULL. Horizontal position of the title, 0 for left, 0.5 for centered and 1 for right. NULL uses the global theme setting. |
| `rho_digits` | `4` | 0 到 10 的整数，Mohn's rho 显示的小数位数，默认 4；`plot = TRUE` 时在任何拟合之前检查。 | Integer from 0 to 10. Number of decimals of the Mohn's rho label. Default 4. With `plot = TRUE` it is checked before any fit. |
| `rho_position` | `"top_right"` | Mohn's rho 标注的位置，"top_right"（默认）、"top_left"、"bottom_right" 或 "bottom_left"。不区分大小写。 | Character. Position of the Mohn's rho label, "top_right" (default), "top_left", "bottom_right" or "bottom_left". Letter case does not matter. |
| `rho_size` | `3.5` | Mohn's rho 标注的文字大小，默认 3.5。 | Numeric. Text size of the Mohn's rho label. Default 3.5. |
| `F_structure` | `c("group_year", "year")` | "group_year"（默认）给 F 一个年龄（ACL）或体长（ALSCL）与时间的二维一阶自回归（AR(1)）场；"year" 每个时间步只有一个 F，在时间上为 AR(1) 相关，组别相关随之固定，不列入报告。不区分大小写。 | "group_year" (default) gives F a two-dimensional first-order autoregressive (AR(1)) field over age (ACL) or length (ALSCL) and time. "year" uses one F per time step with AR(1) correlation over time; the correlation between groups is then fixed and left out of the reports. Letter case does not matter. |
| `polish` | `TRUE` | TRUE（默认）在 `nlminb()` 优化结束后，对所选拟合最多再做五次牛顿（Newton）迭代；某次迭代无法接受或五次用完后，最大绝对梯度仍不小于 0.001 时，最多再做五次。只有 Hessian 正定、参数保持在上下界之内、最大绝对梯度下降，且目标函数的增加不超过 10⁻⁸（后五次中不超过其工作精度）时，才接受一次迭代；牛顿步不满足后三个条件之一时，步长减半，最多减半 15 次。FALSE 不做这些牛顿迭代。优化器原来的代码保留，`refinement$hessian_calculations` 记录 Hessian 的计算方法和核数。全部条件见 `run_acl()` 的说明。 | Logical. TRUE (default) takes up to five additional Newton steps after `nlminb()` for the selected fit, and up to five more when the maximum absolute gradient is still 0.001 or more because a step could not be accepted or the five were used. A step is accepted only when the Hessian is positive definite, the parameters stay within their bounds, the maximum absolute gradient decreases and the objective rises by at most 10⁻⁸, or, in the further five steps, by at most its working precision; a Newton step that fails one of the last three conditions is halved, up to 15 times. FALSE skips the steps. The raw optimizer codes are kept, and `refinement$hessian_calculations` records the Hessian method and the number of cores. The details of `run_acl()` give all conditions. |
| `zero_action` | `c("missing", "error")` | "missing"（默认）把零观测当作缺失，"error" 遇到零观测报错；NA 始终为缺失。传给每次拟合。不区分大小写。 | "missing" (default) treats zero observations as missing, and "error" stops at a zero observation; NA is always missing. Passed to every fit. Letter case does not matter. |
| `control` | `list()` | 传给每次拟合的 `nlminb()` 命名控制列表；给出的列表整体替换保存的列表。软件包改动了 `nlminb()` 的两项默认值：`iter.max = 2000` 和 `eval.max = 10000`（`nlminb()` 中为 150 和 200）。其他控制项保留 `nlminb()` 的默认值；NULL 项（例如 `list(eval.max = NULL)`）恢复该控制项在 `nlminb()` 中的默认值。 | Named list of `nlminb()` control settings, passed to every fit; a supplied list replaces the stored list. The package changes two defaults of `nlminb()`: `iter.max = 2000` and `eval.max = 10000` (150 and 200 in `nlminb()`). The other settings keep the `nlminb()` defaults, and a NULL entry, for example `list(eval.max = NULL)`, restores the `nlminb()` default of that setting. |
| `nstarts` | `1` | 每次拟合所用初值的组数，在该拟合内依次从各组初值出发优化；默认 1，或使用输入列表中的 nstarts。 | Positive integer. Number of sets of starting values of each fit, from which the optimization runs one after another within the fit. Default 1, or the nstarts of the input list. |
| `model` | `NULL` | 与 model_type 相同，为与其他工作流函数一致而提供；两者只填一个。 | Same as model_type, accepted for consistency with the other workflow functions. Supply one of the two. |
| `peel_step` | `1` | 正整数，每一轮比上一轮多删除的模型时间步数，默认 1。季度数据设 peel_step = 4 即按年回溯，第 k 轮的数据止于最后一个时间步之前 k 年。 | Positive integer. Number of model time steps that each successive peel removes. Default 1. For quarterly data, peel_step = 4 gives annual peels, in which peel k ends k years before the last time step. |
| `structure` | `list()` | 传给使用全部数据的拟合和每一轮拟合的模型结构，取值见 `run_alscl()`；没有在调用中给出时使用输入列表中的设置。ALSCL 的 `structure` 只改了 "von_bertalanffy" 这组四项设置中的一部分时，每次调用给出一次 `run_alscl()` 所述的提示（`silent = TRUE` 时不显示）。 | Model structures passed to the full model and to every peel; see `run_alscl()`. The setting of an input list is used unless this argument is given in the call. An ALSCL `structure` that changes only some of the four settings of the set "von_bertalanffy" gives the message described in `run_alscl()` once for the call, unless `silent = TRUE`. |
| `start_spread` | `0.15` | 传给使用全部数据的拟合和每一轮拟合的第二组及之后各组初值的离散程度，含义见 `run_alscl()`；没有在调用中给出时使用输入列表中的设置。 | Spread of the second and later sets of starting values, passed to the full model and to every peel; see `run_alscl()`. The setting of an input list is used unless this argument is given in the call. |
| `t0_lower` | `0` | 传给使用全部数据的拟合和每一轮拟合的 ALSCL t0 下限，含义见 `run_alscl()`；没有在调用中给出时使用输入列表中的设置。 | Lower limit of the ALSCL t0, passed to the full model and to every peel; see `run_alscl()`. The setting of an input list is used unless this argument is given in the call. |
| `survey_q` | `NULL` | 传给使用全部数据的拟合和每一轮拟合的各体长组调查可捕系数，含义见 `run_alscl()`；没有在调用中给出时使用输入列表中的设置。 | Survey catchability at length, passed to the full model and to every peel; see `run_alscl()`. The setting of an input list is used unless this argument is given in the call. |
| `survey_q_age` | `NULL` | 传给使用全部数据的拟合和每一轮拟合的各年龄组的调查选择性（与各体长组的调查可捕系数相乘的数值），含义见 `run_alscl()`；没有在调用中给出时使用输入列表中的设置。 | Survey selectivity at age (values that multiply survey catchability at length), passed to the full model and to every peel; see `run_alscl()`. The setting of an input list is used unless this argument is given in the call. |
| `bounds` | `c("default", "wide")` | 对 ACL，传给使用全部数据的拟合和每一轮拟合，含义见 `run_acl()`；没有在调用中给出时使用输入列表中的设置。ALSCL 没有这个参数。 | Passed to the full model and to every peel of ACL; see `run_acl()`. The setting of an input list is used unless this argument is given in the call. ALSCL has no such argument. |
| `retro_end` | `c("last_observed", "last_step")` | 默认从最后一个有正调查观测值的时间步开始回溯。"last_step" 从输入表的最后一个时间步开始。 | Start at the last time step with positive survey observations (default) or at the final time step in the input tables ("last_step"). |
| `framework` | `NULL` | 使用全部数据的拟合和每一轮拟合所用的自动微分库，取值见 `run_acl()`；没有在调用中给出时使用输入列表中的设置。 | Automatic-differentiation library for the full model and every peel; see `run_acl()`. The setting of an input list is used unless this argument is given in the call. |
| `...` | 可选 / optional | 旧参数名 facet_col、facet_row，仍可使用但会给出警告。 | The former argument names facet_col and facet_row, accepted with a warning. |

**返回 / Returns:** 列表，含 results（使用全部数据的拟合和各轮的估计值，带 NumericalOK 和 RawRho 标记）、last_points（各轮的最后一个估计值）、rho_by_peel（每个量、每一轮的 Rho、RawRho 和 Valid）、rho_text（每个量的 Mohn's rho，列为 Variable、Rho、Year、Valid、ValidPeels 和 RequestedPeels；Year 是图中标注的横坐标位置，不是年份）和 raw_rho_text（RawRho 的均值，仅供诊断）。fit_diagnostics 为使用全部数据的拟合（Peel = 0）和每一轮各一行，含收敛诊断（梯度、Hessian 和协方差矩阵、边界，以及是否有参数实际上已到极限）、优化器信息和各优化轮次、优化结束后再做的牛顿（Newton）迭代的状态以及每次拟合的警告；errors 列出拟合错误。model_type、workers（实际使用的 socket 工作进程数）、nstarts（每次拟合所用初值的组数）和 peel_step（每一轮删除的时间步数）记录设置。plot = TRUE 时 plot 为图，没有可绘制的有限估计值时为 NULL。

A list with results (the estimates of the full model and of each peel, with NumericalOK and RawRho flags), last_points (the last estimate of each peel), rho_by_peel (Rho, RawRho and Valid for each quantity and peel), rho_text (Mohn's rho of each quantity, with the columns Variable, Rho, Year, Valid, ValidPeels and RequestedPeels; Year is the x position of the label in the plot, not a year) and raw_rho_text (the mean of RawRho, for diagnosis only). fit_diagnostics has one row for the full model (Peel = 0) and one for each peel, with the convergence diagnostics (gradient, Hessian and covariance matrix, bounds and parameters at their limit), the optimizer messages and passes, the status of the additional Newton steps after `nlminb()` and the warnings of each fit; errors lists the fit errors. model_type, workers (the number of socket workers used), nstarts (the number of sets of starting values of each fit) and peel_step (the time steps removed per peel) record the settings. With plot = TRUE, plot holds the plot, or NULL when no finite estimates can be drawn.

`retro_acl()` 和 `retro_alscl()` 以选定的模型调用 `retro_model()`。函数拟合完整的数据序列和每一轮截短的序列。每一轮比上一轮多删除 `peel_step` 个模型时间步（默认 1，季度数据为一个季度）；季度数据设 `peel_step = 4` 即按年回溯。Mohn's rho 是各轮最后一个估计值与使用全部数据的拟合在同一时间步的估计值之相对差的均值，正负差值可能相互抵消。

回溯性分析函数接受与拟合函数相同的输入列表，例如 `retro_acl(x, nyear = 3)`、`retro_alscl(x, nyear = 3)` 或 `retro_model(data.CatL = x, model_type = "alscl", nyear = 3)`。每次拟合依次使用输入列表的共用设置、所选模型的设置和调用中给出的参数；给出的 `map`、`parameters` 或 `control` 整体替换保存的列表。`zero_action`、`control`、`nstarts`、`F_structure`、`polish`、`structure`、`start_spread`、`t0_lower`、`survey_q`、`survey_q_age` 以及 ACL 的 `bounds` 都传给每次拟合。输入列表中拟合用的 `ncores` 不用于回溯；要让使用全部数据的拟合和各轮在 socket 工作进程上同批运行，请在调用中设置 `ncores`，估计值与单进程相同。每次拟合内部依次从 `nstarts` 组初值出发优化。

每一轮把随时间变化的 `map$dev_log_R` 和 `map$dev_log_F` 截短到所保留的时间步。这两个 map 须按完整数据给出。补充量的 map 每个时间步一项，F 的 map 按各组别与时间的矩阵的列顺序排列（ACL 为年龄组，ALSCL 为体长组，`F_structure = "year"` 只有一组）。因子水平和固定的 NA 项保留，不再使用的水平被删除。只有对应过程的标准差和相关系数也被固定时，固定项或共享水平才可用；否则拟合失败，调用报错停止。长度与完整数据不符的 map 会报错。固定效应参数的 map 和 `dev_log_N0` 的 map 在每一轮中相同。

`fit_diagnostics` 为使用全部数据的拟合（`Peel = 0`）和请求的每一轮各一行，含耗时、优化器原始状态、梯度、Hessian、边界和错误。`rho_by_peel` 含每个量、每一轮的 `Rho`、`RawRho` 和 `Valid`。只有使用全部数据的拟合和请求的每一轮都通过收敛诊断，且所有末端比较都有限、参照值非零时，`rho_text$Rho` 才给出该量的值；否则为 `NA` 并给出警告。失败的各轮保留在记录中。`raw_rho_text` 是 `RawRho` 的均值，仅供诊断；任一末端比较缺失时它也为 `NA`。可用的轨迹保留在 `results` 中。

使用全部数据的拟合和每一轮都报错时，调用报错停止，并给出各次拟合的报错信息；只要有一次拟合返回结果，就照常返回，失败记录在 `fit_diagnostics` 和 `errors` 中。没有可绘制的有限轨迹时，`plot = TRUE` 给出警告并返回 `plot = NULL`，`fit_diagnostics`、`errors` 和缺失的 rho 值仍保留，可据此修正输入或拟合设置。

`fit_diagnostics` 还保留所选优化轮次的 `optimizer_message` 和 `selected_pass`、全部优化轮次的 `optimizer_codes` 和 `optimizer_messages`，以及优化结束后再做的牛顿（Newton）迭代的 `refinement_status`、`refinement_steps` 和 `pre_refinement_max_gradient`；`max_abs_gradient` 为最终梯度。失败拟合缺少的记录为 `NA`。之后某个优化轮次失败，不会使较早选中的成功轮次失效，选中的非零代码也不会改写为零。

拟合过程中产生的警告（包括 socket 工作进程上的拟合）记录在 `fit_diagnostics$warnings` 中对应的拟合上，并有一条汇总警告指出这些拟合。map 固定的参数在使用全部数据的拟合和每一轮中取相同的值。map 固定 `mean_log_R` 而 `parameters` 没有给值时，该值只按完整观测计算一次（各体长组调查丰度指数之和在总和为正的各时间步上的均值的对数；给出 `survey_q_age` 时再减去其第一个值的对数），并用于每次拟合。

`M` 可取 `run_acl()` 或 `run_alscl()` 接受的任何形式。按年龄和时间步的矩阵按完整数据的时间步每步一列，每一轮使用它所保留的时间步对应的各列；以按体长和时间步的矩阵给出的 `survey_q` 同样处理。给出 `survey_q_age` 时，各次拟合中 mean_log_R 的默认初值移动 -log(survey_q_age[1])。

`retro_acl()` and `retro_alscl()` call `retro_model()` with the model chosen. The function fits the complete series (the full model) and each shortened series. Each successive peel removes `peel_step` further model time steps (default 1, which is one quarter for quarterly data); for quarterly data, `peel_step = 4` gives annual peels. Mohn's rho is the mean over peels of the relative difference between the last estimate of a peel and the estimate of the full model for the same time step, so positive and negative differences can cancel.

The retrospective functions take the same input list as the fitting functions, for example `retro_acl(x, nyear = 3)`, `retro_alscl(x, nyear = 3)` or `retro_model(data.CatL = x, model_type = "alscl", nyear = 3)`. Each fit uses the shared settings of the input list, then the settings of the selected model, then the arguments of the call; a `map`, `parameters` or `control` given in the call replaces the whole stored list. `zero_action`, `control`, `nstarts`, `F_structure`, `polish`, `structure`, `start_spread`, `t0_lower`, `survey_q`, `survey_q_age` and, for ACL, `bounds` reach every fit. The `ncores` stored in an input list is not used; set `ncores` in the call to run the full model and the peels in one batch on socket workers, with the same estimates as with one worker. Within each fit the optimization runs from the `nstarts` sets of starting values one after another.

Each peel shortens the time-dependent maps `map$dev_log_R` and `map$dev_log_F` to the time steps it keeps. Give these maps for the complete data. The recruitment map has one entry per time step, and the F map follows the column order of the group-by-time matrix (age classes for ACL, length bins for ALSCL, one group with `F_structure = "year"`). Factor levels and fixed NA entries are kept, and unused levels are dropped. Fixed entries or ties work only when the standard deviation and correlations of that process are fixed too; otherwise the fits fail and the call stops with an error. A map whose length does not match the complete data is an error. The maps of fixed-effect parameters and of `dev_log_N0` are the same in every peel.

`fit_diagnostics` has one row for the full model (`Peel = 0`) and one for each requested peel, with the run time, the raw optimizer status, gradient, Hessian, boundaries and errors. `rho_by_peel` holds `Rho`, `RawRho` and `Valid` for each quantity and peel. `rho_text$Rho` gives a value for a quantity only when the full model and every requested peel pass the convergence diagnostics and every terminal comparison is finite with a nonzero reference; otherwise it is `NA` and a warning is given. Failed peels stay in the record. `raw_rho_text` is the mean of `RawRho`, for diagnosis only; it is `NA` when a terminal comparison is missing. The trajectories that are available remain in `results`.

When the full model and every peel stop with an error, the call stops with an error that quotes their messages; when at least one fit returns, the result is returned with the failures recorded in `fit_diagnostics` and `errors`. When no finite trajectory can be drawn, `plot = TRUE` gives a warning and returns `plot = NULL`, and `fit_diagnostics`, `errors` and the missing rho values remain available for correcting the input or the fitting settings.

`fit_diagnostics` also holds `optimizer_message` and `selected_pass` for the selected pass, `optimizer_codes` and `optimizer_messages` for all passes, and `refinement_status`, `refinement_steps` and `pre_refinement_max_gradient` for the additional Newton steps after `nlminb()`; `max_abs_gradient` is the final gradient. Records that a failed fit does not have are `NA`. A later pass that failed does not invalidate an earlier selected pass, and a selected nonzero code is never changed to zero.

Warnings raised while fitting, including on socket workers, are recorded in `fit_diagnostics$warnings` for the fit that raised them, and one summary warning names these fits. A parameter that the map fixes has the same value in the full model and in every peel. When the map fixes `mean_log_R` and `parameters` gives no value for it, the value is derived once from the complete observations (the log of the mean, over the time steps with a positive total, of the survey index summed over length bins, minus the log of the first value of `survey_q_age` when that is supplied) and used in every fit.

`M` takes the forms that `run_acl()` or `run_alscl()` accepts. A matrix by age and time step has one column per time step of the complete data, and each peel uses the columns of the time steps that it keeps; the same holds for `survey_q` given as a matrix by length and time step. When `survey_q_age` is supplied, the default starting value of mean_log_R in every fit is shifted by -log(survey_q_age[1]).

在 ACL 中，若 `map` 固定了 `log_Linf`，而 `parameters` 未指定其值，每轮都沿用全部数据的拟合所用的取值。这样即使最大个体只出现在最后一次调查中，渐近体长也保持不变。若释放 `log_Linf`，各轮仍可分别估计它。

In ACL, if `map` fixes `log_Linf` and `parameters` supplies no value for it, every peel uses the value from the full model. The asymptotic length then stays fixed even if the largest fish occur only in the last survey. When `log_Linf` is free, each peel can still estimate its own value.

每一轮的估计参数都采用全部数据的拟合所用的优化器上下界。ACL 中 Linf 的默认上下界可能由调查丰度指数导出；采用全部数据的拟合所用的上下界后，它们不随删除的时间步而改变。拟合由输入导出的其他上下界取决于第一个时间步的 M、年龄或体长组，每一轮都保留这些输入。

Every peel uses the optimizer bounds of the full model for the estimated parameters. In ACL the default bounds of Linf can come from the survey index, and with the bounds of the full model they do not change as time steps are removed. The other bounds that a fit derives from its inputs depend on M in the first time step, the ages or the length bins, which every peel keeps.

默认情况下，使用全部数据的拟合止于最后一个有正调查观测值的时间步。若截去末尾的时间步，函数会发出警告。`fit_diagnostics$positive_removed` 给出每轮比上一轮多移除的正观测值个数。若任一轮没有移除正观测值，默认不报告总体 Mohn’s ρ，可查看 `RawRho`。如需沿用原时间范围并将这些轮次计入计算，请设置 `retro_end = "last_step"`。

By default, the full model ends at the last time step with a positive survey observation. The function warns if it trims trailing steps. `fit_diagnostics$positive_removed` counts the positive observations removed since the preceding peel. If any peel removes none, inspect `RawRho`. The default withholds the overall Mohn’s ρ in that case. To keep the original calendar and include empty peels in the calculation, set `retro_end = "last_step"`.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
rb <- retro_model(data.CatL = x, model_type = "alscl", nyear = 3)
rb$fit_diagnostics
rb$rho_by_peel
rb$rho_text
```

![示例图 / Example figure: `plot_retro(retro_model(x, nyear = 3, model = "alscl"), rho_digits = 3, rho_size = 3, point_size = 1)`](figures/ytf/retro_ALSCL.png)

<a id="run_acl"></a>
## `run_acl()`

拟合年龄结构的 ACL 模型 / Fit the age-structured ACL model

`run_acl(x)` 和 `run_alscl(x)` 接受输入列表 `x`。对 `YTF_example`，每个函数读取 `fit_config` 中本模型的设置；调用中显式给出的参数优先于保存的设置。三张表和各项设置也可以作为单独的参数给出，或用 `do.call()` 传入。两个函数共用标准误计算设置。`a$sd_info` 和 `b$sd_info` 记录标准误的实际计算方式。

`run_acl(x)` and `run_alscl(x)` accept an input list `x`. For `YTF_example`, each function reads the settings of its own model in `fit_config`; arguments given in the call override stored settings. The three tables and the settings can also be given as separate arguments, or passed with `do.call()`. Both functions use the same settings for standard errors. `a$sd_info` and `b$sd_info` record how the standard errors were computed.

使用估计值前先查看 `fit$diagnostics$report_ok`。模型输出、估计值或要求计算的标准误含非有限值时，拟合未通过收敛诊断。按所选输出级别省略的标准误不参加此项检查。如果可选的分块 delta 法计算失败，ALSCL 会发出警告并改用 `TMB::sdreport()` 重新计算标准误。请查看 `fit$sd_info` 中的实际计算方法和原因。

Check `fit$diagnostics$report_ok` before using estimates. Nonfinite values in model output, estimates or requested standard errors cause the convergence diagnostics to fail. A standard error deliberately omitted by the selected reporting level is excluded from this check. If the optional blocked delta method fails, ALSCL issues a warning and recomputes standard errors with `TMB::sdreport()`. Check `fit$sd_info` for the method used and the reason.

```r
run_acl (data.CatL, data.wgt, data.mat, rec.age, nage, M, sel_L50 = NULL, sel_L95 = NULL,
    parameters = NULL, parameters.L = NULL, parameters.U = NULL, map = NULL, len_mid = NULL,
    len_border = NULL, output = FALSE, train_times = 1, ncores = 1, silent = FALSE,
    growth_step = NULL, zero_action = c("missing", "error"), control = list(), nstarts = ncores,
    F_structure = c("group_year", "year"), polish = TRUE, structure = list(), start_spread = 0.15,
    survey_q = NULL, survey_q_age = NULL, bounds = c("default", "wide"), framework = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `data.CatL` | `必填 / required` | 调查指数表（首列为体长标签，其后至少两个以数值标注的时间列），或包含三张表和拟合设置的输入列表（如 YTF_example）。文本单元格 "NA" 和 ""（前后可有空格）读作缺失值。 | Survey index table, a data frame or matrix with length labels in its first column followed by at least two numerically labelled time columns, or an input list such as YTF_example. Text cells "NA" and "", also with spaces around them, are read as missing values. |
| `data.wgt` | `必填 / required` | 体重表（各体长组的平均个体体重），标签、列和维度与调查指数表相同。 | Weight table (mean individual weight by length bin), with the labels, columns and dimensions of the survey index table. |
| `data.mat` | `必填 / required` | 成熟比例表（各体长组的成熟比例，0-1），排列与调查指数表相同。 | Maturity table (proportion mature by length bin, 0-1), with the layout of the survey index table. |
| `rec.age` | `必填 / required` | 补充年龄，单位为年，必须大于 t0。 | Recruitment age in years, greater than t0. |
| `nage` | `必填 / required` | 年龄组数（至少两个），包括附加年龄组（plus group），附加年龄组包括达到或超过该组起始年龄的个体。 | Number of age classes including the plus group (at least two). |
| `M` | `必填 / required` | 每个模型时间步的自然死亡系数（季度时间步时为年死亡系数除以 4），非负。一个数表示所有年龄和时间步共用一个值。每个年龄组一行（nage 行）、每个时间步一列的矩阵，或只有一列并用于所有时间步的矩阵，是按年龄和时间步的 M；不随时间变化的各年龄组 M 写作 `matrix(M_at_age, ncol = 1)`。每个时间步一列的矩阵可以有数值列名，每个列名须与该列的时间步相差不超过一个时间步的百分之一，所以按 `data.CatL` 的时间标签写的列名（例如 2000.083）和按拟合在 `year` 中保存的时间步写的列名（2000.08333333333）都被接受。只要一列用数字标明时间，所有列名就都须标明时间。行也按顺序读取：行名为数字时，必须依次是模型的年龄（rec.age、rec.age + growth_step、……），相差不超过一个时间步的百分之一，最后一个行名可以以 "+" 结尾表示附加年龄组。只要有一个行名是数字，所有行名都须是年龄。行名重复、顺序错误或年龄不在模型中时，拟合停止，提示中指出第一个不符的行。没有名称或只有描述性名称的行和列按原顺序读取，请自行核对顺序。没有维度的数值向量被当作按体长的 M，只有 `run_alscl()` 接受；ACL 只跟踪各年龄的尾数，个体不保留体长，因此拒绝这种形式。其他对象会报错并说明应有的维度。 | Nonnegative natural mortality rate (M) per model time step (for quarterly time steps, the annual rate divided by 4). A single number is one rate for all ages and time steps. A matrix with one row per age class (nage rows) and one column per time step, or one column that is used for every time step, is M by age and time step; M by age that is constant over time is `matrix(M_at_age, ncol = 1)`. A matrix with one column per time step may have numeric column names; each must equal the time step of its column to within one hundredth of a time step, so names written as the time labels of `data.CatL` (for example 2000.083) and as the time steps that the fit stores in `year` (2000.08333333333) are both accepted. If any column name gives a time, all must do so. Rows are read in order as well: row names that are numbers must be the ages of the model (rec.age, rec.age + growth_step, ...) in their order, to within one hundredth of a time step, and the last may end in "+" for a plus group. If any row name is a number, all must be ages. Duplicates, a wrong order or an age that is not in the model stop the fit with a message that names the first row out of place. Rows and columns without names, or with only descriptive names, are read in their order, so check that order yourself. A numeric vector without dimensions is read as M by length, which `run_alscl()` accepts and ACL rejects, because ACL follows numbers at age only and fish do not keep their length. Any other object is rejected with the expected dimensions. |
| `sel_L50` | `NULL` | 调查可捕系数达到 50% 的体长；与 sel_L95 一起定义最大值为 1 的 logistic 调查可捕系数曲线。给出 survey_q 时两者都保持 NULL。 | Lengths at 50 and 95 percent survey catchability, which define a logistic survey catchability curve with a maximum of 1. Leave both as NULL when survey_q is supplied. |
| `sel_L95` | `NULL` | 调查可捕系数达到 95% 的体长，必须大于 sel_L50。给出 survey_q 时两者都保持 NULL。 | Lengths at 50 and 95 percent survey catchability, which define a logistic survey catchability curve with a maximum of 1. Leave both as NULL when survey_q is supplied. |
| `parameters` | `NULL` | 固定效应参数初值的命名列表，采用优化时使用的变换尺度（对数或 logit 尺度）。 | Named list of starting values of the fixed-effect parameters, on the working scale (log or logit). |
| `parameters.L` | `NULL` | 下界的命名列表，采用优化时使用的变换尺度。边界作用于应用 map 之后的自由参数，超出边界的自由初值移到边界上。 | Named list of lower bounds on the working scale. The bounds apply to the free parameters after the map; free starting values outside them are moved to the bound. |
| `parameters.U` | `NULL` | 上界的命名列表，采用优化时使用的变换尺度。边界作用于应用 map 之后的自由参数，超出边界的自由初值移到边界上。 | Named list of upper bounds on the working scale. The bounds apply to the free parameters after the map; free starting values outside them are moved to the bound. |
| `map` | `NULL` | TMB 的 map（命名的因子列表）。factor(NA) 把参数固定在所给的值；具名的 NULL 项释放该参数；整个 map 为 NULL 或 list() 时使用模型的默认设置。未列出的默认设置保留。 | Named list of TMB factors. factor(NA) fixes a parameter at its supplied value; a named NULL entry releases that parameter. A whole map = NULL or list() applies the model defaults. Defaults not named remain in force. |
| `len_mid` | `NULL` | 各体长组的中点，长度与数据行数相同；给出时代替从体长标签读出的值。 | Finite length-bin midpoints, one per row of the data; they replace the values read from the length labels. |
| `len_border` | `NULL` | 体长组之间的内部边界，个数比体长组少一个。体长标签是彼此不相接的区间（如 "10-14"、"15-19"）时，须同时给出 len_mid 和 len_border。 | Interior boundaries between length bins, one fewer than the number of length bins. Interval labels with gaps, such as "10-14" and "15-19", need both len_mid and len_border. |
| `output` | `FALSE` | TRUE 时把诊断表和图保存到 output/ 目录下。 | Save diagnostic tables and plots below output/ when TRUE. |
| `train_times` | `1` | 从每组初值出发连续优化的次数；不增加初值的组数。 | Positive integer. Number of successive optimization passes from each set of starting values; it does not add sets of starting values. |
| `ncores` | `1` | 并行优化所用 socket 进程数的上限，各进程从不同的初值组出发优化，实际不超过 nstarts；不是单次优化内的线程数。 | Maximum number of socket workers that run the optimization from different sets of starting values, at most nstarts; it does not set threads within one optimization run. |
| `silent` | `FALSE` | TRUE 不显示拟合的进度信息。C++ 编译器的输出不会被屏蔽。它在编译模型时出现，即第一次拟合时，以及 R、TMB、RcppEigen 或模型代码更新之后（见 `alscl_speed()`）。 | Logical. TRUE suppresses the progress messages of the fit. It does not suppress the output of the C++ compiler, which appears when a model is compiled: at the first fit, and again after an update of R, TMB, RcppEigen or the model code (see `alscl_speed()`). |
| `growth_step` | `NULL` | 每个时间步包含的年数，季度为 0.25；NULL 时，rec.age 小于 1 取 rec.age，否则取 1。时间标签必须落在从第一个标签开始、间隔为该值的等间距网格上。与网格相差不超过一个时间步的百分之一的标签也被接受，并按网格值读取，因此月度标签（`growth_step = 1/12`）至少写三位小数，例如 2000.083；拟合在 `year` 中保存网格值。缺失的时间步保留为调查值为 NA 的列，并提供每个时间步的体重和成熟比例。 | Time between consecutive ages, in years; 0.25 for quarters. NULL uses rec.age when it is below one, otherwise one. The time-column labels must lie on the regular grid that starts at the first label and has this spacing. A label within one hundredth of a time step of the grid is accepted and read as the grid value, so monthly labels (`growth_step = 1/12`) need three or more decimals, for example 2000.083; the fit stores the grid values in `year`. Keep missing time steps as NA survey columns with weights and maturity for every time step. |
| `zero_action` | `c("missing", "error")` | "missing" 把调查丰度指数的零值当作缺失排除；"error" 遇到零值时报错。NA 始终为缺失，负值或无穷值报错。不区分大小写。 | "missing" excludes zero observations as missing; "error" rejects them. NA is always missing; negative or infinite values are errors. Letter case does not matter. |
| `control` | `list()` | 传给 `nlminb()` 的命名控制列表，例如 `list(iter.max = 3000)`。软件包改动了 `nlminb()` 的两项默认值：`iter.max = 2000` 和 `eval.max = 10000`（`nlminb()` 中为 150 和 200）。其他控制项保留 `nlminb()` 的默认值；NULL 项（例如 `list(eval.max = NULL)`）恢复该控制项在 `nlminb()` 中的默认值。 | A named list of `nlminb()` control settings, for example `list(iter.max = 3000)`. The package changes two defaults of `nlminb()`: `iter.max = 2000` and `eval.max = 10000` (150 and 200 in `nlminb()`). The other settings keep the `nlminb()` defaults, and a NULL entry, for example `list(eval.max = NULL)`, restores the `nlminb()` default of that setting. |
| `nstarts` | `ncores` | 初值的组数，默认等于 ncores。比较不同的并行进程数时应固定此值，使计算量相同；第二组及之后的初值只对自由参数加可重复的扰动。 | Number of sets of starting values; defaults to ncores. Fix it when comparing numbers of workers, so that the work is the same. The second and later sets perturb the free parameters only, in a reproducible way. |
| `F_structure` | `c("group_year", "year")` | "group_year"（默认）给 F 一个年龄（ACL）或体长（ALSCL）与时间的二维一阶自回归（AR(1)）场；"year" 每个时间步只有一个 F，在时间上为 AR(1) 相关，组别相关随之固定，不列入报告。不区分大小写。 | "group_year" (default) gives F a two-dimensional first-order autoregressive (AR(1)) field over age (ACL) or length (ALSCL) and time. "year" uses one F per time step with AR(1) correlation over time; the correlation between groups is then fixed and left out of the reports. Letter case does not matter. |
| `polish` | `TRUE` | TRUE（默认）在 `nlminb()` 优化结束后，对所选拟合最多再做五次牛顿（Newton）迭代；某次迭代无法接受或五次用完后，最大绝对梯度仍不小于 0.001 时，最多再做五次。只有 Hessian 正定、参数保持在上下界之内、最大绝对梯度下降，且目标函数的增加不超过 10⁻⁸（后五次中不超过其工作精度）时，才接受一次迭代；牛顿步不满足后三个条件之一时，步长减半，最多减半 15 次。FALSE 不做这些牛顿迭代。优化器原来的代码保留，`refinement$hessian_calculations` 记录 Hessian 的计算方法和核数。全部条件见下文说明。 | Logical. TRUE (default) takes up to five additional Newton steps after `nlminb()` for the selected fit, and up to five more when the maximum absolute gradient is still 0.001 or more because a step could not be accepted or the five were used. A step is accepted only when the Hessian is positive definite, the parameters stay within their bounds, the maximum absolute gradient decreases and the objective rises by at most 10⁻⁸, or, in the further five steps, by at most its working precision; a Newton step that fails one of the last three conditions is halved, up to 15 times. FALSE skips the steps. The raw optimizer codes are kept, and `refinement$hessian_calculations` records the Hessian method and the number of cores. The details below give all conditions. |
| `structure` | `list()` | 可选的模型结构，为一组设置的名称或各项设置的命名列表。默认（空列表）和 "original" 是原始结构，它实现了 Zhang 和 Cadigan (2022) 的模型。"von_bertalanffy" 对 ACL 选用 `initial_plus_group = "equilibrium"`（这组设置在 ALSCL 中的内容见 `run_alscl()`）；列表可以先指定一组设置再追加单项设置，例如 `list(set = "von_bertalanffy", correlation_range = "symmetric")`。"published" 和 "consistent" 分别是 "original" 和 "von_bertalanffy" 的别名。ACL 有三项设置。`initial_plus_group` 为 "single_cohort"（默认，第一个时间步的附加年龄组只含一个世代）或 "equilibrium"（等于在总死亡系数 init_Z 下所有更老世代之和，因此补充量恒定、无捕捞且 init_Z 等于 M 的种群保持不变）。`correlation_range` 为 "positive"（默认，AR(1) 相关系数在 0 和 1 之间，是 `logit_*` 参数的 logistic 变换）或 "symmetric"（在 -1 和 1 之间，等于 2 * logistic - 1；这时相关系数 rho 在优化时使用的变换尺度上为 `qlogis((rho + 1) / 2)`）。`initial_deviations` 为 "cumulative"（默认，第一个时间步各年龄的对数尾数等于前一年龄的对数尾数减去 init_Z 再加一个正态偏差，因此偏差沿年龄累加，`dev_log_N0` 有 `nage - 1` 个元素）或 "independent"（Zhang 和 Cadigan (2022) 的式 11，对年龄 a = 1 到 `nage`，log N(a) = log R(1) - init_Z (a - 1) + e(a)，e(a) 为相互独立的正态偏差，因此 `dev_log_N0` 有 `nage` 个元素，第一个时间步报告的补充量 `Rec` 等于该时间步第一个年龄的尾数，包含 e(1)；附加年龄组为平衡值时，附加年龄组的偏差乘在所有更老世代之和上）。实际采用的设置保存在拟合结果的 `structure` 中；`initial_deviations` 只在取 "independent" 时保存。不区分大小写。 | Optional model structures, the name of a set or a named list of settings. The default (an empty list) and "original" are the original structure, which implements the model of Zhang and Cadigan (2022). "von_bertalanffy" selects `initial_plus_group = "equilibrium"` for ACL (see `run_alscl()` for the ALSCL settings of this set), and a list can name a set and add single settings, for example `list(set = "von_bertalanffy", correlation_range = "symmetric")`. "published" and "consistent" are other names of "original" and "von_bertalanffy". ACL has three settings. `initial_plus_group` is "single_cohort" (default; the plus group of the first time step holds one cohort) or "equilibrium" (it holds the sum of all older cohorts at total mortality init_Z, so a population with constant recruitment, no fishing and init_Z equal to M stays constant over time). `correlation_range` is "positive" (default; AR(1) correlations between 0 and 1, the logistic transform of the `logit_*` parameters) or "symmetric" (between -1 and 1, as 2 * logistic - 1; a correlation rho is then `qlogis((rho + 1) / 2)` on the working scale). `initial_deviations` is "cumulative" (default; the log numbers at age in the first time step are those of the previous age minus init_Z plus a normal deviation, so the deviations accumulate over ages and `dev_log_N0` has `nage - 1` entries) or "independent" (Equation 11 of Zhang and Cadigan 2022, log N(a) = log R(1) - init_Z (a - 1) + e(a) for ages a = 1 to `nage`, with independent normal deviations e(a), so `dev_log_N0` has `nage` entries and the reported recruitment `Rec` of the first time step is the number at the first age in that time step, e(1) included; with an equilibrium plus group, the deviation of the plus group multiplies the sum of the older cohorts). The settings used are stored in the `structure` element of the fit; `initial_deviations` is stored only when it is "independent". Letter case does not matter. |
| `start_spread` | `0.15` | 第二组及之后各组初值上所加正态偏差的标准差（优化时使用的变换尺度，多数为对数）。用于报告的结果建议用多组初值并取更大的值（例如 0.5），见返回说明之后的段落。 | Standard deviation of the normal deviates added to the starting values (on the working scale, mostly logarithms) in the second and later sets. For results that will be reported, use several sets of starting values and a larger value (for example 0.5); see the paragraphs after the return value. |
| `survey_q` | `NULL` | 可选的各体长组调查可捕系数，每个体长组一个正值的数值向量，用来代替由 sel_L50 和 sel_L95 得到的 logistic 曲线，例如钟形（dome-shaped）曲线；`survey_catchability()` 可以算出 logistic 和钟形曲线。每个体长组一行、每个时间步一列的矩阵给出按体长和时间步的调查可捕系数，例如用于调查网具更换之后；只有一列的矩阵按向量读取。按时间步的矩阵可以有数值列名，每个列名须与该列的时间步相差不超过一个时间步的百分之一，与 `M` 相同。只要一列用数字标明时间，所有列名就都须标明时间。矩阵的行名或向量的名称为数字或体长标签时，必须依次是 `data.CatL` 的体长标签或体长组中点。survey_q 与 sel_L50 或 sel_L95 同时给出会报错；输入列表或已保存的拟合中已有这两项时，在调用中加上 `sel_L50 = NULL, sel_L95 = NULL`。这些值是固定输入，不参与估计。 | Optional survey catchability at length, a numeric vector with one positive value per length bin. It is used in place of the logistic curve from sel_L50 and sel_L95, for example for a dome-shaped curve; `survey_catchability()` computes logistic and dome-shaped curves. A matrix with one row per length bin and one column per time step gives survey catchability by length and time step, for example after a change of survey gear; a matrix with one column is read as the vector. A matrix by time step may have numeric column names; each must equal the time step of its column to within one hundredth of a time step, as for `M`. If any column name gives a time, all must do so. Row names of a matrix, or names of a vector, that are numbers or length labels must be the length labels of `data.CatL` or the bin midpoints, in their order. Supplying survey_q together with sel_L50 or sel_L95 is an error; when an input list or a stored fit already holds these two, add `sel_L50 = NULL, sel_L95 = NULL` to the call. The values are fixed inputs and are not estimated. |
| `survey_q_age` | `NULL` | 可选的各年龄组的调查选择性，每个年龄组一个正值的数值向量。这些值与各体长组的调查可捕系数相乘，可以是任何正数，不换算成最大值为 1。默认 NULL 表示各年龄均为 1。这时各体长组调查丰度指数的期望值等于 q(体长) 乘以各年龄的 `survey_q_age[年龄]`、各年龄组的尾数与该年龄落在该体长的概率三者乘积之和，其中 q(体长) 是由 sel_L50 和 sel_L95 或由 survey_q 得到的各体长组调查可捕系数。给出 survey_q_age 而 parameters 中没有 mean_log_R 的初值时，mean_log_R 的默认初值提高 `-log(survey_q_age[1])`，因为调查只看到补充个体的这一部分。此时拟合给出一条提示（`silent = TRUE` 时不给出），一次运行多个拟合的函数每次调用最多只给出一次。名称为数字时，必须依次是模型的年龄。 | Optional survey selectivity at age, a numeric vector with one positive value per age class. The values multiply survey catchability at length, may be any positive number and are not rescaled to a maximum of one. The default NULL is 1 for every age. The expected survey index at length is then q(length) times the sum over ages of `survey_q_age[age]` times numbers at age times the probability of that length at that age, where q(length) is the survey catchability at length from sel_L50 and sel_L95 or from survey_q. When survey_q_age is supplied and parameters holds no starting value for mean_log_R, the default starting value of mean_log_R is raised by `-log(survey_q_age[1])`, because the survey then sees only that fraction of the recruits. The fit gives a message with this change unless `silent = TRUE`, at most once per call of a function that runs several fits. Names that are numbers must be the ages of the model in their order. |
| `bounds` | `c("default", "wide")` | "default" 使用 ACL 的标准边界。"wide" 让 ACL 的五个参数采用 ALSCL 的边界，即初始总死亡系数（上界由每个时间步 1 改为 10）、捕捞死亡系数中位数（由每个时间步 1 改为 2）、初始年龄结构（各年龄组的初始资源尾数）和补充量在对数尺度上的标准差（由 1 改为 10），以及 von Bertalanffy 生长系数 k（由每年 0.1 到 1 改为 0.05 到 2）；见 `create_parameters()`。parameters.L 和 parameters.U 中给出的项会替换这些边界。ACL 拟合停在某个默认上界时，`diagnostics$advice` 和拟合的提示信息会指出这个参数。不区分大小写。 | "default" uses the standard ACL bounds. "wide" gives ACL the bounds that ALSCL has for five parameters, the initial total mortality rate (upper bound 10 instead of 1 per time step), the median fishing mortality rate (2 instead of 1 per time step), the standard deviations of the initial numbers at age and of recruitment on the log scale (10 instead of 1) and the von Bertalanffy growth rate parameter k (0.05 to 2 instead of 0.1 to 1 per year); see `create_parameters()`. Entries of parameters.L and parameters.U replace these bounds. When an ACL fit stops at one of the default upper bounds, `diagnostics$advice` and the message of the fit name this argument. Letter case does not matter. |
| `framework` | `NULL` | 本次拟合所用的自动微分库，TMB 用它编译模型："auto"、"CppAD" 或 "TMBad"。NULL（默认）沿用会话的设置；没有用 `alscl_speed()` 改过时，会话的设置是 "auto"，即 ACL 用 CppAD，ALSCL 用 TMBad。这个参数不改变会话的设置。在 Apple M2 Pro 上，ACL 拟合用 TMBad 快 1.4-1.6 倍；在多数非 Apple 处理器的计算机上，2.6.0 版的 ACL 拟合用 TMBad 反而更慢。第一次用某个库拟合时要编译模型；`refit_model()` 沿用原拟合的库。两个库的结果相差多少，见 `alscl_speed()`。不区分大小写。 | Automatic-differentiation library that TMB compiles the model with for this fit: "auto", "CppAD" or "TMBad". NULL (default) follows the setting of the session, which is "auto" (CppAD for ACL, TMBad for ALSCL) unless `alscl_speed()` changed it. The argument does not change the setting of the session. ACL fits were 1.4-1.6 times faster with TMBad on an Apple M2 Pro. On most computers without an Apple processor they took longer when we timed version 2.6.0. The first fit with a library compiles the model with it, and `refit_model()` keeps the library of a fit. `alscl_speed()` says how closely the results of the two libraries agree. Letter case does not matter. |

**返回 / Returns:** alscl_fit 类的列表，元素用 $ 读取。report 保存种群量和调查预测；opt 保存所选优化参数、目标函数和原始状态；obj 是当前会话的 TMB 对象；est_std、vcov 和 pdHess 保存近似不确定性及 Hessian 状态。gradient、max_abs_gradient（亦为 final_outer_mgc）、convergence_code、bound_hit 和 diagnostics 用于收敛诊断。raw_opt、optimizer_history 和 refinement 保存优化及其后牛顿（Newton）迭代的记录。year、age、体长元数据、growth_step、F_structure 和 elapsed 记录坐标、结构及耗时；starts、start_diagnostics、nstarts 和 workers 记录各组初值、工作进程的 PID、时间及计算量。recipe 保存重新拟合所需的完整输入与设置。从多组初值出发优化时，选取有限目标函数值最低的一次，其收敛诊断结果须另行检查；obj 只有在原会话中动态库保持加载时才能求值。nan_evaluations 是所有这些优化中目标函数为 NA 或 NaN 的求值点个数；在每个这样的点上，`nlminb()` 给出警告 "NA/NaN function evaluation"，把目标函数当作无穷大并改试较短的步长。这些警告不显示；未通过收敛诊断的拟合给出的提示信息，以及从每组初值出发的优化都失败时的报错信息，会给出它们的个数。sd_info 记录标准误的计算方式（方法、核数、耗时）。hessian_info 记录随机效应的 Hessian 预计需要的内存（GB，使用 CppAD 时为 NA）、上限，以及是否使用了压缩形式（见 `alscl_speed()`）。framework 记录本次拟合所用的自动微分库。structure 记录采用的模型结构，start_spread 记录各组初值的离散程度；start_summary 给出收敛的优化次数、它们目标函数值的范围以及与最优值一致的次数，范围超过 2 时写入 diagnostics$issues。clamped_starts 列出被移入边界的初值，zero_observations 是被当作缺失的零观测个数，restricted_random 列出 map 中设有共享值或固定值的随机效应数组。

A list of class alscl_fit, whose elements are read with $. report stores population quantities and survey predictions; opt stores the selected optimizer parameters, objective and raw status; obj is the session-specific TMB object; est_std, vcov and pdHess describe approximate uncertainty and Hessian status. gradient, max_abs_gradient (also final_outer_mgc), convergence_code, bound_hit and diagnostics support the convergence diagnostics. raw_opt, optimizer_history and refinement keep the records of the optimization and of the additional Newton steps after `nlminb()`. year, age, length metadata, growth_step, F_structure and elapsed record coordinates, structure and timing. starts, start_diagnostics, nstarts and workers record the starting values, the process IDs of the workers, timestamps and the work performed. recipe stores complete inputs and fitting settings. Of the optimization runs from different sets of starting values, the one with the lowest finite objective is selected; check its convergence diagnostics separately. Evaluating obj requires the DLL to remain loaded in the fitting session. nan_evaluations is the number of points, over all these runs, at which the objective function was NA or NaN; at each of them `nlminb()` warns "NA/NaN function evaluation", treats the objective as infinite and tries a shorter step. These warnings are not shown; the message of a fit that fails the convergence diagnostics, and the error when the optimization fails from every set of starting values, give their number. sd_info records how the standard errors were computed (method, cores, seconds). hessian_info records the memory in GB that the Hessian of the random effects was expected to need (NA with CppAD), the limit and whether the compressed form was used (see `alscl_speed()`). framework records the automatic-differentiation library of the fit. structure records the model structure used and start_spread the spread of the sets of starting values. start_summary gives the number of optimization runs that converged, the range of their objectives and the number that agree with the best one; a range above 2 is added to diagnostics$issues. clamped_starts lists the starting values that were moved into their bounds, zero_observations is the number of zero survey observations treated as missing, and restricted_random names the random-effect arrays that the map ties or fixes.

如果目标函数值之差不超过 10⁻⁸，且每个参数之差不超过 `1e-6 * max(1, abs(p1), abs(p2))`，之后失败的重复优化不会覆盖实际返回成功的轮次。这些容差只用于识别数值上等价的重复轮次；目标函数有实质改善或参数向量相距较远时，保留目标函数值较低的优化轮次。全部原始代码和消息保留在 `optimizer_history`，`raw_opt$selected_pass` 指出所保留轮次。最终梯度、Hessian 和边界检查仍独立于优化器代码。

A repeated pass that failed does not replace a pass that actually succeeded when the objective values differ by at most 10⁻⁸ and every parameter differs by at most `1e-6 * max(1, abs(p1), abs(p2))`. These tolerances identify numerically equivalent repeated passes; when the objective improves materially or the parameter vectors are far apart, the pass with the lower objective is kept. All raw codes and messages remain in `optimizer_history`, and `raw_opt$selected_pass` identifies the retained pass. The final gradient, Hessian and boundary checks remain separate from the optimizer code.

从单组初值出发的优化可能停在通过全部收敛诊断的局部最优，ALSCL 的生长参数尤其如此。`diagnostics` 中的检查只针对所得到的解，不能说明是否存在更好的解。因此，只用一组初值（`nstarts = 1`，默认）的拟合会给出提示，除非设了 `silent = TRUE`；`fit_scenarios()`，以及设 `silent = FALSE` 时的 `hindcast_model()` 和 `self_test()`，每次调用只提示一次；`retro_model()`、`profile_model()` 和 `sim_model()` 不给出这条提示。用于报告的结果请至少使用三组初值（`nstarts = 3` 或更多）和更大的 `start_spread`（例如 0.5），并比较 `start_diagnostics` 中的目标函数值。

An optimization from a single set of starting values can stop at a local optimum that passes every convergence diagnostic, particularly for the growth parameters of ALSCL. The checks in `diagnostics` concern the solution found and do not show whether a better optimum exists. A fit from one set of starting values (`nstarts = 1`, the default) therefore gives a message unless `silent = TRUE`; `fit_scenarios()`, and `hindcast_model()` and `self_test()` with `silent = FALSE`, give it once per call, and `retro_model()`, `profile_model()` and `sim_model()` do not give it. For results that will be reported, use at least three sets of starting values (`nstarts = 3` or more) with a wider `start_spread` (for example 0.5) and compare the objectives in `start_diagnostics`.

`diagnostics` 中的收敛诊断使用梯度、Hessian、协方差矩阵和边界，不使用优化器的原始代码，后者单独报告（`convergence_code`）。检查结论 `diagnostics$numerical_ok` 要求最大绝对梯度小于 0.001、Hessian 和协方差矩阵正定、没有参数碰到优化器边界或自然尺度边界，也没有参数实际上已到极限，所以优化结束后再做的牛顿（Newton）迭代使梯度变得很小的拟合，在代码不为零时也能通过。这时 `diagnostics$notes` 给出 `nlminb()` 的代码和消息，并说明拟合为何通过；未设 `silent = TRUE` 的拟合把这条说明显示为 "Fit note: ..."，`summary()` 和 `diagnose_model()` 把它打印为 "Note: ..."，`summary()` 打印在收敛诊断表的下方。未通过检查的拟合则把代码和消息列为 `diagnostics$issues` 的第一项。收敛诊断还查找实际上已到极限、但没有碰到边界的参数，即 `log_t0` 低于 -10（ALSCL；这时 t0 等于 `t0_lower`）、标准差或变异系数（`cv_len`，以及 ALSCL 的 `cv_grow`）的对数低于 -9（方差为零），以及 logit 相关系数的绝对值大于 15（相关系数落在取值范围的端点）。这样的拟合与停在边界上的拟合一样通不过检查（`numerical_ok = FALSE`）。`diagnostics$limit_parameters` 列出这些参数及其自然尺度上的值，`diagnostics$at_limit` 指出是否存在这样的参数，`diagnostics$advice` 给出处理建议，即用 `map` 把该参数固定在选定的值上并重新拟合，相关系数为零时也可改用 `structure = list(correlation_range = "symmetric")`。`diagnostics$plausibility` 列出不改变检查结论的合理性提示。补充个体的平均体长比第二个体长组的下界低两个体长组宽度以上，对数尺度上观测误差标准差的估计值大于 0.9，给定年龄时体长的变异系数（cv_len）或生长增量的变异系数（cv_grow，ALSCL）的估计值大于 0.3（本包用于提示复查的阈值），或估计的初始总死亡系数低于最小的自然死亡系数时，都会给出提示。除补充个体的平均体长外，这些提示只针对被估计的参数，不针对用 `map` 固定的值。阈值保存在 `diagnostics$check_thresholds` 中。拟合的提示信息和 `summary()` 显示这些建议和合理性提示；`summary()` 的结果在有内容时包含 advice 和 plausibility 两个元素，以及保存优化器代码说明的 notes 元素。用 `save_assessment()` 保存的拟合结果保留保存时的检查结论。

The convergence diagnostics in `diagnostics` use the gradient, the Hessian, the covariance matrix and the bounds, not the raw optimizer code, which is reported separately (`convergence_code`). Their verdict, `diagnostics$numerical_ok`, requires a maximum absolute gradient below 0.001, positive-definite Hessian and covariance matrices, no parameter at an optimizer bound or at a natural-scale boundary and no parameter at its limit in practice, so a fit whose additional Newton steps after `nlminb()` reach a small gradient passes with a nonzero code. `diagnostics$notes` then gives the code and the message of `nlminb()` and says why the fit passes; a fit run without `silent = TRUE` prints this note as "Fit note: ...", and `summary()` and `diagnose_model()` print it as "Note: ...", `summary()` below the table of the convergence diagnostics. For a fit that fails the checks the code and the message are the first entry of `diagnostics$issues`. The checks also look for parameters that are at their limit in practice although they have not reached a bound. These are `log_t0` below -10 (ALSCL; t0 then equals `t0_lower`), the logarithm of a standard deviation or of a coefficient of variation (`cv_len`, and `cv_grow` of ALSCL) below -9 (a variance of zero) and a logit correlation with an absolute value above 15 (a correlation at the end of its range). Such a fit fails the checks (`numerical_ok = FALSE`), as a fit that stopped at a bound does. `diagnostics$limit_parameters` lists these parameters with their values on the natural scale, `diagnostics$at_limit` says whether there is one, and `diagnostics$advice` says what to do, which is to fix the parameter with `map` at a chosen value and refit or, for a correlation at zero, to use `structure = list(correlation_range = "symmetric")`. `diagnostics$plausibility` lists notes that do not change the verdict of the checks. A note is given when the mean length of recruits lies more than two length-bin widths below the lower border of the second length bin, when the estimated standard deviation of the observation error on the log scale is above 0.9, when an estimated coefficient of variation of length at age (cv_len) or of the growth increment (cv_grow, ALSCL) is above 0.3 (a screening threshold in this package), or when the estimated initial total mortality rate is below the smallest natural mortality rate. Except for the mean length of recruits, the notes concern estimated parameters only, not values fixed with `map`. The thresholds are stored in `diagnostics$check_thresholds`. The messages of a fit and `summary()` show the advice and the plausibility notes; the result of `summary()` holds them as advice and plausibility, and the note on the optimizer code as notes, when there are any. A fit saved with `save_assessment()` keeps the verdict stored with it.

M 按年龄和时间步给出时，各年龄组的总死亡系数（`Z`）等于 F 加上该年龄、该时间步的 M，存活和渔获方程都用这个值。init_Z 的默认初值使用第一个时间步 M 的中位数。以矩阵给出的常数、与 logistic 曲线相同的 `survey_q`、各列相同的 `survey_q` 矩阵，或全为 1 的 `survey_q_age`，给出的拟合与默认输入的拟合只相差舍入误差。M 是一项假定。调查指数提供总死亡系数的信息，不能把它分成捕捞死亡系数和自然死亡系数，所以 M 的误差直接进入 F，拟合的目标函数不能作为选择 M 的依据。只有在有独立估计（例如多鱼种模型）时才给出按年龄和时间步的 M。`survey_q` 和 `survey_q_age` 是同一类假定。可捕系数随体长或年龄下降而没有给出时，拟合会把它当作更高的死亡系数。使用了这些形式的拟合，`summary()` 显示 `Fixed inputs` 一行，`summary()` 的结果中有 inputs 元素。

With M by age and time step, total mortality at age (`Z`) is F plus the M of that age and time step, in survival and in the catch equation. The default starting value of init_Z uses the median of M in the first time step. A constant given as a matrix, `survey_q` equal to the logistic curve, a `survey_q` matrix with equal columns, or `survey_q_age` of ones gives the fit of the default inputs up to rounding error. M is an assumption. The survey index informs total mortality but not its split into fishing and natural mortality, so an error in M enters F directly, and the objective of a fit is not a basis for choosing M. Supply M by age and time step only when independent estimates exist, for example from a multispecies model. `survey_q` and `survey_q_age` are assumptions of the same kind. A survey catchability that declines with length or age is otherwise fitted as higher mortality. For a fit that uses these forms, `summary()` shows a line `Fixed inputs`, and the result of `summary()` has the element inputs.

过程密度按完整的偏差数组计算。map 把 `dev_log_R`、`dev_log_F` 或 `dev_log_N0` 的元素设为共享值，或用 NA 固定其中的元素时，只有对应的标准差和相关系数参数也固定才被接受；否则这些估计有偏，拟合被拒绝。每个时间步只用一个各组共享的 F 偏差时，请用 `F_structure = "year"`，它有自己正确归一化的密度。元素共享时，共享值的先验标准差小于所给的标准差；带有共享或固定元素的拟合，其目标函数不能与对这些偏差使用其他 map 的拟合比较（例如用 AIC）。若 map 固定了某些偏差，或让多个偏差取相同值，两次拟合还须对该过程使用相同的标准差和实际参与计算的相关系数。否则，即使两次拟合预测的调查指数相同，该过程的概率密度也可能使 AIC 不同。拟合结果的 `restricted_random` 列出涉及的数组。

The process densities are evaluated on the complete arrays of deviations. A map that ties entries of `dev_log_R`, `dev_log_F` or `dev_log_N0` to shared values, or fixes entries with NA, is therefore accepted only when the matching standard deviation and correlation parameters are fixed too; otherwise their estimates would be biased and the fit is rejected. For one F deviation per time step shared by all groups, use `F_structure = "year"`, which has its own correctly normalized density. With tied entries the shared value has a smaller prior standard deviation than the stated one, and the objective of a fit with tied or fixed entries cannot be compared (for example by AIC) with fits that use another map for these deviations. If a map fixes deviations or ties them to a common value, both fits must use the same standard deviation and the same active correlations for that process. Otherwise its density can change AIC even when both fits predict the same survey index. `restricted_random` in the fit names the arrays concerned.

超出边界的初值会被移到最近的边界，用户给定的初值给出警告，默认初值给出提示，拟合结果的 `clamped_starts` 列出这些初值。

Starting values outside their bounds are moved to the nearest bound, with a warning when the value was supplied and a message when it is a default. `clamped_starts` in the fit lists them.

mean_log_R 和 log_init_Z 的默认初值，以及某些情况下 Linf 的初值，由数据得到，而不取自 `create_parameters()`。mean_log_R 的初值是各体长组调查指数之和在总和为正的各时间步上的均值的对数；给出 `survey_q_age` 时再加上 `-log(survey_q_age[1])`。log_init_Z 的初值是 `log(M + 0.3)`，其中 M 是每个时间步的自然死亡系数（M 不是单个数值时取第一个时间步 M 的中位数）；这个初值达到 log_init_Z 的上界时，上界提高到 `log(2 * (M + 0.3))`。ACL 中 Linf 的默认初值（60）和上下界（10 到 100）采用黄尾鲽示例的体长单位。上界低于最大体长组中点的 1.2 倍，或初值不在该中点的 0.7 到 2 倍之间时，初值改为某个体长组中点的 1.1 倍：调查指数在各时间步上求和、再沿体长组累加，在这个体长组达到总量的 99%；该中点的 0.5 倍低于默认下界（10）时，下界改为这个值；上界改为最大中点的 2 倍。因此体长组延伸到最大个体以上时，真实的 Linf 不会被排除在外（[设置初值和边界](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/fitting-controls.html#starts)）。在 `parameters`、`parameters.L` 或 `parameters.U` 中给出的初值或上下界会替换由数据得到的值，所以 `create_parameters()` 返回的完整列表会替换全部这些值；只给出要改的项。这些规则读取初值，所以在 `parameters` 中给出的初值可能改变上下界：Linf 的初值不在最大中点的 0.7 到 2 倍之间时，Linf 的上下界按数据设置；给出 log_init_Z 的初值时，其上界保持默认值。`self_test()`、`profile_model()` 和 `retro_model()` 的重新拟合沿用原拟合的上下界（`retro_model()` 沿用全部时间步的拟合的上下界），给 `refit_model()` 新的初值也不会改变上下界。

The default starting values of mean_log_R and log_init_Z, and in some cases that of Linf, are taken from the data, not from `create_parameters()`. The starting value of mean_log_R is the log of the mean, over the time steps with a positive total, of the survey index summed over length bins, raised by `-log(survey_q_age[1])` when `survey_q_age` is given. The starting value of log_init_Z is `log(M + 0.3)`, where M is the natural mortality rate per time step (the median of M in the first time step when M is not one number); when this value reaches the upper bound of log_init_Z, that bound is raised to `log(2 * (M + 0.3))`. The default starting value (60) and bounds (10 to 100) of Linf are in the length units of the yellowtail flounder example. When the upper bound is below 1.2 times the largest length-bin midpoint, or the starting value is outside 0.7 to 2 times that midpoint, the starting value becomes 1.1 times the midpoint of the length bin at which the survey index, summed over time steps and accumulated over length bins, reaches 99 percent of its total; the lower bound becomes 0.5 times that midpoint when this is below the default (10), and the upper bound 2 times the largest midpoint, so that length bins extending beyond the largest fish do not exclude the true Linf ([Set starting values and bounds](https://fanzhang-lab-shou.github.io/ALSCL/articles/fitting-controls.html#starts)). A starting value or bound given in `parameters`, `parameters.L` or `parameters.U` replaces the value taken from the data, so the complete lists of `create_parameters()` replace all of them; give only the entries that you change. Because these rules read the starting values, one given in `parameters` can change the bounds: a starting value of Linf outside 0.7 to 2 times the largest midpoint sets the bounds of Linf from the data, and a starting value of log_init_Z keeps the default upper bound. `self_test()`, `profile_model()` and `retro_model()` give their refits the bounds of the original fit (for `retro_model()`, the fit to all time steps), and new starting values given to `refit_model()` do not change the bounds.

`run_acl(x)` 和 `run_alscl(x)` 默认在 `nlminb()` 优化结束后，对选中的拟合最多再做五次牛顿（Newton）迭代（`polish = TRUE`）。只有数值 Hessian 正定、参数严格位于上下界之内、最大绝对梯度下降，且目标函数的增加不超过 10⁻⁸（浮点舍入的容差）时，才接受一次迭代。牛顿步不满足后三个条件之一时，步长减半，最多减半 15 次，直到满足为止；减半后仍都不满足时，这次迭代无法接受。遇到无法接受的迭代、Hessian 不正定、某个参数离边界不超过 10⁻⁷，或最大绝对梯度降到 10⁻⁶（这些牛顿迭代的梯度容差）以下时，迭代停止；`fit$refinement$status` 记录停止的原因。前五次停在无法接受的一次或五次用完，而最大绝对梯度仍不小于 0.001 时，最多再做五次；后五次保留其他条件，只允许目标函数在其工作精度内增加，即增加不超过 `sqrt(.Machine$double.eps)` 乘以 1 与目标函数绝对值中的较大者。这些牛顿迭代不能弥补数据信息的不足，也不能修复不合适的模型。`polish = FALSE` 时不做这些迭代。它们可能在数值精度上改变估计值。

By default (`polish = TRUE`), `run_acl(x)` and `run_alscl(x)` take up to five additional Newton steps after `nlminb()` for the selected fit. A step is accepted only when the numerical Hessian is positive definite, the parameters stay strictly inside their bounds, the maximum absolute gradient decreases and the objective rises by at most 10⁻⁸, a tolerance for floating-point roundoff. A Newton step that fails one of the last three conditions is halved, up to 15 times, until it meets them; when none of the halved steps meets them, the step cannot be accepted. The steps stop at a step that cannot be accepted, when the Hessian is not positive definite, when a parameter is within 10⁻⁷ of a bound or when the maximum absolute gradient falls below 10⁻⁶, the gradient tolerance of these steps; `fit$refinement$status` says which. When this first pass ends at a step that cannot be accepted or after five steps, and the maximum absolute gradient is still 0.001 or more, a second pass of up to five steps keeps the other conditions and allows the objective to rise by at most its working precision, `sqrt(.Machine$double.eps)` times the larger of 1 and the absolute objective. The additional Newton steps cannot repair insufficient information or an inappropriate model. Set `polish = FALSE` to skip them. They can change estimates at numerical precision.

优化结束后再做的牛顿（Newton）迭代（`polish = TRUE`）需要计算 Hessian 时，共用 `sd_cores` 的核数上限，进程数不超过自由固定效应参数的个数。只有使用进程复制（fork），并且本会话与 `TMB::sdreport()` 的比较结果逐位相同时，才并行计算；只有一个自由参数的拟合和使用 socket 进程的会话顺序计算。进程复制失败时给出警告并改为顺序计算。`fit$refinement$hessian_calculations` 记录每个已计算 Hessian 的方法、核数和回退情况。空表表示没有返回 Hessian；`fit$refinement$status` 说明是没有做这些牛顿迭代还是求值失败。

When the additional Newton steps after `nlminb()` (`polish = TRUE`) need a Hessian, its calculation shares the `sd_cores` limit, with at most one process per free fixed-effect parameter. It runs in parallel only with forked processes, and only if the comparison of the session with `TMB::sdreport()` found identical results; fits with one free parameter and sessions with socket workers compute it sequentially. If forking fails, a warning is given and the Hessian is computed sequentially. `fit$refinement$hessian_calculations` records the method, the cores and any fallback for each Hessian computed. An empty table means that no Hessian was returned; `fit$refinement$status` tells whether the additional Newton steps were skipped or an evaluation failed.

`parameters` 中的值只是初值，只有 map 才固定参数。`map = NULL` 或 `list()` 使用模型的默认设置。ACL 默认固定 `log_std_log_F`、`logit_log_F_y`、`logit_log_F_a` 和 `t0`；ALSCL 默认固定 `log_sigma_log_F` 和 `log_t0`。具名的 NULL 项（如 ALSCL 的 `list(log_sigma_log_F = NULL)`）释放该参数；请把列表直接作为 `map` 传入，因为 `generate_map()` 会移除 NULL 项。用单方括号赋值 `map["name"] <- list(NULL)` 保留这一项；`map$name <- NULL` 会删除该项，默认固定随之恢复。调用中给出的 map 整体替换保存的 map，因此输入列表保存了 map 时，请在该 map 的副本中释放参数：`cfg <- x$fit_config$acl; cfg$map["log_std_log_F"] <- list(NULL); run_acl(x, map = cfg$map)`。完整的输入检查表、参数表和可运行示例见[如何拟合自己的调查数据？](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/case-fit-survey.html)。

Values in `parameters` are starting values; only the map fixes parameters. `map = NULL` or `list()` applies the model defaults. ACL fixes `log_std_log_F`, `logit_log_F_y`, `logit_log_F_a` and `t0` by default, and ALSCL fixes `log_sigma_log_F` and `log_t0`. A named NULL entry, such as `list(log_sigma_log_F = NULL)` for ALSCL, releases that parameter; pass the list directly as `map`, because `generate_map()` removes NULL entries. Keep the entry with single-bracket assignment, `map["name"] <- list(NULL)`; `map$name <- NULL` deletes the entry and the default fix applies again. A map given in the call replaces the stored map as a whole, so for an input list that stores a map, release the parameter in a copy of that map: `cfg <- x$fit_config$acl; cfg$map["log_std_log_F"] <- list(NULL); run_acl(x, map = cfg$map)`. [How do I fit my own survey data?](https://fanzhang-lab-shou.github.io/ALSCL/articles/case-fit-survey.html) gives the complete input checklist, parameter table and a runnable example.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
a <- run_acl(x)
# 只有这次拟合用 TMBad / Use TMBad for this fit only
a_tmbad <- run_acl(x, framework = "TMBad", silent = TRUE)
c(a$framework, a_tmbad$framework)
```

<a id="run_alscl"></a>
## `run_alscl()`

拟合年龄与体长结构的 ALSCL 模型 / Fit the age- and length-structured ALSCL model

`run_acl(x)` 和 `run_alscl(x)` 接受输入列表 `x`。对 `YTF_example`，每个函数读取 `fit_config` 中本模型的设置；调用中显式给出的参数优先于保存的设置。三张表和各项设置也可以作为单独的参数给出，或用 `do.call()` 传入。两个函数共用标准误计算设置。`a$sd_info` 和 `b$sd_info` 记录标准误的实际计算方式。

`run_acl(x)` and `run_alscl(x)` accept an input list `x`. For `YTF_example`, each function reads the settings of its own model in `fit_config`; arguments given in the call override stored settings. The three tables and the settings can also be given as separate arguments, or passed with `do.call()`. Both functions use the same settings for standard errors. `a$sd_info` and `b$sd_info` record how the standard errors were computed.

使用估计值前先查看 `fit$diagnostics$report_ok`。模型输出、估计值或要求计算的标准误含非有限值时，拟合未通过收敛诊断。按所选输出级别省略的标准误不参加此项检查。如果可选的分块 delta 法计算失败，ALSCL 会发出警告并改用 `TMB::sdreport()` 重新计算标准误。请查看 `fit$sd_info` 中的实际计算方法和原因。

Check `fit$diagnostics$report_ok` before using estimates. Nonfinite values in model output, estimates or requested standard errors cause the convergence diagnostics to fail. A standard error deliberately omitted by the selected reporting level is excluded from this check. If the optional blocked delta method fails, ALSCL issues a warning and recomputes standard errors with `TMB::sdreport()`. Check `fit$sd_info` for the method used and the reason.

```r
run_alscl (data.CatL, data.wgt, data.mat, rec.age, nage, M, sel_L50 = NULL, sel_L95 = NULL,
    growth_step = NULL, parameters = NULL, parameters.L = NULL, parameters.U = NULL,
    map = NULL, len_mid = NULL, len_border = NULL, len_lower = NULL, len_upper = NULL,
    output = FALSE, train_times = 1, ncores = 1, silent = FALSE, zero_action = c("missing",
        "error"), control = list(), nstarts = ncores, F_structure = c("group_year",
        "year"), polish = TRUE, structure = list(), start_spread = 0.15, t0_lower = 0,
    survey_q = NULL, survey_q_age = NULL, algorithm = "auto", framework = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `data.CatL` | `必填 / required` | 调查指数表（首列为体长标签，其后至少两个以数值标注的时间列），或包含三张表和拟合设置的输入列表（如 YTF_example）。文本单元格 "NA" 和 ""（前后可有空格）读作缺失值。 | Survey index table, a data frame or matrix with length labels in its first column followed by at least two numerically labelled time columns, or an input list such as YTF_example. Text cells "NA" and "", also with spaces around them, are read as missing values. |
| `data.wgt` | `必填 / required` | 体重表（各体长组的平均个体体重），标签、列和维度与调查指数表相同。 | Weight table (mean individual weight by length bin), with the labels, columns and dimensions of the survey index table. |
| `data.mat` | `必填 / required` | 成熟比例表（各体长组的成熟比例，0-1），排列与调查指数表相同。 | Maturity table (proportion mature by length bin, 0-1), with the layout of the survey index table. |
| `rec.age` | `必填 / required` | 补充年龄，单位为年，必须大于 t0。 | Recruitment age in years, greater than t0. |
| `nage` | `必填 / required` | 年龄组数（至少两个），包括附加年龄组（plus group），附加年龄组包括达到或超过该组起始年龄的个体。 | Number of age classes including the plus group (at least two). |
| `M` | `必填 / required` | 每个模型时间步的自然死亡系数（季度时间步时为年死亡系数除以 4），非负，有三种形式。一个数表示所有体长、年龄和时间步共用一个值。每个年龄组一行（nage 行）、每个时间步一列的矩阵，或只有一列并用于所有时间步的矩阵，是按年龄和时间步的 M。每个体长组一个值的数值向量是按体长的 M，对所有年龄和时间步相同；`lorenzen_M()` 可以算出这样的向量。后两种形式由 `dim` 属性区分，有两个维度的对象（即使只有一列）按年龄读取，没有维度的向量按体长读取，所以不随时间变化的各年龄组 M 写作 `matrix(M_at_age, ncol = 1)`。每个时间步一列的矩阵可以有数值列名，每个列名须与该列的时间步相差不超过一个时间步的百分之一，所以按 `data.CatL` 的时间标签写的列名（例如 2000.083）和按拟合在 `year` 中保存的时间步写的列名（2000.08333333333）都被接受。只要一列用数字标明时间，所有列名就都须标明时间。行也按顺序读取：行名为数字时，必须依次是模型的年龄（rec.age、rec.age + growth_step、……），相差不超过一个时间步的百分之一，最后一个行名可以以 "+" 结尾表示附加年龄组。只要有一个行名是数字，所有行名都须是年龄。行名重复、顺序错误或年龄不在模型中时，拟合停止，提示中指出第一个不符的行。按体长的向量的名称为数字或体长标签时，必须依次是 `data.CatL` 的体长标签或体长组中点。没有名称或只有描述性名称的行、列和元素按原顺序读取，请自行核对顺序。其他对象会报错并说明应有的维度。 | Nonnegative natural mortality rate (M) per model time step (for quarterly time steps, the annual rate divided by 4), in one of three forms. A single number is one rate for all lengths, ages and time steps. A matrix with one row per age class (nage rows) and one column per time step, or one column that is used for every time step, is M by age and time step. A numeric vector with one value per length bin is M by length, the same for all ages and time steps; `lorenzen_M()` computes such a vector. The `dim` attribute tells the last two forms apart. An object with two dimensions is read as M by age, also when it has one column, and a vector without dimensions is read as M by length. M by age that is constant over time is therefore `matrix(M_at_age, ncol = 1)`. A matrix with one column per time step may have numeric column names; each must equal the time step of its column to within one hundredth of a time step, so names written as the time labels of `data.CatL` (for example 2000.083) and as the time steps that the fit stores in `year` (2000.08333333333) are both accepted. If any column name gives a time, all must do so. Rows are read in order as well: row names that are numbers must be the ages of the model (rec.age, rec.age + growth_step, ...) in their order, to within one hundredth of a time step, and the last may end in "+" for a plus group. If any row name is a number, all must be ages. Duplicates, a wrong order or an age that is not in the model stop the fit with a message that names the first row out of place. The names of a vector by length that are numbers or length labels must be the length labels of `data.CatL` or the bin midpoints, in order. Rows, columns and elements without names, or with only descriptive names, are read in their order, so check that order yourself. Any other object is rejected with the expected dimensions. |
| `sel_L50` | `NULL` | 调查可捕系数达到 50% 的体长；与 sel_L95 一起定义最大值为 1 的 logistic 调查可捕系数曲线。给出 survey_q 时两者都保持 NULL。 | Lengths at 50 and 95 percent survey catchability, which define a logistic survey catchability curve with a maximum of 1. Leave both as NULL when survey_q is supplied. |
| `sel_L95` | `NULL` | 调查可捕系数达到 95% 的体长，必须大于 sel_L50。给出 survey_q 时两者都保持 NULL。 | Lengths at 50 and 95 percent survey catchability, which define a logistic survey catchability curve with a maximum of 1. Leave both as NULL when survey_q is supplied. |
| `growth_step` | `NULL` | 每个时间步包含的年数，季度为 0.25；NULL 时，rec.age 小于 1 取 rec.age，否则取 1。时间标签必须落在从第一个标签开始、间隔为该值的等间距网格上。与网格相差不超过一个时间步的百分之一的标签也被接受，并按网格值读取，因此月度标签（`growth_step = 1/12`）至少写三位小数，例如 2000.083；拟合在 `year` 中保存网格值。缺失的时间步保留为调查值为 NA 的列，并提供每个时间步的体重和成熟比例。 | Time between consecutive ages, in years; 0.25 for quarters. NULL uses rec.age when it is below one, otherwise one. The time-column labels must lie on the regular grid that starts at the first label and has this spacing. A label within one hundredth of a time step of the grid is accepted and read as the grid value, so monthly labels (`growth_step = 1/12`) need three or more decimals, for example 2000.083; the fit stores the grid values in `year`. Keep missing time steps as NA survey columns with weights and maturity for every time step. |
| `parameters` | `NULL` | 固定效应参数初值的命名列表，采用优化时使用的变换尺度（对数或 logit 尺度）。 | Named list of starting values of the fixed-effect parameters, on the working scale (log or logit). |
| `parameters.L` | `NULL` | 下界的命名列表，采用优化时使用的变换尺度。边界作用于应用 map 之后的自由参数，超出边界的自由初值移到边界上。 | Named list of lower bounds on the working scale. The bounds apply to the free parameters after the map; free starting values outside them are moved to the bound. |
| `parameters.U` | `NULL` | 上界的命名列表，采用优化时使用的变换尺度。边界作用于应用 map 之后的自由参数，超出边界的自由初值移到边界上。 | Named list of upper bounds on the working scale. The bounds apply to the free parameters after the map; free starting values outside them are moved to the bound. |
| `map` | `NULL` | TMB 的 map（命名的因子列表）。factor(NA) 把参数固定在所给的值；具名的 NULL 项释放该参数；整个 map 为 NULL 或 list() 时使用模型的默认设置。未列出的默认设置保留。 | Named list of TMB factors. factor(NA) fixes a parameter at its supplied value; a named NULL entry releases that parameter. A whole map = NULL or list() applies the model defaults. Defaults not named remain in force. |
| `len_mid` | `NULL` | 各体长组的中点，长度与数据行数相同；给出时代替从体长标签读出的值。 | Finite length-bin midpoints, one per row of the data; they replace the values read from the length labels. |
| `len_border` | `NULL` | 体长组之间的内部边界，个数比体长组少一个。体长标签是彼此不相接的区间（如 "10-14"、"15-19"）时，须同时给出 len_mid 和 len_border。 | Interior boundaries between length bins, one fewer than the number of length bins. Interval labels with gaps, such as "10-14" and "15-19", need both len_mid and len_border. |
| `len_lower` | `NULL` | 已弃用。可选的各组下界；首项必须为 `-Inf`，其余项须等于 len_border，因此该参数不能改变拟合。请保持为 NULL。 | Deprecated. Optional lower bin boundaries; the first entry must be `-Inf` and the others must equal len_border, so the argument cannot change a fit. Leave it NULL. |
| `len_upper` | `NULL` | 已弃用。可选的各组上界；末项必须为 `Inf`，其余项须等于 len_border，因此该参数不能改变拟合。请保持为 NULL。 | Deprecated. Optional upper bin boundaries; the last entry must be `Inf` and the others must equal len_border, so the argument cannot change a fit. Leave it NULL. |
| `output` | `FALSE` | TRUE 时把诊断表和图保存到 output/ 目录下。 | Save diagnostic tables and plots below output/ when TRUE. |
| `train_times` | `1` | 从每组初值出发连续优化的次数；不增加初值的组数。 | Positive integer. Number of successive optimization passes from each set of starting values; it does not add sets of starting values. |
| `ncores` | `1` | 并行优化所用 socket 进程数的上限，各进程从不同的初值组出发优化，实际不超过 nstarts；不是单次优化内的线程数。 | Maximum number of socket workers that run the optimization from different sets of starting values, at most nstarts; it does not set threads within one optimization run. |
| `silent` | `FALSE` | TRUE 不显示拟合的进度信息。C++ 编译器的输出不会被屏蔽。它在编译模型时出现，即第一次拟合时，以及 R、TMB、RcppEigen 或模型代码更新之后（见 `alscl_speed()`）。 | Logical. TRUE suppresses the progress messages of the fit. It does not suppress the output of the C++ compiler, which appears when a model is compiled: at the first fit, and again after an update of R, TMB, RcppEigen or the model code (see `alscl_speed()`). |
| `zero_action` | `c("missing", "error")` | "missing" 把调查丰度指数的零值当作缺失排除；"error" 遇到零值时报错。NA 始终为缺失，负值或无穷值报错。不区分大小写。 | "missing" excludes zero observations as missing; "error" rejects them. NA is always missing; negative or infinite values are errors. Letter case does not matter. |
| `control` | `list()` | 传给 `nlminb()` 的命名控制列表，例如 `list(iter.max = 3000)`。软件包改动了 `nlminb()` 的两项默认值：`iter.max = 2000` 和 `eval.max = 10000`（`nlminb()` 中为 150 和 200）。其他控制项保留 `nlminb()` 的默认值；NULL 项（例如 `list(eval.max = NULL)`）恢复该控制项在 `nlminb()` 中的默认值。 | A named list of `nlminb()` control settings, for example `list(iter.max = 3000)`. The package changes two defaults of `nlminb()`: `iter.max = 2000` and `eval.max = 10000` (150 and 200 in `nlminb()`). The other settings keep the `nlminb()` defaults, and a NULL entry, for example `list(eval.max = NULL)`, restores the `nlminb()` default of that setting. |
| `nstarts` | `ncores` | 初值的组数，默认等于 ncores。比较不同的并行进程数时应固定此值，使计算量相同；第二组及之后的初值只对自由参数加可重复的扰动。 | Number of sets of starting values; defaults to ncores. Fix it when comparing numbers of workers, so that the work is the same. The second and later sets perturb the free parameters only, in a reproducible way. |
| `F_structure` | `c("group_year", "year")` | "group_year"（默认）给 F 一个年龄（ACL）或体长（ALSCL）与时间的二维一阶自回归（AR(1)）场；"year" 每个时间步只有一个 F，在时间上为 AR(1) 相关，组别相关随之固定，不列入报告。不区分大小写。 | "group_year" (default) gives F a two-dimensional first-order autoregressive (AR(1)) field over age (ACL) or length (ALSCL) and time. "year" uses one F per time step with AR(1) correlation over time; the correlation between groups is then fixed and left out of the reports. Letter case does not matter. |
| `polish` | `TRUE` | TRUE（默认）在 `nlminb()` 优化结束后，对所选拟合最多再做五次牛顿（Newton）迭代；某次迭代无法接受或五次用完后，最大绝对梯度仍不小于 0.001 时，最多再做五次。只有 Hessian 正定、参数保持在上下界之内、最大绝对梯度下降，且目标函数的增加不超过 10⁻⁸（后五次中不超过其工作精度）时，才接受一次迭代；牛顿步不满足后三个条件之一时，步长减半，最多减半 15 次。FALSE 不做这些牛顿迭代。优化器原来的代码保留，`refinement$hessian_calculations` 记录 Hessian 的计算方法和核数。全部条件见下文说明。 | Logical. TRUE (default) takes up to five additional Newton steps after `nlminb()` for the selected fit, and up to five more when the maximum absolute gradient is still 0.001 or more because a step could not be accepted or the five were used. A step is accepted only when the Hessian is positive definite, the parameters stay within their bounds, the maximum absolute gradient decreases and the objective rises by at most 10⁻⁸, or, in the further five steps, by at most its working precision; a Newton step that fails one of the last three conditions is halved, up to 15 times. FALSE skips the steps. The raw optimizer codes are kept, and `refinement$hessian_calculations` records the Hessian method and the number of cores. The details below give all conditions. |
| `structure` | `list()` | 可选的模型结构，为一组设置的名称或各项设置的命名列表。默认（空列表）和 "original" 在每项设置上都是原始结构，它实现了 Zhang 和 Cadigan (2022) 的模型。"von_bertalanffy" 同时选用 `growth_increment = "von_bertalanffy"`、`growth_transition = "bin"`、`initial_length = "growth"` 和 `initial_plus_group = "equilibrium"`，使第一个时间步和生长转移遵循同一个生长模型。列表可以先指定一组设置再追加单项设置，例如 `list(set = "von_bertalanffy", correlation_range = "symmetric")`。"published" 和 "consistent" 分别是 "original" 和 "von_bertalanffy" 的别名。"von_bertalanffy" 的四项设置是作为一组检验的。每个时间步的生长增量相对组宽较小时，只用其中一部分的拟合可能失败，因此 `structure` 列表只改了四项中的一项、两项或三项时，拟合给出一条提示，列出仍为原始取值的设置（`silent = TRUE` 时不显示；一次调用中运行多个拟合的函数最多只提示一次）。"von_bertalanffy" 既是这组设置的名称，也是单项设置 `growth_increment` 的一个取值；`structure = list(growth_increment = "von_bertalanffy")` 只改一项，`structure = "von_bertalanffy"` 四项都改。先指定这组设置再替换其中一项的列表，例如 `list(set = "von_bertalanffy", growth_transition = "midpoint")`，视为有意的选择，不给提示。`correlation_range` 不属于这组设置。各项设置及取值（默认值在前）如下。`growth_increment` 为 "logistic" 时，期望生长增量是体长的递减 logistic 函数，再乘以 `growth_step`。Zhang 和 Cadigan (2022) 定义了这个函数，但没有给出增量等于最大值 50% 和 95% 时的体长，也没有说明增量怎样换算到短于一年的时间步；体长 0.5 Linf 和 0.05 Linf 以及乘以 `growth_step` 是代码中的取法。为 "von_bertalanffy" 时，一个时间步的期望增量为 von Bertalanffy 增量 (Linf - L)(1 - exp(-vbk * growth_step))，但剩余生长量 Linf - L 平滑化为 s log(1 + exp((Linf - L)/s))，s = 0.01 Linf，因此 Linf 和 vbk 的含义与年龄体长曲线中相同。增量在 Linf 附近仍为正，高于 Linf 后逐渐趋近于零，个体只会略微长过 Linf；Linf 是渐近体长，不是不可超越的上限。数据中有许多个体大于平均渐近体长时拟合较差，Linf 的标准误可能非常小。logistic 增量在 Linf 以上仍为正。`growth_transition` 为 "midpoint" 时，体长组内所有个体都从组中点开始生长；为 "bin" 时，起始体长在组内均匀分布，转移概率在整个体长组上积分，因此每个时间步的增量相对组宽较小时（例如季度时间步配较宽的体长组），个体仍会进入下一个体长组。这时，组宽为增量的几倍时，世代的平均体长与生长曲线接近；组宽大得多时仍是近似，因为每个时间步之后个体都在所在体长组内均匀分布。`initial_length` 为 "length_at_age" 时，第一个时间步每个年龄都采用变异系数为 cv_len 的年龄体长分布；为 "growth" 时，第一个年龄采用该分布，其后每个年龄由前一年龄按 init_Z 存活并生长一步得到，与之后各时间步相同。`initial_plus_group` 为 "single_cohort" 时，第一个时间步的附加年龄组只含一个世代；为 "equilibrium" 时，等于在总死亡系数 init_Z 下所有更老世代之和。`correlation_range` 为 "positive" 时，补充量以及 F 在时间和体长上的 AR(1) 相关系数在 0 和 1 之间，是 `logit_*` 参数的 logistic 变换；为 "symmetric" 时，相关系数在 -1 和 1 之间，等于 2 * logistic - 1，因此 `logit_*` 等于 0 表示不相关，也可以估计负相关。`logit_*` 的初值或固定值在两种设置下含义不同，相关系数 rho 在 "positive" 下为 `qlogis(rho)`，在 "symmetric" 下为 `qlogis((rho + 1) / 2)`。`initial_deviations` 设定第一个时间步各年龄对数尾数（初始年龄结构）的偏差。为 "cumulative" 时，第一个年龄之后每个年龄的对数尾数等于前一年龄的对数尾数减去 init_Z 再加一个正态偏差，因此偏差沿年龄累加，`dev_log_N0` 有 `nage - 1` 个元素；为 "independent" 时，按 Zhang 和 Cadigan (2022) 的式 11，对年龄 a = 1 到 `nage`，log N(a) = log R(1) - init_Z (a - 1) + e(a)，其中 R(1) 是第一个时间步的补充量，偏差 e(a) 相互独立，服从正态分布，标准差为初始年龄结构偏差的标准差，这时 `dev_log_N0` 有 `nage` 个元素。第一个年龄也有偏差；第一个时间步报告的补充量 `Rec`（及其标准误）等于该时间步第一个年龄的尾数，包含这个偏差，补充量偏差 `dev_log_R` 的概率密度不变。`initial_plus_group = "equilibrium"` 时，附加年龄组的偏差乘在所有更老世代之和上。`initial_length = "growth"` 时，每个年龄的体长分布由不含偏差的生长和按 init_Z 的存活得到，某个年龄的偏差只乘在该年龄的尾数上。这项设置不属于 "von_bertalanffy" 这组设置。`initial_length = "growth"` 与 `initial_plus_group = "equilibrium"` 同时使用时，补充量恒定、无捕捞且 init_Z 等于 M 的种群保持不变；原始结构做不到这一点。实际采用的设置保存在拟合结果的 `structure` 中；`initial_deviations` 只在取 "independent" 时保存。不区分大小写。 | Optional model structures, the name of a set or a named list of settings. The default (an empty list) and "original" are the original structure for every setting, which implements the model of Zhang and Cadigan (2022). "von_bertalanffy" selects `growth_increment = "von_bertalanffy"`, `growth_transition = "bin"`, `initial_length = "growth"` and `initial_plus_group = "equilibrium"` together, so that the first time step and the growth transition follow one growth model. A list can name a set and add single settings, for example `list(set = "von_bertalanffy", correlation_range = "symmetric")`. "published" and "consistent" are other names of "original" and "von_bertalanffy". The four settings of "von_bertalanffy" were tested as a set. A fit with only some of them can fail when the growth increment per time step is small relative to the bin width, so a `structure` list that changes one, two or three of the four settings gives a message that names the settings left at their original values (unless `silent = TRUE`; a function that runs several fits in one call gives it at most once). "von_bertalanffy" is the name of the set and also a value of the single setting `growth_increment`; `structure = list(growth_increment = "von_bertalanffy")` changes one setting, and `structure = "von_bertalanffy"` changes all four. A list that names the set and replaces one of its settings, for example `list(set = "von_bertalanffy", growth_transition = "midpoint")`, is taken as a deliberate choice and gives no message. `correlation_range` does not belong to the set. The settings and their values (default first) follow. With `growth_increment = "logistic"` the expected growth increment is a decreasing logistic function of length, multiplied by `growth_step`. Zhang and Cadigan (2022) define this function. They give neither the lengths at which the increment is 50% and 95% of its maximum nor the conversion of the increment to a time step shorter than one year; the lengths 0.5 Linf and 0.05 Linf and the multiplication by `growth_step` are those of the code. With "von_bertalanffy" the expected increment over one time step is the von Bertalanffy increment (Linf - L)(1 - exp(-vbk * growth_step)) with the remaining growth Linf - L smoothed as s log(1 + exp((Linf - L)/s)), s = 0.01 Linf, so Linf and vbk have the same meaning as in the length-at-age curve. The increment stays positive near Linf and declines towards zero above it, so fish grow little beyond Linf; Linf is the asymptotic length, not a hard upper limit. Data with many fish larger than the mean asymptotic length then fit poorly, and the standard error of Linf can be very small. The logistic increment stays positive above Linf. With `growth_transition = "midpoint"` every fish in a length bin grows from the bin midpoint. With "bin" starting lengths are uniform within the bin and the transition is integrated over the bin, so fish keep moving to the next bin when the increment per time step is small relative to the bin width (for example quarterly steps with wide bins). The mean length of a cohort then follows the growth curve closely for bins a few times wider than the increment; with much wider bins it remains approximate, because fish are spread evenly over their bin after every step. With `initial_length = "length_at_age"` every age in the first time step has the length-at-age distribution with coefficient of variation cv_len; with "growth" the first age has that distribution and each older age is the previous age after survival at init_Z and one growth step, as in all later time steps. With `initial_plus_group = "single_cohort"` the plus group of the first time step holds one cohort; with "equilibrium" it holds the sum of all older cohorts at total mortality init_Z. With `correlation_range = "positive"` the AR(1) correlations of recruitment and of F over time and length lie between 0 and 1, as the logistic transform of the `logit_*` parameters; with "symmetric" they lie between -1 and 1, as 2 * logistic - 1, so a `logit_*` value of 0 means no correlation and negative correlation can be estimated. A starting or fixed value of a `logit_*` parameter has a different meaning under the two settings; a correlation rho is `qlogis(rho)` under "positive" and `qlogis((rho + 1) / 2)` under "symmetric". `initial_deviations` sets the deviations of the log numbers at age in the first time step (the initial numbers at age). With "cumulative" the log numbers of each age after the first are those of the previous age minus init_Z plus a normal deviation, so the deviations accumulate over ages and `dev_log_N0` has `nage - 1` entries. With "independent", Equation 11 of Zhang and Cadigan (2022), log N(a) = log R(1) - init_Z (a - 1) + e(a) for ages a = 1 to `nage`, where R(1) is the recruitment of the first time step and the deviations e(a) are independent normal with the standard deviation of the initial deviations; `dev_log_N0` then has `nage` entries. The first age also has a deviation, and the reported recruitment `Rec` of the first time step (with its standard error) is the number at the first age in that time step, this deviation included; the recruitment deviations `dev_log_R` keep their density. With `initial_plus_group = "equilibrium"` the deviation of the plus group multiplies the sum of the older cohorts. With `initial_length = "growth"` the length distribution of each age follows from growth and survival at init_Z without deviations, and the deviation of an age multiplies the numbers of that age only. This setting does not belong to the set "von_bertalanffy". With `initial_length = "growth"` and `initial_plus_group = "equilibrium"` a population with constant recruitment, no fishing and init_Z equal to M stays constant over time; with the original structure it does not. The settings used are stored in the `structure` element of the fit; `initial_deviations` is stored only when it is "independent". Letter case does not matter. |
| `start_spread` | `0.15` | 第二组及之后各组初值上所加正态偏差的标准差（优化时使用的变换尺度，多数为对数）。用于报告的结果建议用多组初值并取更大的值（例如 0.5），见返回说明之后的段落。 | Standard deviation of the normal deviates added to the starting values (on the working scale, mostly logarithms) in the second and later sets. For results that will be reported, use several sets of starting values and a larger value (for example 0.5); see the paragraphs after the return value. |
| `t0_lower` | `0` | von Bertalanffy 参数 t0 的下限，单位为年。模型使用 t0 = t0_lower + exp(log_t0)。默认 0 是原始的参数化，此时 t0 为正。取负值（例如 -1）时允许 t0 为负；已知的 t0 写成 `parameters = list(log_t0 = log(t0 - t0_lower))`。没有给出 log_t0 时，其默认初值会换算，使 t0 保持默认值 1/60 年（默认固定）。给出的 log_t0 按新的下限解读。t0_lower 和 log_t0 来自不同地方时（一个来自调用的参数，另一个来自输入列表或拟合中保存的设置，例如 `run_alscl(YTF_example, t0_lower = -1)`，其输入列表保存的 log_t0 是按 t0_lower = 0 选定的），拟合会给出提示信息，说明它对应的 t0（`silent = TRUE` 时不显示）。两者都保存在输入列表中（如 `whiting_example`）或在同一调用中同时给出时，没有提示。报告的 t0 始终在自然尺度上。 | Lower limit of the von Bertalanffy parameter t0 in years. The model uses t0 = t0_lower + exp(log_t0). The default 0 is the original parameterization, in which t0 is positive. Set a negative value, for example -1, to allow negative t0; a known t0 is then supplied as `parameters = list(log_t0 = log(t0 - t0_lower))`. When log_t0 is not supplied, its default starting value is converted so that t0 keeps its default value (1/60 year, fixed by default). A supplied log_t0 is read with the new limit. When t0_lower and log_t0 come from different places, one from the arguments of the call and the other from the input list or the settings stored in a fit (for example `run_alscl(YTF_example, t0_lower = -1)`, whose input list stores a log_t0 chosen for t0_lower = 0), the fit gives a message with the t0 that it means (unless `silent = TRUE`). There is no message when both are stored in the input list, as in `whiting_example`, or both are given in the same call. Reported t0 values are always on the natural scale. |
| `survey_q` | `NULL` | 可选的各体长组调查可捕系数，每个体长组一个正值的数值向量，用来代替由 sel_L50 和 sel_L95 得到的 logistic 曲线，例如钟形（dome-shaped）曲线；`survey_catchability()` 可以算出 logistic 和钟形曲线。每个体长组一行、每个时间步一列的矩阵给出按体长和时间步的调查可捕系数，例如用于调查网具更换之后；只有一列的矩阵按向量读取。按时间步的矩阵可以有数值列名，每个列名须与该列的时间步相差不超过一个时间步的百分之一，与 `M` 相同。只要一列用数字标明时间，所有列名就都须标明时间。矩阵的行名或向量的名称为数字或体长标签时，必须依次是 `data.CatL` 的体长标签或体长组中点。survey_q 与 sel_L50 或 sel_L95 同时给出会报错；输入列表或已保存的拟合中已有这两项时，在调用中加上 `sel_L50 = NULL, sel_L95 = NULL`。这些值是固定输入，不参与估计。 | Optional survey catchability at length, a numeric vector with one positive value per length bin. It is used in place of the logistic curve from sel_L50 and sel_L95, for example for a dome-shaped curve; `survey_catchability()` computes logistic and dome-shaped curves. A matrix with one row per length bin and one column per time step gives survey catchability by length and time step, for example after a change of survey gear; a matrix with one column is read as the vector. A matrix by time step may have numeric column names; each must equal the time step of its column to within one hundredth of a time step, as for `M`. If any column name gives a time, all must do so. Row names of a matrix, or names of a vector, that are numbers or length labels must be the length labels of `data.CatL` or the bin midpoints, in their order. Supplying survey_q together with sel_L50 or sel_L95 is an error; when an input list or a stored fit already holds these two, add `sel_L50 = NULL, sel_L95 = NULL` to the call. The values are fixed inputs and are not estimated. |
| `survey_q_age` | `NULL` | 可选的各年龄组的调查选择性，每个年龄组一个正值的数值向量。这些值与各体长组的调查可捕系数相乘，可以是任何正数，不换算成最大值为 1。默认 NULL 表示各年龄均为 1。这时各体长组调查丰度指数的期望值等于 q(体长) 乘以各年龄的 `survey_q_age[年龄]` 与该体长、该年龄尾数乘积之和，其中 q(体长) 是由 sel_L50 和 sel_L95 或由 survey_q 得到的各体长组调查可捕系数。给出 survey_q_age 而 parameters 中没有 mean_log_R 的初值时，mean_log_R 的默认初值提高 `-log(survey_q_age[1])`，因为调查只看到补充个体的这一部分。此时拟合给出一条提示（`silent = TRUE` 时不给出），一次运行多个拟合的函数每次调用最多只给出一次。名称为数字时，必须依次是模型的年龄。 | Optional survey selectivity at age, a numeric vector with one positive value per age class. The values multiply survey catchability at length, may be any positive number and are not rescaled to a maximum of one. The default NULL is 1 for every age. The expected survey index at length is then q(length) times the sum over ages of `survey_q_age[age]` times numbers at that length and age, where q(length) is the survey catchability at length from sel_L50 and sel_L95 or from survey_q. When survey_q_age is supplied and parameters holds no starting value for mean_log_R, the default starting value of mean_log_R is raised by `-log(survey_q_age[1])`, because the survey then sees only that fraction of the recruits. The fit gives a message with this change unless `silent = TRUE`, at most once per call of a function that runs several fits. Names that are numbers must be the ages of the model in their order. |
| `algorithm` | `"auto"` | 同一体长组和时间步内各年龄的 M 相同且未指定 `survey_q_age` 时，先按体长汇总尾数再计算生长转移。用 `"original"` 按年龄分别计算。 | When M is identical across ages within each length bin and time step and `survey_q_age` is absent, sum numbers over ages before applying growth. Use `"original"` to propagate each age separately. |
| `framework` | `NULL` | 本次拟合所用的自动微分库，TMB 用它编译模型："auto"、"CppAD" 或 "TMBad"。NULL（默认）沿用会话的设置；没有用 `alscl_speed()` 改过时，会话的设置是 "auto"，即 ACL 用 CppAD，ALSCL 用 TMBad。这个参数不改变会话的设置。在 Apple M2 Pro 上，ACL 拟合用 TMBad 快 1.4-1.6 倍；在多数非 Apple 处理器的计算机上，2.6.0 版的 ACL 拟合用 TMBad 反而更慢。第一次用某个库拟合时要编译模型；`refit_model()` 沿用原拟合的库。两个库的结果相差多少，见 `alscl_speed()`。不区分大小写。 | Automatic-differentiation library that TMB compiles the model with for this fit: "auto", "CppAD" or "TMBad". NULL (default) follows the setting of the session, which is "auto" (CppAD for ACL, TMBad for ALSCL) unless `alscl_speed()` changed it. The argument does not change the setting of the session. ACL fits were 1.4-1.6 times faster with TMBad on an Apple M2 Pro. On most computers without an Apple processor they took longer when we timed version 2.6.0. The first fit with a library compiles the model with it, and `refit_model()` keeps the library of a fit. `alscl_speed()` says how closely the results of the two libraries agree. Letter case does not matter. |

**返回 / Returns:** alscl_fit 类的列表，元素用 $ 读取。report 保存种群量和调查预测；opt 保存所选优化参数、目标函数和原始状态；obj 是当前会话的 TMB 对象；est_std、vcov 和 pdHess 保存近似不确定性及 Hessian 状态。gradient、max_abs_gradient（亦为 final_outer_mgc）、convergence_code、bound_hit 和 diagnostics 用于收敛诊断。raw_opt、optimizer_history 和 refinement 保存优化及其后牛顿（Newton）迭代的记录。year、age、体长元数据、growth_step、F_structure 和 elapsed 记录坐标、结构及耗时；starts、start_diagnostics、nstarts 和 workers 记录各组初值、工作进程的 PID、时间及计算量。recipe 保存重新拟合所需的完整输入与设置。从多组初值出发优化时，选取有限目标函数值最低的一次，其收敛诊断结果须另行检查；obj 只有在原会话中动态库保持加载时才能求值。nan_evaluations 是所有这些优化中目标函数为 NA 或 NaN 的求值点个数；在每个这样的点上，`nlminb()` 给出警告 "NA/NaN function evaluation"，把目标函数当作无穷大并改试较短的步长。这些警告不显示；未通过收敛诊断的拟合给出的提示信息，以及从每组初值出发的优化都失败时的报错信息，会给出它们的个数。sd_info 记录标准误的计算方式（方法、核数、耗时）。hessian_info 记录随机效应的 Hessian 预计需要的内存（GB，使用 CppAD 时为 NA）、上限，以及是否使用了压缩形式（见 `alscl_speed()`）。framework 记录本次拟合所用的自动微分库。structure 记录采用的模型结构，t0_lower 记录拟合所用的 t0 下限（`run_acl()` 的拟合也有此项，值为 0），start_spread 记录各组初值的离散程度；start_summary 给出收敛的优化次数、它们目标函数值的范围以及与最优值一致的次数，范围超过 2 时写入 diagnostics$issues。clamped_starts 列出被移入边界的初值，zero_observations 是被当作缺失的零观测个数，restricted_random 列出 map 中设有共享值或固定值的随机效应数组。growth_check 说明在体长组中点生长转移下生长是否在 Linf 以下停止（stalled、该体长，以及个体每个时间步留在该体长组的概率），见“详细说明”。

A list of class alscl_fit, whose elements are read with $. report stores population quantities and survey predictions; opt stores the selected optimizer parameters, objective and raw status; obj is the session-specific TMB object; est_std, vcov and pdHess describe approximate uncertainty and Hessian status. gradient, max_abs_gradient (also final_outer_mgc), convergence_code, bound_hit and diagnostics support the convergence diagnostics. raw_opt, optimizer_history and refinement keep the records of the optimization and of the additional Newton steps after `nlminb()`. year, age, length metadata, growth_step, F_structure and elapsed record coordinates, structure and timing. starts, start_diagnostics, nstarts and workers record the starting values, the process IDs of the workers, timestamps and the work performed. recipe stores complete inputs and fitting settings. Of the optimization runs from different sets of starting values, the one with the lowest finite objective is selected; check its convergence diagnostics separately. Evaluating obj requires the DLL to remain loaded in the fitting session. nan_evaluations is the number of points, over all these runs, at which the objective function was NA or NaN; at each of them `nlminb()` warns "NA/NaN function evaluation", treats the objective as infinite and tries a shorter step. These warnings are not shown; the message of a fit that fails the convergence diagnostics, and the error when the optimization fails from every set of starting values, give their number. sd_info records how the standard errors were computed (method, cores, seconds). hessian_info records the memory in GB that the Hessian of the random effects was expected to need (NA with CppAD), the limit and whether the compressed form was used (see `alscl_speed()`). framework records the automatic-differentiation library of the fit. structure records the model structure used, t0_lower the lower limit of t0 used by the fit (fits of `run_acl()` hold it too, with the value 0) and start_spread the spread of the sets of starting values. start_summary gives the number of optimization runs that converged, the range of their objectives and the number that agree with the best one; a range above 2 is added to diagnostics$issues. clamped_starts lists the starting values that were moved into their bounds, zero_observations is the number of zero survey observations treated as missing, and restricted_random names the random-effect arrays that the map ties or fixes. growth_check reports whether growth stops below Linf under the midpoint growth transition (stalled, the length and the probability of staying in that length bin per time step); see Details.

如果目标函数值之差不超过 10⁻⁸，且每个参数之差不超过 `1e-6 * max(1, abs(p1), abs(p2))`，之后失败的重复优化不会覆盖实际返回成功的轮次。这些容差只用于识别数值上等价的重复轮次；目标函数有实质改善或参数向量相距较远时，保留目标函数值较低的优化轮次。全部原始代码和消息保留在 `optimizer_history`，`raw_opt$selected_pass` 指出所保留轮次。最终梯度、Hessian 和边界检查仍独立于优化器代码。

A repeated pass that failed does not replace a pass that actually succeeded when the objective values differ by at most 10⁻⁸ and every parameter differs by at most `1e-6 * max(1, abs(p1), abs(p2))`. These tolerances identify numerically equivalent repeated passes; when the objective improves materially or the parameter vectors are far apart, the pass with the lower objective is kept. All raw codes and messages remain in `optimizer_history`, and `raw_opt$selected_pass` identifies the retained pass. The final gradient, Hessian and boundary checks remain separate from the optimizer code.

`growth_transition = "midpoint"` 时，体长组内所有个体都从组中点开始生长。在每个时间步的增量远小于半个组宽的体长处，个体不再生长，与 Linf 的取值无关；时间步短而体长组宽时会出现这种情况（例如季度时间步配 5 cm 体长组，或生长慢的种群用年时间步配 5 cm 体长组）。拟合结果保存 `growth_check`。拟合得到的转移矩阵中，如果有中点低于 Linf 估计值 90% 的体长组，且个体每个时间步留在该组的概率不低于 0.99，拟合会给出提示（`silent = TRUE` 时不显示），`summary()` 也会显示。这时可以考虑用 `structure = "von_bertalanffy"` 重新拟合。原始结构与 "von_bertalanffy" 这组设置的参数个数相同，目标函数值可以直接比较。

With `growth_transition = "midpoint"` every fish of a length bin grows from the bin midpoint. Growth then stops at the length where the increment in one time step falls well below half the bin width, whatever the value of Linf; this happens with short time steps and wide bins (for example quarterly steps with 5 cm bins, or annual steps with 5 cm bins for a slow-growing stock). The fit stores `growth_check`. When the fitted transition has a length bin, with a midpoint below 90% of the estimated Linf, in which fish stay with a probability of at least 0.99 per time step, the fit reports it in a message (unless `silent = TRUE`) and `summary()` prints it. Consider a refit with `structure = "von_bertalanffy"` in that case. The original structure and the "von_bertalanffy" set have the same number of parameters, so their objective values can be compared directly.

从单组初值出发的优化可能停在通过全部收敛诊断的局部最优，ALSCL 的生长参数尤其如此。`diagnostics` 中的检查只针对所得到的解，不能说明是否存在更好的解。因此，只用一组初值（`nstarts = 1`，默认）的拟合会给出提示，除非设了 `silent = TRUE`；`fit_scenarios()`，以及设 `silent = FALSE` 时的 `hindcast_model()` 和 `self_test()`，每次调用只提示一次；`retro_model()`、`profile_model()` 和 `sim_model()` 不给出这条提示。用于报告的结果请至少使用三组初值（`nstarts = 3` 或更多）和更大的 `start_spread`（例如 0.5），并比较 `start_diagnostics` 中的目标函数值。

An optimization from a single set of starting values can stop at a local optimum that passes every convergence diagnostic, particularly for the growth parameters of ALSCL. The checks in `diagnostics` concern the solution found and do not show whether a better optimum exists. A fit from one set of starting values (`nstarts = 1`, the default) therefore gives a message unless `silent = TRUE`; `fit_scenarios()`, and `hindcast_model()` and `self_test()` with `silent = FALSE`, give it once per call, and `retro_model()`, `profile_model()` and `sim_model()` do not give it. For results that will be reported, use at least three sets of starting values (`nstarts = 3` or more) with a wider `start_spread` (for example 0.5) and compare the objectives in `start_diagnostics`.

`diagnostics` 中的收敛诊断使用梯度、Hessian、协方差矩阵和边界，不使用优化器的原始代码，后者单独报告（`convergence_code`）。检查结论 `diagnostics$numerical_ok` 要求最大绝对梯度小于 0.001、Hessian 和协方差矩阵正定、没有参数碰到优化器边界或自然尺度边界，也没有参数实际上已到极限，所以优化结束后再做的牛顿（Newton）迭代使梯度变得很小的拟合，在代码不为零时也能通过。这时 `diagnostics$notes` 给出 `nlminb()` 的代码和消息，并说明拟合为何通过；未设 `silent = TRUE` 的拟合把这条说明显示为 "Fit note: ..."，`summary()` 和 `diagnose_model()` 把它打印为 "Note: ..."，`summary()` 打印在收敛诊断表的下方。未通过检查的拟合则把代码和消息列为 `diagnostics$issues` 的第一项。收敛诊断还查找实际上已到极限、但没有碰到边界的参数，即 `log_t0` 低于 -10（ALSCL；这时 t0 等于 `t0_lower`）、标准差或变异系数（`cv_len`，以及 ALSCL 的 `cv_grow`）的对数低于 -9（方差为零），以及 logit 相关系数的绝对值大于 15（相关系数落在取值范围的端点）。这样的拟合与停在边界上的拟合一样通不过检查（`numerical_ok = FALSE`）。`diagnostics$limit_parameters` 列出这些参数及其自然尺度上的值，`diagnostics$at_limit` 指出是否存在这样的参数，`diagnostics$advice` 给出处理建议，即用 `map` 把该参数固定在选定的值上并重新拟合，相关系数为零时也可改用 `structure = list(correlation_range = "symmetric")`。`diagnostics$plausibility` 列出不改变检查结论的合理性提示。补充个体的平均体长比第二个体长组的下界低两个体长组宽度以上，对数尺度上观测误差标准差的估计值大于 0.9，给定年龄时体长的变异系数（cv_len）或生长增量的变异系数（cv_grow，ALSCL）的估计值大于 0.3（本包用于提示复查的阈值），或估计的初始总死亡系数低于最小的自然死亡系数时，都会给出提示。除补充个体的平均体长外，这些提示只针对被估计的参数，不针对用 `map` 固定的值。阈值保存在 `diagnostics$check_thresholds` 中。拟合的提示信息和 `summary()` 显示这些建议和合理性提示；`summary()` 的结果在有内容时包含 advice 和 plausibility 两个元素，以及保存优化器代码说明的 notes 元素。用 `save_assessment()` 保存的拟合结果保留保存时的检查结论。

The convergence diagnostics in `diagnostics` use the gradient, the Hessian, the covariance matrix and the bounds, not the raw optimizer code, which is reported separately (`convergence_code`). Their verdict, `diagnostics$numerical_ok`, requires a maximum absolute gradient below 0.001, positive-definite Hessian and covariance matrices, no parameter at an optimizer bound or at a natural-scale boundary and no parameter at its limit in practice, so a fit whose additional Newton steps after `nlminb()` reach a small gradient passes with a nonzero code. `diagnostics$notes` then gives the code and the message of `nlminb()` and says why the fit passes; a fit run without `silent = TRUE` prints this note as "Fit note: ...", and `summary()` and `diagnose_model()` print it as "Note: ...", `summary()` below the table of the convergence diagnostics. For a fit that fails the checks the code and the message are the first entry of `diagnostics$issues`. The checks also look for parameters that are at their limit in practice although they have not reached a bound. These are `log_t0` below -10 (ALSCL; t0 then equals `t0_lower`), the logarithm of a standard deviation or of a coefficient of variation (`cv_len`, and `cv_grow` of ALSCL) below -9 (a variance of zero) and a logit correlation with an absolute value above 15 (a correlation at the end of its range). Such a fit fails the checks (`numerical_ok = FALSE`), as a fit that stopped at a bound does. `diagnostics$limit_parameters` lists these parameters with their values on the natural scale, `diagnostics$at_limit` says whether there is one, and `diagnostics$advice` says what to do, which is to fix the parameter with `map` at a chosen value and refit or, for a correlation at zero, to use `structure = list(correlation_range = "symmetric")`. `diagnostics$plausibility` lists notes that do not change the verdict of the checks. A note is given when the mean length of recruits lies more than two length-bin widths below the lower border of the second length bin, when the estimated standard deviation of the observation error on the log scale is above 0.9, when an estimated coefficient of variation of length at age (cv_len) or of the growth increment (cv_grow, ALSCL) is above 0.3 (a screening threshold in this package), or when the estimated initial total mortality rate is below the smallest natural mortality rate. Except for the mean length of recruits, the notes concern estimated parameters only, not values fixed with `map`. The thresholds are stored in `diagnostics$check_thresholds`. The messages of a fit and `summary()` show the advice and the plausibility notes; the result of `summary()` holds them as advice and plausibility, and the note on the optimizer code as notes, when there are any. A fit saved with `save_assessment()` keeps the verdict stored with it.

M 按年龄和时间步或按体长给出时，存活、渔获方程以及各年龄组的总死亡系数（Z）和 F 都用它代替单一的死亡系数。在附加年龄组中，从前一年龄组进入的个体和原来就在附加年龄组的个体各自使用本年龄组的 M。这时有两个报告量需要定义，因为同一年龄的个体体长不同，同一体长的个体年龄也不同。各年龄组的 F（`FA`）等于各年龄组的 Z 减去 M 在各体长上的平均值，以该年龄的各体长组尾数为权重。各体长组的 Z（`ZL`）等于各体长组的 F 加上 M 在各年龄上的平均值，以该体长的各年龄组尾数为权重；它是一个汇总量，不是任何一个年龄实际经历的死亡系数。报告中的 `M_LAY`（体长乘年龄乘时间步）保存所用的死亡系数。init_Z 的默认初值使用第一个时间步 M 的中位数。以向量或矩阵形式给出的常数、与 logistic 曲线相同的 `survey_q`、各列相同的 `survey_q` 矩阵，或全为 1 的 `survey_q_age`，给出的拟合与默认输入的拟合只相差舍入误差。M、`survey_q` 和 `survey_q_age` 都是假定。调查指数不能把总死亡系数分成捕捞死亡系数和自然死亡系数，也不能确定调查可捕系数的水平和曲线下降的部分，所以拟合的目标函数不能作为选择它们的依据。使用了这些形式的拟合，`summary()` 显示 `Fixed inputs` 一行，`summary()` 的结果中有 inputs 元素。

With M by age and time step or by length, M replaces the single rate in survival, in the catch equation and in total mortality (Z) and F at age. In the plus group, the fish that enter from the age before it and the fish already in it each have the M of their own age class. Two reported quantities then need a definition, because fish of one age have different lengths and fish of one length have different ages. F at age (`FA`) is Z at age minus the mean of M over lengths, weighted by the numbers at length of that age. Z at length (`ZL`) is F at length plus the mean of M over ages, weighted by the numbers at age of that length; it is a summary and not the rate that any one age experiences. The report holds the rates used as `M_LAY` (length by age by time step). The default starting value of init_Z uses the median of M in the first time step. A constant given as a vector or matrix, `survey_q` equal to the logistic curve, a `survey_q` matrix with equal columns, or `survey_q_age` of ones gives the fit of the default inputs up to rounding error. M, `survey_q` and `survey_q_age` are assumptions. The survey index does not inform the split of total mortality into fishing and natural mortality, nor the level or the descending limb of the survey catchability curve, so the objective of a fit is not a basis for choosing them. For a fit that uses these forms, `summary()` shows a line `Fixed inputs`, and the result of `summary()` has the element inputs.

过程密度按完整的偏差数组计算。map 把 `dev_log_R`、`dev_log_F` 或 `dev_log_N0` 的元素设为共享值，或用 NA 固定其中的元素时，只有对应的标准差和相关系数参数也固定才被接受；否则这些估计有偏，拟合被拒绝。每个时间步只用一个各组共享的 F 偏差时，请用 `F_structure = "year"`，它有自己正确归一化的密度。元素共享时，共享值的先验标准差小于所给的标准差；带有共享或固定元素的拟合，其目标函数不能与对这些偏差使用其他 map 的拟合比较（例如用 AIC）。若 map 固定了某些偏差，或让多个偏差取相同值，两次拟合还须对该过程使用相同的标准差和实际参与计算的相关系数。否则，即使两次拟合预测的调查指数相同，该过程的概率密度也可能使 AIC 不同。拟合结果的 `restricted_random` 列出涉及的数组。

The process densities are evaluated on the complete arrays of deviations. A map that ties entries of `dev_log_R`, `dev_log_F` or `dev_log_N0` to shared values, or fixes entries with NA, is therefore accepted only when the matching standard deviation and correlation parameters are fixed too; otherwise their estimates would be biased and the fit is rejected. For one F deviation per time step shared by all groups, use `F_structure = "year"`, which has its own correctly normalized density. With tied entries the shared value has a smaller prior standard deviation than the stated one, and the objective of a fit with tied or fixed entries cannot be compared (for example by AIC) with fits that use another map for these deviations. If a map fixes deviations or ties them to a common value, both fits must use the same standard deviation and the same active correlations for that process. Otherwise its density can change AIC even when both fits predict the same survey index. `restricted_random` in the fit names the arrays concerned.

超出边界的初值会被移到最近的边界，用户给定的初值给出警告，默认初值给出提示，拟合结果的 `clamped_starts` 列出这些初值。未给定时，Linf 的初值为最大体长组中点的 1.1 倍，上下界为该中点的 0.7 倍和 2 倍。体长组远超最大个体时请给出 `parameters.L$log_Linf`，否则低于最大中点 0.7 倍的 Linf 被排除在外。mean_log_R 和 log_init_Z 的默认初值，以及 M 较大时 log_init_Z 的上界，也按 `run_acl()` 说明中的规则由数据得到，而不取自 `create_parameters()`。在 `parameters`、`parameters.L` 或 `parameters.U` 中给出的初值或上下界会替换由数据得到的值。在 `parameters` 中给出 log_init_Z 的初值时，其上界保持默认值。`self_test()`、`profile_model()` 和 `retro_model()` 的重新拟合沿用原拟合的上下界，给 `refit_model()` 新的初值也不会改变上下界。

Starting values outside their bounds are moved to the nearest bound, with a warning when the value was supplied and a message when it is a default. `clamped_starts` in the fit lists them. Unless supplied, the starting value of Linf is 1.1 times the largest length-bin midpoint and its bounds are 0.7 and 2 times that midpoint. Supply `parameters.L$log_Linf` when the bins extend well beyond the largest fish, because a Linf below 0.7 times the largest midpoint is otherwise excluded. The default starting values of mean_log_R and log_init_Z, and the upper bound of log_init_Z for a large M, are also taken from the data, as the Details of `run_acl()` describe, and not from `create_parameters()`. A starting value or bound given in `parameters`, `parameters.L` or `parameters.U` replaces the value taken from the data; a starting value of log_init_Z given in `parameters` keeps the default upper bound. `self_test()`, `profile_model()` and `retro_model()` give their refits the bounds of the original fit, and new starting values given to `refit_model()` do not change the bounds.

`run_acl(x)` 和 `run_alscl(x)` 默认在 `nlminb()` 优化结束后，对选中的拟合最多再做五次牛顿（Newton）迭代（`polish = TRUE`）。只有数值 Hessian 正定、参数严格位于上下界之内、最大绝对梯度下降，且目标函数的增加不超过 10⁻⁸（浮点舍入的容差）时，才接受一次迭代。牛顿步不满足后三个条件之一时，步长减半，最多减半 15 次，直到满足为止；减半后仍都不满足时，这次迭代无法接受。遇到无法接受的迭代、Hessian 不正定、某个参数离边界不超过 10⁻⁷，或最大绝对梯度降到 10⁻⁶（这些牛顿迭代的梯度容差）以下时，迭代停止；`fit$refinement$status` 记录停止的原因。前五次停在无法接受的一次或五次用完，而最大绝对梯度仍不小于 0.001 时，最多再做五次；后五次保留其他条件，只允许目标函数在其工作精度内增加，即增加不超过 `sqrt(.Machine$double.eps)` 乘以 1 与目标函数绝对值中的较大者。这些牛顿迭代不能弥补数据信息的不足，也不能修复不合适的模型。`polish = FALSE` 时不做这些迭代。它们可能在数值精度上改变估计值。

By default (`polish = TRUE`), `run_acl(x)` and `run_alscl(x)` take up to five additional Newton steps after `nlminb()` for the selected fit. A step is accepted only when the numerical Hessian is positive definite, the parameters stay strictly inside their bounds, the maximum absolute gradient decreases and the objective rises by at most 10⁻⁸, a tolerance for floating-point roundoff. A Newton step that fails one of the last three conditions is halved, up to 15 times, until it meets them; when none of the halved steps meets them, the step cannot be accepted. The steps stop at a step that cannot be accepted, when the Hessian is not positive definite, when a parameter is within 10⁻⁷ of a bound or when the maximum absolute gradient falls below 10⁻⁶, the gradient tolerance of these steps; `fit$refinement$status` says which. When this first pass ends at a step that cannot be accepted or after five steps, and the maximum absolute gradient is still 0.001 or more, a second pass of up to five steps keeps the other conditions and allows the objective to rise by at most its working precision, `sqrt(.Machine$double.eps)` times the larger of 1 and the absolute objective. The additional Newton steps cannot repair insufficient information or an inappropriate model. Set `polish = FALSE` to skip them. They can change estimates at numerical precision.

优化结束后再做的牛顿（Newton）迭代（`polish = TRUE`）需要计算 Hessian 时，共用 `sd_cores` 的核数上限，进程数不超过自由固定效应参数的个数。只有使用进程复制（fork），并且本会话与 `TMB::sdreport()` 的比较结果逐位相同时，才并行计算；只有一个自由参数的拟合和使用 socket 进程的会话顺序计算。进程复制失败时给出警告并改为顺序计算。`fit$refinement$hessian_calculations` 记录每个已计算 Hessian 的方法、核数和回退情况。空表表示没有返回 Hessian；`fit$refinement$status` 说明是没有做这些牛顿迭代还是求值失败。

When the additional Newton steps after `nlminb()` (`polish = TRUE`) need a Hessian, its calculation shares the `sd_cores` limit, with at most one process per free fixed-effect parameter. It runs in parallel only with forked processes, and only if the comparison of the session with `TMB::sdreport()` found identical results; fits with one free parameter and sessions with socket workers compute it sequentially. If forking fails, a warning is given and the Hessian is computed sequentially. `fit$refinement$hessian_calculations` records the method, the cores and any fallback for each Hessian computed. An empty table means that no Hessian was returned; `fit$refinement$status` tells whether the additional Newton steps were skipped or an evaluation failed.

`parameters` 中的值只是初值，只有 map 才固定参数。`map = NULL` 或 `list()` 使用模型的默认设置。ACL 默认固定 `log_std_log_F`、`logit_log_F_y`、`logit_log_F_a` 和 `t0`；ALSCL 默认固定 `log_sigma_log_F` 和 `log_t0`。具名的 NULL 项（如 ALSCL 的 `list(log_sigma_log_F = NULL)`）释放该参数；请把列表直接作为 `map` 传入，因为 `generate_map()` 会移除 NULL 项。用单方括号赋值 `map["name"] <- list(NULL)` 保留这一项；`map$name <- NULL` 会删除该项，默认固定随之恢复。调用中给出的 map 整体替换保存的 map，因此输入列表保存了 map 时，请在该 map 的副本中释放参数：`cfg <- x$fit_config$alscl; cfg$map["log_sigma_log_F"] <- list(NULL); run_alscl(x, map = cfg$map)`。完整的输入检查表、参数表和可运行示例见[如何拟合自己的调查数据？](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/case-fit-survey.html)。

Values in `parameters` are starting values; only the map fixes parameters. `map = NULL` or `list()` applies the model defaults. ACL fixes `log_std_log_F`, `logit_log_F_y`, `logit_log_F_a` and `t0` by default, and ALSCL fixes `log_sigma_log_F` and `log_t0`. A named NULL entry, such as `list(log_sigma_log_F = NULL)` for ALSCL, releases that parameter; pass the list directly as `map`, because `generate_map()` removes NULL entries. Keep the entry with single-bracket assignment, `map["name"] <- list(NULL)`; `map$name <- NULL` deletes the entry and the default fix applies again. A map given in the call replaces the stored map as a whole, so for an input list that stores a map, release the parameter in a copy of that map: `cfg <- x$fit_config$alscl; cfg$map["log_sigma_log_F"] <- list(NULL); run_alscl(x, map = cfg$map)`. [How do I fit my own survey data?](https://fanzhang-lab-shou.github.io/ALSCL/articles/case-fit-survey.html) gives the complete input checklist, parameter table and a runnable example.

查看 `fit$algorithm` 可以确认最终使用的算法。默认采用 `algorithm = "auto"`。同一体长组和时间步内各年龄的自然死亡系数 M 相同，且未指定 `survey_q_age` 时，ALSCL 使用 `"length"`，在计算调查指数的似然时先按体长汇总各年龄的尾数，再计算生长转移。两种算法均保留完整的年龄和体长结构，用于计算估计值和标准误。求和顺序不同可能带来舍入差异。加速拟合未通过收敛诊断时，ALSCL 用相同的初值和原算法重新拟合一次，原因记录在 `fit$algorithm_fallback` 中。使用区间前请检查 `fit$diagnostics$numerical_ok`。如需直接使用原算法，可运行 `run_alscl(x, algorithm = "original")`。

Check `fit$algorithm` to see which calculation produced the result. With the default `algorithm = "auto"`, ALSCL uses `"length"` when M is the same across ages within each length bin and time step and `survey_q_age` is absent. It sums numbers over ages before applying growth in the survey likelihood. Both algorithms retain the full age and length structure for estimates and standard errors. The order of summation can affect rounding. If the faster fit fails the convergence diagnostics, ALSCL retries once from the same starting values using `"original"` and records the reason in `fit$algorithm_fallback`. Check `fit$diagnostics$numerical_ok` before using the intervals. To run the original calculation directly, use `run_alscl(x, algorithm = "original")`.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
b <- run_alscl(x)
# 只有这次拟合用 CppAD / Use CppAD for this fit only
b_cppad <- run_alscl(x, framework = "CppAD", silent = TRUE)
c(b$framework, b_cppad$framework)
```

<a id="sim_acl"></a>
## `sim_acl()`

用 ACL 拟合模拟重复 / Fit simulation replicates with ACL

`sim_acl()` 把每个重复的结果（包括失败记录）保存到 `result_rep_<id>`。在重复使用的输出目录中，失败的拟合会替换同一重复先前成功拟合的文件，因此汇总前应检查 `converge` 和 `error`。文件无法写入时，整批拟合报错停止。重复的转换与 `simulation_to_tables()` 相同，使用重复中记录的体长坐标，与之冲突的参数坐标会被拒绝。

`sim_acl()` saves the result of every replicate, failures included, to `result_rep_<id>`. In a reused output directory, a failed fit replaces the file of an earlier successful fit of the same replicate, so check `converge` and `error` before summarizing. A file that cannot be written stops the batch with an error. Replicates are converted as in `simulation_to_tables()`, which uses the length coordinates recorded in the replicate and rejects parameter coordinates that conflict with them.

```r
sim_acl (iter_range = 4:100, sim_data_path = ".", output_dir = ".", parameters = NULL, 
    parameters.L = NULL, parameters.U = NULL, map = NULL, M = NULL, ncores = 1, train_times = 1, 
    control = list(), F_structure = c("group_year", "year"), polish = TRUE, nstarts = 1, 
    allow_M_mismatch = FALSE, structure = list(), framework = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `iter_range` | `4:100` | 要拟合的 `sim_rep<id>` 文件的重复编号，须为互不重复的非负整数（可以为 0）。 | Distinct nonnegative integer IDs (0 is allowed) of the `sim_rep<id>` files to fit. |
| `sim_data_path` | `"."` | 存放 `sim_data()` 写出的重复文件的目录；默认 "." 即工作目录。 | Folder containing the replicate files written by `sim_data()`; the default "." is the working directory. |
| `output_dir` | `"."` | 保存 `result_rep_<id>` 文件的目录，不存在时自动建立。默认 "." 即工作目录，默认的 `iter_range = 4:100` 会在其中写入 97 个结果文件。 | Directory of the `result_rep_<id>` files, created when it does not exist. The default "." is the working directory, where the default `iter_range = 4:100` writes 97 result files. |
| `parameters` | `NULL` | 可选，ACL 固定效应参数初值的命名列表，采用优化时使用的变换尺度（对数或 logit 尺度）。 | Optional named list of starting values of the ACL fixed-effect parameters, on the working scale (log or logit). |
| `parameters.L` | `NULL` | 可选，下界的命名列表，采用优化时使用的变换尺度。 | Optional named list of lower bounds, on the working scale. |
| `parameters.U` | `NULL` | 可选，上界的命名列表，采用优化时使用的变换尺度。 | Optional named list of upper bounds, on the working scale. |
| `map` | `NULL` | TMB 的 map；factor(NA) 固定一个参数，具名的 NULL 项释放该参数；map = NULL 使用 ACL 默认的固定规则。 | TMB map. factor(NA) fixes a parameter and a named NULL entry releases it; map = NULL uses the default ACL map. |
| `M` | `NULL` | 每个模型时间步的自然死亡系数，用于每次拟合。默认 NULL 使用 sim_data() 记录在每个重复文件中的自然死亡系数。给定的值必须等于记录值，除非 allow_M_mismatch 为 TRUE。没有记录值的文件必须给出 M。给出的 M 须为一个数，给出向量或矩阵时报错。 | Natural mortality rate per model time step used in every fit. The default, NULL, uses the natural mortality rate recorded in each replicate file by sim_data(). A supplied value must equal the recorded rate unless allow_M_mismatch is TRUE. Files without a recorded rate require M. A supplied M is one number; a vector or a matrix stops with a message. |
| `ncores` | `1` | 并行拟合模拟重复的 socket 工作进程的最大数目；1 为依次拟合。每个拟合使用一个工作进程。 | Maximum number of socket workers that fit replicates in parallel; 1 fits them one after another. Each fit uses one worker. |
| `train_times` | `1` | 从每组初值出发连续优化的次数；不增加初值的组数。 | Positive integer. Number of successive optimization passes from each set of starting values; it does not add sets of starting values. |
| `control` | `list()` | 传给 `nlminb()` 的命名控制列表，与 `run_acl()` 相同：软件包改动了 `nlminb()` 的两项默认值，`iter.max = 2000` 和 `eval.max = 10000`；其他控制项保留 `nlminb()` 的默认值，NULL 项恢复该控制项在 `nlminb()` 中的默认值。 | A named list of `nlminb()` control settings, as in `run_acl()`: the package changes two defaults of `nlminb()`, `iter.max = 2000` and `eval.max = 10000`; the other settings keep the `nlminb()` defaults, and a NULL entry restores the `nlminb()` default of that setting. |
| `F_structure` | `c("group_year", "year")` | "group_year"（默认）给 F 一个年龄（ACL）或体长（ALSCL）与时间的二维一阶自回归（AR(1)）场；"year" 每个时间步只有一个 F，在时间上为 AR(1) 相关，组别相关随之固定，不列入报告。不区分大小写。 | "group_year" (default) gives F a two-dimensional first-order autoregressive (AR(1)) field over age (ACL) or length (ALSCL) and time. "year" uses one F per time step with AR(1) correlation over time; the correlation between groups is then fixed and left out of the reports. Letter case does not matter. |
| `polish` | `TRUE` | TRUE（默认）在 `nlminb()` 优化结束后，对所选拟合最多再做五次牛顿（Newton）迭代；某次迭代无法接受或五次用完后，最大绝对梯度仍不小于 0.001 时，最多再做五次。只有 Hessian 正定、参数保持在上下界之内、最大绝对梯度下降，且目标函数的增加不超过 10⁻⁸（后五次中不超过其工作精度）时，才接受一次迭代；牛顿步不满足后三个条件之一时，步长减半，最多减半 15 次。FALSE 不做这些牛顿迭代。优化器原来的代码保留，`refinement$hessian_calculations` 记录 Hessian 的计算方法和核数。全部条件见 `run_acl()` 的说明。 | Logical. TRUE (default) takes up to five additional Newton steps after `nlminb()` for the selected fit, and up to five more when the maximum absolute gradient is still 0.001 or more because a step could not be accepted or the five were used. A step is accepted only when the Hessian is positive definite, the parameters stay within their bounds, the maximum absolute gradient decreases and the objective rises by at most 10⁻⁸, or, in the further five steps, by at most its working precision; a Newton step that fails one of the last three conditions is halved, up to 15 times. FALSE skips the steps. The raw optimizer codes are kept, and `refinement$hessian_calculations` records the Hessian method and the number of cores. The details of `run_acl()` give all conditions. |
| `nstarts` | `1` | 每个模拟重复所用初值的组数，在重复内部依次从各组初值出发优化；ncores 决定并行拟合的重复数。 | Number of sets of starting values per replicate, from which the optimization runs one after another within the replicate; ncores sets how many replicates are fitted in parallel. |
| `allow_M_mismatch` | `FALSE` | 逻辑值。FALSE（默认）在给定的 M 与重复文件记录的自然死亡系数不同时停止。TRUE 按给定的 M 拟合，用于研究自然死亡系数设定有误的情形。 | Logical. FALSE (default) stops when a supplied M differs from the natural mortality rate recorded in a replicate file. TRUE fits the supplied M, for a study of misspecified natural mortality. |
| `structure` | `list()` | 拟合模型的可选结构，与 `run_acl()` 和 `run_alscl()` 中相同。默认（空列表）为原始结构。取值不必等于生成模拟重复的参数列表中的 `structure`；取不同的值就是拟合另一种结构的模型，例如对初始年龄结构偏差沿年龄累加的模拟数据使用 `list(initial_deviations = "independent")`。 | Optional model structures of the fitted model, as in `run_acl()` and `run_alscl()`. The default, an empty list, is the original structure. The value need not equal the `structure` element of the parameter list that generated the replicates. A different value fits a model with another structure, for example `list(initial_deviations = "independent")` for data simulated with cumulative initial log-number-at-age deviations. |
| `framework` | `NULL` | 拟合所有重复所用的自动微分库，取值见 `run_acl()`。NULL（默认）沿用会话的设置。 | Automatic-differentiation library for the fits of all replicates; see `run_acl()`. NULL (default) follows the setting of the session. |

**返回 / Returns:** 具名列表，每项是一个重复的拟合结果或错误记录，都含 iter 和 elapsed；每个结果（包括失败的）同时替换对应的 `result_rep_<id>` 文件。失败的拟合属于 `alscl_fit_error` 类，包含 converge = "FAILED"、error 和 iter；缺少重复文件时，error 为 `Simulation file sim_rep2 not found in <folder>.` 这样的信息。成功的结果保留核心拟合的 nstarts、workers 和 start_diagnostics（从每组初值出发的优化结果、进程与耗时）。解析了自然死亡系数的结果（包括所有拟合和拟合失败）在 `simulation_M` 中记录实际使用的自然死亡系数（`used`）、重复文件中记录的值（`recorded`，没有时为 NA）和所用值的来源（`source`）；重复文件缺失、无法读取，或无法由其构造数据表或调查可捕系数时，错误记录没有此项。

A named list with one fit or error record per replicate; each holds iter and elapsed. Every result, failures included, also replaces its `result_rep_<id>` file. Failed fits have class `alscl_fit_error` and contain converge = "FAILED", error and iter; for a missing replicate file the error reads, for example, `Simulation file sim_rep2 not found in <folder>.` A successful result keeps nstarts, workers and start_diagnostics (the result, process and timing of the optimization from every set of starting values) from the core fit. Each result whose natural mortality rate was resolved, which includes every fit and every failed fit, records it in `simulation_M`: the rate used (`used`), the rate recorded in the replicate file (`recorded`, NA when absent) and where the rate used came from (`source`); an error record for a replicate file that is missing, cannot be read, or whose tables or survey catchability cannot be built has none.

拟合使用重复文件中记录的时间和体长坐标。每个重复使用一个拟合进程，`nstarts` 大于 1 时也是如此。重复在并行工作进程上运行（`ncores` 大于 1）时，每个工作进程用一个核计算标准误，避免嵌套并行；`ncores = 1` 时标准误使用会话的 `alscl_speed()` 设置，结果完全相同。结果不含 TMB 对象 `obj`（内存和保存的文件中都没有）；需要 TMB 对象时对结果调用 `refit_model()`。M 和 F 都是每个模型时间步的瞬时率。本函数拟合操作模型生成的数据；从拟合模型模拟的数据见 `simulate_fit()` 和 `self_test()`。

`sim_acl()` 在把任务发送给 socket 工作进程之前对路径和参数求值，因此在控制台或脚本中定义的变量在 `ncores` 大于 1 时也能使用。`ncores` 决定并行拟合的重复数，`nstarts` 决定每个重复内部所用初值的组数。计算性能指标之前，检查失败的重复和每个拟合的收敛诊断（梯度、Hessian 和协方差矩阵、边界，以及是否有参数实际上已到极限），并在汇总中保留失败的重复。

`M = NULL`（默认）使用每个重复文件中记录的自然死亡系数；给定的 `M` 与记录值不同时报错，除非 `allow_M_mismatch = TRUE`。`train_times` 是从每组初值出发连续优化的次数，`nstarts` 是初值的组数。

`sim_data()`、`sim_model()`、`sim_acl()` 和 `sim_alscl()` 的重复编号须为互不重复的非负整数，可以包含 0。模拟以编号作为随机种子，拟合读取对应的 `sim_rep<id>` 文件；以 R 默认数字格式命名的文件（例如编号 10⁵ 的 `sim_rep1e+05`）也能读取。

The fits use the time and length coordinates recorded in the replicate files. Each replicate uses one fitting worker, including when `nstarts` is greater than 1. When replicates run on parallel workers (`ncores` greater than 1), each worker computes standard errors on one core to avoid nested parallelism. With `ncores = 1` the standard errors use the session setting of `alscl_speed()`; the results are identical. Results do not contain the TMB object `obj`, in memory or in the saved files; use `refit_model()` on a result when a TMB object is needed. M and F are rates per model time step. The function fits data generated by the operating model; for data simulated from a fit, see `simulate_fit()` and `self_test()`.

`sim_acl()` evaluates the path and parameter arguments before it sends tasks to the socket workers, so variables defined in the console or in a script work with `ncores` greater than 1. `ncores` sets how many replicates are fitted in parallel and `nstarts` the number of sets of starting values within each replicate. Before calculating performance statistics, check the failed replicates and the convergence diagnostics (gradient, Hessian and covariance matrix, bounds and parameters at their limit) of each fit, and keep the failures in the summary.

`M = NULL` (default) uses the natural mortality rate recorded in each replicate file; a supplied `M` that differs from the recorded rate is an error unless `allow_M_mismatch = TRUE`. `train_times` sets the successive optimization passes from each set of starting values, and `nstarts` the number of sets of starting values.

Replicate IDs must be distinct nonnegative integers, 0 included, in `sim_data()`, `sim_model()`, `sim_acl()` and `sim_alscl()`. Simulation uses each ID as its seed, and fitting reads the matching `sim_rep<id>` file; a file named in the default number format of R, such as `sim_rep1e+05` for the ID 10⁵, is read as well.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
fits <- do.call(sim_acl, c(list(iter_range = 4:5,
  sim_data_path = "simulation_examples/flatfish",
  output_dir = "simulation_examples/fit", M = pa$M), x$fit_config$acl))
sapply(fits, function(fit) fit$diagnostics$numerical_ok)
```

<a id="sim_cal"></a>
## `sim_cal()`

从模拟参数计算生物数组 / Calculate the biological arrays of a simulation from its parameters

给定年龄的体长分布中，尾部的体长组仍可具有很小的正概率，这些组的模拟调查丰度指数会保留相应的正值。自定义钟形（dome-shaped）渔业选择性时，将 `pa$sel_type` 设为 `"dome"`，并给出曲线上升的部分（`sel_L50_asc < sel_L95_asc`）和下降的部分（`sel_L50_desc > sel_L95_desc`）的参数。年龄结构操作模型用各年龄的体长分布对各体长组的选择性加权，得到各年龄组的选择性。体长结构操作模型直接使用各体长组的选择性曲线。

Length bins in the tails of the length-at-age distribution can have very small positive probabilities. The simulator carries those probabilities into the survey observations. For custom dome-shaped fishery selectivity, set `pa$sel_type` to `"dome"` and give the ascending limb (`sel_L50_asc < sel_L95_asc`) and the descending limb (`sel_L50_desc > sel_L95_desc`). In an age-based operating model, selectivity at each age is the length-specific curve averaged over the distribution of length at that age. A length-based operating model uses the curve directly.

```r
sim_cal (params)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `params` | `必填 / required` | `initialize_params()` 返回的参数列表；其中的 model_type（"age_based" 或 "length_based"）决定 pla 的方向以及是否建立 Gij。 | A list of parameters from `initialize_params()`; its model_type ("age_based" or "length_based") sets the orientation of pla and whether Gij is built. |

**返回 / Returns:** 生物数组列表。model_type 为操作模型的结构；LatA 为各年龄组的平均体长；W_at_len 为各体长组的平均个体重量；mat 为成熟比例；q_surv 为调查可捕系数；sel 为渔业选择性；pla 为年龄-体长转换矩阵，即给定年龄时落入各体长组的概率。nlen、len_mid、len_lower 和 len_upper 给出体长组；length_based 模型的 Gij 为一个时间步内体长组间的生长转移矩阵（growth transition matrix），age_based 模型的 Gij 为 NULL。biology_inputs 记录计算这些数组所用的生物学参数。

A list of biological arrays. model_type identifies the structure of the operating model; LatA is mean length at age; W_at_len is individual weight at length; mat is maturity; q_surv is survey catchability; sel is fishery selectivity; pla is the age-length transition matrix, the probabilities of the length bins conditional on age. nlen, len_mid, len_lower and len_upper describe the length bins. Gij is the growth transition matrix between length bins over one time step for length_based models and NULL for age_based models. biology_inputs records the biological parameters used to calculate the arrays.

`t0` 必须小于补充年龄 `rec.age`，这样补充个体的平均体长才为正值。手动修改参数列表后，`sim_cal()` 也会检查这一点。给定年龄时体长的变异系数 `cv_L`，以及 length_based 模型中生长增量的变异系数 `cv_inc`，都必须是一个不小于 0 的有限数；负值或无穷大会报错。取 0 时，同龄个体的体长或生长增量没有离散。`sim_data()` 在写任何文件之前会重复这些检查，所以在 `sim_cal()` 之后手动修改的参数列表同样会被拒绝。

Keep `t0` below the recruitment age `rec.age` so that mean size at recruitment is positive. `sim_cal()` checks this even when you edit the parameter list by hand. The coefficient of variation of length at age `cv_L` and, for length_based models, of the growth increment `cv_inc` must each be one finite number of at least 0; a negative or infinite value is an error. Zero gives length at age, or growth, without spread. `sim_data()` repeats these checks before it writes any file, so a parameter list edited after `sim_cal()` is rejected as well.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
bio <- sim_cal(pa)
str(bio, max.level = 1)
```


`pla` 表示给定年龄的体长组概率。age_based 模拟器中行为年龄、列为体长组，每行和为 1；length_based 模拟器中行为体长组、列为年龄，每列和为 1。`Gij[i, j]` 是一个模型时间步内从体长组 j 转入体长组 i 的概率，每列和为 1。`params$structure` 可设置 `growth_increment` 和 `growth_transition`，取值与 `run_alscl()` 的 `structure` 参数相同，它们决定 Gij 的计算方式。

`pla` gives length-bin probabilities conditional on age. In the age_based simulator its rows are ages and columns are length bins (each row sums to one); in the length_based simulator its rows are length bins and columns are ages (each column sums to one). `Gij[i, j]` is the probability of moving from length bin j to length bin i over one model time step; each column sums to one. `params$structure` can set `growth_increment` and `growth_transition`, with the values of the `structure` argument of `run_alscl()`; they determine how Gij is calculated.


`sim_data()` 在抽取随机数或写文件之前，核对 `biology_inputs` 和各数组是否与 `sim_cal(params)` 一致。修改生长、年龄、时间步、体长组、体重、成熟比例、调查可捕系数或渔业选择性后，须重新运行 `sim_cal(params)`；请修改参数而不是手动修改数组。只修改死亡系数、补充量、误差、模拟时长或起始年份时，无须重新计算。

`sim_data()` checks `biology_inputs` and the arrays against `sim_cal(params)` before drawing random numbers or writing files. Run `sim_cal(params)` again after changing growth, ages, the time step, the length bins, weight, maturity, catchability or fishery selectivity; change the parameters, not the arrays. Changing only mortality, recruitment, errors, the simulation duration or the first year needs no new `sim_cal()`.

<a id="sim_data"></a>
## `sim_data()`

运行完整的随机种群模拟 / Run the full stochastic population simulation

```r
sim_data (bio_vars, params, sim_year = NULL, output_dir = ".", iter_range = 4:100, 
    return_iter = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `bio_vars` | `必填 / required` | `sim_cal()` 返回的生物数组列表，其中的 model_type 决定操作模型的结构。 | A list from `sim_cal()`; its model_type selects the structure of the operating model. |
| `params` | `必填 / required` | 传给 `sim_cal()` 的 `initialize_params()` 参数列表。 | The parameter list from `initialize_params()` that was passed to `sim_cal()`. |
| `sim_year` | `NULL` | 模拟总年数；NULL 使用 params$nyear。 | Total simulation years; NULL uses params$nyear. |
| `output_dir` | `"."` | 保存模拟重复文件的目录，不存在时自动建立。默认 "." 即工作目录，默认的 `iter_range = 4:100` 会在其中写入 97 个文件。 | Directory of the replicate files, created when it does not exist. The default "." is the working directory, where the default `iter_range = 4:100` writes 97 files. |
| `iter_range` | `4:100` | 互不重复的非负整数重复编号（可以为 0），同时用作随机种子。把同样的编号传给 `sim_model()`、`sim_acl()` 或 `sim_alscl()` 可拟合保存的重复。 | Distinct nonnegative integer replicate IDs (0 is allowed), also used as random seeds. Pass the same IDs to `sim_model()`, `sim_acl()` or `sim_alscl()` to fit the saved replicates. |
| `return_iter` | `NULL` | 在内存中返回的重复编号；NULL 选择 iter_range 中的最大编号。所有重复仍都写入 output_dir。 | Replicate ID to return in memory; NULL selects the largest ID in iter_range. All replicates are still written to output_dir. |

**返回 / Returns:** 返回 return_iter 指定的重复结果；NULL 默认选择 iter_range 中的最大编号。结果包含调查尾数 SN_at_len、种群各体长组的尾数 N_at_len、各年龄组的尾数 N_at_age、SSB、Rec、渔获量，以及时间、年龄和体长的元数据。所有重复另以包含 sim.data 的 `sim_rep<id>` 文件写入 output_dir；全部重复通过检查后才写文件，文件名用编号的整数形式（例如编号 10⁵ 为 `sim_rep100000`）。每个重复在 `provenance` 中记录种子、随机数发生器设置和软件包版本，并在 `provenance$random_numbers` 中记录随机数是顺序抽取（"sequential"）还是按过程抽取（"by_process"，见 `initialize_params()`）。每个重复自行设定种子和发生器，因此同一编号在会话使用任何随机数发生器时都给出相同数据，调用结束后恢复调用者的随机数发生器种类和 `.Random.seed`（使用 Box-Muller 正态抽样方法时，R 在奇数次正态抽取后保留的那个正态随机数会丢失）。`params$structure` 接受与 `run_acl()`、`run_alscl()` 的 `structure` 参数相同的列表，`sim_cal()` 也读取它。

The replicate selected by return_iter; NULL selects the largest ID in iter_range. The result includes survey numbers SN_at_len, population numbers at length N_at_len and at age N_at_age, SSB, Rec, fishery catch, and time, age and length metadata. All replicates are also written to output_dir as `sim_rep<id>` files containing sim.data. Files are written only after every replicate is valid, and file names use the integer form of each ID (`sim_rep100000` for the ID 10⁵). Each replicate records its seed, random-number generator settings and package version in `provenance`, and `provenance$random_numbers` records whether the random numbers were drawn from one stream ("sequential") or by process ("by_process"; see `initialize_params()`). Each replicate sets its own seed and generator, so a replicate ID gives the same data under any session generator, and the caller's generator kind and `.Random.seed` are restored after the call (with the Box-Muller normal sampler, a normal deviate that R kept after an odd number of draws is lost). `params$structure` takes the same list as the `structure` argument of `run_acl()` and `run_alscl()`; `sim_cal()` reads it too.

返回的 `sm$nyear` 是保留的时间步数，`first.year` 是第一个保留观测的年份，`sm$years` 记录全部保留时间步的年份。`simulation_to_tables()` 和 `sim_acl()` 使用这些年份；文件中没有 `years` 时，年份从 `first.year` 起算，`first.year` 也没有时从 2000 起算。只保留一个时间步时仍返回矩阵，但拟合至少需要两个时间步。

操作模型的补充量来自 Beverton-Holt 亲体-补充量关系和 AR(1) 对数偏差，与 ACL、ALSCL 估计的补充量模型不同。

`sim_data()` 在抽取随机数或写文件之前，核对 `biology_inputs` 和各数组是否与 `sim_cal(params)` 一致。修改生长、年龄、时间步、体长组、体重、成熟比例、调查可捕系数或渔业选择性后，须重新运行 `sim_cal(params)`；请修改参数而不是手动修改数组。只修改死亡系数、补充量、误差、模拟时长或起始年份时，无须重新计算。

`sm$nyear` counts the retained time steps, `first.year` is the year of the first retained observation, and `sm$years` holds the years of all retained time steps. `simulation_to_tables()` and `sim_acl()` use these years; for a file without `years`, the years count from its `first.year`, or from 2000 when that is missing too. A single retained time step stays a matrix, although a fit needs at least two time steps.

Recruitment in the operating model follows a Beverton-Holt stock-recruitment relationship with AR(1) log deviations, which differs from the recruitment models of ACL and ALSCL.

`sim_data()` checks `biology_inputs` and the arrays against `sim_cal(params)` before drawing random numbers or writing files. Run `sim_cal(params)` again after changing growth, ages, the time step, the length bins, weight, maturity, catchability or fishery selectivity; change the parameters, not the arrays. Changing only mortality, recruitment, errors, the simulation duration or the first year needs no new `sim_cal()`.

手动修改 `params` 时，将 `observation_error` 设为 `"independent"` 表示各体长组独立抽取误差，设为 `"shared_time"` 表示同一时间步所有体长组共用一次抽取的误差。`random_numbers` 可设为 `"sequential"` 或 `"by_process"`。两项都要写完整名称，大小写不限。选项有误时，模拟会在抽取随机数或写文件前停止。

If you edit `params`, set `observation_error` to `"independent"` for separate errors by length bin or `"shared_time"` for one error shared by all bins in each time step. Set `random_numbers` to `"sequential"` or `"by_process"`. Use the full names in any letter case. An unknown choice stops the simulation before it draws random numbers or writes files.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
sm <- sim_data(bio, pa, iter_range = 4:5, return_iter = 4,
               output_dir = "simulation_examples/flatfish")
str(sm, max.level = 1)
```

![示例图 / Example figure: `sim_data(sim_cal(pa), pa, iter_range = 4, return_iter = 4)`](figures/cases/flatfish_truth.png)

<a id="simulation_to_tables"></a>
## `simulation_to_tables()`

把一个模拟重复转换为拟合用的三张表 / Convert one simulated replicate to the tables used for fitting

```r
simulation_to_tables (sm, pa = NULL, first_year = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `sm` | `必填 / required` | 一个模拟重复，即 `sim_data()` 返回的列表，或从 `sim_rep<id>` 文件读入的 `sim.data` 对象。 | A simulated replicate, either the list returned by `sim_data()` or the `sim.data` object loaded from a `sim_rep<id>` file. |
| `pa` | `NULL` | 生成该重复的 `initialize_params()` 参数列表，可选。重复没有记录 `len_mid`、`growth_step` 或 `first.year` 时由它提供。`pa` 中的体长组中点必须与 `sm` 中记录的一致。 | Optional parameter list from `initialize_params()` that generated the replicate. It supplies `len_mid`, `growth_step` and `first.year` for a replicate that does not record them. Length-bin midpoints in `pa` must match those recorded in `sm`. |
| `first_year` | `NULL` | 第一个观测年份，可选。给出时替换 `sm` 中记录的年份。 | Optional first observation year. It replaces the years recorded in `sm`. |

**返回 / Returns:** 包含三个数据框的列表，即 `data.CatL`（调查指数表）、`data.wgt`（体重表）和 `data.mat`（成熟比例表）。每张表有一列 `LengthBin`，其后每个模型时间步一列。行是体长组，以体长组中点标注；列是该重复记录的模型时间步。

A list with the data frames `data.CatL` (the survey index table), `data.wgt` (the weight table) and `data.mat` (the maturity table). Each has a `LengthBin` column followed by one column per model time step. Rows are length bins, labelled by the length-bin midpoints. Columns are the model time steps recorded in the replicate.

`SN_at_len`、`weight` 或 `mat` 的维度与时间和体长坐标不一致时函数停止，因此不会循环补齐行。`sim_model()`、`sim_acl()` 和 `sim_alscl()` 对保存的重复使用同样的转换。拟合这三张表时，像 `sim_model()` 那样同时给出 `len_border = sm$len_border` 和 `len_mid = sm$len_mid`；否则边界取相邻中点的中间值，体长组宽度不等时（例如 `krill` 预设）与模拟的体长组不同。拟合还需要给出补充年龄、年龄组数、自然死亡系数和调查可捕系数等设置。

The function stops when the dimensions of `SN_at_len`, `weight` or `mat` do not match the time and length coordinates, so rows are never recycled. `sim_model()`, `sim_acl()` and `sim_alscl()` apply the same conversion to saved replicates. To fit the tables, also pass `len_border = sm$len_border` and `len_mid = sm$len_mid`, as `sim_model()` does; otherwise the borders are placed halfway between the midpoints, which differs from the simulated bins when the bins have unequal widths (for example the krill preset). A fit also needs the recruitment age, the number of age classes, the natural mortality rate and the survey catchability settings.

**示例 / Example:**

```r
pa <- initialize_params(species = "flatfish", nyear = 6, burn_in = 2)
sm <- sim_data(sim_cal(pa), pa, iter_range = 1, output_dir = tempdir())
tables <- simulation_to_tables(sm, pa)
names(tables)
dim(tables$data.CatL)
```

<a id="simulate_example_data"></a>
## `simulate_example_data()`

生成用于演示的小型年度模拟数据 / Generate small annual simulated datasets for demonstration

快速模拟器把首尾体长组分别积分到负无穷和正无穷，与拟合模型相同；有限的 `bin_breaks` 只决定标签和中点，不截断概率。M、F 和噪声尺度须非负，Linf 和 vbk 须为正，t0 须小于补充年龄 1，体重系数须非负，选择性和成熟曲线的 95% 体长须大于 50% 体长。参数不合法或模拟结果出现非有限值时，函数在写 CSV 文件之前报错。

The quick simulator integrates the first and last length bins to negative and positive infinity, as the fitted models do; finite `bin_breaks` set the labels and midpoints and do not truncate the probabilities. M, F and the noise scales must be nonnegative, Linf and vbk positive, t0 below the recruitment age of 1 and the weight coefficient nonnegative, and the 95 percent lengths of the selectivity and maturity curves must exceed the 50 percent lengths. Invalid parameters or nonfinite simulated values stop the function before any CSV file is written.

```r
simulate_example_data (years = 2000:2025, bin_breaks = c(0, 20, 25, 30, 35, 40, 45, 50, 55, 60), 
    Linf = 55, vbk = 0.45, t0 = -0.1, M = 0.8, nage = 7, L50_sel = 28, L95_sel = 36, 
    L50_mat = 33, L95_mat = 40, wgt_a = 2.2e-06, wgt_b = 3.2, mean_F = 0.3, cv_catch = 0.3, 
    rec_sigma = 0.5, seed = NULL, save_csv = FALSE, output_dir = ".")
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `years` | `2000:2025` | 连续的年度观测年份，至少两个；年内时间步（如季度）请用 `sim_data()`。 | Numeric vector of consecutive annual observation years, at least two. Use `sim_data()` for subannual time steps. Default 2000:2025. |
| `bin_breaks` | `c(0, 20, 25, 30, 35, 40, 45, 50, 55, 60)` | 体长组边界向量，n+1 个边界定义 n 个体长组，宽度可以不等；默认给出 0-20、20-25、...、55-60 共 9 个体长组。首尾边界只决定首尾体长组的中点和标签，概率上两端的体长组包含分布的尾部。 | Numeric vector of bin borders; n+1 borders define n length bins, which may have unequal widths. The default gives 9 bins, 0-20, 20-25, ..., 55-60. The outer borders set only the midpoints and labels of the first and last bins; in the probabilities these bins take the tails of the distribution. |
| `Linf` | `55` | VB 渐近体长，与体长组的单位一致。 | Numeric. VB asymptotic length, in the unit of the length bins. Default 55. |
| `vbk` | `0.45` | VB 生长系数，单位为每年。 | Numeric. VB growth rate parameter k per year. Default 0.45. |
| `t0` | `-0.1` | VB 生长方程中体长为零时的理论年龄 t0，单位为年，须小于补充年龄 1。 | Numeric. VB theoretical age at length 0, in years; must be below the recruitment age of 1. Default -0.1. |
| `M` | `0.8` | 每年的自然死亡系数，一个非负数；给出多个值时报错。 | Numeric. One nonnegative natural mortality rate per year; more than one value stops with a message. Default 0.8. |
| `nage` | `7` | 年龄组数（年龄 1 到 nage），最后一个是附加年龄组（plus group）。 | Integer. Number of age classes (ages 1 to nage), the last being the plus group. Default 7. |
| `L50_sel` | `28` | 调查可捕系数达到 0.5 的体长。 | Numeric. Length at survey catchability 0.5. Default 28. |
| `L95_sel` | `36` | 调查可捕系数达到 0.95 的体长，必须大于 L50_sel。 | Numeric. Length at survey catchability 0.95, greater than L50_sel. Default 36. |
| `L50_mat` | `33` | 成熟比例为 0.5 的体长。 | Numeric. Length at 50 percent maturity. Default 33. |
| `L95_mat` | `40` | 成熟比例为 0.95 的体长，必须大于 L50_mat。 | Numeric. Length at 95 percent maturity, greater than L50_mat. Default 40. |
| `wgt_a` | `2.2e-06` | 体长体重关系 W = a * L^b 的系数 a，须与体长和体重的单位匹配。 | Numeric. Coefficient a of the length-weight relationship W = a * L^b. Default 2.2 × 10⁻⁶. |
| `wgt_b` | `3.2` | 体长体重关系 W = a * L^b 的指数 b。 | Numeric. Exponent b of the length-weight relationship W = a * L^b. Default 3.2. |
| `mean_F` | `0.3` | 生成 F 序列在返回年份上的算术平均值，必须非负，零表示无捕捞。 | Nonnegative arithmetic mean of the generated F trajectory over the returned years; zero gives zero fishing mortality. |
| `cv_catch` | `0.3` | 调查丰度指数乘性对数正态误差的变异系数（CV），不是对数尺度的标准差。 | Numeric. Coefficient of variation (CV) of the multiplicative lognormal noise of the survey index, not its log-scale SD. Default 0.3. |
| `rec_sigma` | `0.5` | 对数补充量的标准差，各年独立。 | Numeric. SD of log recruitment, independent between years. Default 0.5. |
| `seed` | `NULL` | 随机种子；NULL（默认）每次运行给出不同结果。给出种子时，任何会话中都得到相同数据，并恢复调用者的随机数发生器种类和 `.Random.seed`（使用 Box-Muller 正态抽样方法时，R 在奇数次正态抽取后保留的那个正态随机数会丢失）。 | Integer or NULL. Random seed; NULL (default) gives a different result in each run. A supplied seed gives the same data in any session and restores the caller's generator kind and `.Random.seed` (with the Box-Muller normal sampler, a normal deviate that R kept after an odd number of draws is lost). |
| `save_csv` | `FALSE` | TRUE 把三张表写成 output_dir 中的 data.CatL.csv、data.wgt.csv 和 data.mat.csv，即 `read_survey_csv(output_dir)` 读取的文件名；数字以小数写出，不用科学记数法。 | Logical. Save the three tables as the CSV files data.CatL.csv, data.wgt.csv and data.mat.csv in output_dir, the names that `read_survey_csv(output_dir)` reads. Numbers are written in decimal form, without scientific notation. Default FALSE. |
| `output_dir` | `"."` | CSV 文件所在的目录，不存在时自动建立；默认 "." 即工作目录。 | Character. Directory of the CSV files, created when it does not exist. Default ".", the working directory. |

**返回 / Returns:** 不可见地返回列表，包含对齐的调查指数表 data.CatL、体重表 data.wgt 和成熟比例表 data.mat，以及 true_params（模拟所用的参数和真值）。

A list, returned invisibly, with the three aligned tables, the survey index table data.CatL, the weight table data.wgt and the maturity table data.mat, and true_params, the parameters and true values used to simulate.

设置种子可复现结果。`save_csv = TRUE` 写出三张表。完整的年龄结构或体长结构操作模型以及季度情景，依次使用 `initialize_params()`、`sim_cal()` 和 `sim_data()`。

快速年度模拟器的 `mean_F` 等于生成 F 序列的算术平均值；`mean_F = 0` 生成零捕捞死亡系数。

Set a seed for reproducible examples. `save_csv = TRUE` writes the three tables. For the full age- or length-based operating model and for quarterly scenarios, use `initialize_params()`, `sim_cal()` and `sim_data()` in that order.

In the quick annual simulator, `mean_F` is the arithmetic mean of the generated F trajectory; `mean_F = 0` generates zero F.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
sim <- simulate_example_data(years = 2000:2019, seed = 42, save_csv = TRUE,
                             output_dir = tempfile("quick_simulation"))
names(sim)
```

<a id="VB_func"></a>
## `VB_func()`

用 von Bertalanffy 生长方程计算平均体长 / Calculate mean length from the von Bertalanffy growth function

```r
VB_func (Linf, k, t0, age)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `Linf` | `必填 / required` | VB 渐近体长，与输入体长单位一致；一个或多个有限的正数。 | The asymptotic length, in the length unit of the data: one or more finite positive numbers. |
| `k` | `必填 / required` | VB 生长系数，单位为每年；一个或多个有限的正数。 | The growth rate parameter, per year: one or more finite positive numbers. |
| `t0` | `必填 / required` | VB 生长方程中体长为零时的理论年龄 t0，单位为年；一个或多个有限数。 | The theoretical age at zero length, in years: one or more finite numbers. |
| `age` | `必填 / required` | 年龄，单位为年；一个或多个有限数。 | Ages in years: one or more finite numbers. |

**返回 / Returns:** 平均体长数值向量，长度与最长的参数相同。

A numeric vector of mean lengths, with one value per element of the longest argument.

每个参数有一个值，或与最长的参数一样多的值：一组生长参数配多个年龄时给出各年龄的平均体长，多组参数配一个年龄时每组给出一个平均体长。参数为空或值的个数不符、某个值不是有限数（包括 NA），或 Linf、k 不为正时，函数报错停止，并指出该参数。

Each argument has one value or as many values as the longest argument, and the result has that many values: one set of growth parameters with several ages gives the mean length at each age, and several sets of parameters with one age give one mean length per set. The function stops with a message that names the argument when an argument is empty or has another number of values, when a value is not finite (NA included) or when Linf or k is not positive.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
VB_func(Linf = 60, k = 0.2, t0 = 1/60, age = 1:15)
```

<a id="estimation_parameters"></a>
## 初值列表内部可以改什么 / Inside estimation parameter lists

`parameters`、`parameters.L` 和 `parameters.U` 的键名如下。表中的变换把优化时使用的变换尺度（对数或 logit 尺度）上的值换算到自然尺度；初值和上下界都按优化时使用的变换尺度填写。`create_parameters()` 返回的三个命名列表对应拟合函数的同名参数。

The keys below apply to `parameters`, `parameters.L` and `parameters.U`. The transforms map values on the working scale (log or logit) to the natural scale; enter starting values and bounds on the working scale. The three named lists returned by `create_parameters()` match the fitting arguments of the same names.

| ACL 键名 / Key | ALSCL 键名 / Key | 变换 / Transform | 含义 / Meaning |
|---|---|---|---|
| `log_init_Z` | `log_init_Z` | exp | 用于构造初始年龄结构的总死亡系数参数 / Total mortality parameter used to construct the initial age structure |
| `log_std_log_N0` | `log_sigma_log_N0` | exp | 各年龄组初始资源尾数的对数偏差的标准差；默认 `initial_deviations = "cumulative"` 时为逐龄增量，"independent" 时为各年龄独立的偏差 / SD of the initial log-number-at-age deviations, increments between ages with the default `initial_deviations = "cumulative"` and one deviation per age with "independent" |
| `mean_log_R` | `mean_log_R` | exp | 对数补充量过程的均值；exp 后为自然尺度的中位数 / Log recruitment process mean; exp gives its natural-scale median |
| `log_std_log_R` | `log_sigma_log_R` | exp | 对数补充量偏差的边缘标准差 / Marginal SD of log recruitment deviations |
| `logit_log_R` | `logit_log_R` | plogis；`correlation_range = "symmetric"` 时为 2 * plogis - 1 / plogis; 2 * plogis - 1 with `correlation_range = "symmetric"` | 补充量的一阶自回归（AR(1)）相关，默认在 0 和 1 之间，对称范围下在 -1 和 1 之间 / First-order autoregressive (AR(1)) correlation of recruitment, between 0 and 1 by default and between -1 and 1 with the symmetric range |
| `mean_log_F` | `mean_log_F` | exp | 对数 F 过程的均值；exp 后为自然尺度的中位数 / Log F process mean; exp gives its natural-scale median |
| `log_std_log_F` | `log_sigma_log_F` | exp | 对数 F 偏差的边缘标准差 / Marginal SD of log F deviations |
| `logit_log_F_y` | `logit_log_F_y` | 同 `logit_log_R` / As `logit_log_R` | F 的时间相关 / Temporal F correlation |
| `logit_log_F_a` | `logit_log_F_l` | 同 `logit_log_R` / As `logit_log_R` | F 在年龄（ACL）或体长（ALSCL）间的相关 / Correlation of F between ages (ACL) or length bins (ALSCL) |
| `log_vbk` | `log_vbk` | exp | von Bertalanffy 生长系数 k，单位为每年 / von Bertalanffy growth rate parameter k, per year |
| `log_Linf` | `log_Linf` | exp | 渐近体长 / Asymptotic length |
| `t0` | `log_t0` | ACL 原值；ALSCL 为 `t0_lower` + exp（`t0_lower` 为默认值 0 时即 exp） / Identity (ACL); `t0_lower` + exp (ALSCL), which is exp with the default `t0_lower` of 0 | von Bertalanffy t0；ALSCL 中它大于 `t0_lower`（默认 0） / von Bertalanffy t0; in ALSCL it lies above `t0_lower`, which is 0 by default |
| `log_cv_len` | `log_cv_len` | exp | 同龄个体体长的变异系数 / Coefficient of variation of length among fish of the same age |
| （无） / (none) | `log_cv_grow` | exp | 生长增量的变异系数 / Coefficient of variation of growth increments |
| `log_std_index` | `log_sigma_index` | exp | 调查丰度指数对数观测误差的标准差 / SD of the observation error of the log survey index |

`exp(mean_log_R)` 和 `exp(mean_log_F)` 是对数尺度位置参数的指数；有随机效应时，它们不是无条件的算术平均值。AR(1) 相关默认为正；`structure = list(correlation_range = "symmetric")` 允许 -1 到 1 之间的值。相关过程中标准差的尺度见使用指南的模型原理部分。

The exponential of a location on the log scale, such as `exp(mean_log_R)` or `exp(mean_log_F)`, is not the unconditional arithmetic mean when random effects are present. AR(1) correlations are positive by default; `structure = list(correlation_range = "symmetric")` allows values between -1 and 1. The model theory section of the guide gives the scale of the SDs in correlated processes.

```r
# 查看某物种的全部初值和上下界 / Inspect all starting values and bounds for a preset
p <- create_parameters(model_type = "alscl", species = "flatfish")
keys <- names(p$parameters)
parameter_table <- data.frame(
  Parameter = keys,
  Start = unlist(p$parameters[keys]),
  Lower = unlist(p$parameters.L[keys]),
  Upper = unlist(p$parameters.U[keys]))
parameter_table
# 改一个初值及上界，参数仍然被估计 / Change a starting value and an upper bound; the parameter is still estimated
p$parameters$log_sigma_index <- log(0.15)
p$parameters.U$log_sigma_index <- log(0.5)
# 要固定该 SD，还需显式给出 map，固定值取自 parameters / An explicit map fixes the SD at the value in parameters
fixed_index <- list(log_sigma_index = factor(NA))
```

拟合按数据的维度建立随机效应 `dev_log_R`、`dev_log_F` 和 `dev_log_N0`，它们不是本表中的固定效应参数。模拟参数的名称（例如 `std_logR`、`F_mean`）不能用作这些列表的键名。

A fit builds the random effects `dev_log_R`, `dev_log_F` and `dev_log_N0` from the dimensions of the data; they are not fixed-effect parameters of this table. Names of simulation parameters, such as `std_logR` and `F_mean`, are not keys of these lists.


<a id="check_alscl_data"></a>
## `check_alscl_data`

在编译或拟合之前检查输入列表和模型设置 / Check an input list and the model settings before compiling or fitting

```r
check_alscl_data (x, model = c("acl", "alscl"))
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `x` | `必填 / required` | run_acl() 或 run_alscl() 接受的具名输入列表。 | Named input list accepted by run_acl() or run_alscl(). |
| `model` | `c("acl", "alscl")` | 要检查的模型，"acl" 或 "alscl"。不区分大小写。 | Model to check, "acl" or "alscl". Letter case does not matter. |

**返回 / Returns:** 列表，包含 valid、model、errors、warnings、summary、time 和 length_bins。输入不合法时 valid 为 FALSE，errors 给出原因，函数不报错停止。

A list with valid, model, errors, warnings, summary, time and length_bins. For invalid inputs valid is FALSE and errors gives the reason; the call does not stop.

检查使用与拟合相同的准备步骤（三张表的对齐、时间间隔、体长组、生物学输入、自然死亡系数和调查可捕系数及其矩阵的行名和列名、初值、上下界和 map），但不编译 TMB，也不运行优化器。summary 列出正值、零值和缺失观测的个数，完全没有观测的时间步和体长组，以及自由的固定效应参数和随机效应的个数。warnings 指出被排除的零值、没有观测的时间步和体长组，以及正观测个数不多于自由固定效应参数个数的情况。检查只涉及输入，不能说明参数可以识别或拟合会收敛。

The check runs the same preparation as a fit (alignment of the three tables, time spacing, length bins, biological inputs, the natural mortality rate and survey catchability with the row and column names of their matrices, starting values, bounds and map) but does not compile TMB or run the optimizer. summary gives the numbers of positive, zero and missing observations, the time steps and length bins without any observation, and the numbers of free fixed-effect parameters and random effects. warnings name excluded zeros, time steps and length bins without observations, and fits with no more positive observations than free fixed-effect parameters. The check concerns the inputs only; it does not show that the parameters are identifiable or that a fit will converge.

**示例 / Example:**

```r
x <- YTF_example
check <- check_alscl_data(x, "alscl")
check$valid
check$summary
check$warnings
# Review check$errors if check$valid is FALSE.
```


<a id="check_fit"></a>
## `check_fit`

用热图、滞后相关和 QQ 图检查调查丰度指数的条件残差 / Check the conditional residuals of the survey index with a heat map, lag correlations and a QQ plot

```r
check_fit (fit, max_lag = 5)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果；不需要 TMB 对象。失败的拟合或不是单个拟合的结果（例如 `retro_model()` 的结果）会报错，没有保存观测数据的拟合也会报错。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`; the TMB object is not needed. A failed fit or a result that is not one fit, such as that of `retro_model()`, stops with a message, and so does a fit saved without its observations. |
| `max_lag` | `5` | 以模型时间步为单位的最大滞后，须为正整数；季度模型的四个时间步为一年。 | Positive integer. Maximum lag in model time steps; for a quarterly model four time steps are one year. |

**返回 / Returns:** 列表，含 residuals（标准化残差表）、lag_correlations（列为 length、length_label、lag、elapsed_time、n_pairs、correlation 和 status）、qq_data（QQ 图使用的合并残差）、plots（heatmap、lag 和 qq 三张图）、time_step 和 notes（解释说明）。配对少于三对或配对值为常数时，相关系数为 NA，status 说明原因。

A list with residuals (the table of standardized residuals), lag_correlations (the columns length, length_label, lag, elapsed_time, n_pairs, correlation and status), qq_data (the pooled residuals of the QQ plot), plots (heatmap, lag and qq), time_step and notes on interpretation. A correlation with fewer than three pairs or with constant values is NA, and status gives the reason.

`residuals(fit, type = "log")` 返回观测对数值减去拟合对数值的长表；`type = "standardized"` 再除以拟合的观测标准差。表中保留原始观测、模型时间和体长坐标，并标出被排除的单元格；零值或缺失观测的残差为 NA。check_fit() 使用标准化残差。缺失的时间步保留为空位，所以滞后 1 总是一个模型时间步。计算相关系数需要在指定滞后上至少有三对有限值，且两侧的值都不是常数。这些残差以拟合的随机效应为条件，所以这些图和表是描述性的检查，不是残差独立性或模型适合度的检验。滞后相关图和 QQ 图的网格线由 `acl_theme_set()` 的 `grid` 设置决定，热图没有网格线。

分位数-分位数（QQ）图把合并的标准化残差与标准正态分位数对照，以 1:1 线（y = x）为参考。模型正确时，残差也不会落在这条线上。拟合的随机效应吸收了一部分观测误差，所以正确设定的模型的点斜率略小于 1，接近残差的标准差，并在两端落在参考线内侧。从 ACL 和 ALSCL 对 `YTF_example` 的拟合模拟数据并重新拟合 48 次，其中 47 次通过收敛诊断（梯度、Hessian 和协方差矩阵、边界，以及是否有参数实际上已到极限），这 47 次的标准化条件残差的标准差都小于 1（0.94 到 0.98）。脚本 [`scripts/residual_sd_refits.R`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/residual_sd_refits.R) 运行这些重新拟合，[`docs/results/residual-sd-refits.csv`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/residual-sd-refits.csv) 记录每次重新拟合是否通过收敛诊断及其标准化残差的标准差。判断偏斜或重尾时看点的弯曲和不对称，不看点到参考线的距离。标准差接近 1 不说明拟合好，小于 1 也不说明观测误差被高估。图中不画模拟包络。

`residuals(fit, type = "log")` returns a long table of the observed minus the fitted log index; `type = "standardized"` divides it by the fitted standard deviation of the observations. The table keeps the observations, the model times and the length coordinates and marks the excluded cells; zero or missing observations have NA residuals. check_fit() uses the standardized residuals. Missing time steps are kept as gaps, so a lag of one is always one model time step. A correlation needs at least three pairs of finite values at the requested lag, and values that are not constant on either side. The residuals are conditional on the fitted random effects, so these are descriptive checks, not tests of independence or of the adequacy of the model. The lag and QQ plots follow the `grid` setting of `acl_theme_set()`; the heat map has no grid lines.

The quantile-quantile (QQ) plot shows the pooled standardized residuals against standard normal quantiles, with the line of equality (y = x) as the reference. Under a correct model the residuals do not follow this line either. The fitted random effects absorb part of the observation error, so the points of a correctly specified model have a slope a little below one, close to the standard deviation of the residuals, and lie inside the line at both tails. In 48 refits to data simulated from fits of ACL and ALSCL to `YTF_example`, 47 passed the convergence diagnostics (gradient, Hessian and covariance matrix, bounds and parameters at their limit), and in each of these 47 the standard deviation of the standardized conditional residuals was below 1 (0.94 to 0.98). The script [`scripts/residual_sd_refits.R`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/residual_sd_refits.R) runs these refits, and [`docs/results/residual-sd-refits.csv`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/residual-sd-refits.csv) records, for each refit, whether it passed the convergence diagnostics and the standard deviation of its standardized residuals. Read curvature and asymmetry of the points as signs of skewness or heavy tails, not their distance from the line. A standard deviation close to one does not show a good fit, and a value below one does not show that the observation error is overestimated. No simulation envelope is drawn.

**示例 / Example:**

```r
checks <- check_fit(b, max_lag = 4)
head(residuals(b, type = "standardized"))
checks$lag_correlations
checks$plots$heatmap
checks$plots$lag
checks$plots$qq
```

![示例图 / Example figure: `check_fit(b, max_lag = 4)$plots$heatmap`](figures/workflows/residual-heatmap.png)


<a id="extract_estimates"></a>
## `extract_estimates`

提取带时间和年龄或体长坐标的种群估计值 / Extract population estimates with their time and age or length coordinates

```r
extract_estimates (fit, quantities = c("SSB", "Rec", "B", "N", "CN", "F"), conf_level = 0.95, 
    interval = c("lognormal", "wald"))
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`. |
| `quantities` | `c("SSB", "Rec", "B", "N", "CN", "F")` | 量的名称向量。两个模型都报告 SSB、Rec、B、N、CN、NA、NL、BL、SBL、CNA 和 F（"F" 对 ACL 给出各年龄组的 F，对 ALSCL 给出各体长组的 F，即 FL）；ALSCL 还报告 CB、BA、SBA、CNL、CBA、CBL、FL、FA 以及联合数组 NLA、BLA、SBLA、CNLA 和 CBLA，向 ACL 拟合请求这些量会报错。各年龄组的尾数也可用 N_at_age 请求，它是 NA 的别名。不区分大小写。 | Character vector of quantity names. Both models report SSB, Rec, B, N, CN, NA, NL, BL, SBL, CNA and F ("F" gives F at age for ACL and F at length, FL, for ALSCL). ALSCL also reports CB, BA, SBA, CNL, CBA, CBL, FL, FA and the joint arrays NLA, BLA, SBLA, CNLA and CBLA; asking an ACL fit for these is an error. Numbers at age can also be requested as N_at_age, an alias of NA. Letter case does not matter. |
| `conf_level` | `0.95` | 近似区间的名义置信水平，严格介于 0 与 1。 | Nominal confidence level of the approximate intervals, strictly between zero and one. |
| `interval` | `c("lognormal", "wald")` | "lognormal"（默认）为 `exp(log(estimate) +/- z * SE / estimate)`，与软件包的绘图函数和 `self_test()` 所用的区间相同；"wald" 为 `estimate +/- z * SE`。在 "lognormal" 下，估计值为零时取 Wald 上限、下限为零，估计值为负时保留 Wald 区间。不区分大小写。 | "lognormal" (default) gives `exp(log(estimate) +/- z * SE / estimate)`, the interval of the plots of the package and of `self_test()`; "wald" gives `estimate +/- z * SE`. Under "lognormal", an estimate of zero gets the Wald upper bound and a lower bound of zero, and a negative estimate keeps the Wald bounds. Letter case does not matter. |

**返回 / Returns:** 长表，列为 quantity、report_name、year、age、length、length_label、estimate、std_error、conf_low、conf_high、numerical_ok 和 extrapolated。numerical_ok 是该拟合的收敛诊断（梯度、Hessian 和协方差矩阵、边界，以及是否有参数实际上已到极限）结论，与 summary() 报告的相同。依赖最后一个时间步捕捞死亡系数（F）的行，以及最后一个有调查观测的时间步之后的每一行，extrapolated 为 TRUE；没有更晚的调查观测直接为这些值提供信息。这一列标出的是时间位置，这些值如何得出取决于 F 偏差的 map（见详情）。

A long data frame with the columns quantity, report_name, year, age, length, length_label, estimate, std_error, conf_low, conf_high, numerical_ok and extrapolated. numerical_ok is the verdict of the convergence diagnostics of the fit (gradient, Hessian and covariance matrix, bounds and parameters at their limit), the same that summary() reports. extrapolated is TRUE for the rows that depend on the fishing mortality rate (F) of the last time step and for every row after the last time step with a survey observation; no later survey observation informs these values directly. The column marks this position in time; how such a value is obtained depends on the map of the F deviations (see Details).

估计值取自 `fit$report`。标准误取自 `fit$est_std` 中名称完全相同的行，且只在完整时使用；否则标准误和区间端点为 NA。F 保留模型的年龄组或体长组，是每个模型时间步的瞬时率，不求平均，也不换算成年率。FA 使用每个存活区间开始时的年龄和时间步。默认的 "lognormal" 下，正估计值的区间始终为正；估计值为零，或其对数正态上限溢出时，取 Wald 上限、下限为零；估计值为负时保留 Wald 区间。`interval = "wald"` 给出对称区间，不在零处截断。

`conf_level` 是近似区间的名义置信水平。模拟中区间包含真值的实际比例由 `summarize_simulations()` 汇总。

某个时间步的调查丰度指数反映该时间步开始时的丰度，所以一个时间步的 F 从下一个时间步起才影响调查指数。因此没有更晚的调查观测为最后一个时间步的 F 提供信息，报告的最后一个时间步的 F（F 和 FL）如何得出，取决于对数 F 偏差（`dev_log_F`）的 map。最后一个时间步的偏差自由估计时（默认的 map 即如此），每个年龄组或体长组的 F 是由前一个时间步按一阶自回归（AR(1)）过程得到的预测 `exp(mean_log_F + phi * d)`，其中 d 是前一个时间步的偏差，phi 是时间上的相关系数（报告中的 `phi_log_F_y`）。其标准误同时包含最后一个时间步的过程误差，以及 d 和所估计参数的不确定性，后两者由之前各时间步的数据提供信息，所以它大于只计过程误差的标准误。map 把最后一个时间步的偏差与较早某个时间步的偏差绑定时，两个时间步共用一个 F，调查通过较早的时间步为它提供信息，最后一次调查观测改变时两者一起改变。map 固定这些偏差时，F 等于 `exp(mean_log_F + d)`，d 为固定值，其标准误只反映 `mean_log_F` 的不确定性（`mean_log_F` 也固定时为零）。最后一个时间步的渔获尾数（CN、CNA、CNL、CNLA）和渔获重量（CB、CBA、CBL、CBLA）是有数据支持的丰度与这一 F 的乘积。无论 map 如何，这些行的 extrapolated 都为 TRUE，ALSCL 各年龄组的 F（FA）在最后一个时间步的各行也是如此。最后几个时间步没有正的调查观测时，从最后一个有观测的时间步起的 F 和渔获量同样如此，此后各时间步的其他量（SSB、B、N、Rec 以及按年龄和按体长的量）是预测；这些行的 extrapolated 都为 TRUE。

ALSCL 的 FA 覆盖每个年龄组（包括附加年龄组，即 plus group）和每个时间步。拟合报告（`fit$report$FA`）只含附加年龄组之前的年龄组和最后一个时间步之前的时间步，并带有标准误。M 为常数时，函数使用按体长和年龄划分的尾数（`fit$report$NLA`）和各体长组的总死亡系数（`fit$report$ZL`）补算各年龄组的 F。报告含有 `fit$report$M_LAY` 时，使用 `fit$report$NLA`、各体长组的捕捞死亡系数（`fit$report$FL`）和按体长、年龄及时间步给出的自然死亡系数（`fit$report$M_LAY`）。补算的单元格的标准误为 `NA`。这些单元格在拟合之后计算，因为在模型模板内计算会使拟合值在舍入的水平上改变。不含按体长和年龄划分的尾数的结果（例如手工构造的列表）只返回报告中的单元格。

FA 是由拟合结果推算的汇总量；模型中的存活和渔获量使用 FL。M 随体长变化时，FA 可以为负，报告中的单元格和补算的单元格都可能如此。一个年龄组的存活率先在各体长上对 exp(-M) 求平均再取对数，所以减去的平均 M 大于该年龄组在没有捕捞时的下降率；这一差值超过由存活推得的捕捞死亡系数时，FA 为负。不要把负的 FA 读作负的捕捞死亡系数，也不要把它截为零。在该年龄组的各体长组上计算 `log(sum(N * exp(-M)) / sum(N * exp(-M - FL)))`（N 取时间步开始时的 `fit$report$NLA`，M 取 `fit$report$M_LAY`），得到的死亡系数不会为负；函数不报告它，FA 的标准误也不适用于它。定义见[模型原理](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/model-theory.html#growth)。

各年龄组的尾数也可用 N_at_age 请求，它是 NA 的别名。标签为 "NA" 的表写入 CSV 文件后，用 `read.csv()` 的默认设置读回时，"NA" 会被读成缺失值，标签因此丢失；请使用 N_at_age，或在读取时设 `na.strings = ""`。拟合报告中的矩阵是 `fit$report[["NA"]]`，因为 NA 是 R 的保留字，所以要用双方括号。

Estimates come from `fit$report`. Standard errors come from the rows of `fit$est_std` with exactly the same name, and only when these are complete; otherwise the standard errors and the interval bounds are NA. F keeps the age classes or length bins of the model and is a rate per model time step, without averaging or conversion to an annual rate. FA uses the ages and time steps at the start of each survival interval. Under the default "lognormal", the interval of a positive estimate stays positive; an estimate of zero, or one whose lognormal upper bound overflows, gets the Wald upper bound and a lower bound of zero, and a negative estimate keeps the Wald bounds. `interval = "wald"` gives the symmetric interval, which is not truncated at zero.

`conf_level` is the nominal confidence level of the approximate intervals. `summarize_simulations()` reports the proportion of simulation intervals that contain the true value.

The survey index of a time step measures abundance at its start, so F of a time step affects the index only from the next time step on. No later survey observation therefore informs F in the last time step, and how the reported F of that time step (F and FL) is obtained depends on the map of the log F deviations (`dev_log_F`). When the deviations of the last time step are estimated freely, as in the default map, F of each age class or length bin is the first-order autoregressive (AR(1)) prediction from the time step before, `exp(mean_log_F + phi * d)`, with d the deviation of that time step and phi the correlation over time (`phi_log_F_y` in the report). Its standard error combines the process error of the last time step with the uncertainty of d and of the estimated parameters, which the data of earlier time steps inform, so it is larger than the standard error of the process error alone. When map ties the deviations of the last time step to those of an earlier time step, both time steps share one F, which the survey informs through the earlier time step, and a change in the last survey observation changes both. When map fixes them, F is `exp(mean_log_F + d)` with the fixed value d, and its standard error reflects only the uncertainty of `mean_log_F` (zero when `mean_log_F` is fixed as well). Catch in number (CN, CNA, CNL, CNLA) and catch in weight (CB, CBA, CBL, CBLA) of the last time step are the product of an abundance that the data inform and this F. These rows have extrapolated = TRUE whatever the map, as do the rows of ALSCL F at age (FA) in the last time step. When the last time steps have no positive survey observation, the same applies to F and catch from the last time step with an observation onwards, and every other quantity (SSB, B, N, Rec and the quantities at age and at length) is a prediction in the time steps after it; all these rows have extrapolated = TRUE.

For ALSCL, FA covers every age class, including the plus group, and every time step. The fitted report (`fit$report$FA`) holds the age classes before the plus group and the time steps before the last, with standard errors. For constant M, the function completes F at age using numbers at length and age (`fit$report$NLA`) and total mortality at length (`fit$report$ZL`). If `fit$report$M_LAY` is present, it uses `fit$report$NLA`, fishing mortality at length (`fit$report$FL`) and natural mortality by length, age and time step (`fit$report$M_LAY`). The additional cells have `NA` standard errors. They are calculated after fitting, because calculating them in the model template would change the fitted values at the level of rounding. A result without numbers at length and age, for example a hand-made list, returns the reported cells only.

FA is a summary derived from the fit; survival and catch in the model use FL. With M that varies with length, FA can be negative, in the reported and in the added cells. The survival of an age class averages exp(-M) over its lengths before the logarithm is taken, so the subtracted mean M is larger than the rate at which the age class would decline without fishing, and FA is negative when this difference exceeds the fishing mortality that the survival implies. Do not read a negative FA as a negative fishing mortality rate or set it to zero. The rate `log(sum(N * exp(-M)) / sum(N * exp(-M - FL)))` over the length bins of the age class, with N from `fit$report$NLA` at the start of the time step and M from `fit$report$M_LAY`, is never negative; the function does not report it, and the standard errors of FA do not apply to it. [Model principles](https://fanzhang-lab-shou.github.io/ALSCL/articles/model-theory.html#growth) gives the definitions.

Numbers at age can also be requested as N_at_age, an alias of NA. A table with the label "NA" loses that label when it is written to a CSV file and read back with the default settings of `read.csv()`, which read "NA" as a missing value; use N_at_age, or `na.strings = ""` when reading. In the fitted report the matrix is `fit$report[["NA"]]`, with double brackets because NA is a reserved word in R.

**示例 / Example:**

```r
est <- extract_estimates(b, quantities = c("SSB", "Rec", "F"))
head(est)
```


<a id="extract_parameters"></a>
## `extract_parameters`

提取参数估计值及其尺度和估计状态 / Extract parameter estimates with their scale and estimation status

```r
extract_parameters (fit, scale = c("natural", "internal"), conf_level = 0.95, mean_log_R_ci = c("wald", "t", "profile", "bootstrap"),
    calibration = NULL, ncores = 1)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`. |
| `scale` | `c("natural", "internal")` | "natural"（默认）为自然尺度，"internal" 为优化时使用的变换尺度（对数或 logit 尺度）。不区分大小写。 | "natural" (default) for the natural scale, or "internal" for the working scale (log or logit). Letter case does not matter. |
| `conf_level` | `0.95` | 近似区间的名义置信水平，严格介于 0 与 1。 | Nominal confidence level of the approximate intervals, strictly between zero and one. |
| `mean_log_R_ci` | `c("wald", "t", "profile", "bootstrap")` | 平均对数补充量的区间。默认用 Wald 区间。固定补充量相关系数时可选 "t"，估计相关系数时可选 "profile"，即剖面似然（profile likelihood）区间。"bootstrap" 用参数自助法确定区间的临界值（bootstrap t interval），临界值来自对模拟调查数据的重新拟合。 | Interval for mean log recruitment. The default is "wald". Use "t" with a fixed recruitment correlation and "profile" (profile likelihood) with an estimated correlation; "bootstrap" gives a bootstrap t interval, whose critical value comes from refits to simulated surveys. |
| `calibration` | `NULL` | 选择 "bootstrap" 时提供一个或多个 `self_test()` 结果。多个结果放入列表。用 `attr(result, "calibration")` 查看有效拟合数和各情境临界值。 | For "bootstrap", supply one `self_test()` result or a list of results. Check `attr(result, "calibration")` for passing counts and scenario critical values. |
| `ncores` | `1` | 选择 "profile" 时同时重新拟合的点数上限。默认一次计算一个点，标准误所用核数另由 `sd_cores` 控制。同一区间内的并行批次共用工作进程，单点在主进程计算。 | Maximum number of simultaneous profile refits. The default uses one point at a time. The caller controls standard errors separately with `sd_cores`. Parallel batches share workers within one interval. A single point runs in the calling R session. |

**返回 / Returns:** 数据框，列为 parameter、scale、status（"estimated"、"fixed" 或 "inactive"）、estimate、std_error、conf_low、conf_high 和 numerical_ok（该拟合的收敛诊断结论，依据梯度、Hessian 和协方差矩阵、边界以及是否有参数实际上已到极限，与 summary() 报告的相同）。随机效应不在表中。

A data frame with the columns parameter, scale, status ("estimated", "fixed" or "inactive"), estimate, std_error, conf_low, conf_high and numerical_ok (the verdict of the convergence diagnostics of the fit, which cover the gradient, the Hessian and covariance matrix, the bounds and parameters at their limit; summary() reports the same verdict). Random effects are not included.

拟合保存了输入和设置（`fit$recipe`）时，表中也列出固定参数，其标准误和区间为 NA；否则只列出估计的参数。自然尺度的标准误用 delta 法计算，区间端点由优化时使用的变换尺度上的区间端点变换得到。相关系数的自然值按拟合的 `correlation_range` 换算；ALSCL 的 log_t0 的自然值是以年为单位的 t0，已计入拟合的 `t0_lower`。exp(mean_log_F) 和 exp(mean_log_R) 分别是 F 和补充量的过程分布中位数。解释区间之前先查看 numerical_ok。保存的输入不能通过当前的输入检查时，表中只有估计的参数，警告给出原因，原因也保存在 "inspection_error" 属性中。

`conf_level` 是近似区间的名义置信水平。固定效应参数的模拟覆盖率见 `self_test()` 的 `parameter_summary`。

调查时间序列较短时，可用 `mean_log_R_ci = "t"` 与默认的 Wald 区间比较。只有平均对数补充量的区间发生变化。换算到自然尺度后，区间对应补充量的中位数 `exp(mean_log_R)`。逐年补充量的区间和报告的标准误保持不变。

使用此近似方法时，拟合必须通过收敛诊断，同时估计 `mean_log_R` 和补充量过程标准差，固定补充量的 AR(1) 相关系数（`logit_log_R`），并让每个时间步有单独的补充量偏差。每个时间步至少要有一个正的调查观测值。只有独立资料支持该相关系数的取值时才将其固定。

设模型有 n 个时间步，对数尺度上的区间半宽为 `qt((1 + conf_level) / 2, n - 1) * sqrt(n / (n - 1)) * SE`。推导假设直接观测到服从正态分布的对数补充量，且相关矩阵已知。平方根因子将方差的分母从 n 调整为 n − 1。ACL 和 ALSCL 从调查数据推断补充量，实际覆盖率可能偏离名义置信水平。

使用 `mean_log_R_ci = "profile"` 时，每次重新拟合固定 `mean_log_R`，估计其余自由参数，包括未固定的补充量相关系数。`attr(result, "profile")` 中的 r 为负对数似然相对原最优点增量两倍的带符号平方根。区间包含 |r| 不超过 `c = sqrt(n * log(1 + q^2 / (n - 1)))` 的取值，其中 `q = qt((1 + conf_level) / 2, n - 1)`。对 n 个独立、方差未知的正态观测，这个临界值给出均值的 t 区间。用于这里的资源评估模型时，这是近似区间。`profile_n` 从首个模型时间步数到最后一个调查丰度指数为正的时间步。调查期间的缺测仍计入时间跨度，后续纯预测期不计入。先向两侧搜索到 10 个标准误，未达到临界值的一侧逐次将搜索距离加倍，直至碰到参数边界或达到 320 个标准误。重新拟合次数取决于剖面形状。默认使用单核。设为 `ncores = 2` 时，同一区间内的各批并行拟合共用两个工作进程。

逐行查看 `attr(result, "profile_endpoints")`，端点按对数尺度给出。`verified` 表示重新拟合通过检查，且 `cutoff_error`（|r| 与 c 之差的绝对值）不超过 0.001。`nuisance_bound` 表示其他参数达到边界，请查看 `at_bound` 并检查区间对该边界的敏感性。`parameter_bound` 和 `search_limit` 分别表示搜索到达参数边界或距离上限仍未找到交点。此时输出开放端点，无法据此认定区间无界。`refit_failed` 或 `unverified` 时，相应端点返回 `NA`。请检查诊断结果，并用 `profile_model()` 在附近加密取值后再解释区间。

`mean_log_R_ci = "bootstrap"` 用参数自助法确定区间的临界值（bootstrap t interval），临界值来自对模拟调查数据的重新拟合。在 `self_test()` 中设置 `process = "resample"`，沿用原始初值和缺失观测位置。每次拟合都重新估计相关系数。比较区间前，先根据独立资料选择合理的模拟相关系数。省略 `recruitment_rho` 时，模拟采用拟合得到的相关系数。短时间序列中这个估计值可能很不准确。用来确定临界值的重拟合必须与目标拟合一致，包括调查的时间步和体长组、缺失观测的位置、模型设置、实际采用的固定参数值和优化边界。例如，两次拟合都用相同的 `map` 固定 `log_Linf`，但根据数据确定的固定值可能不同。若这些条件不一致，或旧版本的 `self_test()` 结果缺少这些记录，请用目标拟合重新运行 `self_test()`。

每次重新拟合通过检查后，将平均对数补充量的绝对估计误差除以该次拟合在对数尺度上的标准误。将 m 个有效比值从小到大排序，取第 `ceiling((m + 1) * conf_level)` 个作为临界值。若序号超过 m，需要更多通过检查的拟合。计算区间时取各情境临界值和正态分位数中的最大值。只有 `mean_log_R` 的区间端点改变，相关系数本身仍采用 Wald 区间。

每个情境可先模拟数百次，再换种子检查结果是否稳定。请核对各情境中通过检查的次数。覆盖率只针对通过收敛诊断的拟合，并取决于模拟假设。临界值来自强相关情境的区间，在弱相关时可能偏宽；若各情境的相关系数都低于真值，区间可能偏窄。请用独立模拟的调查数据验证覆盖率，用来确定临界值的模拟数据不计入验证。

When the fit holds its inputs and settings (`fit$recipe`), fixed parameters are listed as well, with NA standard errors and intervals; otherwise only the estimated parameters are listed. On the natural scale, standard errors use the delta method, and the interval bounds are the bounds of the working-scale interval, transformed. Natural values of correlations follow the `correlation_range` of the fit, and the natural value of the ALSCL parameter log_t0 is t0 in years, including the `t0_lower` of the fit. exp(mean_log_F) and exp(mean_log_R) are the medians of the F and recruitment processes. Check numerical_ok before interpreting the intervals. When the stored inputs do not pass the current input checks, the table lists the estimated parameters only, a warning gives the reason, and the reason is stored in the "inspection_error" attribute.

`conf_level` is the nominal confidence level of the approximate intervals. For fixed-effect parameters, see `parameter_summary` from `self_test()` for empirical coverage.

For short surveys, compare the default Wald interval with `mean_log_R_ci = "t"`. This changes only the interval for mean log recruitment. On the natural scale the endpoints describe median recruitment, `exp(mean_log_R)`. Annual recruitment intervals and the reported standard errors stay the same.

Use this approximation only when the fit passes the convergence diagnostics, estimates both `mean_log_R` and the recruitment process standard deviation, fixes the recruitment AR(1) coefficient (`logit_log_R`) and allows a separate recruitment deviation at each time step. Each step needs at least one positive survey observation. Fix the correlation only when independent information supports the value.

For n model time steps the half-width on the log scale is `qt((1 + conf_level) / 2, n - 1) * sqrt(n / (n - 1)) * SE`. The formula follows from fitting a mean to directly observed Gaussian values with a known correlation matrix. The square root changes the variance divisor from n to n − 1. In ACL and ALSCL recruitment is inferred from the survey, so coverage can differ from the nominal level.

With `mean_log_R_ci = "profile"`, a refit holds `mean_log_R` fixed and estimates the remaining free parameters, including the recruitment correlation if it is free. In `attr(result, "profile")`, r is the signed square root of twice the increase in negative log likelihood from the original optimum. The interval includes values where |r| does not exceed `c = sqrt(n * log(1 + q^2 / (n - 1)))`, with `q = qt((1 + conf_level) / 2, n - 1)`. For n independent normal observations with unknown variance this gives the t interval for the mean. For these stock assessment models it is an approximation. `profile_n` counts model time steps from the start through the last step with a positive survey observation. It retains gaps between observations and excludes later prediction periods. Each side starts with a search out to 10 standard errors and doubles the distance if necessary, up to a parameter bound or 320 standard errors. The number of refits depends on the profile. The default is one core. With `ncores = 2` the parallel batches share two socket workers until the interval is complete.

Read each row of `attr(result, "profile_endpoints")` on the log scale. `verified` means the refit passed and `cutoff_error`, the absolute difference between |r| and c, is at most 0.001. With `nuisance_bound`, another parameter reached a bound. Check `at_bound` and assess sensitivity to that bound. With `parameter_bound` or `search_limit`, the search stopped without a crossing. An open end records this limit of the search and does not prove that the interval is unbounded. `refit_failed` or `unverified` gives `NA` for the affected endpoint. Review the diagnostics and use `profile_model()` on a finer grid before interpreting the interval.

The bootstrap t interval (`mean_log_R_ci = "bootstrap"`) takes its critical value from refits to simulated surveys instead. Use `self_test()` with `process = "resample"`, the original starting values and the same missing observations. Each refit estimates the correlation again. Choose plausible correlations for the simulation from independent information before examining the intervals. A single run without `recruitment_rho` uses the fitted correlation, which can be poorly estimated in a short series. The refits used for the bootstrap t interval must match the target fit in the survey grid, the pattern of missing observations, the model settings, the effective fixed values and the optimizer bounds. For example, two fits can fix `log_Linf` with the same map but use different values derived from the data. Run `self_test()` again for the target fit when these differ or an older `self_test()` result lacks the records.

For each passing refit, divide the absolute error in mean log recruitment by its log-scale standard error. Among m usable refits, the critical value is the ordered ratio at rank `ceiling((m + 1) * conf_level)`. If that rank exceeds m, more passing refits are needed. The interval uses the largest of the scenario critical values and the normal quantile. Only the endpoints for `mean_log_R` change. The interval for the correlation itself remains a Wald interval.

Start with several hundred simulations per scenario and check stability with other seeds. Inspect the number of passing refits in each scenario. Coverage is conditional on passing the convergence diagnostics and depends on the generating assumptions. An interval whose critical value comes from scenarios with strong correlation may be too wide when the correlation is weak, and one based only on correlations weaker than the true one can be too narrow. Use independent surveys to evaluate coverage. Do not count the simulations used for the critical value as validation.

若相关系数估计值与任一端点的距离不超过 0.0001，或 logit 尺度的 95% Wald 区间同时覆盖 −15 和 15，拟合未通过收敛诊断。`extract_parameters()` 和 `summary()` 保留该估计值，将其标准误和区间标为 `NA`。原始协方差矩阵保留在 `fit$vcov` 中。若有理由考虑负相关，可另用 `structure = list(correlation_range = "symmetric")` 拟合并比较。这个设置会改变所有 AR(1) 相关系数的取值范围，需要用户明确指定。

If an estimated correlation is within 0.0001 of either endpoint, or its 95% Wald interval on the logit scale covers both −15 and 15, the fit fails the convergence diagnostics. `extract_parameters()` and `summary()` retain that estimate but show `NA` for its standard error and interval. The raw covariance remains in `fit$vcov`. If negative correlations are plausible, compare a separate fit with `structure = list(correlation_range = "symmetric")`. This changes the range of all AR(1) correlations and is never selected automatically.

计算剖面似然区间时，`attr(result, "profile_info")` 记录实际采用的方法和计算完整标准误的重拟合点（`full_values`，对数尺度）。中心点取自原拟合。默认对所有点计算完整标准误。设置 `options(ALSCL.profile_method = "auto")` 时，先检查各点的固定效应协方差，再对端点、搜索界限和有诊断提示的点计算完整标准误。若 ALSCL 采用按体长求和的算法，还会复查两侧首个达到或超过临界值的网格点。若原拟合已退回原算法、仅计算了 Hessian 矩阵，或输出值过大以致平方后会溢出，则全程计算完整标准误。若带符号平方根、边界或收敛诊断结论改变，程序会按完整方法重新计算整个区间，并在 `fallback` 中记录原因。有诊断提示的点较多时，`"auto"` 可能更慢。设回 `"full"` 可恢复默认方法。端点通过检查不能保证覆盖率达到名义水平。核对用来确定临界值的重拟合时，允许等价写法和不同的参数排列顺序。若旧的 `self_test()` 结果没有记录自动确定初值的规则，可能需要重新运行 `self_test()`。

For the profile likelihood interval, `attr(result, "profile_info")` records the method and the log-scale values refitted with full standard errors (`full_values`). The center uses the original fit. By default every refit has full standard errors. With `options(ALSCL.profile_method = "auto")`, the search checks fixed-effect covariance at intermediate steps, then refits the endpoints, search limits and flagged points with full standard errors. For ALSCL fits using the length algorithm it also rechecks the first grid point beyond the cutoff on each side. A prior algorithm fallback, an original fit with only the Hessian or a report too large to square calls for full standard errors throughout. A change in the signed root, in a bound or in the verdict of the convergence diagnostics triggers a full repeat and records the reason in `fallback`. The `"auto"` setting can be slower when many points have diagnostic flags. Restore `"full"` for the default. A verified endpoint does not guarantee nominal coverage. In the comparison with the refits used for the bootstrap t interval, equivalent spellings and argument order are accepted. An old `self_test()` result without a record of the rule for automatic starting values may require a new `self_test()`.

**示例 / Example:**

```r
extract_parameters(a)
extract_parameters(b, scale = "internal")
```


<a id="fit_scenarios"></a>
## `fit_scenarios`

在同一组观测上拟合具名的敏感性情景 / Fit named sensitivity scenarios to the same observations

```r
fit_scenarios (x, scenarios, model = c("acl", "alscl"), ncores = 1, F_summary = c("mean", 
    "apical"), ...)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `x` | `必填 / required` | `run_acl()` 或 `run_alscl()` 接受的输入列表。 | An input list accepted by `run_acl()` or `run_alscl()`. |
| `scenarios` | `必填 / required` | 非空的具名列表；每个元素是一个具名的拟合参数列表，替换共用设置（其中的 `parameters` 或 `map` 列表整体替换，具名 NULL 保留）。空列表表示参照情景。不能修改数据表，因此所有情景都使用同一组观测。 | A nonempty named list; each element is a named list of fitting arguments that replace the common settings (a `parameters` or `map` list replaces the whole list, and a named NULL is kept). An empty list is the reference scenario. Data tables cannot be changed, so all scenarios use the same observations. |
| `model` | `c("acl", "alscl")` | 拟合的模型，"acl"（默认）或 "alscl"。不区分大小写。 | Character. Model to fit, "acl" (default) or "alscl". Letter case does not matter. |
| `ncores` | `1` | socket 工作进程的最大数目，每个情景由一个进程拟合。`ncores` 大于 1 时每个工作进程用一个核计算标准误，`ncores = 1` 时标准误使用会话的 `alscl_speed()` 设置；两种情况结果相同。 | Maximum number of socket workers; each scenario is fitted by one worker. With ncores greater than 1 each worker computes standard errors on one core, and with ncores = 1 the standard errors use the session setting of `alscl_speed()`; the results are the same. |
| `F_summary` | `c("mean", "apical")` | "mean"（默认）为每个时间步内各年龄组（ACL）或各体长组（ALSCL）F 的非加权均值，"apical" 为其最大值（按年龄组汇总时即 apical F）；F 仍为每个模型时间步的瞬时率。不区分大小写。 | "mean" (default) gives the unweighted mean of F over age classes (ACL) or length bins (ALSCL) in each time step, and "apical" the maximum (apical F when the groups are age classes). F stays a rate per model time step. Letter case does not matter. |
| `...` | 可选 / optional | 所有情景共用的拟合参数，在各情景的设置之前应用；`parameters`、`map` 或 `control` 列表整体替换保存的列表。`output = TRUE` 不起作用，见下文说明。 | Fitting arguments common to all scenarios, applied before the settings of each scenario. A `parameters`, `map` or `control` list replaces the whole stored list. `output = TRUE` is not used; see the details. |

**返回 / Returns:** 列表，含 fits（每个情景一个不含 TMB 对象的拟合结果，失败时为 `alscl_fit_error` 类的错误记录）、settings（每次拟合使用的参数）、status（每个情景一行，含耗时、进程号、错误、警告和收敛诊断，即梯度、Hessian 和协方差矩阵、边界以及是否有参数实际上已到极限）、elapsed（整批的耗时）、estimates（按情景和时间步列出 SSB、Rec 和 F 的长表，含 F 的汇总方式和 numerical_ok）、model、F_summary 和 workers（实际使用的 socket 工作进程数）。

A list with fits (one fit per scenario without the TMB object, or an error record of class `alscl_fit_error`), settings (the arguments of each fit), status (one row per scenario with run time, process ID, error, warnings and convergence diagnostics, which are the gradient, the Hessian and covariance matrix, the bounds and parameters at their limit), elapsed (run time of the whole batch), estimates (a long table of SSB, Rec and F by scenario and time step, with the F summary and numerical_ok), model, F_summary and workers (the number of socket workers used).

每个情景由一个工作进程拟合，拟合参数为 `ncores = 1`（情景内依次从各组初值出发优化）和 `output = FALSE`（不保存表和图）。情景中与此不同的 `ncores` 或 `output` 设置，以及共用参数中与此不同的 `output` 设置，都不会使用，并给出警告；要保存某个情景的输出，用 `run_acl()` 或 `run_alscl()` 以 `output = TRUE` 单独拟合该情景。拟合的警告记录在 `status` 中；未通过收敛诊断的情景保留在 `status` 和 `estimates` 中，函数不对情景排序。每个情景使用输入列表或调用中的 nstarts，都没有设置时用 1 组初值，与 `hindcast_model()` 和 `retro_model()` 相同。结果中的拟合不含 TMB 对象；需要时用 `refit_model()` 重新拟合某个情景。中断的调用不能从中断处继续。

Each scenario is fitted by one worker, with the fitting arguments `ncores = 1`, so that the optimization runs from the sets of starting values of the scenario one after another, and `output = FALSE`, so that no tables or plots are saved. An `ncores` or `output` setting of a scenario, or an `output` setting of the common arguments, that differs from these values is not used and gives a warning; to save the output of one scenario, fit it with `run_acl()` or `run_alscl()` and `output = TRUE`. Warnings of the fits are recorded in `status`, and scenarios that fail the convergence diagnostics stay in `status` and `estimates`; the scenarios are not ranked. Each scenario uses the nstarts of the input list or of the call, or one set of starting values when neither sets it, as in `hindcast_model()` and `retro_model()`. The fits do not hold the TMB object; `refit_model()` fits a scenario again when one is needed. An interrupted call cannot be resumed.

**示例 / Example:**

```r
x <- YTF_example
z <- fit_scenarios(x, list(reference = list(), low_M = list(M = 0.15),
  common_F = list(F_structure = "year")), model = "alscl", ncores = 1,
  F_summary = "mean", silent = TRUE)
z$status
head(z$estimates)
```

![示例图 / Example figure: `fit_scenarios(x, list(reference = list(), low_M = list(M = 0.15), shared_F = list(F_structure = "year")), model = "acl", F_summary = "mean")`](figures/workflows/scenario-SSB.png)


<a id="inspect_parameters"></a>
## `inspect_parameters`

查看拟合实际使用的参数初值、上下界和 map 设定 / Inspect the starting values, bounds and map settings that a fit uses

```r
inspect_parameters (x, model = c("acl", "alscl"))
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `x` | `必填 / required` | 拟合函数接受的具名输入列表。 | Named input list accepted by the fitting functions. |
| `model` | `c("acl", "alscl")` | 要查看的模型，"acl" 或 "alscl"。不区分大小写。 | Model to inspect, "acl" or "alscl". Letter case does not matter. |

**返回 / Returns:** 数据框，每个固定效应参数或随机效应块一行，列为 parameter、kind、start、natural_start、lower、upper、transform、status、map_source、size、dimensions、n_free、n_fixed 和 n_tied。初值和上下界采用优化时使用的变换尺度（对数或 logit 尺度）。

A data frame with one row per fixed-effect parameter or block of random effects and the columns parameter, kind, start, natural_start, lower, upper, transform, status, map_source, size, dimensions, n_free, n_fixed and n_tied. Starting values and bounds are on the working scale (log or logit).

表中的初值和上下界与拟合实际使用的相同，包括由数据计算的初值、移入上下界的自由参数初值、补充年龄的上下界、默认 map 和共享 F 的约束。kind 为 "fixed_effect" 表示外层优化的固定效应参数，并不表示该参数被 map 固定。status 可为 free、fixed、tied、mixed 或 inactive；map_source 可为 default、explicit、unmapped 或 F_structure。随机效应块的初值为零，其 natural_start 为乘性因子 1；n_free 是 map 中相互独立的取值个数，n_tied 是与这些取值共享的其余元素个数。exp(mean_log_R) 和 exp(mean_log_F) 是过程在自然尺度上的基准水平，不是算术平均值。transform 列给出所用的变换。`correlation_range = "symmetric"` 时相关系数用 `2*plogis-1`；ALSCL 的 `t0_lower` 不为 0 时 log_t0 用 `t0_lower+exp`，为默认值 0 时用 `exp`。函数不编译模型。

The starting values and bounds are those a fit uses, including the starting values computed from the data, starting values of free parameters moved into their bounds, the recruitment-age bounds, the default map and the shared-F restrictions. kind = "fixed_effect" marks a fixed-effect parameter of the outer optimization; it does not mean that the map fixes it. status is free, fixed, tied, mixed or inactive, and map_source is default, explicit, unmapped or F_structure. Blocks of random effects start at zero and their natural_start is the multiplicative factor 1; n_free counts the independent values of the map and n_tied the further entries that share them. exp(mean_log_R) and exp(mean_log_F) are the baseline levels of the processes on the natural scale, not arithmetic means. The transform column names the transform used. Correlations use `2*plogis-1` under `correlation_range = "symmetric"`; log_t0 of ALSCL uses `t0_lower+exp` when `t0_lower` is not 0 and `exp` with the default 0. Nothing is compiled.

**示例 / Example:**

```r
x <- YTF_example
parameters <- inspect_parameters(x, "acl")
parameters[, c("parameter", "status", "map_source", "start", "natural_start")]
x$fit_config$alscl$F_structure <- "year"
inspect_parameters(x, "alscl")[, c("parameter", "status", "dimensions", "n_free")]
```


<a id="prepare_alscl_data"></a>
## `prepare_alscl_data`

把三张表、三个 CSV 文件或 Excel 工作簿整理为输入列表 / Prepare an input list from three tables, three CSV files or an Excel workbook

```r
prepare_alscl_data (data.CatL = NULL, data.wgt = NULL, data.mat = NULL, file = NULL, format = c("tables", 
    "csv", "excel"), fit_args = list(), fit_config = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `data.CatL` | `NULL` | 调查指数表，或包含三张表的具名列表。 | Survey index table, or a named list containing all three tables. |
| `data.wgt` | `NULL` | 与调查指数表对齐的体重表（各体长组的平均体重）。 | Weight table (mean weight by length bin) aligned with the survey index table. |
| `data.mat` | `NULL` | 与调查指数表对齐的成熟比例表（各体长组的成熟比例）。 | Maturity table (proportion mature by length bin) aligned with the survey index table. |
| `file` | `NULL` | CSV 文件目录或 Excel 工作簿路径。`format = "csv"` 时须为已有的目录，其中有 data.CatL.csv、data.wgt.csv 和 data.mat.csv。 | Directory for CSV input or workbook path for Excel input. With `format = "csv"` it must be an existing directory with data.CatL.csv, data.wgt.csv and data.mat.csv. |
| `format` | `c("tables", "csv", "excel")` | 输入格式，可为 "tables"、"csv" 或 "excel"。不区分大小写。 | Input format, "tables", "csv" or "excel". Letter case does not matter. |
| `fit_args` | `list()` | 两个模型共用的生物学输入和拟合设置，如 rec.age、nage、M，以及 sel_L50 和 sel_L95 或 survey_q。M 可以是一个数、按年龄和时间步的矩阵，或（ALSCL）按体长的向量；survey_q 可以是按体长的向量或按体长和时间步的矩阵；survey_q_age 是可选的各年龄组的调查选择性。这些形式以及按时间步的矩阵的列名规则见 `run_alscl()`。M 和 survey_q 的矩阵按行序读取：行名为年龄或体长标签时，必须与模型的年龄组或体长组顺序一致，`check_alscl_data()` 会指出第一个不一致的行。只有一个模型使用的设置（ACL 的 bounds、ALSCL 的 t0_lower）也可以放在这里，检查或拟合另一个模型时略去它，并给出指出该设置的提示。三张表单独提供。 | Named list of shared biological and fitting settings, such as rec.age, nage, M, and either sel_L50 and sel_L95 or survey_q. M can be a single number, a matrix by age and time step or, for ALSCL, a vector by length; survey_q can be a vector by length or a matrix by length and time step; survey_q_age is an optional survey selectivity at age. See `run_alscl()` for these forms and for the column names of the matrices by time step. Matrices of M and survey_q are read in order: row names that are ages or length labels must follow the age classes or the length bins of the model, and `check_alscl_data()` names the first row that does not. A setting that only one model takes (bounds for ACL, t0_lower for ALSCL) can be kept here; checking or fitting the other model leaves it out with a message that names it. Keep the three tables outside this list. |
| `fit_config` | `NULL` | 可选的列表，元素 acl、alscl 或两者都有，各含该模型专用的设置。 | Optional list with an element acl, alscl or both, each holding the settings of that model only. |

**返回 / Returns:** 输入列表，包含 data.CatL、data.wgt、data.mat、fit_args，以及给出时的 fit_config。

An input list, a list with data.CatL, data.wgt, data.mat, fit_args and, when given, fit_config.

安全转换数字文本，并检查三张表的数值和对齐；不填补或重排缺失的时间步，也不推测生物学参数。在 fit_args 中提供 rec.age、nage、M，以及 sel_L50 和 sel_L95 或 survey_q，再运行 `check_alscl_data(x, model)`。M 和 survey_q 的矩阵按行序读取：行名为年龄或体长标签时，必须与模型的年龄组或体长组顺序一致，`check_alscl_data()` 会指出第一个不一致的行。拟合调用中显式给出的参数优先于该模型在 fit_config 中的设置，后者又优先于共享的 fit_args；列表形式的设置整体替换，map 中具名的 NULL 项（释放该参数）保留。零值导入后仍为零，由拟合的 zero_action 决定作为缺失排除还是报错。fit_config 中没有某个模型的条目时，该模型只使用共享的 fit_args，所以只含一个模型设置的输入列表也可以用另一个模型拟合。fit_args 中只有一个模型使用的设置（ACL 的 bounds、ALSCL 的 t0_lower），在检查或拟合另一个模型时被略去，并给出提示。只有三张表、fit_args 和 fit_config 是拟合设置。放在返回列表顶层的拟合参数（例如 `x$M <- 0.3` 或 `x$map <- ...`）不会被使用，拟合时给出警告；请把它放进 `x$fit_args`、`x$fit_config$acl` 或 `x$fit_config$alscl`。顶层的 `parameters` 也不会被使用；只有当它的名称都是该模型的参数（见 `create_parameters()`）时，拟合才给出警告，因为 YTF_example 等示例在那里保存模拟设置。初值请放进 `x$fit_config$acl$parameters` 或 `x$fit_config$alscl$parameters`。ALSCL 的 len_lower 和 len_upper 已弃用，不能改变拟合，不要设置。

The function converts numeric text safely and checks the values and alignment of the three tables. It never fills or reorders missing time steps and does not infer biological parameters. Supply rec.age, nage, M, and either sel_L50 and sel_L95 or survey_q in fit_args, then run `check_alscl_data(x, model)`. Matrices of M and survey_q are read in order: row names that are ages or length labels must follow the age classes or the length bins of the model, and `check_alscl_data()` names the first row that does not. An argument given in the fitting call takes precedence over the entry of that model in fit_config, which takes precedence over the shared fit_args; a list-valued setting replaces the whole list. A named NULL entry of a map, which releases that parameter, is kept. Zeros stay zeros until the zero_action of the fit treats them as missing or rejects them. A model without an entry in fit_config uses the shared fit_args only, so an input list whose fit_config has an entry for one model can be fitted with the other. A setting in fit_args that only one model takes (bounds for ACL, t0_lower for ALSCL) is left out, with a message, when the other model is checked or fitted. Only the three tables, fit_args and fit_config are fitting settings. A fitting argument stored at the top level of the returned list, for example `x$M <- 0.3` or `x$map <- ...`, is not used, and fitting warns about it; store such a setting in `x$fit_args`, `x$fit_config$acl` or `x$fit_config$alscl`. A top-level `parameters` entry is not used either; fitting warns about it only when all its names are parameters of the model, as listed by `create_parameters()`, because example input lists such as YTF_example keep their simulation settings there. Put starting values in `x$fit_config$acl$parameters` or `x$fit_config$alscl$parameters`. The ALSCL arguments len_lower and len_upper are deprecated and cannot change a fit, so leave them out.

**示例 / Example:**

```r
tables <- YTF_example[c("data.CatL", "data.wgt", "data.mat")]
x <- prepare_alscl_data(tables, fit_args = YTF_example$fit_args,
                        fit_config = YTF_example$fit_config)
check_alscl_data(x, "acl")$valid
inspect_parameters(x, "alscl")
```


<a id="profile_model"></a>
## `profile_model`

把一个自由估计的固定效应参数依次固定在各网格值并重新优化其余参数 / Fix one free fixed-effect parameter at each grid value and reoptimize the other parameters

```r
profile_model (fit, parameter, values, scale = c("natural", "internal"), ncores = 1)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | 保存了输入和设置（`fit$recipe`）、估计值和优化器上下界的拟合结果。不是单个拟合的结果或失败的拟合会报错。 | A fit that holds its inputs and settings (`fit$recipe`), its estimates and its optimizer bounds. A result that is not one fit, or a failed fit, stops with a message. |
| `parameter` | `必填 / required` | `names(fit$opt$par)` 中一个估计的固定效应参数的内部名称，如 "log_Linf"。固定参数、随机效应以及作为输入的 M 和调查可捕系数不能做剖面。不区分大小写。 | Internal name of one estimated fixed-effect parameter in `names(fit$opt$par)`, such as "log_Linf". Fixed parameters, random effects and the inputs M and survey catchability cannot be profiled. Letter case does not matter. |
| `values` | `必填 / required` | 互不重复的有限网格值，换算到优化时使用的变换尺度（对数或 logit 尺度）后，须在原拟合的优化器上下界之内。 | Distinct finite grid values, which on the working scale (log or logit) must lie within the optimizer bounds of the original fit. |
| `scale` | `c("natural", "internal")` | "natural"（默认）表示 values 在自然尺度上（log_* 和 mean_log_* 用 exp，logit_* 用 plogis，t0 不变换）；"internal" 表示在优化时使用的变换尺度上。参数名始终为内部名称。拟合使用 `correlation_range = "symmetric"` 时，`logit_*` 参数的自然值是 -1 到 1 之间的相关系数（2 * plogis - 1）；ALSCL 拟合中 log_t0 的自然值是 t0 = t0_lower + exp(log_t0)，须大于 `t0_lower`。不区分大小写。 | "natural" (default) gives values on the natural scale (exp for log_* and mean_log_* parameters, plogis for logit_* parameters, identity for t0); "internal" gives them on the working scale. Parameter names remain the internal names. For a fit with `correlation_range = "symmetric"`, the natural value of a `logit_*` parameter is a correlation between -1 and 1 (2 * plogis - 1); for an ALSCL fit, the natural value of log_t0 is t0 = t0_lower + exp(log_t0), which must exceed `t0_lower`. Letter case does not matter. |
| `ncores` | `1` | 同时拟合的网格点数上限。每个 socket 进程用单核计算标准误。主进程计算单点时沿用 `alscl_speed(sd_cores = ...)`。 | Maximum number of simultaneous grid fits. Socket workers use one core each for standard errors. Single points in the calling session use its `alscl_speed(sd_cores = ...)` setting. |

**返回 / Returns:** 列表，含 parameter、scale、grid（每个网格值一行，含 value、internal_value、objective、delta_nll、耗时、进程号、错误、警告和收敛诊断，即梯度、Hessian 和协方差矩阵、边界以及是否有参数实际上已到极限）、fits（每个网格值一个不含 TMB 对象的拟合结果）、settings（每次拟合使用的参数）、reference_objective（原拟合的目标函数值）、reference_numerical_ok（原拟合的收敛诊断结论）、elapsed（整批的耗时）、model 和 workers（实际使用的 socket 工作进程数）。delta_nll 是网格拟合的目标函数值减去 reference_objective，负值保留。

A list with parameter, scale, grid (one row per grid value with value, internal_value, objective, delta_nll, run time, process ID, error, warnings and convergence diagnostics, which are the gradient, the Hessian and covariance matrix, the bounds and parameters at their limit), fits (one fit per grid value, without the TMB object), settings (the arguments of each fit), reference_objective (the objective of the original fit), reference_numerical_ok (its verdict of the convergence diagnostics), elapsed (run time of the batch), model and workers (the number of socket workers used). delta_nll is the objective of a grid fit minus reference_objective; negative values are kept.

其余自由固定效应参数的初值取自原拟合的估计值，固定值和 map 中的具名 NULL 项保留。每次网格拟合对估计参数使用原拟合的优化器上下界（`fit$par_low_up`），包括原拟合由 M 或数据导出的上下界，例如 M 较大时 log_init_Z 的上界；`settings` 中的 parameters.L 和 parameters.U 记录这些上下界。至少要保留一个其他自由固定效应参数。delta_nll 小于 -10⁻⁶ 时给出警告，因为这时网格拟合找到的目标函数值低于原拟合；请检查该网格拟合的收敛诊断，并重新检查原拟合。很小的负差值可能来自舍入误差。剖面似然（profile likelihood）以拟合的模型和固定参数为条件。失败的网格点保留在 grid 中。函数不计算置信区间或卡方临界值。要比较模型参数以外的假设（例如另一个自然死亡系数），使用 `fit_scenarios()`。

`profile_model()` 只接受单个拟合。不是单个拟合的结果（例如 `retro_model()` 或 `hindcast_model()` 的结果）会报错，并指出它是什么结果；没有估计值的失败拟合也会报错，并给出其拟合错误。

The other free fixed-effect parameters start from their estimates in the original fit, and fixed values and named NULL entries of the map are kept. Every grid fit uses the optimizer bounds of the original fit (`fit$par_low_up`) for the estimated parameters, also the bounds that the original fit derived from M or the data, such as the upper bound of log_init_Z for a large M; `settings` holds them in parameters.L and parameters.U. At least one other free fixed-effect parameter must remain. A delta_nll below -10⁻⁶ gives a warning, because the grid fit then found a lower objective than the original fit; check the convergence diagnostics of that grid fit and recheck the original fit. A very small negative difference can come from rounding. The profile likelihood is conditional on the model and the fixed parameters of the fit. Failed grid points stay in grid. No confidence intervals or chi-square cutoffs are calculated. To compare assumptions outside the model parameters, such as another natural mortality rate, use `fit_scenarios()`.

`profile_model()` takes one fit. A result that is not one fit, such as that of `retro_model()` or `hindcast_model()`, stops with a message that names it, and a failed fit without estimates stops with its fit error.

自然尺度上与优化器边界对应的取值可以直接使用。若拟合设置是事后补录的，或模型实现已改变，程序会先把剖面参数固定在原估计值处重新拟合。该拟合的目标函数值与原值的差异不得超过 0.000001。原拟合通过了收敛诊断时，该拟合也须通过。未满足要求时，请核对输入并重新拟合后再解释似然比。

On the natural scale, the exact value corresponding to an optimizer bound is allowed. If the fitting settings were added to the fit later or the implementation of the model has changed, a refit with the profiled parameter held at its original estimate must reproduce the original objective to within 0.000001. If the original fit passed the convergence diagnostics, this refit must pass them too. If it fails, check the inputs and refit the model before interpreting a likelihood ratio.

**示例 / Example:**

```r
x <- YTF_example
a <- run_acl(x, silent = TRUE)
values <- exp(a$opt$par[["mean_log_F"]]) * c(0.9, 1, 1.1)
p <- profile_model(a, "mean_log_F", values, scale = "natural", ncores = 1)
p$grid
```

![示例图 / Example figure: `profile_model(a, "mean_log_F", values, scale = "natural", ncores = 1)`](figures/workflows/profile-F.png)


<a id="project_model"></a>
## `project_model`

从拟合的最后一个时间步出发推演给定假设下的确定性种群情景 / Project deterministic population scenarios under stated assumptions from the last time step of a fit

只含一个 `M` 值的矩阵或数组表示所有组和时间步的自然死亡系数相同，种群推演和后向预报（hindcasting）也沿用这个值。

A matrix or array with one value of `M` specifies the same natural mortality rate for all groups and time steps, including in projections and hindcasts.

```r
project_model (fit, F, recruitment, weight, maturity, M = NULL, allow_failed_fit = FALSE)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | 保留最后一个时间步的种群数组以及年龄、体长和时间坐标的 ACL 或 ALSCL 拟合结果。`M = NULL` 需要拟合中保存的输入和设置。 | An ACL or ALSCL fit that holds the population arrays of its last time step and its age, length and time coordinates. `M = NULL` needs the inputs and settings stored in the fit. |
| `F` | `必填 / required` | 每个模型时间步的非负瞬时捕捞死亡系数，可为每个未来时间步一个值（各组共用），或每组一行（ACL 为年龄组，ALSCL 为体长组）、每个未来时间步一列的矩阵。矩阵给出行名时须与拟合的年龄（ACL）或体长标签或中点（ALSCL）一致，列名的规则与 `weight` 相同。 | Nonnegative instantaneous fishing mortality rate per model time step, as one value per future time step shared by all groups, or as a matrix with one row per group (age class for ACL, length bin for ALSCL) and one column per future time step. Row names of a matrix, if given, must match the fitted ages (ACL) or the length labels or midpoints (ALSCL), and its column names follow the rules of `weight`. |
| `recruitment` | `必填 / required` | 每个未来时间步一个有限的非负补充数量；向量的长度决定推演的时间步数，允许为零。 | Finite nonnegative recruitment numbers, one per future time step; the length of the vector sets the number of future time steps. Zero is allowed. |
| `weight` | `必填 / required` | 完整的非负个体体重矩阵，每个体长组一行、每个未来时间步一列。给出行名时须与拟合的体长标签或中点一致，给出列名时须与未来的时间一致；列名与未来时间相差不超过一个时间步的百分之一即视为一致，因此写成三位或更多小数的月度时间（例如 2001.083）也能匹配。 | Complete nonnegative matrix of individual weights, with one row per length bin and one column per future time step. Row names, if given, must match the length labels or midpoints of the fit, and column names the future times. A column name matches a future time when it lies within one hundredth of a time step of it, so monthly times written with three or more decimals (for example 2001.083) match. |
| `maturity` | `必填 / required` | 完整的成熟比例矩阵，每个体长组一行、每个未来时间步一列，数值在 0 和 1 之间；函数不延用也不循环填充数值。行名和列名的规则与 `weight` 相同。 | Complete maturity matrix with one row per length bin and one column per future time step, with values between 0 and 1. Values are never carried forward or recycled. Row and column names follow the rules of `weight`. |
| `M` | `NULL` | 未来每个模型时间步的自然死亡系数，可为一个数、每个未来时间步一个值，或每个年龄组一行、每个未来时间步一列的矩阵（也可以只有一列并用于所有未来时间步）；每个未来时间步一列的矩阵给出列名时须与未来的时间一致，规则与 `weight` 相同；列名不是未来时间时，须去掉矩阵的列名。NULL 使用拟合时的 M。拟合用的是按年龄和时间步的 M 时，若它在各时间步相同，NULL 使用拟合的各年龄组死亡系数；若它随时间变化，必须给出未来的 M，因为函数不延续任何值。ALSCL 拟合用的是按体长的 M 时，NULL 使用该各体长组的死亡系数；不能另给未来的按体长的死亡系数，给出一个数、每个未来时间步一个值或矩阵时，改用按年龄的死亡系数。最后一个拟合时间步使用它拟合时的死亡系数。矩阵 `M` 按行序读取：行名为数字时，必须依次等于拟合的年龄（最后一个可以以 "+" 结尾），否则报错并指出第一个不符的行。拟合没有保存输入和设置时必须给出 M，其第一个值同时用于最后一个拟合时间步。 | Future natural mortality rate per model time step, as a single number, one value per future time step, or a matrix with one row per age class and one column per future time step (or one column used for every future time step); column names of a matrix with one column per future time step, if given, must match the future times, as for `weight`; remove the column names of a matrix whose names are not future times. NULL uses the M of the fit. For a fit with M by age and time step, NULL uses the fitted rate by age when it is the same in every time step; when it varies over time the future rate must be supplied, because no value is carried forward. For an ALSCL fit with M by length, NULL uses that rate by length; a different future rate by length cannot be supplied, and a number, one value per future time step or a matrix replaces it with a rate by age. The last fitted time step uses its fitted rate. The rows of a matrix `M` are read in order: row names that are numbers must be the fitted ages in their order (the last may end in "+"), and the error names the first row that differs. A fit that does not hold its inputs and settings needs an explicit M, whose first value is then also used for the last fitted time step. |
| `allow_failed_fit` | `FALSE` | FALSE（默认）拒绝未通过收敛诊断的拟合，即 `diagnostics$numerical_ok = FALSE` 的拟合，以及没有保存诊断记录、但最大绝对梯度不小于 0.001、保存的梯度含无穷大或 NaN、Hessian 不正定或有参数碰到优化器边界或自然尺度边界的拟合。TRUE 在警告后允许从这样的拟合推演，并在 `assumptions` 中记录；只在探索情景时使用。没有保存收敛诊断结论、也没有上述失败的拟合，状态记为 "unknown"。 | Logical. FALSE (default) rejects a fit that failed the convergence diagnostics: a fit with `diagnostics$numerical_ok = FALSE` or, for a fit without stored diagnostics, a maximum absolute gradient of 0.001 or more, a stored gradient with an infinite value or NaN, a Hessian that is not positive definite or a parameter at an optimizer bound or at a natural-scale boundary. TRUE allows a projection from such a fit with a warning and records the override in `assumptions`; use it only to explore scenarios. A fit without a stored verdict of the convergence diagnostics and without such a failure has the status "unknown". |

**返回 / Returns:** 列表，含 summary（每个未来时间步一行，列为 year、N、B、SSB、Rec、CN、CB、F_mean 和 F_apical）、长表 trajectories 和 fishing_mortality、F（所用的未来 F）、states（NA、NL，ALSCL 还有 NLA）、catch（CNA 和 CNL）、biology（未来的体重、成熟比例和 M）、model_type、year、time_step、terminal_year 和 assumptions。CN 为渔获尾数；CB 为渔获重量，单位由给定的个体体重决定。assumptions 记录推演的时间约定和单位、最后一个拟合时间步 M 的来源，以及拟合的收敛诊断，即 source_fit_status（"passed"、"failed" 或 "unknown"）、source_fit_numerical_ok 和 failed_fit_override。

A list with summary (one row per future time step with year, N, B, SSB, Rec, CN, CB, F_mean and F_apical), the long tables trajectories and fishing_mortality, F (the future F used), states (NA, NL and, for ALSCL, NLA), catch (CNA and CNL), biology (the future weight, maturity and M), model_type, year, time_step, terminal_year and assumptions. CN is catch in numbers; CB is catch in weight, in the unit of the supplied weights. assumptions records the timing and units of the projection, the source of M in the last fitted time step and the convergence diagnostics of the fit, as source_fit_status ("passed", "failed" or "unknown"), source_fit_numerical_ok and failed_fit_override.

种群数量、B 和 SSB 对应每个未来时间步开始时。第一个未来时间步的状态，是最后一个拟合时间步的种群经历该时间步拟合的 F 和原始 M 之后的存活，再加上第一个未来补充量。未来的 F[t] 和 M[t] 决定时间步 t 的渔获量以及进入 t+1 的存活，因此只改变一个时间步的 F，会改变该时间步的渔获量，而不会改变该时间步开始时的 SSB；要看它对种群的影响，至少推演两个时间步。

ACL 按年龄推进种群，把达到或超过附加年龄组（plus group）起始年龄的存活个体并入附加年龄组，并使用拟合的年龄-体长转换矩阵；ALSCL 先按体长计算存活，再经过拟合的生长转移矩阵（growth transition matrix）。生长和年龄-体长转换矩阵保持拟合时的值。ACL 的各体长组渔获量（以及渔获重量）由各年龄组的渔获量经年龄-体长转换矩阵换算得到。F_mean 是组间的非加权均值，F_apical 是组间最大值（ACL 为各年龄组捕捞死亡系数的最大值，即 apical F；ALSCL 为各体长组捕捞死亡系数的最大值），两者都不把季度死亡系数换算成年率。

推演是确定性的，以给定的 F、补充量和未来生物学数据为条件。它没有不确定性区间，没有估计的亲体-补充量关系，函数也不计算 MSY 或 TAC。

收敛诊断未通过的拟合默认被拒绝；`allow_failed_fit = TRUE` 在警告后允许推演，并在 `assumptions` 中记录。没有保存收敛诊断结论的拟合可以使用，状态记为 "unknown"，除非其梯度、Hessian 或边界状态显示失败（见 `allow_failed_fit`）。保存的梯度含无穷大或 NaN 时也算失败；没有梯度或梯度含 NA 时，状态仍为 "unknown"。推演不需要 TMB 对象，只用拟合报告中的数组和元数据。

`M` 可以是一个数、每个未来时间步一个值，或每个年龄组一行、每个未来时间步一列的矩阵（也可以只有一列并用于所有未来时间步）。拟合用的是按年龄和时间步的自然死亡系数时，若它在各时间步相同，`M = NULL` 使用拟合的各年龄组死亡系数；若它随时间变化，必须给出未来的死亡系数，因为函数不延续任何值。ALSCL 拟合用的是按体长的死亡系数时，`M = NULL` 使用该各体长组的死亡系数；不能另给未来的按体长的死亡系数，给出一个数、每个未来时间步一个值或矩阵时，改用按年龄的死亡系数。最后一个拟合时间步使用它拟合时的死亡系数。矩阵 `M` 按行序读取：行名为数字时，必须依次等于拟合的年龄（最后一个可以以 "+" 结尾），否则报错并指出第一个不符的行。

Population numbers, B and SSB refer to the start of each future time step. The first future state is the population of the last fitted time step after the fitted F and the original M of that time step, plus the first future recruitment. The future F[t] and M[t] set the catch of time step t and the survival into t+1, so changing F in one time step changes the catch of that time step but not the SSB at its start; project at least two time steps to see its effect on the population.

ACL moves the survivors to the next age class, keeps a plus group and uses its fitted age-length transition matrix; ALSCL applies survival at length before its fitted growth transition matrix. Growth and the age-length transition matrix stay as fitted. ACL catch at length, and with it catch in weight, is calculated from catch at age through the fitted age-length transition matrix. F_mean is the unweighted mean of F over groups and F_apical the maximum (for ACL apical F, the maximum F over ages; for ALSCL the maximum F over length bins); neither converts a quarterly rate to an annual one.

The projections are deterministic and conditional on the supplied F, recruitment and future biology. They have no uncertainty intervals and no estimated stock-recruitment relationship, and the function calculates no MSY or TAC.

A fit whose convergence diagnostics failed is rejected unless `allow_failed_fit = TRUE`, which gives a warning and is recorded in `assumptions`. A fit without a stored verdict of the convergence diagnostics is accepted with the status "unknown" unless its gradient, Hessian or bound status shows a failure (see `allow_failed_fit`). A stored gradient with an infinite value or NaN is such a failure; a missing gradient, or NA in it, leaves the status unknown. The projection needs no TMB object; the report arrays and metadata of the fit are enough.

`M` can be a single number, one value per future time step, or a matrix with one row per age class and one column per future time step (or one column that is used for every future time step). For a fit with a natural mortality rate by age and time step, `M = NULL` uses the fitted rate by age when it is the same in every time step; when it varies over time the future rate must be supplied, because no value is carried forward. For an ALSCL fit with a rate by length, `M = NULL` uses that rate by length; a different future rate by length cannot be supplied, and a number, one value per future time step or a matrix replaces it with a rate by age. The last fitted time step uses its fitted rate. The rows of a matrix `M` are read in order: row names that are numbers must be the fitted ages in their order (the last may end in "+"), and the error names the first row that differs.

**示例 / Example:**

```r
# 示例假设沿用最后一个时间步的生物学数据 / Assumption of the example: the biology of the last time step
h <- 4L
w <- as.matrix(x$data.wgt[-1L])
mat <- as.matrix(x$data.mat[-1L])
future_w <- matrix(w[, ncol(w)], nrow(w), h)
future_mat <- matrix(mat[, ncol(mat)], nrow(mat), h)
scenario <- project_model(b, F = rep(0.15, h),
  recruitment = rep(tail(b$report$Rec, 1), h),
  weight = future_w, maturity = future_mat)
scenario$summary
# F 为每个模型时间步的瞬时率；给定的补充量和生物学数据都是假设 / F is a rate per model time step; the recruitment and biology supplied are assumptions
```

![示例图 / Example figure: `project_model(b, F = rep(0.15, h), recruitment = rep(tail(b$report$Rec, 1), h), weight = future_w, maturity = future_mat)`](figures/workflows/projection-SSB.png)


<a id="read_assessment"></a>
## `read_assessment`

读取用 save_assessment() 保存的拟合 / Read a fit saved with save_assessment()

```r
read_assessment (file)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `file` | `必填 / required` | `save_assessment()` 写出的 RDS 文件，须来自可信的来源。 | An RDS file written by `save_assessment()`, from a trusted source. |

**返回 / Returns:** alscl_fit 类的拟合结果，含保存的输入、设置和估计值，不含 TMB 对象（`obj`）。

A fit of class alscl_fit with its stored inputs, settings and estimates and without the TMB object (`obj`).

函数检查文件的格式和结构版本。读取的结果可用于 `summary()`、提取函数和基于报告的绘图；需要 TMB 对象时用 `refit_model()` 重新拟合。

The function checks the file format and schema version. Summaries, extractors and the plots that use the report work on the result; `refit_model()` fits the model again when a TMB object is needed.

如果旧存档缺少模型输出检查，程序会重新检查估计值和该次拟合应有的标准误，并检查相关系数在 logit 尺度上的 95% Wald 区间是否同时覆盖 −15 和 15。原先未通过的拟合仍标为未通过。

If an older archive lacks a check of the model report, the package checks the estimates and the standard errors expected for that fit. It also checks whether a 95% Wald interval for a correlation spans both −15 and 15 on the logit scale. A recorded failure remains a failure.

**示例 / Example:**

```r
path <- tempfile(fileext = ".rds")
save_assessment(a, path)
saved <- read_assessment(path)
plot_SSB(saved)
```


<a id="read_survey_csv"></a>
## `read_survey_csv`

从三个 CSV 文件读取调查指数表、体重表和成熟比例表 / Read the survey index, weight and maturity tables from three CSV files

```r
read_survey_csv (folder)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `folder` | `必填 / required` | 包含 data.CatL.csv、data.wgt.csv 和 data.mat.csv 的目录。 | Directory containing data.CatL.csv, data.wgt.csv and data.mat.csv. |

**返回 / Returns:** 具名列表，包含数值形式的 data.CatL、data.wgt 和 data.mat 三张表，可交给 `prepare_alscl_data()`。

A named list with the numeric tables data.CatL, data.wgt and data.mat, ready for `prepare_alscl_data()`.

文件以逗号分隔，用点作小数点；以分号或制表符分隔的文件（某些地区设置下电子表格程序会这样保存）会报错，错误信息指出该文件。第一列为体长组标签，后续表头为递增的数值时间标签，例如年度数据的 2000、2001，或季度数据的 2000、2000.25、2000.5、2000.75；不是数字的标签（例如 "2000Q1"）或不递增的标签会报错，错误信息说明原因。空白单元格和 NA 表示缺失；数字文本按显示值转换，不使用因子内部编码。保留原始行列顺序。表格下方和右侧完全为空的行和列（含表头）会被去掉，因为表格旁的单元格带有格式时电子表格程序会写出它们，`read_survey_excel()` 也不读入它们。表格内部的空行是错误。错误信息指出表和体长组或行，涉及单元格时还给出时间步和单元格的值。体重表和成熟比例表必须完整；调查指数表的零值和缺失值保留。生物学设置另行提供，例如通过 `prepare_alscl_data()`。

The files are comma-separated, with points as decimal marks; a file separated by semicolons or tabs, as spreadsheet programs write in some locales, stops with a message that names it. The first column contains length-bin labels and subsequent headers contain numeric time labels, which must increase, for example 2000, 2001 for years or 2000, 2000.25, 2000.5, 2000.75 for quarters; a label that is not a number, such as "2000Q1", or labels that do not increase stop the function with a message that says so. Blank cells and NA represent missing values. Numeric text is converted without using factor level codes. Rows and columns retain their original order. Rows below a table and columns to its right that are completely empty, header included, are dropped, because a spreadsheet program writes them when cells next to the table carry formatting and `read_survey_excel()` does not import them either. An empty row inside a table is an error. Error messages name the table and the length bin or row, and for a cell also the time step and the value. The weight and maturity tables must be complete; zeros and missing values of the survey index table are kept. The biological settings are supplied separately, for example with `prepare_alscl_data()`.

调查丰度指数缺失时也要保留该时间步的字段。若表头为 `LengthBin,2001,2002,2003`，体长组 10 在 2002 年缺测，应写成 `10,1,,3` 或 `10,1,NA,3`。只写 `10,1,3` 无法判断缺哪一年，程序会停止并指出文件和行号。若末年缺测，保留行末逗号或填 `NA`。

Keep one field for each time step, including missing observations. Under `LengthBin,2001,2002,2003`, write `10,1,,3` or `10,1,NA,3` when the 2002 survey value is missing. The row `10,1,3` is ambiguous, so the reader stops and identifies the file and row. If the last value is missing, keep the last comma or write `NA`.

**示例 / Example:**

```r
folder <- tempfile("survey-csv-")
dir.create(folder)
for (nm in c("data.CatL", "data.wgt", "data.mat")) {
  write.csv(YTF_example[[nm]], file.path(folder, paste0(nm, ".csv")),
            row.names = FALSE)
}
tables <- read_survey_csv(folder)
x <- prepare_alscl_data(tables, fit_args = YTF_example$fit_args,
                        fit_config = YTF_example$fit_config)
check_alscl_data(x, "acl")$summary
```


<a id="read_survey_excel"></a>
## `read_survey_excel`

从 Excel 工作簿读取调查指数表、体重表和成熟比例表 / Read the survey index, weight and maturity tables from an Excel workbook

```r
read_survey_excel (file)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `file` | `必填 / required` | 包含 data.CatL、data.wgt、data.mat 三张工作表的 Excel 文件路径。 | Path to an existing workbook with sheets data.CatL, data.wgt and data.mat. |

**返回 / Returns:** 具名列表，包含数值形式的 data.CatL、data.wgt 和 data.mat 三张表。

A named list with the numeric tables data.CatL, data.wgt and data.mat.

需要可选的 readxl 包。工作表名称必须完全一致。第一列为体长组标签，后续表头为数值时间标签。使用与 read_survey_csv() 相同的数值和对齐检查；保留调查指数表的零值和缺失值，不推测生物学设置，也不填补缺失的时间步。只有空单元格和 `NA` 表示缺失。单元格含 Excel 错误值（例如公式产生的 `#DIV/0!` 或 `#N/A`）时报错，并指出工作表和单元格；否则 readxl 会把它读成缺失值，该观测会在没有提示的情况下被排除在似然之外。这项检查直接读取工作簿文件，适用于 `.xlsx` 和 `.xlsm` 格式；较早的 `.xls` 格式无法这样检查。存为日期的时间标签（例如 2000 年 1 月 1 日）会被读成 Excel 的天数（36526），所以表头含日期时报错，并指出工作表。请把时间标签输入为数字，例如 2000 或 2000.25。表头行以下的单元格设为日期格式，或含 TRUE 或 FALSE 时也报错，并指出工作表和单元格，例如 `data.CatL!B2`；否则日期会被读成它的天数（2024 年 1 月 1 日为 45292）。判断依据是单元格的格式而不是数值：设为数字格式的 45292 会照常保留。在不使用 UTF-8 的 R 会话中，readxl 无法打开路径含非 ASCII 字符的工作簿；错误信息会说明这一点，并建议改用 UTF-8 区域设置（例如 LC_ALL=en_US.UTF-8），或把工作簿复制到只含 ASCII 字符的路径。读取 `.xlsx` 或 `.xlsm` 文件时，若公式没有保存计算结果，程序也会停止。请在 Excel 中重新计算并保存工作簿，再导入。公式结果为 0 时会保留这个零值。若收到无法检查工作簿的警告，拟合前请逐一核对原表中的缺失单元格。

Requires the optional readxl package. Sheet names must match exactly. The first column is the length-bin label; remaining headers are numeric time labels. The reader applies the same value and alignment checks as read_survey_csv(), keeps the zero and missing cells of the survey index table, and neither infers biological settings nor fills missing time steps. Only blank cells and `NA` denote missing values. A cell that holds an Excel error value, such as `#DIV/0!` or `#N/A` from a formula, is an error that names the sheet and the cells; readxl would otherwise import it as a missing value and the observation would be left out of the likelihood without a message. This check reads the workbook file directly and applies to the `.xlsx` and `.xlsm` formats; cells of a workbook in the older `.xls` format cannot be checked in this way. Time labels stored as dates, for example 1 January 2000, would be read as the day numbers of Excel (36526), so a header row with a date is an error that names the sheet. Enter the time labels as numbers, for example 2000 or 2000.25. Below the header row, a cell formatted as a date, or a cell that holds TRUE or FALSE, is an error that names the sheet and the cell, for example `data.CatL!B2`, because a date would otherwise be imported as its day number (45292 for 1 January 2024). The format of the cell decides, not its value: the number 45292 in a cell formatted as a number is kept. In an R session that does not use UTF-8, readxl cannot open a workbook whose path has non-ASCII characters; the error says so and suggests a UTF-8 locale, for example LC_ALL=en_US.UTF-8, or a copy of the workbook at a path of ASCII characters. For `.xlsx` and `.xlsm` files, a formula without a saved result also stops the import. Recalculate the workbook in Excel and save it, then read it again. A result of zero is valid. If the reader warns that it could not inspect the workbook, check missing cells against the original sheets before fitting.

**示例 / Example:**

```r
# Optional dependency: install.packages("readxl")
# Replace this path with your workbook.
if (file.exists("survey.xlsx")) {
  tables <- read_survey_excel("survey.xlsx")
  # Supply biology for your own stock in fit_args before fitting.
  names(tables)
}
```


<a id="refit_model"></a>
## `refit_model`

用保存的输入和设置重新拟合 / Refit a model from its saved inputs and settings

```r
refit_model (fit, ...)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`. |
| `...` | 可选 / optional | 替换保存值的 `run_acl()` 或 `run_alscl()` 具名参数。列表参数（如 `map`、`parameters`）整体替换保存的列表，显式给出的 NULL 保留为 NULL。 | Named arguments of `run_acl()` or `run_alscl()` that replace the stored ones. A list argument, such as `map` or `parameters`, replaces the whole stored list, and an explicit NULL is kept as NULL. |

**返回 / Returns:** 新的拟合结果，含当前会话中的 TMB 对象，保存的输入和设置已按给出的参数更新。

A new fit with a TMB object in the current session, whose stored inputs and settings include the arguments given.

重新拟合从保存的初值出发，使用保存的输入、原拟合的自动微分库（调用中给出 `framework` 时除外）以及记录的标准误设置；结束后恢复会话原来的速度选项。用 `parameters` 替换初值时，拟合由初值导出的上下界（M 较大时 log_init_Z 的上界，以及 ACL 中 Linf 的上下界）按保存的初值和本次重新拟合的输入导出，并写入 parameters.L 和 parameters.U，因此只改初值不会改变上下界；parameters.L 或 parameters.U 中给出的上下界照原样使用。除非给出 `output = TRUE`，否则不写文件。保存的 map 中，为模型所没有的参数给出的具名 NULL 项在重新拟合之前去掉，除非调用中给出了 `map`。

拟合记录了软件信息（`recipe$implementation`）时，模型或 R 源文件的摘要、源码提交号，或 ALSCL、TMB、Matrix、RcppEigen 的版本有变化，都会在拟合前给出警告。换用其他软件版本重新拟合，数值可能略有不同；记录相同也不保证在另一平台上得到相同的数值。

The refit starts from the stored starting values and uses the stored inputs, the automatic-differentiation library of the fit (unless the call gives `framework`) and the recorded setting for standard errors; the speed options of the session are restored afterwards. When `parameters` replaces the starting values, the bounds that a fit derives from its starting values (the upper bound of log_init_Z for a large M and, in ACL, the bounds of Linf) are derived with the stored starting values and the inputs of the refit and written into parameters.L and parameters.U, so new starting values alone do not change the bounds; bounds given in parameters.L or parameters.U are used as given. No files are written unless `output = TRUE` is given. A named NULL entry of the stored map for a parameter that the model does not have is dropped before refitting, unless `map` is given in the call.

When the fit records its software (`recipe$implementation`), a change in the model or R source hashes, the source revision or the versions of ALSCL, TMB, Matrix or RcppEigen gives a warning before fitting. A refit with other software versions can give slightly different numbers, and the same records do not guarantee the same numbers on another platform.

**示例 / Example:**

```r
updated <- refit_model(a, M = 0.25, silent = TRUE)
summary(updated)
```


<a id="save_assessment"></a>
## `save_assessment`

保存拟合结果及重新拟合所需的输入和设置 / Save a fit with the inputs and settings needed to refit it

```r
save_assessment (fit, file, x = NULL, overwrite = FALSE)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。`retro_model()`、`hindcast_model()`、`compare_models()`、`sim_model()` 等函数的结果包含多个拟合或不含拟合，不是单个拟合，传入时报错并给出提示；请用 `saveRDS()` 保存它们。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`. The results of `retro_model()`, `hindcast_model()`, `compare_models()`, `sim_model()` and other functions that hold several fits, or none, are not one fit and stop with a message; save them with `saveRDS()`. |
| `file` | `必填 / required` | 目标 RDS 文件路径，其父目录必须已存在。 | Path of the RDS file to write; its parent directory must exist. |
| `x` | `NULL` | 只用于没有保存输入和设置（没有 `fit$recipe`）的拟合，提供完整的输入列表；对其他拟合给出 `x` 会报错。原拟合的生物学参数和设置无法由 `x` 核实，记录为未核实。 | Complete input list, only for a fit that does not hold its inputs and settings (no `fit$recipe`); giving `x` for another fit is an error. The biology and settings of the original fit cannot be checked from `x` and are recorded as not checked. |
| `overwrite` | `FALSE` | 是否替换已有的文件，默认 FALSE。 | Logical. Whether to replace an existing file. Default FALSE. |

**返回 / Returns:** 不可见地返回规范化后的文件路径；原拟合不变。

The normalized path of the file, invisibly. The fit is not changed.

文件保存拟合的输入、map、上下界、拟合设置、软件版本、估计值和报告，不保存 TMB 对象（`obj`），因为它只在拟合所在的会话中有效。在任何会话中都可以用 `read_assessment()` 读取文件，读取的结果可用于汇总、提取函数和基于报告的绘图；`refit_model()` 重新拟合并给出带 TMB 对象的拟合结果。写入失败时，原有文件保持不变。文件使用 R 序列化第 3 版，它记录体长标签和列名的字符编码。只读取来源可信的文件。

为没有保存输入和设置的拟合提供 `x` 时，拟合中缺少的结果字段（观测、时间标签、年龄、体长组、时间步和 F 结构）由 `x` 补齐，因此去掉 TMB 对象后残差、估计值和绘图仍然可用。拟合仍带有 TMB 对象时，观测值与 `x` 中的观测比较，不一致时报错。`recipe$provenance` 列出来自 `x` 的字段。

`recipe$implementation` 记录可以取得的源码提交号、模型模板和共用头文件的 MD5 摘要、R 源文件的摘要，以及平台、BLAS、LAPACK 和依赖包的版本；提交号不能说明工作目录中是否有未提交的修改。`refit_model()` 在记录的软件与当前安装的不同时给出警告。记录相同也不保证在另一平台上得到相同的数值。

并行保存时，请给每个拟合指定不同的文件名。两个会话用默认的 `overwrite = FALSE` 写入同一个新路径时，只有第一个能成功。会话意外中断后仍提示锁错误时，先确认写入进程已停止，再删除报错中列出的锁目录。

The file holds the inputs, map, bounds, fitting settings, software versions, estimates and reports of the fit. It does not hold the TMB object (`obj`), which is valid only in the session that fitted the model. `read_assessment()` reads the file in any session, and summaries, extractors and the plots that use the report work on the result; `refit_model()` fits the model again and returns a fit with a TMB object. If writing fails, an existing file is kept unchanged. The file uses R serialization version 3, which records the character encoding of length labels and column names. Read files only from trusted sources.

When `x` is given for a fit that does not hold its inputs and settings, the result fields that the fit lacks (observations, time labels, ages, length bins, time step and F structure) are filled from `x`, so that residuals, estimates and plots remain available without the TMB object. When the fit still has its TMB object, its observations are compared with those of `x`, and a mismatch is an error. `recipe$provenance` lists the fields that came from `x`.

`recipe$implementation` records the source revision when it is available, MD5 hashes of the model template and the shared header, hashes of the R source files, and the platform, BLAS, LAPACK and dependency versions; a source revision does not show whether the working tree had uncommitted changes. `refit_model()` warns when the recorded software differs from the installed software. The same records do not guarantee the same numbers on another platform.

When fits are saved in parallel, give each its own file name. If two sessions save to the same new path with the default `overwrite = FALSE`, only the first succeeds. If an interrupted session leaves a lock error, confirm that its writing process has stopped, then remove the lock directory named in the error.

**示例 / Example:**

```r
path <- tempfile(fileext = ".rds")
save_assessment(b, path)
saved <- read_assessment(path)
summary(saved)
```


<a id="sim_alscl"></a>
## `sim_alscl`

用 ALSCL 拟合模拟重复 / Fit simulation replicates with ALSCL

```r
sim_alscl (..., nstarts = 1)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `...` | 可选 / optional | 传给 `sim_model()` 的参数（model 和 nstarts 除外）；参数名和 map 必须对应 ALSCL。 | Arguments passed to `sim_model()`, except model and nstarts; use ALSCL parameter names and maps. |
| `nstarts` | `1` | 每个模拟重复所用初值的组数，在重复内部依次从各组初值出发优化；ncores 决定并行拟合的重复数。 | Number of sets of starting values per replicate, from which the optimization runs one after another within the replicate; ncores sets how many replicates are fitted in parallel. |

**返回 / Returns:** 具名列表，每项是一个重复的拟合结果或错误记录，都含 iter 和 elapsed；每个结果（包括失败的）同时替换对应的 `result_rep_<id>` 文件。失败的拟合属于 `alscl_fit_error` 类，包含 converge = "FAILED"、error 和 iter；缺少重复文件时，error 为 `Simulation file sim_rep2 not found in <folder>.` 这样的信息。成功的结果保留核心拟合的 nstarts、workers 和 start_diagnostics（从每组初值出发的优化结果、进程与耗时）。解析了自然死亡系数的结果（包括所有拟合和拟合失败）在 `simulation_M` 中记录实际使用的自然死亡系数（`used`）、重复文件中记录的值（`recorded`，没有时为 NA）和所用值的来源（`source`）；重复文件缺失、无法读取，或无法由其构造数据表或调查可捕系数时，错误记录没有此项。

A named list with one fit or error record per replicate; each holds iter and elapsed. Every result, failures included, also replaces its `result_rep_<id>` file. Failed fits have class `alscl_fit_error` and contain converge = "FAILED", error and iter; for a missing replicate file the error reads, for example, `Simulation file sim_rep2 not found in <folder>.` A successful result keeps nstarts, workers and start_diagnostics (the result, process and timing of the optimization from every set of starting values) from the core fit. Each result whose natural mortality rate was resolved, which includes every fit and every failed fit, records it in `simulation_M`: the rate used (`used`), the rate recorded in the replicate file (`recorded`, NA when absent) and where the rate used came from (`source`); an error record for a replicate file that is missing, cannot be read, or whose tables or survey catchability cannot be built has none.

`sim_alscl()` 即 `sim_model(..., model = "alscl")`；其他参数、写出的文件和返回值都与 `sim_model()` 相同。

拟合使用重复文件中记录的时间和体长坐标。每个重复使用一个拟合进程，`nstarts` 大于 1 时也是如此。重复在并行工作进程上运行（`ncores` 大于 1）时，每个工作进程用一个核计算标准误，避免嵌套并行；`ncores = 1` 时标准误使用会话的 `alscl_speed()` 设置，结果完全相同。结果不含 TMB 对象 `obj`（内存和保存的文件中都没有）；需要 TMB 对象时对结果调用 `refit_model()`。M 和 F 都是每个模型时间步的瞬时率。本函数拟合操作模型生成的数据；从拟合模型模拟的数据见 `simulate_fit()` 和 `self_test()`。

`sim_data()`、`sim_model()`、`sim_acl()` 和 `sim_alscl()` 的重复编号须为互不重复的非负整数，可以包含 0。模拟以编号作为随机种子，拟合读取对应的 `sim_rep<id>` 文件；以 R 默认数字格式命名的文件（例如编号 10⁵ 的 `sim_rep1e+05`）也能读取。

`sim_alscl()` is `sim_model(..., model = "alscl")`; the other arguments, the files written and the result are those of `sim_model()`.

The fits use the time and length coordinates recorded in the replicate files. Each replicate uses one fitting worker, including when `nstarts` is greater than 1. When replicates run on parallel workers (`ncores` greater than 1), each worker computes standard errors on one core to avoid nested parallelism. With `ncores = 1` the standard errors use the session setting of `alscl_speed()`; the results are identical. Results do not contain the TMB object `obj`, in memory or in the saved files; use `refit_model()` on a result when a TMB object is needed. M and F are rates per model time step. The function fits data generated by the operating model; for data simulated from a fit, see `simulate_fit()` and `self_test()`.

Replicate IDs must be distinct nonnegative integers, 0 included, in `sim_data()`, `sim_model()`, `sim_acl()` and `sim_alscl()`. Simulation uses each ID as its seed, and fitting reads the matching `sim_rep<id>` file; a file named in the default number format of R, such as `sim_rep1e+05` for the ID 10⁵, is read as well.

**示例 / Example:**

```r
x <- YTF_example
pa <- x$parameters
bio <- sim_cal(pa)
folder <- tempfile("alscl-sim-")
sm <- sim_data(bio, pa, iter_range = 1:2, return_iter = 1, output_dir = folder)
cfg <- x$fit_config$alscl
fits <- sim_alscl(1:2, folder, file.path(folder, "fits_alscl"),
  parameters = cfg$parameters, map = cfg$map, M = pa$M, ncores = 1, nstarts = 3)
sapply(fits, function(fit) fit$diagnostics$numerical_ok)
```


<a id="sim_model"></a>
## `sim_model`

用 ACL 或 ALSCL 拟合保存的模拟重复 / Fit saved simulation replicates with ACL or ALSCL

```r
sim_model (iter_range = 4:100, sim_data_path = ".", output_dir = ".", parameters = NULL, 
    parameters.L = NULL, parameters.U = NULL, map = NULL, M = NULL, ncores = 1, train_times = 1, 
    control = list(), F_structure = c("group_year", "year"), polish = TRUE, model = c("acl", 
        "alscl"), nstarts = 1, allow_M_mismatch = FALSE, structure = list(), t0_lower = NULL,
    framework = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `iter_range` | `4:100` | 要拟合的 `sim_rep<id>` 文件的重复编号，须为互不重复的非负整数（可以为 0）。 | Distinct nonnegative integer IDs (0 is allowed) of the `sim_rep<id>` files to fit. |
| `sim_data_path` | `"."` | 存放 `sim_data()` 写出的重复文件的目录；默认 "." 即工作目录。 | Folder containing the replicate files written by `sim_data()`; the default "." is the working directory. |
| `output_dir` | `"."` | 保存 `result_rep_<id>` 文件的目录；ACL 和 ALSCL 应使用不同目录。默认 "." 即工作目录，默认的 `iter_range = 4:100` 会在其中写入 97 个结果文件。 | Directory of the `result_rep_<id>` files; use different directories for ACL and ALSCL. The default "." is the working directory, where the default `iter_range = 4:100` writes 97 result files. |
| `parameters` | `NULL` | 可选，所选模型固定效应参数初值的命名列表。 | Optional named list of starting values of the fixed-effect parameters of the selected model. |
| `parameters.L` | `NULL` | 可选、对应模型的具名下界。 | Optional named lower bounds, matching the selected model. |
| `parameters.U` | `NULL` | 可选、对应模型的具名上界。 | Optional named upper bounds, matching the selected model. |
| `map` | `NULL` | 所选模型的可选 map；具名的 NULL 项释放默认 map 固定的参数。 | Optional map for the selected model; a named NULL entry releases a parameter that the default map fixes. |
| `M` | `NULL` | 每个模型时间步的自然死亡系数，用于每次拟合。默认 NULL 使用 sim_data() 记录在每个重复文件中的自然死亡系数。给定的值必须等于记录值，除非 allow_M_mismatch 为 TRUE。没有记录值的文件必须给出 M。给出的 M 须为一个数，给出向量或矩阵时报错。 | Natural mortality rate per model time step used in every fit. The default, NULL, uses the natural mortality rate recorded in each replicate file by sim_data(). A supplied value must equal the recorded rate unless allow_M_mismatch is TRUE. Files without a recorded rate require M. A supplied M is one number; a vector or a matrix stops with a message. |
| `ncores` | `1` | 并行拟合模拟重复的 socket 工作进程的最大数目。 | Maximum number of socket workers that fit replicates in parallel. |
| `train_times` | `1` | 从每组初值出发连续优化的次数。 | Number of successive optimization passes from each set of starting values. |
| `control` | `list()` | 传给 `nlminb()` 的命名控制列表，与 `run_acl()` 相同：软件包改动了 `nlminb()` 的两项默认值，`iter.max = 2000` 和 `eval.max = 10000`；其他控制项保留 `nlminb()` 的默认值，NULL 项恢复该控制项在 `nlminb()` 中的默认值。 | A named list of `nlminb()` control settings, as in `run_acl()`: the package changes two defaults of `nlminb()`, `iter.max = 2000` and `eval.max = 10000`; the other settings keep the `nlminb()` defaults, and a NULL entry restores the `nlminb()` default of that setting. |
| `F_structure` | `c("group_year", "year")` | "group_year"（默认）或 "year"，后者在每个模型时间步让所有年龄组或体长组共用一个 F。不区分大小写。 | "group_year" (default) or "year", which uses one F for all groups in each model time step. Letter case does not matter. |
| `polish` | `TRUE` | TRUE（默认）在 `nlminb()` 优化结束后，对所选拟合最多再做五次牛顿（Newton）迭代；某次迭代无法接受或五次用完后，最大绝对梯度仍不小于 0.001 时，最多再做五次。只有 Hessian 正定、参数保持在上下界之内、最大绝对梯度下降，且目标函数的增加不超过 10⁻⁸（后五次中不超过其工作精度）时，才接受一次迭代；牛顿步不满足后三个条件之一时，步长减半，最多减半 15 次。FALSE 不做这些牛顿迭代。优化器原来的代码保留，`refinement$hessian_calculations` 记录 Hessian 的计算方法和核数。全部条件见 `run_acl()` 的说明。 | Logical. TRUE (default) takes up to five additional Newton steps after `nlminb()` for the selected fit, and up to five more when the maximum absolute gradient is still 0.001 or more because a step could not be accepted or the five were used. A step is accepted only when the Hessian is positive definite, the parameters stay within their bounds, the maximum absolute gradient decreases and the objective rises by at most 10⁻⁸, or, in the further five steps, by at most its working precision; a Newton step that fails one of the last three conditions is halved, up to 15 times. FALSE skips the steps. The raw optimizer codes are kept, and `refinement$hessian_calculations` records the Hessian method and the number of cores. The details of `run_acl()` give all conditions. |
| `model` | `c("acl", "alscl")` | "acl"（默认）或 "alscl"。不区分大小写。 | "acl" (default) or "alscl". Letter case does not matter. |
| `nstarts` | `1` | 每个模拟重复所用初值的组数，在重复内部依次从各组初值出发优化；ncores 决定并行拟合的重复数。 | Number of sets of starting values per replicate, from which the optimization runs one after another within the replicate; ncores sets how many replicates are fitted in parallel. |
| `allow_M_mismatch` | `FALSE` | 逻辑值。FALSE（默认）在给定的 M 与重复文件记录的自然死亡系数不同时停止。TRUE 按给定的 M 拟合，用于研究自然死亡系数设定有误的情形。 | Logical. FALSE (default) stops when a supplied M differs from the natural mortality rate recorded in a replicate file. TRUE fits the supplied M, for a study of misspecified natural mortality. |
| `structure` | `list()` | 拟合模型的可选结构，与 `run_acl()` 和 `run_alscl()` 中相同。默认（空列表）为原始结构。取值不必等于生成模拟重复的参数列表中的 `structure`；取不同的值就是拟合另一种结构的模型，例如对初始年龄结构偏差沿年龄累加的模拟数据使用 `list(initial_deviations = "independent")`。 | Optional model structures of the fitted model, as in `run_acl()` and `run_alscl()`. The default, an empty list, is the original structure. The value need not equal the `structure` element of the parameter list that generated the replicates. A different value fits a model with another structure, for example `list(initial_deviations = "independent")` for data simulated with cumulative initial log-number-at-age deviations. |
| `t0_lower` | `NULL` | 仅用于 ALSCL。t0 的下限，与 `run_alscl()` 相同；NULL（默认）取 0。设为负值（例如 -1）即可拟合用负 t0 生成的重复。 | ALSCL only. Lower limit of t0, as in `run_alscl()`; NULL (default) uses 0. Set a negative value, for example -1, to fit replicates generated with a negative t0. |
| `framework` | `NULL` | 拟合所有重复所用的自动微分库，取值见 `run_acl()`。NULL（默认）沿用会话的设置。 | Automatic-differentiation library for the fits of all replicates; see `run_acl()`. NULL (default) follows the setting of the session. |

**返回 / Returns:** 具名列表，每项是一个重复的拟合结果或错误记录，都含 iter 和 elapsed；每个结果（包括失败的）同时替换对应的 `result_rep_<id>` 文件。失败的拟合属于 `alscl_fit_error` 类，包含 converge = "FAILED"、error 和 iter；缺少重复文件时，error 为 `Simulation file sim_rep2 not found in <folder>.` 这样的信息。成功的结果保留核心拟合的 nstarts、workers 和 start_diagnostics（从每组初值出发的优化结果、进程与耗时）。解析了自然死亡系数的结果（包括所有拟合和拟合失败）在 `simulation_M` 中记录实际使用的自然死亡系数（`used`）、重复文件中记录的值（`recorded`，没有时为 NA）和所用值的来源（`source`）；重复文件缺失、无法读取，或无法由其构造数据表或调查可捕系数时，错误记录没有此项。

A named list with one fit or error record per replicate; each holds iter and elapsed. Every result, failures included, also replaces its `result_rep_<id>` file. Failed fits have class `alscl_fit_error` and contain converge = "FAILED", error and iter; for a missing replicate file the error reads, for example, `Simulation file sim_rep2 not found in <folder>.` A successful result keeps nstarts, workers and start_diagnostics (the result, process and timing of the optimization from every set of starting values) from the core fit. Each result whose natural mortality rate was resolved, which includes every fit and every failed fit, records it in `simulation_M`: the rate used (`used`), the rate recorded in the replicate file (`recorded`, NA when absent) and where the rate used came from (`source`); an error record for a replicate file that is missing, cannot be read, or whose tables or survey catchability cannot be built has none.

拟合使用重复文件中记录的时间和体长坐标。每个重复使用一个拟合进程，`nstarts` 大于 1 时也是如此。重复在并行工作进程上运行（`ncores` 大于 1）时，每个工作进程用一个核计算标准误，避免嵌套并行；`ncores = 1` 时标准误使用会话的 `alscl_speed()` 设置，结果完全相同。结果不含 TMB 对象 `obj`（内存和保存的文件中都没有）；需要 TMB 对象时对结果调用 `refit_model()`。M 和 F 都是每个模型时间步的瞬时率。本函数拟合操作模型生成的数据；从拟合模型模拟的数据见 `simulate_fit()` 和 `self_test()`。

The fits use the time and length coordinates recorded in the replicate files. Each replicate uses one fitting worker, including when `nstarts` is greater than 1. When replicates run on parallel workers (`ncores` greater than 1), each worker computes standard errors on one core to avoid nested parallelism. With `ncores = 1` the standard errors use the session setting of `alscl_speed()`; the results are identical. Results do not contain the TMB object `obj`, in memory or in the saved files; use `refit_model()` on a result when a TMB object is needed. M and F are rates per model time step. The function fits data generated by the operating model; for data simulated from a fit, see `simulate_fit()` and `self_test()`.

**示例 / Example:**

```r
x <- YTF_example
pa <- x$parameters
bio <- sim_cal(pa)
folder <- tempfile("alscl-sim-")
sm <- sim_data(bio, pa, iter_range = 1:2, return_iter = 1, output_dir = folder)
cfg <- x$fit_config$alscl
fits <- sim_model(1:2, folder, file.path(folder, "fits_alscl"),
  parameters = cfg$parameters, map = cfg$map, M = pa$M, model = "alscl", ncores = 1, nstarts = 3)
sapply(fits, function(fit) fit$diagnostics$numerical_ok)
```


<a id="summarize_simulations"></a>
## `summarize_simulations`

汇总模拟的偏差、RMSE、区间覆盖率、拟合失败和耗时 / Summarize the bias, RMSE, interval coverage, fitting failures and run time of simulations

```r
summarize_simulations (fits, truth, quantities = c("SSB", "Rec"), conf_level = 0.95, 
    interval = c("lognormal", "wald"))
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fits` | `必填 / required` | 具名的拟合结果或错误记录列表，如 `sim_model()` 的输出。错误记录按拟合失败计数；不是单个拟合的元素（例如 `retro_model()` 的结果或一组拟合）会报错，并指出该元素和它是什么。 | A named list of fits or error records, such as the output of `sim_model()`. Error records count as failed fits; an element that is not one fit, such as the result of `retro_model()` or a list of fits, stops with a message that names the element and what it is. |
| `truth` | `必填 / required` | 与 fits 同名的列表，每个重复一项，包含 year 和每个所选量的真值向量；坐标须与拟合的时间步完全一致，不循环补齐。 | A list with the same replicate names as fits; each element holds year and a vector of true values for every requested quantity. The coordinates must match the fitted time steps exactly; values are never recycled. |
| `quantities` | `c("SSB", "Rec")` | 要评价的总量时间序列，取自 SSB、Rec、B、N、CN 和 CB，互不重复。CB 只有 ALSCL 报告；没有任何带报告的拟合含有所请求的量时报错。不区分大小写。 | Distinct aggregate time series to assess, from SSB, Rec, B, N, CN and CB. Only ALSCL reports CB; a quantity that no fit with a report holds is an error. Letter case does not matter. |
| `conf_level` | `0.95` | 由报告的标准误构造区间所用的名义置信水平，须在 0 和 1 之间；返回的覆盖率是实际包含真值的区间所占比例。 | Nominal confidence level of the intervals built from the reported standard errors, strictly between zero and one; the returned coverage is the observed share of usable intervals that contain the true value. |
| `interval` | `c("lognormal", "wald")` | 计算覆盖率所用区间的形式。"lognormal"（默认）为 `exp(log(estimate) +/- z * SE / estimate)`，与 `extract_estimates()`、软件包的绘图函数和 `self_test()` 相同；"wald" 为 `estimate +/- z * SE`。不区分大小写。 | Form of the interval whose coverage is reported. "lognormal" (default) is `exp(log(estimate) +/- z * SE / estimate)`, as in `extract_estimates()`, the plots of the package and `self_test()`; "wald" is `estimate +/- z * SE`. Letter case does not matter. |

**返回 / Returns:** 列表，包含 summary（按量在重复和时间步上合并的统计量）、replicates（每个重复的收敛诊断结果、耗时和报错）、estimates（每个重复和时间步的估计值与真值，包括失败的拟合）和 conf_level（所用的置信水平）。summary_converged 对全部收敛的拟合重复 summary 的统计量，不论是否通过收敛诊断（梯度、Hessian 和协方差矩阵、边界，以及是否有参数实际上已到极限）。failures 按原因统计未通过收敛诊断的重复，n_replicates 是有该原因的重复数，n_sole 是只有该原因的重复数。replicates 中 converged 标出收敛的拟合，failure_reasons 列出每个重复的原因；estimates 中 converged 和 covered_converged 对每个估计对给出同样的信息。

A list with summary (statistics pooled over replicates and time steps by quantity), replicates (result of the convergence diagnostics, elapsed seconds and errors of each replicate), estimates (every replicate, time step, estimate and true value, failed fits included) and conf_level (the confidence level used). summary_converged repeats the statistics of summary for all converged fits, whether or not they pass the convergence diagnostics (gradient, Hessian and covariance matrix, bounds and parameters at their limit). failures counts the replicates that fail the convergence diagnostics by reason; n_replicates is the number of replicates with that reason and n_sole the number for which it is the only reason. In replicates, converged marks converged fits and failure_reasons lists the reasons of each replicate. In estimates, converged and covered_converged give the same information for each estimate pair.

summary 中，bias 是估计值减真值的均值，单位与该量相同；relative_bias 是 (estimate - truth) / truth 的均值；rmse 是 (estimate - truth)^2 均值的平方根；coverage 是包含真值的可用区间所占的比例；四者都对各次重复和各时间步合并计算。它们不是 `self_test()` 的统计量，后者报告相对误差 (estimate - truth) / |truth| 的中位数及其百分位数。偏差和 RMSE（均方根误差）使用通过收敛诊断的拟合中有效的估计值与真值，覆盖率还要求报告的标准误有限。结果报告尝试和有效的重复数、点数和区间数，以及 failure_rate；请结合失败率解读这些统计量。缺少标准误不算作区间未覆盖。相对偏差不包括真值为零的点。不提供 F，因为把 F 在年龄组或体长组上汇总需要另行定义汇总方式及其不确定性。

时间坐标和每个量都必须是一维实数向量。矩阵和数组即使总长度等于时间步数也会被拒绝。先按所需的定义把各年龄组或各体长组的量汇总为时间序列，再调用本函数。

收敛的拟合指没有报错、目标函数有限且最大绝对梯度小于 0.001（收敛诊断的梯度阈值）的拟合。这样的拟合仍可能通不过收敛诊断，例如估计的相关系数或标准差落在自然尺度的边界上、某个参数实际上已到极限（failures 中的原因为 "parameter at its limit in practice"），或 Hessian 不正定。比较 summary 与 summary_converged，看被收敛诊断排除的拟合是否改变偏差、RMSE 或覆盖率；把失败率当作收敛率之前，先读 failures。

In summary, bias is the mean of estimate minus true value in the units of the quantity, relative_bias the mean of (estimate - truth) / truth, rmse the square root of the mean of (estimate - truth)^2 and coverage the share of usable intervals that contain the true value, each pooled over the replicates and time steps. These are not the statistics of `self_test()`, which reports the median relative error, (estimate - truth) / |truth|, and its percentiles. Bias and RMSE (root mean square error) use the valid pairs of estimate and true value from fits that pass the convergence diagnostics, and coverage also requires finite reported standard errors. The result reports the attempted and valid replicates, points and intervals and the failure_rate; read the statistics together with the failure rate. A missing standard error does not count as a failed interval. Relative bias excludes points with a true value of zero. F is not offered, because summarizing F over age classes or length bins needs its own definition and uncertainty.

The time coordinates and each quantity must be one-dimensional real numeric vectors. Matrices and arrays are rejected even when their total length matches the number of time steps. Aggregate quantities at age or length to the intended time series before the call.

A converged fit returned no error and has a finite objective and a maximum absolute gradient below 0.001, the gradient threshold of the convergence diagnostics. Such a fit can still fail the convergence diagnostics, for example because an estimated correlation or SD lies at a natural-scale boundary, a parameter is at its limit in practice (the reason "parameter at its limit in practice" in failures) or the Hessian is not positive definite. Compare summary with summary_converged to see whether the fits excluded by the convergence diagnostics change bias, RMSE or coverage, and read failures before treating the failure rate as a convergence rate.

**示例 / Example:**

```r
x <- YTF_example
a <- run_acl(x, silent = TRUE)
fits <- list(example = a)
truth <- list(example = list(year = as.numeric(names(x$data.CatL)[-1]),
  SSB = x$truth$SSB, Rec = x$truth$Rec))
performance <- summarize_simulations(fits, truth)
performance$summary
performance$replicates
```


<a id="simulate_fit"></a>
## `simulate_fit`

从拟合模型模拟调查数据 / Simulate survey datasets from a fitted model

```r
simulate_fit (fit, nsim = 1, seed = NULL, process = c("conditional", "resample"), preserve_missing = TRUE, 
    allow_failed_fit = FALSE, recruitment_rho = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | 含报告以及完整输入和拟合设置的 ACL 或 ALSCL 拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。 | An ACL or ALSCL fit with its report and its complete inputs and fitting settings, or a fit saved with `save_assessment()` and read with `read_assessment()`. |
| `nsim` | `1` | 模拟数据集的个数，正整数。 | Positive integer number of simulated datasets. |
| `seed` | `NULL` | 可选的非负整数种子；给出种子时，调用结束后恢复调用者的随机数发生器种类和 `.Random.seed`。使用 Box-Muller 正态抽样方法时，R 在奇数次正态抽取后保留的那个正态随机数会丢失。NULL 从当前随机数流抽取。 | Optional nonnegative integer seed. A given seed restores the generator kind and `.Random.seed` of the caller after the call; with the Box-Muller normal sampler, a normal deviate that R kept after an odd number of draws is lost. NULL draws from the current stream. |
| `process` | `c("conditional", "resample")` | "conditional" 保留拟合的种群，只加入观测误差；"resample" 在拟合的固定效应参数值下重新抽取补充量、F 和各年龄组初始资源尾数的偏差。不区分大小写。 | "conditional" keeps the fitted population and adds only observation errors; "resample" draws new recruitment, F and initial log-number-at-age deviations at the fitted fixed-effect parameter values. Letter case does not matter. |
| `preserve_missing` | `TRUE` | 逻辑值。TRUE 时原来为 NA 的观测仍为 NA，被排除的零仍为零；FALSE 时每个单元格都抽取正值。 | Logical. TRUE keeps NA observations as NA and excluded zeros as zero; FALSE gives every cell a positive draw. |
| `allow_failed_fit` | `FALSE` | 逻辑值。FALSE（默认）拒绝已知未通过收敛诊断的拟合；TRUE 接受它并给出警告。没有记录收敛诊断的拟合也被接受，状态记为 unknown，除非其梯度、Hessian 或边界状态显示失败，与 `project_model()` 相同。保存的梯度含无穷大或 NaN 时算作失败。 | Logical. FALSE (default) rejects a fit known to have failed its convergence diagnostics; TRUE accepts it with a warning. A fit that does not record the checks is accepted, with the status recorded as unknown, unless its gradient, Hessian or bound status shows a failure, as in `project_model()`. A stored gradient with an infinite value or NaN is a failure. |
| `recruitment_rho` | `NULL` | 仅在 "resample" 下修改模拟用的补充量相关系数。默认用拟合值。取值严格介于 0 和 1 之间，对称范围下介于 −1 和 1 之间。 | Replaces the recruitment correlation used in the simulation, in "resample" mode only. NULL uses the fitted value. Supply a value strictly between 0 and 1, or −1 and 1 with a symmetric range. |

**返回 / Returns:** simulations 为具名重复，每项含可直接拟合的输入列表 x、observations（体长组 × 时间步）和 truth；metadata 记录过程模式、种子和随机数发生器、坐标、原观测中缺失值和零值的位置、原拟合的收敛诊断结果以及 parameter_uncertainty = "none"。truth 包括年份、种群量、模型各组（ACL 为年龄组，ALSCL 为体长组）的 F、固定效应参数、随机效应和调查丰度指数的期望值。

simulations contains named replicates, each with x (an input list ready to fit), observations (length bin by time step) and truth; metadata records the process, the seed and random-number generator, the coordinates, the positions of missing and zero values in the original observations, the result of the convergence diagnostics of the original fit and parameter_uncertainty = "none". truth holds the years, the population quantities, F of the groups of the model (age classes for ACL, length bins for ALSCL), the fixed-effect parameters, the random effects and the expected survey index.

"conditional" 模式保留拟合的种群状态，只改变对数正态观测误差。"resample" 模式按平稳 AR(1) 过程抽取补充量偏差，按拟合的、组别与时间可分离的平稳 AR(1) 过程抽取 F 偏差（`F_structure = "year"` 时只有时间维度），并按拟合的形式（`structure$initial_deviations`）重新抽取各年龄组初始资源尾数（对数）的正态偏差，"cumulative"（默认）时逐龄累加，"independent" 时每个年龄一个。然后由 C++ 种群模型计算种群变化，不做优化。各过程的标准差为边缘标准差。两种模式都固定固定效应参数、生物学参数和调查可捕系数，不加入参数的不确定性。"resample" 模式拒绝固定或共享随机效应的 map。给出种子时会恢复调用者的随机数发生器种类和 `.Random.seed`；使用 Box-Muller 正态抽样方法时，R 在奇数次正态抽取后保留的那个正态随机数会丢失；默认保留原来 NA 和零的位置。已知失败的拟合须设 `allow_failed_fit = TRUE`，并给出警告。没有保存诊断记录、但保存的梯度含无穷大或 NaN 的拟合，也算作失败。用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果也可以使用。

每个返回的输入列表明确写入原拟合中固定参数实际使用的值，包括由数据算出后固定的 mean_log_R，因此观测改变后重新拟合仍使用这些值。自由参数沿用原拟合的初值设置，其优化器上下界（`fit$par_low_up`）写入 parameters.L 和 parameters.U，包括原拟合由 M 或数据导出的上下界，因此用其他观测或其他初值重新拟合时仍使用原拟合的上下界。"conditional" 模式下，ALSCL 的 `truth` 包含 dev_log_N0，保存和读取后仍保留；报告中没有 dev_log_N0 时返回 NULL。

在 `process = "resample"` 下，可用 `recruitment_rho` 指定模拟调查时补充量 AR(1) 过程在自然尺度上的相关系数。原拟合必须估计 `logit_log_R`。该值写入 `truth`，后续拟合的 map、初值和 F 的相关系数保持原样。

The conditional mode keeps the fitted states and varies only the lognormal observation errors. The resample mode draws recruitment deviations from a stationary AR(1) process, F deviations from the fitted stationary AR(1) process that is separable over groups and time (over time only with `F_structure = "year"`), and new normal deviations of the initial log numbers at age in the form of the fit (`structure$initial_deviations`), accumulated over ages for "cumulative" (default) or one per age for "independent". The C++ population model then computes the trajectory without optimization. The SDs of the processes are marginal SDs. Both modes keep the fixed-effect parameters, biology and survey catchability fixed and add no parameter uncertainty. The resample mode rejects a map that fixes or ties random effects. A given seed restores the generator kind and `.Random.seed` of the caller; with the Box-Muller normal sampler, a normal deviate that R kept after an odd number of draws is lost; NA and zero cells stay in place by default. A fit known to have failed needs `allow_failed_fit = TRUE` and gives a warning. A fit without stored diagnostics whose stored gradient holds an infinite value or NaN counts as failed. Fits saved with `save_assessment()` and read with `read_assessment()` work too.

Each returned input list stores the values that the original fit used for its fixed parameters, including a mean_log_R derived from the data and then fixed, so a refit keeps these values when the observations change. Free parameters keep the starting-value settings of the original fit, and their optimizer bounds (`fit$par_low_up`) are written into parameters.L and parameters.U, including bounds that the original fit derived from M or the data, so a refit to other observations or from other starting values has the bounds of the original fit. For ALSCL, `truth` in the conditional mode contains dev_log_N0, also after saving and reading; when the report has no dev_log_N0, it is NULL.

With `process = "resample"`, set `recruitment_rho` to a plausible natural-scale recruitment AR(1) correlation for simulating surveys. The original fit must estimate `logit_log_R`. This value is stored in `truth`. The map, the starting values of subsequent fits and the correlations of F stay unchanged.

**示例 / Example:**

```r
fit <- run_acl(YTF_example, silent = TRUE)
simulated <- simulate_fit(fit, nsim = 3, seed = 42, process = "resample")
refitted <- run_acl(simulated$simulations[[1]]$x, silent = TRUE)
simulated$simulations[[1]]$truth$SSB
```

![示例图 / Example figure: `simulate_fit(fit, nsim = 3, seed = 42, process = "resample")`](figures/workflows/fitted-simulation.png)


<a id="self_test"></a>
## `self_test`

用从拟合模拟的数据重新拟合同一模型并比较估计值与模拟所用的值 / Refit a model to data simulated from its fit and compare the estimates with the values used to simulate

用本函数的重拟合为 `extract_parameters()` 的平均对数补充量区间确定临界值（bootstrap t interval）时，重拟合必须与目标拟合一致，包括调查的时间步和体长组、缺失观测的位置、模型设置、实际采用的固定参数值和优化边界。例如，两次拟合都用相同的 `map` 固定 `log_Linf`，但根据数据确定的固定值可能不同。若这些条件不一致，或旧版本的 `self_test()` 结果缺少这些记录，请用目标拟合重新运行 `self_test()`。

When the refits of this function give the critical value of the bootstrap t interval in `extract_parameters()`, they must match the target fit in the survey grid, the pattern of missing observations, the model settings, the effective fixed values and the optimizer bounds. For example, two fits can fix `log_Linf` with the same map but use different values derived from the data. Run `self_test()` again for the target fit when these differ or an older `self_test()` result lacks the records.

```r
self_test (fit, nsim = 20, seed = NULL, process = c("conditional", "resample"), start = c("original", 
    "estimates"), nstarts = NULL, ncores = 1, quantities = c("SSB", "Rec", "F"), 
    F_summary = c("mean", "apical"), conf_level = 0.95, interval = c("lognormal", "wald"), 
    preserve_missing = TRUE, silent = TRUE, save_fits = FALSE, mean_log_R_ci = c("wald", "t"), recruitment_rho = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | 含完整输入和拟合设置的 ACL 或 ALSCL 拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果；必须通过收敛诊断（`fit$diagnostics$numerical_ok`）。不是单个拟合的结果或失败的拟合会报错。 | An ACL or ALSCL fit with its complete inputs and fitting settings, or a fit saved with `save_assessment()` and read with `read_assessment()`; it must pass the convergence diagnostics (`fit$diagnostics$numerical_ok`). A result that is not one fit, or a failed fit, stops with a message. |
| `nsim` | `20` | 模拟数据集的个数，正整数。 | Positive integer number of simulated datasets. |
| `seed` | `NULL` | 模拟用的非负整数种子，见 `simulate_fit()`；重新拟合是确定的，所以给定种子即可重复整个检验。 | Nonnegative integer seed of the simulation, see `simulate_fit()`; the refits are deterministic, so a seed makes the whole self-test repeatable. |
| `process` | `c("conditional", "resample")` | "conditional" 保留拟合的种群，只重抽观测误差；"resample" 还按估计的分布重抽补充量、F 和各年龄组初始资源尾数的偏差。不区分大小写。 | "conditional" keeps the fitted population and draws observation errors only; "resample" also draws recruitment, F and initial log-number-at-age deviations from their estimated distribution. Letter case does not matter. |
| `start` | `c("original", "estimates")` | "original" 从原拟合的初值出发，初值组数相同；"estimates" 从模拟所用的值（原拟合的估计值）出发。不区分大小写。 | "original" starts from the starting values of the original fit, with the same number of sets; "estimates" starts at the values used to simulate (the estimates of the original fit). Letter case does not matter. |
| `nstarts` | `NULL` | NULL 用原拟合的初值组数；正整数设定每次重新拟合所用初值的组数。 | NULL uses the number of sets of starting values of the original fit; a positive integer sets it for every refit. |
| `ncores` | `1` | socket 并行进程的最大数；每个进程一次拟合一套数据，一次重新拟合依次从各组初值出发优化。 | Maximum number of socket workers; each fits one data set at a time, and within a refit the optimization runs from one set of starting values after another. |
| `quantities` | `c("SSB", "Rec", "F")` | 比较的时间序列，取自 SSB、Rec、F、B、N。不区分大小写。 | Time series to compare, from SSB, Rec, F, B and N. Letter case does not matter. |
| `F_summary` | `c("mean", "apical")` | 每个时间步 F 在各年龄（ACL）或各体长组（ALSCL）上的汇总，"mean"（默认）为不加权平均值，"apical" 为最大值（ACL 即 apical F），与 `fit_scenarios()` 相同。不区分大小写。 | Summary of F over ages (ACL) or length bins (ALSCL) at each time step, "mean" (default) for the unweighted mean or "apical" for the maximum (apical F for ACL), as in `fit_scenarios()`. Letter case does not matter. |
| `conf_level` | `0.95` | 计算覆盖率的区间的名义置信水平，须在 0 和 1 之间。 | Nominal confidence level of the intervals whose coverage is reported, strictly between zero and one. |
| `interval` | `c("lognormal", "wald")` | 时间序列区间的形式。"lognormal"（默认）为 `exp(log(estimate) +/- z * SE / estimate)`，与绘图函数和 `extract_estimates()` 相同；"wald" 为 `estimate +/- z * SE`。不区分大小写。 | Form of the interval of a time series. "lognormal" (default) is `exp(log(estimate) +/- z * SE / estimate)`, as in the plots and `extract_estimates()`; "wald" is `estimate +/- z * SE`. Letter case does not matter. |
| `preserve_missing` | `TRUE` | 传给 `simulate_fit()`；保留原来缺失和为零的调查格。 | Passed to `simulate_fit()`; keeps missing and zero survey cells as they are. |
| `silent` | `TRUE` | TRUE（默认）不显示重新拟合的进度信息。与 `run_acl()` 相同，C++ 编译器的输出不会被屏蔽，它在编译模型时出现。 | Logical. TRUE (default) suppresses the progress messages of the refits. As in `run_acl()`, the output of the C++ compiler is not suppressed; it appears when a model is compiled. |
| `save_fits` | `FALSE` | 是否在结果中保留各次重新拟合（不含 TMB 对象）。 | Keep the refits, without the TMB object, in the result. |
| `mean_log_R_ci` | `c("wald", "t")` | 平均对数补充量的区间。默认用 Wald 区间，"t" 用小样本近似。选 "t" 时需设 `process = "resample"`。 | Interval for mean log recruitment. Use "wald" (default) or "t" for a small-sample approximation. The t option requires `process = "resample"`. |
| `recruitment_rho` | `NULL` | 仅在 "resample" 下修改模拟用的补充量相关系数。默认用拟合值。取值严格介于 0 和 1 之间，对称范围下介于 −1 和 1 之间。 | Replaces the recruitment correlation used in the simulation, in "resample" mode only. NULL uses the fitted value. Supply a value strictly between 0 and 1, or −1 and 1 with a symmetric range. |

**返回 / Returns:** `alscl_self_test` 对象，包含 `replicates`（每次重新拟合的收敛诊断、耗时、报错和警告；收敛诊断指梯度、Hessian 和协方差矩阵、边界以及是否有参数实际上已到极限）、`series` 和 `parameters`（每个重复、量和时间步或参数的真值、估计值、标准误、区间、误差、相对误差和是否覆盖）、`by_year`、`series_summary` 和 `parameter_summary`（通过收敛诊断的重新拟合的相对误差中位数、第 10 和第 90 百分位数、绝对相对误差中位数和覆盖率）、`screen`（通过收敛诊断的比例）、`failures`、`settings`、`simulation`（`simulate_fit()` 的 metadata）和 `fits`。`print()` 和 `summary()` 显示汇总，`plot_self_test()` 画相对误差。

An `alscl_self_test` object with `replicates` (convergence diagnostics, time, error and warnings of each refit; the convergence diagnostics cover the gradient, the Hessian and covariance matrix, the bounds and parameters at their limit), `series` and `parameters` (true value, estimate, standard error, interval, error, relative error and coverage for each replicate and quantity and time step, or parameter), `by_year`, `series_summary` and `parameter_summary` (median relative error, 10th and 90th percentiles, median absolute relative error and coverage over the refits that pass the convergence diagnostics), `screen` (the share that pass), `failures`, `settings`, `simulation` (the metadata of `simulate_fit()`) and `fits`. `print()` and `summary()` show the summaries; `plot_self_test()` draws the relative errors.

"conditional" 时每个重复的真值都是原拟合的种群；"resample" 时每个重复有自己的种群，由模型从新抽取的偏差算出，检验也包括估计的过程方差。除 `recruitment_rho` 可另行指定模拟所用的补充量相关系数外，固定效应参数的真值均为原拟合的估计值。"conditional" 时偏差是拟合值，其算术平均不一定为零；但在估计值处，AR(1) 过程的均值参数（mean_log_F、mean_log_R）接近拟合过程的加权平均，其中第一个和最后一个时间步的权重较大，重新拟合若找回了这个过程，也就找回了这个加权平均。F 和补充量的水平由时间序列衡量，其真值是实现的过程。可能与偏差相互替代的参数（如 init_Z 与各年龄组初始资源尾数的偏差）也更适合用时间序列判断。两种情形下固定参数、自然死亡系数、调查可捕系数、生长和成熟比例都保持不变。每次重新拟合使用原拟合的模型、结构、map、固定值和固定输入，并对每个估计参数使用原拟合的优化器上下界（`fit$par_low_up`），包括原拟合由 M 或数据导出的上下界，例如 M 较大时 log_init_Z 的上界；`start` 的两种取值使用相同的上下界。"original" 时停在局部最优的重新拟合算作估计值的误差，与实际数据的情形一样；"estimates" 更快，但可能掩盖局部最优和数据不能确定的参数。偏差用相对误差 (estimate - truth) / |truth| 的中位数衡量，不同于 `summarize_simulations()` 的 bias 列，后者是估计值减真值的均值，单位与该量相同。无论真值正负，相对误差为正都表示高估；真值为零时没有定义，真值接近零（如 t0 或接近零的相关系数）时很大，此时看 `error`。覆盖率对有标准误的时间序列（SSB、补充量、总生物量和总丰度，不含 F 的汇总）和估计的参数计算，参数的区间取自 `extract_parameters()`。

With "conditional", the true values of every replicate are those of the population of the original fit; with "resample", each replicate has its own population, computed by the model from the new deviations, and the test also covers the estimated process variances. The true values of the fixed-effect parameters are the estimates of the original fit, unless `recruitment_rho` specifies the recruitment correlation of the simulation. In the conditional mode the deviations are the fitted values and their arithmetic mean need not be zero, but at the estimate the mean parameter of an AR(1) process (mean_log_F, mean_log_R) is close to a weighted mean of the fitted process in which the first and last time steps weigh more, and a refit that recovers the process recovers this weighted mean. The level of F and recruitment is measured by the time series, whose true values are the realized process. Parameters that can trade off with the deviations, for example init_Z with the initial log-number-at-age deviations, are also better judged by the time series. Fixed parameters, natural mortality, survey catchability, growth and maturity are unchanged in both modes. Each refit uses the model, structure, map, fixed values and fixed inputs of the original fit, and its optimizer bounds (`fit$par_low_up`) for every estimated parameter, also the bounds that the original fit derived from M or the data, such as the upper bound of log_init_Z for a large M; both choices of `start` use the same bounds. With "original", a refit that stops at a local optimum counts as an error of the estimates, as it would with real data; "estimates" is faster but can hide local optima and parameters that the data do not determine. Bias is measured by the median of the relative error, (estimate - truth) / |truth|, which differs from the column bias of `summarize_simulations()`, the mean of estimate minus true value in the units of the quantity. A positive relative error is an overestimate for any sign of the true value; it is undefined for a true value of zero and large for one near zero (t0, or a correlation near zero), where `error` is the measure to read. Coverage is computed for series with standard errors (SSB, recruitment, total biomass and abundance, not the summary of F) and for the estimated parameters, with the interval of `extract_parameters()`.

估计值能恢复真值时，这种检验说明，在模型假设成立时，模型能从与此类似的数据估计其参数（Deroba 等 2015）。它不能说明自然死亡系数、调查可捕系数或生长形式设错带来的偏差；检验这些需要用假设不同的操作模型做模拟（`sim_model()`）。工作进程的个数不改变结果。

`self_test()` 只接受单个拟合。不是单个拟合的结果（例如 `retro_model()` 或 `hindcast_model()` 的结果）会报错，并指出它是什么结果；失败的拟合也会报错，并给出其错误信息。

检验平均对数补充量的区间覆盖率时，设置 `process = "resample"`，让每次模拟重新抽取补充量偏差。用相同的种子和模拟次数比较 `mean_log_R_ci = "wald"` 和 `mean_log_R_ci = "t"`。查看 `parameter_summary` 中的 `mean_log_R` 行，同时核对 `screen` 中通过收敛诊断的拟合次数。未通过收敛诊断的拟合不提供 t 区间，也不计入覆盖率。

使用此近似方法时，拟合必须通过收敛诊断，同时估计 `mean_log_R` 和补充量过程标准差，固定补充量的 AR(1) 相关系数（`logit_log_R`），并让每个时间步有单独的补充量偏差。每个时间步至少要有一个正的调查观测值。只有独立资料支持该相关系数的取值时才将其固定。

在 `process = "resample"` 下，可用 `recruitment_rho` 指定模拟调查时补充量 AR(1) 过程在自然尺度上的相关系数。原拟合必须估计 `logit_log_R`。该值写入 `truth`，后续拟合的 map、初值和 F 的相关系数保持原样。此时需使用 `start = "original"`。

A self-test in which the estimates recover the true values shows that the model can estimate its parameters from data like these when its assumptions hold (Deroba et al. 2015). It says nothing about the bias from a wrong natural mortality rate, survey catchability or growth form; testing those needs simulations from an operating model with different assumptions (`sim_model()`). The number of workers does not change the results.

`self_test()` takes one fit. A result that is not one fit, such as that of `retro_model()` or `hindcast_model()`, stops with a message that names it, and a failed fit stops with its error message.

To check coverage of mean log recruitment, set `process = "resample"` so each simulation draws new recruitment deviations. Compare `mean_log_R_ci = "wald"` and `mean_log_R_ci = "t"` with the same seed and number of simulations. Read the `mean_log_R` row in `parameter_summary` alongside the number of refits that passed the convergence diagnostics in `screen`. Refits that did not pass have no t interval and do not enter the coverage calculation.

Use this approximation only when the fit passes the convergence diagnostics, estimates both `mean_log_R` and the recruitment process standard deviation, fixes the recruitment AR(1) coefficient (`logit_log_R`) and allows a separate recruitment deviation at each time step. Each step needs at least one positive survey observation. Fix the correlation only when independent information supports the value.

With `process = "resample"`, set `recruitment_rho` to a plausible natural-scale recruitment AR(1) correlation for simulating surveys. The original fit must estimate `logit_log_R`. This value is stored in `truth`. The map, the starting values of subsequent fits and the correlations of F stay unchanged. Use `start = "original"` with this option.

**示例 / Example:**

```r
st <- self_test(a, nsim = 5, seed = 1)
st
head(st$by_year)
summary(st)$parameter_summary
```

![示例图 / Example figure: `plot_self_test(self_test(a, nsim = 5, seed = 20261101))`](figures/workflows/self-test.png)


<a id="hindcast_model"></a>
## `hindcast_model`

用较早的时间步拟合并评价对留出时间步调查丰度指数的预测 / Fit earlier time steps and score the survey-index predictions for the time steps left out

```r
hindcast_model (x, model = c("acl", "alscl"), horizon = 1, nfolds = 3, min_train = 3, ncores = 1, 
    nstarts = NULL, silent = TRUE, save_fits = FALSE, ...)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `x` | `必填 / required` | 拟合所用的输入列表，即 `run_acl()` 或 `run_alscl()` 接受的输入列表。 | The input list of the fit, as accepted by `run_acl()` or `run_alscl()`. |
| `model` | `c("acl", "alscl")` | 拟合的模型，"acl"（默认）或 "alscl"。不区分大小写。 | Model to fit, "acl" (default) or "alscl". Letter case does not matter. |
| `horizon` | `1` | 从每个预测起点向前预测的模型时间步数，正整数；季度输入时一个时间步为一个季度。 | Positive integer; number of model time steps predicted from each forecast origin. A time step is a quarter for quarterly inputs. |
| `nfolds` | `3` | 预测起点的个数，取最后几个合格的起点。每个起点是该折训练数据的最后一个时间步，之前须有至少 min_train 个训练时间步，之后须有 horizon 个时间步；可用起点不足时报错。 | Number of forecast origins, the last eligible ones. Each origin is the last training time step of its fold and must leave min_train training time steps before it and horizon time steps after it; asking for more origins than are available is an error. |
| `min_train` | `3` | 最少的训练时间步数，至少为 2。 | Minimum number of training time steps, at least two. |
| `ncores` | `1` | 并行拟合各折的 socket 工作进程的最大数目；每折内部用一个工作进程。 | Maximum number of socket workers that fit the folds in parallel; each fold uses one worker. |
| `nstarts` | `NULL` | 每折所用初值的组数，在折内依次从各组初值出发优化；NULL 使用输入列表中明确给出的设置，没有时为 1。 | Number of sets of starting values per fold, from which the optimization runs one after another within the fold. NULL uses the setting given in the input list, otherwise one. |
| `silent` | `TRUE` | 不显示拟合进度信息；各折的警告仍记录在 diagnostics 中。与 `run_acl()` 相同，C++ 编译器的输出不会被屏蔽，它在编译模型时出现。 | Suppress the progress messages of the fits; the warnings of each fold are still recorded in diagnostics. As in `run_acl()`, the output of the C++ compiler is not suppressed; it appears when a model is compiled. |
| `save_fits` | `FALSE` | TRUE 在结果中保留各折的训练拟合（不含 TMB 对象）；recipes、训练设置和 start_diagnostics（从每组初值出发的优化结果）总会保留。 | TRUE keeps the training fit of each fold in the result, without the TMB object; recipes, training settings and start_diagnostics (the result of the optimization from every set of starting values) are kept either way. |
| `...` | 可选 / optional | 覆盖输入列表设置的 `run_acl()` 或 `run_alscl()` 具名参数；列表参数整体替换输入列表中对应的列表。 | Named arguments of `run_acl()` or `run_alscl()` that override those of the input list; a list argument replaces the whole corresponding list. |

**返回 / Returns:** predictions 每行对应一个体长组、时间步和折，列出观测值、模型预测和朴素预测（均为对数尺度）、误差、标度分母以及该单元格是否参与评分。scores 按预测步长给出配对的对数均方根误差（RMSE）和平均绝对误差（MAE）、对数平均绝对标度误差（MASE）及计数。diagnostics、recipes、settings、start_diagnostics 和 process_paths 记录各折的状态、失败、警告和复现所需的设置；`save_fits = TRUE` 时 fits 保存各折的训练拟合。结果还包含 model（`"acl"` 或 `"alscl"`）、horizon、time_step（每个时间步的年数）、workers（实际使用的工作进程数）、elapsed（拟合和预测所用的秒数）和 assumptions（预测和评分所依据的假设）。

predictions has one row per length bin, time step and fold, with the observed values, the model and naive predictions on the log scale, the errors, the scaling denominators and whether the cell is scored. scores gives, by horizon, the paired log root mean square error (RMSE) and mean absolute error (MAE), the log mean absolute scaled error (MASE) and the counts. diagnostics, recipes, settings, start_diagnostics and process_paths record the status, failures, warnings and the settings needed to reproduce each fold; with `save_fits = TRUE`, fits holds the training fits. The result also holds model (`"acl"` or `"alscl"`), horizon, time_step (years per time step), workers (the number of workers used), elapsed (the elapsed seconds of the fits and predictions) and assumptions (the assumptions of the predictions and the scores).

后向预报（hindcasting）的各折使用最后几个合格的预测起点。每个起点是该折训练数据的最后一个时间步，之前至少有 min_train 个训练时间步，之后有完整的 horizon。每折只拟合截短后的数据，初值不取自对完整序列的拟合。未来的对数补充量偏差和对数 F 偏差沿拟合的 AR(1) 过程的条件均值延伸，由此推演的种群给出调查丰度指数的代入式预测；它不是边缘预测均值，也不给出预测区间。推演沿用训练数据最后一个时间步的体重和成熟比例，以及拟合时指定的调查可捕系数。按年龄和时间步给出的自然死亡系数须覆盖完整的时间网格；每次训练拟合使用预测起点及之前的各列，预测使用留出时间步的各列。按体长和时间步给出的调查可捕系数同样处理。固定或共享随时间变化的随机效应的 map 会被拒绝。拟合失败或未通过收敛诊断（梯度、Hessian 和协方差矩阵、边界，以及是否有参数实际上已到极限）的折保留在结果中，但不评分。留出的时间步没有正的调查观测的折（例如最后一个时间步没有调查数据时）保留在 diagnostics 中，prediction_ok 照常给出，但这样的折对评分没有贡献；警告列出这些折的预测起点。

评分只用同时有模型预测和朴素预测的留出正观测。朴素（持续）预测把每个体长组最后一个正的训练观测值保持不变。对数 MASE 用同一体长组训练期内相邻时间步对数值的平均绝对变化作分母，只使用前后两个观测均为正值的配对，不跨越缺失的时间步。分母为零或无定义时，标度评分保持缺失。ncores 并行运行各折；每折内依次从各组初值出发优化，再计算标准误。初值和模型假设应在不参考留出数据的前提下确定。

The folds of the hindcast use the last eligible forecast origins. Each origin is the last time step of its training data and leaves at least min_train training time steps and the full horizon. Each fold fits only the truncated data, and no fit to the full series supplies its starting values. Future log recruitment and log F deviations follow the conditional mean of their fitted AR(1) process, and the population projected from them gives plug-in predictions of the survey index; these are not marginal predictive means, and no predictive intervals are given. The projection keeps the weights and maturity of the last training time step and the survey catchability specified for the fit. A natural mortality rate by age and time step is supplied for the complete time grid. Each training fit uses the columns up to its forecast origin, and the prediction uses the columns of the held-out time steps. Survey catchability by length and time step is treated the same way. A map that fixes or ties the time-varying random effects is rejected. Folds whose fit fails or does not pass the convergence diagnostics (gradient, Hessian and covariance matrix, bounds and parameters at their limit) stay in the results but are not scored. A fold whose held-out time steps have no positive survey observation, for example when the last time step has no survey data, is kept in diagnostics, with prediction_ok as for any other fold, but adds nothing to the scores; a warning names the forecast origins of such folds.

Scores use the held-out positive observations that have both a model and a naive prediction. The naive (persistence) forecast holds the last positive training observation of each length bin constant. Log MASE divides each absolute log error by the mean absolute log change between adjacent training time steps of the same length bin, using only pairs of consecutive positive observations, so gaps are not closed up. A zero or undefined denominator leaves the scaled score missing. ncores runs folds in parallel; within a fold, the optimization runs from one set of starting values after another before the standard errors are computed. Choose starting values and assumptions without looking at the held-out data.

**示例 / Example:**

```r
validation <- hindcast_model(YTF_example, model = "acl", horizon = 1,
  nfolds = 2, min_train = 8, nstarts = 1, ncores = 1)
validation$diagnostics
validation$scores
head(validation$predictions)
```

![示例图 / Example figure: `hindcast_model(YTF_example, model = "acl", horizon = 1, nfolds = 3)`](figures/workflows/hindcast-predictions.png)

<a id="lorenzen_M"></a>
## `lorenzen_M()`

按体长的幂函数计算自然死亡系数 / Calculate the natural mortality rate as a power function of length

```r
lorenzen_M (length, M_ref, L_ref, exponent = -1)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `length` | `必填 / required` | 需要计算 M 的体长，必须为正，通常是模型各体长组的中点，单位与 L_ref 相同。 | Positive lengths at which M is wanted, usually the midpoints of the length bins of the model, in the unit of L_ref. |
| `M_ref` | `必填 / required` | 参考体长 L_ref 处的自然死亡系数。用于模型时，它是每个模型时间步的死亡系数（季度时间步时为年死亡系数除以 4）。 | Natural mortality rate at the reference length L_ref. For use in a model it is a rate per model time step (for quarterly time steps, the annual rate divided by 4). |
| `L_ref` | `必填 / required` | M 等于 M_ref 时的参考体长，必须为正。 | Positive reference length at which M equals M_ref. |
| `exponent` | `-1` | 体长的幂指数。默认值 -1 假设同一种群内 M 与体长成反比。 | Exponent of length. The default -1 assumes that M is inversely proportional to length within a population. |

**返回 / Returns:** 数值向量，`length` 的每个元素对应一个自然死亡系数，单位与 `M_ref` 相同。

A numeric vector with one natural mortality rate per element of `length`, in the unit of `M_ref`.

在各体长组中点按 `M_ref * (length / L_ref)^exponent` 计算自然死亡系数，把所得向量作为 `M` 传给 `run_alscl()`。ACL 可以使用常数或按年龄给出的矩阵，不能使用按体长给出的向量。

`M_ref` 是体长为 `L_ref` 时的自然死亡系数。如果外部估计代表成鱼，可用独立样本中成熟个体的平均体长作为参考体长。仅凭最大年龄估计的 M 无法确定参考体长。若使用本次拟合估计的渐近体长，预先给定的 M 就会依赖这次拟合。

默认指数为 -1，此时 M 与体长成反比。Lorenzen 等（2022，表 2）用合并数据估得各种群共用的种群内幂指数为 -0.97。拟合前请检查最小几个体长组的 M。这些体长组的 M 可能很高，体长不足渐近体长约 20% 的早期幼鱼也可能偏离反比关系（Lorenzen 2022，图 8）。

指数固定时，`M_ref * L_ref^(-exponent)` 决定曲线的整体水平。做敏感性分析时，每次改变其中一个输入即可。仅凭调查丰度指数，很难区分总死亡系数中的捕捞死亡系数和自然死亡系数。请比较不同合理假设下的结果，并用独立资料说明选取 M 的依据。

Calculate `M_ref * (length / L_ref)^exponent` at each length-bin midpoint. Pass the resulting vector as `M` to `run_alscl()`. ACL accepts a constant rate or a matrix by age, but cannot use a vector by length.

Choose `M_ref` for fish of length `L_ref`. If an external estimate represents adults, use an independently measured adult length, such as the mean length of mature fish. A maximum-age estimate alone does not specify a reference length. Using the asymptotic length from the same fit would make the assumed M depend on that fit.

The default exponent of -1 makes M inversely proportional to length. Lorenzen et al. (2022, Table 2) estimated a common within-population exponent of -0.97 in their combined data. Check the smallest bins before fitting. M can be large there, and young juveniles below about 20 percent of asymptotic length may depart from the inverse relationship (Lorenzen 2022, Fig. 8).

For a fixed exponent, `M_ref * L_ref^(-exponent)` sets the scale of the curve. Vary one of these two inputs at a time. The survey index alone gives limited information on how total mortality divides between fishing and natural mortality. Compare the results under plausible alternatives and justify the choice of M with independent data.

文献 / References: Lorenzen, K. (2022). Size- and age-dependent natural mortality in fish populations: Biology, models, implications, and a generalized length-inverse mortality paradigm. Fisheries Research, 255, 106454. [doi:10.1016/j.fishres.2022.106454](https://doi.org/10.1016/j.fishres.2022.106454). Lorenzen, K., Camp, E. V., and Garlock, T. M. (2022). Natural mortality and body size in fish populations. Fisheries Research, 252, 106327. [doi:10.1016/j.fishres.2022.106327](https://doi.org/10.1016/j.fishres.2022.106327).

**示例 / Example:**

```r
# 示例数据的体长组中点（cm）；成鱼 M 为每年 0.2，参考体长 40 cm / Length-bin midpoints of the example data (cm); an adult M of 0.2 per year at a reference length of 40 cm
mid <- seq(6, 50, 2)
M_length <- lorenzen_M(mid, M_ref = 0.2, L_ref = 40)
round(M_length, 3)
# 随体长下降更快 / A steeper decline with length
round(lorenzen_M(mid, M_ref = 0.2, L_ref = 40, exponent = -1.5), 3)
```

<a id="survey_catchability"></a>
## `survey_catchability()`

计算 logistic 或钟形（dome-shaped）曲线的各体长组调查可捕系数 / Calculate survey catchability at length for logistic and dome-shaped curves

```r
survey_catchability (length, shape = c("logistic", "dome"), L50, L95, L50_desc = NULL, L95_desc = NULL,
    minimum = 0)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `length` | `必填 / required` | 需要计算调查可捕系数的体长，通常是模型各体长组的中点，单位与 L50 相同。 | Lengths at which survey catchability is wanted, usually the midpoints of the length bins of the model, in the unit of L50. |
| `shape` | `c("logistic", "dome")` | "logistic" 的可捕系数随体长上升到 1；"dome" 的可捕系数随体长上升到 1，对更大的个体再下降。不区分大小写。 | With "logistic" catchability increases with length to 1; with "dome" it increases with length, reaches 1 and decreases for larger fish. Letter case does not matter. |
| `L50` | `必填 / required` | 上升的 logistic 曲线取 0.5 时的体长，须小于 L95；含义与 `run_alscl()` 的 sel_L50 相同。 | Lengths at which the ascending logistic curve is 0.5 and 0.95, with L50 below L95. They have the meaning of sel_L50 and sel_L95 in `run_alscl()`. |
| `L95` | `必填 / required` | 上升的 logistic 曲线取 0.95 时的体长；含义与 `run_alscl()` 的 sel_L95 相同。 | Lengths at which the ascending logistic curve is 0.5 and 0.95, with L50 below L95. They have the meaning of sel_L50 and sel_L95 in `run_alscl()`. |
| `L50_desc` | `NULL` | 仅用于钟形。下降的 logistic 曲线在计入 `minimum` 前取 0.5 的体长，须大于 `L95_desc` 和 `L50`。 | For a dome, the length where the descending logistic curve equals 0.5 before adjustment for `minimum`. Must exceed both `L95_desc` and `L50`. |
| `L95_desc` | `NULL` | 仅用于钟形。下降的 logistic 曲线在计入 `minimum` 前取 0.95 的体长，须小于 `L50_desc`。 | For a dome, the length where the descending logistic curve equals 0.95 before adjustment for `minimum`. Must be below `L50_desc`. |
| `minimum` | `0` | 仅用于钟形。缩放峰值前下降因子的下渐近值，取值大于或等于 0 且小于 1。 | Lower asymptote of the descending factor before peak scaling. For a dome, use a value from 0 up to but excluding 1. |

**返回 / Returns:** 数值向量，`length` 的每个元素对应一个调查可捕系数。"logistic" 给出的值与 `run_alscl()` 中 `sel_L50 = L50`、`sel_L95 = L95` 给出的值相同。"dome" 是上升曲线与下降曲线的乘积除以该乘积在所有体长上的最大值（大体长处的极限更高时，除以该极限），所以曲线的最大值为 1；`length` 中没有元素落在峰值处时，返回的最大值小于 1。

A numeric vector with one survey catchability per element of `length`. For "logistic" it holds the values that `sel_L50 = L50` and `sel_L95 = L95` give in `run_alscl()`. For "dome" it is the product of the ascending and the descending curve, divided by the maximum of that product over all lengths (or by its limit for large lengths, when that is higher), so the curve has a maximum of 1. The largest returned value is below 1 when no element of `length` lies at the peak.

把曲线作为 `survey_q` 传给 `run_acl()` 或 `run_alscl()`。两个模型都用给定的可捕系数把各体长组的尾数换算为调查丰度指数的期望值，拟合时不估计这条曲线。

对钟形曲线，记下降的 logistic 曲线为 `D`，则下降因子为 `minimum + (1 - minimum) * D`。设 `minimum = 0.2` 时，下降因子在 `L95_desc` 处为 0.96，在 `L50_desc` 处为 0.60。函数将下降因子与上升曲线相乘，再把乘积的峰值缩放到 1。因此，这两个体长处返回的可捕系数可以与 0.96 和 0.60 不同。`minimum` 为正时，缩放前的曲线在大体长处趋近 `minimum`，并可能在峰值之后先降到该值以下，再在尾部回升。缩放时会比较每个局部最大值和这个极限。极限更高时，曲线在有限体长处没有峰值，只在大体长处趋近 1。

调查中大鱼少，可能是存活下来的大鱼少，也可能是网具捕获大鱼的效率低。仅凭相对调查指数可能难以区分这两种影响（Cook 2013）。Thompson（1994）在一个特定的年龄结构模型中证明，自然死亡系数与一个选择性参数无法同时唯一确定。

请参考相应网具、物种和调查季节的独立资料，例如 Fraser 等（2007）对北海调查拖网的研究。比较几条有依据的曲线，报告死亡系数和生物量估计如何随之变化。

`survey_q` 的每个值都必须为正。如果曲线下降部分的尾部因数值精度而变为零，请先核对体长。有网具资料支持时，可将 `minimum` 设为较小的正值。若中途更换调查网具，按网具分别计算向量，再合并为每个时间步一列的矩阵。

Pass the curve as `survey_q` to `run_acl()` or `run_alscl()`. Both models use the supplied catchability to convert numbers at length to an expected survey index. Neither model estimates this curve.

For a dome-shaped curve, let `D` be the descending logistic curve. The descending factor is `minimum + (1 - minimum) * D`. With `minimum = 0.2`, this factor is 0.96 at `L95_desc` and 0.60 at `L50_desc`. The function then multiplies it by the ascending curve and scales the product to a peak of 1. The returned catchability at those lengths can therefore differ from 0.96 and 0.60. With a positive `minimum`, the curve approaches `minimum` before scaling for large lengths, and it can fall below that value after its peak and rise again in the tail. The scaling compares every local maximum with this limit. When the limit is higher, the curve has no peak at a finite length and approaches 1 only for large lengths.

A survey may record few large fish because fewer survived or because the gear catches them less efficiently. A relative survey index alone may not distinguish these effects (Cook 2013). Thompson (1994) showed that natural mortality and a selectivity parameter could not be estimated jointly in a particular age-based model.

Use independent evidence for the gear, species and season, such as the North Sea trawl study by Fraser et al. (2007). Compare plausible curves and report how they affect estimates of mortality and biomass.

All values of `survey_q` must be positive. If the descending tail rounds to zero, check the lengths and consider a small positive `minimum` if supported by gear data. If the survey gear changes, compute a vector for each gear and combine the vectors into a matrix with one column per time step.

文献 / References: Cook, R. M. (2013). A fish stock assessment model using survey data when estimates of catch are unreliable. Fisheries Research, 143, 1-11. [doi:10.1016/j.fishres.2013.01.003](https://doi.org/10.1016/j.fishres.2013.01.003). Fraser, H. M., Greenstreet, S. P. R., and Piet, G. J. (2007). Taking account of catchability in groundfish survey trawls: implications for estimating demersal fish biomass. ICES Journal of Marine Science, 64, 1800-1819. [doi:10.1093/icesjms/fsm145](https://doi.org/10.1093/icesjms/fsm145). Thompson, G. G. (1994). Confounding of gear selectivity and the natural mortality rate in cases where the former is a nonmonotone function of age. Canadian Journal of Fisheries and Aquatic Sciences, 51, 2654-2664. [doi:10.1139/f94-265](https://doi.org/10.1139/f94-265).

**示例 / Example:**

```r
mid <- seq(6, 50, 2)
# 示例设置的 logistic 曲线（sel_L50 = 15，sel_L95 = 20） / The logistic curve of the example settings (sel_L50 = 15, sel_L95 = 20)
logistic <- survey_catchability(mid, "logistic", L50 = 15, L95 = 20)
round(logistic, 3)
# 乘以上升曲线并缩放前，下降因子在 34 cm 和 42 cm 处分别为 0.96 和 0.60。 / Before multiplication and scaling, the descending factor is 0.96 at 34 cm and 0.60 at 42 cm.
dome <- survey_catchability(mid, "dome", L50 = 15, L95 = 20,
                            L50_desc = 42, L95_desc = 34, minimum = 0.2)
round(dome, 3)
# 按时间步的调查可捕系数：示例数据前 15 年用 logistic 曲线，后 5 年用钟形曲线 / Survey catchability by time step: the logistic curve in the first 15 years and the dome in the last 5 years of the example data
by_time <- cbind(matrix(logistic, length(mid), 15), matrix(dome, length(mid), 5))
dim(by_time)
```

<a id="length_at_age"></a>
## `length_at_age()`

计算拟合的各年龄组平均体长及其标准差 / Calculate mean length at age and its standard deviation from a fit

```r
length_at_age (fit, basis = c("survey", "population"))
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`. |
| `basis` | `c("survey", "population")` | "survey"（各体长组的尾数乘以各体长组的调查可捕系数）和 "population"（种群中的各体长组尾数）中的一个或两个。默认两者都返回。不区分大小写。 | One or both of "survey" (numbers at length multiplied by survey catchability at length) and "population" (numbers at length in the population). The default returns both. Letter case does not matter. |

**返回 / Returns:** 数据框，每种口径、每个时间步、每个年龄组一行，列为 basis、year（时间步，与 `fit$year` 相同）、age（年龄组，与 `fit$age` 相同；最老的年龄组是附加年龄组，即 plus group）、mean_length 和 sd_length（单位与体长组的体长单位相同），以及 numerical_ok（该拟合的收敛诊断结论，依据梯度、Hessian 和协方差矩阵、边界以及是否有参数实际上已到极限，与 summary() 报告的相同）。

A data frame with one row per basis, time step and age class and the columns basis, year (the time step, as in `fit$year`), age (the age class, as in `fit$age`; the oldest age class is a plus group), mean_length and sd_length (in the length unit of the length bins) and numerical_ok (the verdict of the convergence diagnostics of the fit, which cover the gradient, the Hessian and covariance matrix, the bounds and parameters at their limit; summary() reports the same verdict).

对 ALSCL 拟合，这些量由估计的各时间步按体长和年龄划分的尾数（`fit$report$NLA`）算出。对 ACL 拟合，由年龄-体长转换矩阵（`fit$report$pla`，给定年龄时各体长组的概率）算出；ACL 在每个时间步使用同一个矩阵，所以 `basis = "population"` 的值不随时间变化；`basis = "survey"` 的值只在 survey_q 是按体长和时间步的矩阵时随时间变化。每个体长组以组中点代表，包括没有下限的第一个体长组和没有上限的最后一个体长组。标准差是各组中点按尾数加权的标准差，不含组内体长的离散。某个年龄组有很大一部分落在第一个或最后一个体长组时，平均体长被拉向该组的中点，标准差偏小。`basis = "survey"` 时，先把各体长组的尾数乘以各体长组的调查可捕系数，再计算均值和标准差。在某个年龄组的体长范围内可捕系数随体长上升时，调查渔获中该年龄的小个体偏少，各年龄组的平均体长大于种群中的值。与同一调查所捕个体的年龄鉴定资料比较时，用这种口径。生长应通过各年龄平均体长比较，而不是通过生长参数。在 ACL 中，Linf、k 和 t0 是各年龄平均体长的 von Bertalanffy 曲线参数。在 ALSCL 中不是。Linf 和 k 决定一个时间步内平均生长增量随体长的变化，Linf、k 和 t0 决定补充时的平均体长（在原始结构中还决定第一个时间步各年龄组的平均体长，见 `run_alscl()` 的 `structure`）。补充之后，一个世代的体长由生长增量和各体长组的死亡系数决定。由生长增量估计的生长参数与由年龄-体长资料估计的生长参数含义不同，不能直接比较（Francis 1988）。因此，ALSCL 拟合的 Linf、k 和 t0 不应与 ACL 拟合的参数或用年龄鉴定资料拟合的 von Bertalanffy 曲线参数相比较。

For an ALSCL fit the quantities are calculated from the estimated numbers at length and age in each time step (`fit$report$NLA`). For an ACL fit they are calculated from the age-length transition matrix (`fit$report$pla`, the probability of each length bin given age). ACL uses the same matrix in every time step, so its values with `basis = "population"` do not change with time; with `basis = "survey"` they change with time only when survey_q is a matrix by length and time step. Each length bin is represented by its midpoint, including the first bin, which has no lower bound, and the last bin, which has no upper bound. The standard deviation is that of the bin midpoints weighted by numbers and does not include the spread of lengths within a bin. Where a large share of an age class lies in the first or the last length bin, the mean is drawn toward the midpoint of that bin and the standard deviation is too small. With `basis = "survey"`, the numbers in each length bin are multiplied by the survey catchability at length before the mean and standard deviation are calculated. Where catchability increases with length over the lengths of an age class, the small fish of that age class are under-represented in the survey catch, and mean length at age is larger than in the population. Use this basis to compare the fit with mean length at age from age readings of fish caught in the same survey. Compare growth through mean length at age, not through the growth parameters. In ACL, Linf, k and t0 are the parameters of a von Bertalanffy curve of mean length at age. In ALSCL they are not. Linf and k set the mean growth increment in one time step as a function of length, and Linf, k and t0 set mean size at recruitment (and, in the original structure, mean length at age in the first time step; see `structure` in `run_alscl()`). After recruitment, the lengths of a cohort follow from the growth increments and from mortality at length. Growth parameters estimated from growth increments and from age-length data have different meanings and are not directly comparable (Francis 1988). Linf, k and t0 of an ALSCL fit should therefore not be compared with those of an ACL fit or of a von Bertalanffy curve fitted to age readings.

文献 / Reference: Francis, R. I. C. C. (1988). Are growth parameters estimated from tagging and age-length data comparable? Canadian Journal of Fisheries and Aquatic Sciences, 45, 936-942. [doi:10.1139/f88-115](https://doi.org/10.1139/f88-115).

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
growth <- length_at_age(b)
head(growth)
# 最后一个时间步调查所见的各年龄平均体长 / Mean length at age as the survey sees it, in the last time step
subset(growth, basis == "survey" & year == max(year))
```

<a id="ssb_at_age"></a>
## `ssb_at_age()`

按各年龄组的性成熟比例计算产卵生物量 / Calculate spawning stock biomass from maturity at age

```r
ssb_at_age (fit, maturity, weight = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`. |
| `maturity` | `必填 / required` | 各年龄组的性成熟比例，在 0 和 1 之间。数值向量，拟合的每个年龄组一个值，顺序与 `fit$age` 相同（最后一个值用于附加年龄组，即 plus group）；或每个年龄组一行、每个时间步一列的矩阵。 | Proportion mature at age, between 0 and 1. A numeric vector with one value per age class of the fit, in the order of `fit$age` (the last value applies to the plus group), or a matrix with one row per age class and one column per time step. |
| `weight` | `NULL` | NULL（默认）使用模型的各年龄组生物量，它由拟合时给定的各体长组体重得到。否则给出各年龄的平均体重，形式与 `maturity` 相同的向量或矩阵；这时各年龄组的生物量等于各年龄组的尾数乘以这些体重。 | NULL (default) uses the biomass at age of the model, which follows from the weight at length supplied to the fit. Otherwise mean weight at age, as a vector or matrix of the same form as `maturity`; biomass at age is then numbers at age multiplied by these weights. |

**返回 / Returns:** 数据框，每个时间步一行，列为 year（与 `fit$year` 相同）、SSB（按各年龄组的性成熟比例算出）、SSB_model（模型的 SSB，按各体长组的性成熟比例算出）和 numerical_ok（该拟合的收敛诊断（梯度、Hessian 和协方差矩阵、边界，以及是否有参数实际上已到极限）结论）。

A data frame with one row per time step and the columns year (as in `fit$year`), SSB (from maturity at age), SSB_model (the SSB of the model, from maturity at length) and numerical_ok (the verdict of the convergence diagnostics of the fit (gradient, Hessian and covariance matrix, bounds and parameters at their limit)).

函数把各年龄组的生物量乘以各年龄组的性成熟比例后求和，得到各时间步的产卵生物量（SSB）。ACL 和 ALSCL 按各体长组的性成熟比例计算 SSB；这个函数给出与各年龄组的性成熟比例相对应的 SSB，例如同一种群的年龄结构资源评估所用的成熟比例。ALSCL 拟合的各年龄组生物量是 `fit$report$BA`。ACL 拟合不报告各年龄组的生物量，它等于各年龄组的尾数乘以各年龄平均体重，其中各年龄平均体重是拟合时给定的各体长组体重按年龄-体长转换矩阵求得的平均值。模型的 SSB（`fit$report$SSB`）是各体长组的生物量乘以拟合时给定的各体长组性成熟比例之和。当各年龄组的性成熟比例等于各年龄组、各时间步内各体长组的性成熟比例按各体长组的生物量加权的平均值时（对 ALSCL 为 `fit$report$SBA / fit$report$BA`），两条序列相等。有三种情况使它们不同。第一，各年龄组的性成熟比例的来源不同于拟合时给定的各体长组性成熟比例，例如来自年龄结构资源评估。第二，各年龄组的性成熟比例不随时间变化，而模型中各年龄的体长，以及由各体长组的性成熟比例得出的各年龄组性成熟比例，会随时间变化，或与实际种群不同。第三，同一年龄组的所有个体使用一个比例，而各体长组的性成熟比例对该年龄组中较大的个体更高，这些个体也更重。当各年龄组的性成熟比例等于各体长组的性成熟比例按尾数加权的平均值，且体重和成熟比例都随体长增大时，按各年龄组的性成熟比例算出的 SSB 较低。两条序列都以模型生物量为单位，其水平取决于所假定的调查可捕系数。与外部序列比较时，比较趋势，不比较水平。

Spawning stock biomass (SSB) by time step is calculated as the sum over age classes of biomass at age multiplied by the proportion mature at age. ACL and ALSCL calculate SSB from the proportion mature at length. This function gives the SSB that corresponds to a maturity ogive by age, such as the one used in an age-based assessment of the same stock. Biomass at age of an ALSCL fit is `fit$report$BA`. An ACL fit does not report biomass at age. It is calculated as numbers at age multiplied by mean weight at age, where mean weight at age is the weight at length supplied to the fit averaged over the age-length transition matrix. The SSB of the model (`fit$report$SSB`) is the sum over length bins of biomass at length multiplied by the proportion mature at length supplied to the fit. The two series are equal when maturity at age is the mean of maturity at length within each age class and time step, weighted by biomass at length (for ALSCL, `fit$report$SBA / fit$report$BA`). They differ in three cases. First, the maturity ogive by age comes from a source other than the maturity at length supplied to the fit, for example from an age-based assessment. Second, maturity at age is constant over time, whereas the lengths at age in the model, and with them the proportion mature at age implied by maturity at length, change over time or differ from those of the stock. Third, one proportion is applied to all fish of an age class, whereas maturity at length is higher for the large fish of the age class, which are also the heavy ones. With maturity at age equal to the mean of maturity at length weighted by numbers, and weight and maturity both increasing with length, the SSB from maturity at age is the lower of the two. Both series are in the unit of model biomass, whose level depends on the assumed survey catchability. Compare the trend with an external series, not the level.

**示例 / Example:**

```r
# 假定的各年龄组性成熟比例：第四个年龄组有一半个体成熟，第五个年龄组起全部成熟 / An assumed maturity ogive by age: half of the fish mature at the fourth age class, all fish from the fifth
ogive <- pmin(1, pmax(0, (seq_along(a$age) - 3) / 2))
ssb <- ssb_at_age(a, maturity = ogive)
head(ssb)
cor(log(ssb$SSB), log(ssb$SSB_model))
```

<a id="relative_catch"></a>
## `relative_catch()`

计算各时间步渔获量与其平均值之比 / Calculate catch divided by its mean for each time step

```r
relative_catch (fit, years = NULL)
```

| 参数 / Argument | 默认值 / Default | 中文说明 | English |
|---|---|---|---|
| `fit` | `必填 / required` | ACL 或 ALSCL 的拟合结果，也可以是用 `save_assessment()` 保存、再用 `read_assessment()` 读取的拟合结果。 | An ACL or ALSCL fit, or a fit saved with `save_assessment()` and read with `read_assessment()`. |
| `years` | `NULL` | 计算均值所用的时间步，取 `fit$year` 中的值。NULL（默认）使用全部时间步。请给出有上报渔获量的时间步，并把上报渔获量除以它在同样时间步上的均值，使两条序列处于同一尺度。数值与拟合某个时间步之差不超过一个时间步的百分之一时视为该时间步，所以写成三位小数的月份时间（2000.083）也能对上。 | Time steps over which the mean is calculated, as values of `fit$year`. NULL (default) uses all time steps. Give the time steps with reported catch, and divide the reported catch by its mean over the same time steps, to place both series on the same scale. A value matches a time step of the fit to within one hundredth of a time step, so monthly times written with three decimals (2000.083) match. |

**返回 / Returns:** 数据框，每个时间步一行，列为 year（与 `fit$year` 相同）、catch_number 和 catch_weight（渔获量除以它在 `years` 上的均值，无单位）、extrapolated（渔获量取决于没有更晚调查观测提供信息的 F 的时间步为 TRUE，见下文）和 numerical_ok（该拟合的收敛诊断（梯度、Hessian 和协方差矩阵、边界，以及是否有参数实际上已到极限）结论）。

A data frame with one row per time step and the columns year (as in `fit$year`), catch_number and catch_weight (catch divided by its mean over `years`; no unit), extrapolated (TRUE for time steps whose catch depends on an F that no later survey observation informs, see below) and numerical_ok (the verdict of the convergence diagnostics of the fit (gradient, Hessian and covariance matrix, bounds and parameters at their limit)).

函数返回模型各时间步的渔获尾数和渔获重量，各自除以它在各时间步上的均值，用于把模型渔获量的趋势与上报渔获量比较。ACL 和 ALSCL 只拟合调查丰度指数。这样的拟合不含渔获量或捕捞死亡系数（F）绝对水平的信息。模型渔获量由 Baranov 渔获方程按估计的 F 和丰度算出，两者的水平都取决于所假定的自然死亡系数（M）和调查可捕系数。总死亡系数由各世代在调查中的下降估计，F 等于总死亡系数减去所假定的 M，丰度等于调查指数除以所假定的可捕系数。所以只应把模型渔获量的趋势与上报渔获量比较，函数因此只返回渔获量除以其均值的结果。没有更晚的调查观测为最后一个时间步的 F 提供信息，所以该时间步的渔获量 extrapolated = TRUE。使用默认的 map 时，这个 F 是 F 过程的预测；绑定或固定 F 偏差的 map 如何改变这一点，见 `extract_estimates()`。最后几个时间步没有正的调查观测时，从最后一个有观测的时间步起的渔获量也会被标记。除非 `years` 排除它们，这些时间步也计入均值。ALSCL 报告渔获重量。对 ACL，它等于各年龄组的渔获尾数乘以各年龄平均体重，其中各年龄平均体重是拟合时给定的各体长组体重按年龄-体长转换矩阵求得的平均值。ACL 结果既没有可用的 TMB 对象、也没有保存的输入和设置时，体重不可用，catch_weight 为 NA。

The function returns model catch in numbers and in weight for each time step, each divided by its mean over the time steps, for a comparison of the trend of the model catch with reported catch. ACL and ALSCL are fitted to a survey index alone. Such a fit has no information on the absolute level of catch or of the fishing mortality rate (F). The model catch follows from the Baranov catch equation with the estimated F and abundance, and the level of both depends on the assumed natural mortality rate (M) and the assumed survey catchability. Total mortality is estimated from the decline of cohorts in the survey, F is total mortality minus the assumed M, and abundance is the survey index divided by the assumed catchability. Only the trend of the model catch should be compared with reported catch, and the function therefore returns only catch divided by its mean. No later survey observation informs F in the last time step, so catch in that time step has extrapolated = TRUE. With the default map this F is a prediction of the F process; `extract_estimates()` describes how a map that ties or fixes the F deviations changes this. When the last time steps have no positive survey observation, catch from the last time step with an observation onwards is marked as well. These time steps are included in the mean unless `years` excludes them. ALSCL reports catch in weight. For ACL it is calculated as catch in numbers at age multiplied by mean weight at age, where mean weight at age is the weight at length supplied to the fit averaged over the age-length transition matrix. For an ACL result with neither a TMB object nor stored inputs and settings, the weights are unavailable and catch_weight is NA.

**示例 / Example:**

```r
# 调用示例；变量按上文创建 / Use objects defined above
catch <- relative_catch(a)
head(catch)
# 只对前十个时间步求均值 / Mean taken over the first ten time steps only
head(relative_catch(a, years = a$year[1:10]))
```
