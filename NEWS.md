# ALSCL 2.5.4

### Statistics and comparisons

- `compare_models()` gives no preference when the two fits differ in the maps of the process deviations (`dev_log_R`, `dev_log_F`, `dev_log_N0`), in M, in survey catchability at length (`survey_q`, or `sel_L50` and `sel_L95`) or in `survey_q_age`, or when a fit has no stored recipe. The objective keeps the density of the complete arrays of process deviations whatever the map, and the survey index does not inform M or survey catchability, so AIC cannot choose between such fits. AIC and BIC are still reported, `eligible` is `FALSE`, `issues` names the difference and the printed verdict says so, for example `Delta AIC = 6.83 (no preference: the fits differ in M, which AIC cannot compare; see comparison$issues)`. ACL and ALSCL fitted with their default settings are compared as before.
- `compare_models()$fit_metrics` holds the values at full precision, where 2.5.3 rounded them to four decimals, so that a small statistic such as an MSE of 8.4 × 10⁻⁶ no longer reads 0. Only the printed table is rounded, to four significant digits, and a line under it defines `SD_log_resid`, the sample standard deviation of the log residuals about their mean.
- The numerical checks fail a fit in which `log_cv_len` or `log_cv_grow` is below -9, a coefficient of variation at its limit in practice. `issues`, `limit_parameters` and `advice` name the parameter, and the advice is to fix it with `map`.
- The legend printed by `diagnose_model()` also defines Explained Variance Score and Max Error.

### Plots

- Catch and fishing mortality in the predicted time steps (the last time step, and every time step from the last one with a survey observation on) are drawn differently from the estimates. `plot_catch()`, `plot_fishing_mortality()` and `plot_relative_catch()` draw them with dashed lines and open points, as a dashed line in a panel of one time step, or as light bars with a dashed outline, and `plot_compare_ts()` and `plot_compare_F_ts()` with dotted lines and open points, because the two models already differ by line type. A caption says so, and the data returned with `return_data = TRUE` mark these time steps in the column `extrapolated`. The estimated and the predicted parts are separate layers, so code that reads `p$layers[[1]]` sees only the estimated part.
- Default facet layouts never have more rows than columns unless `facet_ncol` or `facet_nrow` is given. For example, 21 panels take 6 columns and 4 rows, where 2.5.3 took 3 columns and 7 rows, and 33 panels take 6 columns and 6 rows instead of 3 and 11.
- A global `x_breaks` (`acl_theme_set(x_breaks = )`) is used on a time axis when at least one break lies on it, as before, on an age or length axis only when the breaks on the axis span at least half of it, and never on an axis of values such as the SSB axis of `plot_SSB_Rec()`. Year breaks therefore no longer label an SSB axis, and age breaks such as 1, 3, 5 no longer label a length axis from 5 to 49.
- `plot_residuals(resid_cap = )` caps only the points and lines drawn, and the trend lines are fitted to the residuals as they are. With `return_data = TRUE`, `residual` holds the residuals, where 2.5.3 returned the capped values, and the new column `residual_drawn` holds the values drawn. A panel without observations gets the x range of the other panels.
- Age axes label the first and the last fitted age, as time axes label the first and the last year, with a regular step between them and unlabelled ticks at the other fitted ages. This applies to F at age, `plot_VB()`, the growth panel of `plot_compare_growth()`, `plot_natural_mortality()` for M by age and `plot_survey_catchability(type = "age")`. F at age in the gallery is labelled 1, 5, 10 and 15+, where 2.5.3 gave 3, 7, 11 and 15+.
- The heat map of `check_fit()` and the box plots of `plot_compare_residuals()` label the open-ended first and last length bins of interval labels as in `<20` and `>55`, as the other plots do.

### Reading data

- `read_survey_excel()` stops with a message that names the sheet when its header row holds dates, which Excel stores as day numbers. 2.5.3 returned time labels such as "36526".
- `read_survey_csv()` drops empty rows below a table and empty columns to its right, which a spreadsheet program writes when cells next to the table carry formatting, so such files read as the workbook does. An empty row inside a table is still an error.
- The messages of `read_survey_csv()`, `read_survey_excel()` and `prepare_alscl_data()` name the table, the length bin or row and, for a cell, the time step and the value, as in `data.CatL must hold numbers (NA marks a missing value). Not a number in length bin 14, time step 2002: "1,234.5".` The messages about weights and maturity, which `run_acl()`, `run_alscl()` and `check_alscl_data()` share, list up to three such cells. Empty or repeated column names and missing or repeated length labels are named with their column or row. Scripts that match the old messages need the new words.
- The message of `project_model()` for future M of one time step reads "a matrix with 15 rows (one per age class) and one column".

### Help pages and documentation

- The help of `residuals()` and `check_fit()` replaces the range 0.91 to 0.96, which no script reproduced. In 47 refits to data simulated from fits of ACL and ALSCL to `YTF_example`, with the settings of the package examples, the standard deviation of the standardized conditional residuals was below one in every case (0.94 to 0.98).
- The help of `diagnostic_metrics()` and `diagnose_model()` names every returned row, gives the formulas of AIC and BIC and says that the statistics are on the original scale, with the fitted median `exp(Elog_index)`, so that the largest observations weigh most. The function reference no longer lists `SD_log_resid` among their rows, because only `compare_models()$fit_metrics` has it.
- The help of `run_acl()` says that the numerical checks use the gradient, the Hessian and the bounds, not the raw optimizer code, which is reported separately. The help of `summarize_simulations()` defines its columns `bias`, `relative_bias`, `rmse` and `coverage`, and that of `self_test()` says that its bias, the median relative error, is not the column `bias` of `summarize_simulations()`.
- The articles, the function reference and the plot gallery describe these changes, and the gallery figures of catch, fishing mortality and growth are redrawn.

### 2.5.4 · 简体中文

#### 统计量与模型比较

- 两次拟合的过程偏差 map（`dev_log_R`、`dev_log_F`、`dev_log_N0`）、M、体长别调查可捕性（`survey_q`，或 `sel_L50` 和 `sel_L95`）或 `survey_q_age` 不同，或某次拟合没有保存 recipe 时，`compare_models()` 不给出优选。无论 map 如何，目标函数都保留完整过程偏差数组的密度，而调查指数不提供 M 和调查可捕性的信息，所以 AIC 不能在这样的拟合之间做选择。这时 AIC 和 BIC 照常报告，`eligible` 为 `FALSE`，`issues` 指出不同之处，打印的结论也说明这一点，例如 `Delta AIC = 6.83 (no preference: the fits differ in M, which AIC cannot compare; see comparison$issues)`。用默认设置拟合的 ACL 和 ALSCL 仍照常比较。
- `compare_models()$fit_metrics` 以完整精度保存数值（2.5.3 保留 4 位小数），所以像 8.4 × 10⁻⁶ 这样很小的 MSE 不再显示为 0。只有打印的表保留 4 位有效数字，表下一行说明 `SD_log_resid` 是对数残差相对其均值的样本标准差。
- `log_cv_len` 或 `log_cv_grow` 低于 -9 时，变异系数处于实际界限，数值检查判拟合不通过。`issues`、`limit_parameters` 和 `advice` 指出该参数，建议用 `map` 把它固定。
- `diagnose_model()` 打印的说明也解释 Explained Variance Score 和 Max Error。

#### 绘图

- 预测时间步（最后一个时间步，以及从最后一个有调查观测的时间步起的每个时间步）的渔获量和捕捞死亡率与估计值画法不同。`plot_catch()`、`plot_fishing_mortality()` 和 `plot_relative_catch()` 把它们画成虚线和空心点，在一个时间步的面板中画成虚线，或画成颜色较浅、轮廓为虚线的柱；`plot_compare_ts()` 和 `plot_compare_F_ts()` 中两个模型已用线型区分，所以画成点线和空心点。图注说明这一点，`return_data = TRUE` 返回的数据在 `extrapolated` 列中标出这些时间步。估计部分和预测部分是不同的图层，所以读取 `p$layers[[1]]` 的代码只得到估计部分。
- 没有给出 `facet_ncol` 或 `facet_nrow` 时，默认分面布局的行数不会多于列数。例如 21 个面板排成 6 列 4 行（2.5.3 为 3 列 7 行），33 个面板排成 6 列 6 行（原为 3 列 11 行）。
- 全局 `x_breaks`（`acl_theme_set(x_breaks = )`）在时间轴上与以前一样，至少一个刻度落在轴上时使用；在年龄轴和体长轴上，只有落在轴上的刻度至少跨越轴长一半时才使用；从不用于数值轴，例如 `plot_SSB_Rec()` 的产卵生物量轴。因此年份刻度不再标在产卵生物量轴上，1、3、5 这样的年龄刻度也不再标在 5 到 49 的体长轴上。
- `plot_residuals(resid_cap = )` 只截断画出的点和线，趋势线按原始残差拟合。`return_data = TRUE` 时 `residual` 为残差（2.5.3 返回截断后的值），新增的 `residual_drawn` 列为画出的值。没有观测的面板采用其他面板的横轴范围。
- 年龄轴与时间轴标出第一年和最后一年一样，标出第一个和最后一个拟合年龄，两者之间按固定间隔标注，其余拟合年龄只画不带标签的刻度。这适用于年龄别 F、`plot_VB()`、`plot_compare_growth()` 的生长面板、按年龄的 M 的 `plot_natural_mortality()` 和 `plot_survey_catchability(type = "age")`。图谱中年龄别 F 的标签为 1、5、10 和 15+，2.5.3 为 3、7、11 和 15+。
- 体长标签为区间时，`check_fit()` 的热图和 `plot_compare_residuals()` 的箱线图把开口的第一个和最后一个体长组标为 `<20` 和 `>55` 这样的形式，与其他图相同。

#### 读取数据

- 工作表的标题行含日期时，`read_survey_excel()` 报错停止，并指出工作表；Excel 把日期存为天数，2.5.3 会返回 "36526" 这样的时间标签。
- `read_survey_csv()` 去掉表格下方的空行和右侧的空列（表格旁的单元格带有格式时，电子表格程序会写出这样的行和列），所以这样的文件与工作簿读法相同。表格内部的空行仍是错误。
- `read_survey_csv()`、`read_survey_excel()` 和 `prepare_alscl_data()` 的提示信息指出表、体长组或行，涉及单元格时还给出时间步和值，例如 `data.CatL must hold numbers (NA marks a missing value). Not a number in length bin 14, time step 2002: "1,234.5".`。`run_acl()`、`run_alscl()` 和 `check_alscl_data()` 共用的体重和成熟比例提示最多列出三个这样的单元格。空白或重复的列名、缺失或重复的体长标签都会指出所在的列或行。按旧信息文字匹配的脚本需要改用新的写法。
- `project_model()` 在未来只有一个时间步时关于 M 的提示改为 "a matrix with 15 rows (one per age class) and one column"。

#### 帮助页与文档

- `residuals()` 和 `check_fit()` 的帮助不再给出没有脚本能重现的范围 0.91 到 0.96。从 ACL 和 ALSCL 对 `YTF_example` 的拟合模拟数据，再按包内示例的设置重新拟合，47 次重新拟合中标准化条件残差的标准差都小于 1（0.94 到 0.98）。
- `diagnostic_metrics()` 和 `diagnose_model()` 的帮助列出返回的每一行，给出 AIC 和 BIC 的公式，并说明这些统计量在原尺度上计算，拟合值为中位数 `exp(Elog_index)`，所以最大的观测权重最大。函数参考不再把 `SD_log_resid` 列为这两个函数的行，因为只有 `compare_models()$fit_metrics` 含有它。
- `run_acl()` 的帮助说明数值检查使用梯度、Hessian 和边界，不使用单独报告的优化器原始代码。`summarize_simulations()` 的帮助定义 `bias`、`relative_bias`、`rmse` 和 `coverage` 列；`self_test()` 的帮助说明它的偏差（中位相对误差）不是 `summarize_simulations()` 的 `bias` 列。
- 教程、函数参考和绘图图谱按这些变化更新，图谱中渔获量、捕捞死亡率和生长的图已重新绘制。

# ALSCL 2.5.3

### Fixes found in a full review of the code

- A bundle made by `prepare_alscl_data()` can keep in `fit_args` a setting that only one model takes, such as `t0_lower` for ALSCL or `bounds` for ACL. Checking or fitting the other model leaves it out with a message that names it; 2.5.2 stopped with "unknown arguments".
- `run_acl()` and `run_alscl()` read the text cells "NA" and "", also with spaces around them, as missing values, as `prepare_alscl_data()` and `read_survey_csv()` do.
- Length labels written as intervals with gaps, such as "10-14" and "15-19", are accepted when `len_mid` and `len_border` are both given. Input errors name a duplicated length label, a length bin without a label, fewer than two length bins, and time columns that differ only by the leading "X" that `read.csv()` adds.
- `check_alscl_data()` reports an invalid `start_spread` as an error and returns `valid = FALSE`.
- `summary()` lists a parameter that the F structure does not use, such as the correlation between ages with `F_structure = "year"`, with the fixed parameters and marks it "not used with this F structure". In `summary()` and `plot_self_test()`, `log_std_log_N0` is named "Standard deviation of the deviations of initial log numbers at age" and `log_std_index` "Standard deviation of the observation error (log scale)".
- `extract_estimates()` and `summarize_simulations()` stop with a message that names the model when a requested quantity is not reported, such as CB of an ACL fit. `summarize_simulations()` returned an empty summary before.
- A retrospective analysis in which the full fit and every peel stop with an error now stops and quotes their messages, for example when a `map` fixes recruitment deviations while their standard deviation is estimated. A retrospective in which at least one fit returns is returned as before, with the failures recorded.
- `retro_acl()` and `retro_alscl()` ignore a `model` or `model_type` that names their own model and stop when it names the other model.
- `acl_figure_size(width = )` keeps the width given and computes the height for it; 2.5.2 limited a given width to 3 to 14 inches. `acl_save_plot()` takes this height.
- `acl_theme_set()` again accepts `font_family = ""` (the default font of the graphics device), `compare_legend_pos = "inside"` and `se_color = NA`, as 2.5.1 did.
- The messages of a fit write small numbers in the form `6.14 x 10^-6`, not in E notation. Printed tables and the numbers of returned objects keep the formatting of R.
- `options(ALSCL.sd_backend = )` is accepted in any letter case.
- The warning "NaNs produced" of `TMB::sdreport()` for a Hessian that is not positive definite no longer reaches the user; the numerical checks report the Hessian as before.
- `sim_model()`, `sim_acl()` and `sim_alscl()` name a missing replicate file in its error record.
- Messages and warnings say "numerical checks", the name used in printed output and in the documentation, where they said "numerical screen", and `sim_data()` reports the simulated replicates, not iterations. Scripts that match these messages need the new words.

### Help pages and function reference corrected

- The 81 help pages were checked against the code. Among the corrections are the quantities that each model reports in `extract_estimates()`, the defaults of `initialize_params()` (those of the flatfish preset), the restriction on the maps of a retrospective analysis, the cases in which `plot_fishing_mortality(se = TRUE)` leaves out the plus group and the last time step, the interval of an estimate of zero, the inputs of `plot_ridges()` and `plot_deviance()`, what `return_data = TRUE` returns, what `compare_models()` and `diagnose_model()` print, and `x_breaks` examples that removed every tick of a time axis.
- The index of the function reference is grouped by task, as on the website. In each entry the summary line comes first, the English and Chinese text say the same thing, and text copied from other functions is removed. The figure code of `acl_theme()` reproduces its figure, the figure code of `acl_theme_set()` and `acl_palette()` draws the palettes, and the `acl_save_plot()` example writes to a temporary file.

### Documentation read again with the writing skill

- The function reference, its notes on the website and the articles use one name for each object (numerical checks, time step, saved fit, length bin, input bundle), state what the functions do directly, leave version history to this changelog, and write numbers as decimals or in the form 3 × 10⁻⁹.
- The help pages were read with the writing skill as well. Each page has a description of what the function is for, `run_alscl()`, `run_acl()`, `retro_acl()` and `retro_alscl()` are shorter and link to the articles for the long rules, version history is no longer in the help pages, and the help uses the same names as the documentation.
- The installation page says that on R 4.1 the package S7 0.2.2 must be installed before ALSCL, because ggplot2 needs S7 and S7 1.0.0 needs R 4.2. The R 4.1 jobs of CI install that version.

### 2.5.3 · 简体中文

#### 全面检查代码后修复的问题

- `prepare_alscl_data()` 生成的输入列表可以在 `fit_args` 中保留只有一个模型使用的设置，例如 ALSCL 的 `t0_lower` 或 ACL 的 `bounds`。检查或拟合另一个模型时略去该设置，并给出指出它的提示；2.5.2 会因 "unknown arguments" 报错停止。
- `run_acl()` 和 `run_alscl()` 把文本单元格 "NA" 和 ""（前后可有空格）读作缺失值，与 `prepare_alscl_data()` 和 `read_survey_csv()` 相同。
- 写成彼此不相接区间的体长标签（如 "10-14"、"15-19"）在同时给出 `len_mid` 和 `len_border` 时可以使用。输入有误时，信息会指出重复的体长标签、没有标签的体长组、少于两个的体长组，以及只差 `read.csv()` 所加前缀 "X" 的时间列。
- `check_alscl_data()` 把无效的 `start_spread` 报告为错误，并返回 `valid = FALSE`。
- `summary()` 把 F 结构不使用的参数（例如 `F_structure = "year"` 时年龄之间的相关）列在固定参数中，并注明 "not used with this F structure"。在 `summary()` 和 `plot_self_test()` 中，`log_std_log_N0` 的名称为 "Standard deviation of the deviations of initial log numbers at age"，`log_std_index` 的名称为 "Standard deviation of the observation error (log scale)"。
- 请求的量不在模型的报告中时（例如 ACL 拟合的 CB），`extract_estimates()` 和 `summarize_simulations()` 报错停止，并在信息中指出模型。`summarize_simulations()` 以前返回空的汇总。
- 完整拟合和每一轮都报错的回溯分析现在报错停止，并给出这些报错信息，例如 `map` 固定了补充量偏差而其标准差仍被估计时。只要有一次拟合返回结果，回溯分析照常返回，并记录失败。
- `retro_acl()` 和 `retro_alscl()` 忽略指向本函数模型的 `model` 或 `model_type`，指向另一个模型时报错停止。
- `acl_figure_size(width = )` 保留给出的宽度，并按该宽度计算高度；2.5.2 把给出的宽度限制在 3 到 14 英寸之间。`acl_save_plot()` 使用这一高度。
- `acl_theme_set()` 重新接受 `font_family = ""`（图形设备的默认字体）、`compare_legend_pos = "inside"` 和 `se_color = NA`，与 2.5.1 相同。
- 拟合的提示信息把很小的数写成 `6.14 x 10^-6` 的形式，不再用 E 记数法。打印的表和返回对象中的数值仍用 R 的格式。
- `options(ALSCL.sd_backend = )` 不区分大小写。
- Hessian 不正定时，`TMB::sdreport()` 的警告 "NaNs produced" 不再显示；数值检查照常报告 Hessian 的状态。
- `sim_model()`、`sim_acl()` 和 `sim_alscl()` 在错误记录中指出缺少的重复文件。
- 提示和警告信息改用打印输出和文档中的名称“数值检查”（numerical checks），不再写“numerical screen”；`sim_data()` 打印“Simulated replicates”，不再写 iterations。按这些信息文字匹配的脚本需要改用新的写法。

#### 帮助页和函数参考的更正

- 对照代码检查了 81 个帮助页。更正的内容包括 `extract_estimates()` 中每个模型报告的量，`initialize_params()` 的默认值（即 flatfish 预设的值），回溯分析对 map 的限制，`plot_fishing_mortality(se = TRUE)` 在什么情况下略去末组和最后一个时间步，估计值为零时的区间，`plot_ridges()` 和 `plot_deviance()` 使用的输入，`return_data = TRUE` 返回的内容，`compare_models()` 和 `diagnose_model()` 打印的内容，以及会删去时间轴全部刻度的 `x_breaks` 示例。
- 函数参考的索引按任务分组，与网站相同。每个条目的摘要行在最前，中英文说明的内容一致，从其他函数复制来的文字已删去。`acl_theme()` 的图注代码能画出其示例图，`acl_theme_set()` 和 `acl_palette()` 的图注代码画出各调色板，`acl_save_plot()` 的示例写入临时文件。

#### 用写作规范重读文档

- 函数参考、网站上的函数说明和各篇教程对每个对象只用一个名称（数值检查、时间步、保存的拟合结果、体长组、输入列表），直接说明函数做什么，版本变化只写在更新日志中，数字写成小数或 3 × 10⁻⁹ 的形式。
- 帮助页也按写作规范重读。每个帮助页都有说明函数用途的描述；`run_alscl()`、`run_acl()`、`retro_acl()` 和 `retro_alscl()` 更短，较长的规则链接到相应教程；帮助页不再写版本历史；帮助页与文档使用相同的名称。
- 安装页说明：在 R 4.1 上需要先安装 S7 0.2.2 再安装 ALSCL，因为 ggplot2 需要 S7，而 S7 1.0.0 需要 R 4.2。CI 的 R 4.1 作业安装这个版本。

# ALSCL 2.5.2

### Time axes and letter case

- Time axes always label the first and the last year of the series, in every panel. A regular label that would collide with one of them is left out, and in figures with several panels the labels may be slanted so that a label can stay. On quarterly and other sub-annual axes the labels stay at year starts, and the first and the last year start within the series are labelled. `x_breaks` given in a call or with `acl_theme_set()` is used as given.
- Letter case does not matter in choice arguments and quantity names: `plot_SSB(fit, type = "sbl")`, `plot_compare_ts(a, b, quantities = c("ssb", "rec"))` and `acl_theme_set(style = "Classic")` give the same results as the usual spellings, which the functions still return and store. An unknown value stops with a message that lists the accepted values, for example `type must be one of "SSB", "SBL", "SBA" in any letter case, not "xyz".`

### Compatibility and installation

- Help-page tests read the source help files when the package is loaded from a checkout and the installed help database when it is loaded from a library. Both routes have regression tests, and CI also runs the affected tests from the source checkout.
- Both R 4.1 checks now install readxl 1.4.5 and run the Excel import tests. The installation and data preparation pages show the compatible version. The RcppEigen namespace import is declared explicitly to avoid an unused-dependency NOTE on older R.
- DESCRIPTION now states the minimum versions that the code needs: ggplot2 4.0.0, patchwork 1.3.2, scales 1.4.0, dplyr 1.1.4, tidyr 1.3.0, ggsci 2.7 and ggridges 0.5.5, and testthat 3.1.8 for the tests. The minimum TMB is 1.9.17 in place of 1.9.21, because no feature that the package uses needs a later version and 1.9.17 is the binary TMB that CRAN keeps for R 4.3 on Windows and macOS. R 4.1 remains the minimum R. The R-CMD-check workflow now also checks R 4.1 with the current versions of the dependencies and R 4.1.0 with their minimum versions.
- The installation page says for each version of R what R installs and whether to answer yes when R offers to install packages from source, and how to install with R 4.1 to 4.2.2 on Windows, where TMB 1.9.22 and later cannot be built.
- When all starts of a fit fail and TMB was built with another Matrix ABI version than that of the installed Matrix package, the error now advises to update both packages with `install.packages(c("Matrix", "TMB"))` first, and to reinstall TMB from source only if TMB still warns when it loads.

### Printed output

- `print(fit)` is a short overview: the model, the time steps, the F structure, the verdict of the numerical checks with the failed checks named, the objective and the number of estimated parameters. `summary(fit)` is the detailed view: a table of the checks, then the estimated and the fixed parameters in two tables, named in words, such as "Median recruitment", with the name used in code beside them. The objects that `summary()` and the print methods return are unchanged.
- `diagnose_model()` prints its table with the checks as TRUE or FALSE, values to 4 significant digits and a short legend of the fit statistics, and it names the gradient as in its printed lines. Row names of the returned table changed: "Boundary Hit" is now "Parameter boundary hit", "Model Converged" is "Optimizer converged", "Final Outer mgc" is "Maximum absolute gradient", "Positive Definite Hessian" is "Positive-definite Hessian", "Numerical Screen Passed" is "Numerical checks passed", "Natural Scale Boundary" is "Natural-scale boundary", "Covariance Condition" is "Covariance condition number", "Highly Correlated Pairs" is "Highly correlated parameter pairs", "Parameters At Limit In Practice" is "Parameters at their limit in practice" and "Plausibility Notes" is "Plausibility notes". Scripts that read rows by the old names must be updated, and `output/tables/diagnostics.csv`, written by `run_acl()` and `run_alscl()` with `output = TRUE`, changes the same way. The Value column stays numeric.
- `compare_models()` prints the optimizer code and its message in one cell, such as "code 0, relative convergence", keeps its tables within the width of the console and ends with a section "Numerical checks" that gives the verdict for each fit.
- `check_alscl_data()` names the first cells that are not numbers, as in `Not a number in length bin 10, time step 2002: "abc"`. Messages and printed text say "time step" where they said "period", as in "No positive observations in time steps: 2004".
- `?ALSCL` is a short start page: what the package does, the functions to start with, an example with `YTF_example` and links to the tutorials.

### Fixes

- `acl_theme_set()` checks every value before it stores any and rejects invalid values, such as a negative text size or `compare_legend_pos = "middle"`, with a message that names the setting.
- `extract_estimates()` marks every quantity after the last time step with a survey observation as extrapolated, not only F and catch.
- `plot_VB(se = TRUE)` gives a warning and draws no band when Linf, k and t0 are all fixed.
- The theme setting `legend_position`, and `"none"` to hide the legend, reaches every plot with a legend, among them `plot_CatL()`, `plot_VB()`, `plot_retro()` and `plot_survey_catchability()`.
- `plot_survey_catchability()` names the runs of time steps of each curve from the time steps of the fit.
- A global `line_color` no longer recolours the interval bands of the SSB, F, recruitment and catch plots; a global `se_color` does when it differs from the band color of the palette.
- `compare_facet_ncol` and `compare_facet_scales` reach every comparison plot with panels. The heat map of `plot_compare_growth()` now follows `compare_facet_scales` ("free_y" by default), where 2.5.1 drew fixed scales, and `plot_compare_CatL(facet_scales = )` defaults to NULL, which takes the setting.
- `plot_compare_growth(age_range = )` restricts the heat map as well as the left panel.
- `x_angle` applies when `x_breaks` is given, and a global `x_breaks` reaches the length axes of `plot_compare_CatL()` and `plot_compare_selectivity()`.
- `plot_residuals(resid_cap = )` reports the cap it applies and the length bins it caps.
- The legend keys of `plot_CatL(facet_by = "year")` have the widths of the thinned lines in the panels.
- An unknown entry of a selection such as `years` or `metrics` is named in a warning and left out; when nothing valid is left, it is an error.
- `acl_save_plot()` has the new argument `units` ("in", "cm", "mm" or "px"), as in `acl_save_plot(p, "SSB.png", width = 16, units = "cm")`.
- `run_acl()` and `run_alscl()` with `output = TRUE, silent = TRUE` save their figures and tables without printing the numerical checks.
- `simulate_example_data(save_csv = TRUE)` writes `data.CatL.csv`, `data.wgt.csv` and `data.mat.csv` to `output_dir`, the files that `read_survey_csv(output_dir)` reads, with numbers in decimal form.
- A transformed scale, such as a log scale, keeps the breaks and labels of its transformation when the package arranges the axes.
- Axis tick labels are plain decimals with thousands separators. An axis with values below 0.0001 or of 1,000,000,000 or more is labelled in powers of ten, such as 1 × 10⁻⁹. No label uses E notation.
- `exp(mean_log_R)` and `exp(mean_log_F)` are named "Median recruitment" and "Median fishing mortality rate" in `summary()` and `plot_self_test()`, because the exponential of the mean of a log process is its median.
- The plausibility note on an initial total mortality rate below M now names recruitment that decreased, not increased, before the first time step: numbers at age that decline more slowly than M alone would give mean that the older cohorts were relatively large.
- The help of `self_test()` says that the mean parameter of an AR(1) process is close to, not equal to, the weighted mean of the fitted process.

### Documentation and repository

- The data preparation page shows the three example tables as scrollable tables read from the CSV files, with decimals, in place of screenshots of a spreadsheet. The example CSV files hold no numbers in E notation, and the example workbook shows its values as decimals; the values are unchanged.
- Numbers that people read are written as decimals or in the form 3 × 10⁻⁹, not in E notation, on the website, in the manuals and in the function reference.
- The worked cases were reviewed against the code and their sources. Among the corrections: `exp(mean_log_F)` and the `F_mean` of the full simulator are medians of the F process, not means; in a fit to survey data the fixed M sets the level of F, not the scale of biomass; and the catchability at length that the whiting case takes from Fraser et al. (2007) is for the third quarter.
- Removed: figures that no page used (`man/figures`), a stray MIT license file (`inst/COPYRIGHTS`) that contradicted the GPL-3 license of the package, and the investigation records and tools of 2.2.2 and 2.4.3.

### 2.5.2 · 简体中文

#### 时间轴和大小写

- 时间轴在每个面板中都标出序列的第一年和最后一年。会与它们重叠的常规标签不画；多面板图中标签可以倾斜，以便保留标签。季度等短于一年的时间轴仍在年初处标注，并标出序列内的第一个和最后一个年初。调用中或用 `acl_theme_set()` 给出的 `x_breaks` 按原样使用。
- 选项参数和数量名称不区分大小写：`plot_SSB(fit, type = "sbl")`、`plot_compare_ts(a, b, quantities = c("ssb", "rec"))` 和 `acl_theme_set(style = "Classic")` 与通常的写法结果相同，函数返回和保存的仍是通常的写法。未知的值会报错，并列出可接受的值，例如 `type must be one of "SSB", "SBL", "SBA" in any letter case, not "xyz".`

#### 兼容性与安装

- 帮助页测试在加载源码时读取源码中的帮助文件，在加载已安装的软件包时读取相应的帮助数据库。两种方式都补充了回归测试，远端检查也会从源码运行受影响的测试。
- 两项 R 4.1 检查现在安装 readxl 1.4.5，并实际运行 Excel 读取测试。安装页和数据准备页说明了兼容版本。显式声明 RcppEigen 的命名空间导入，消除旧版 R 对未使用依赖包的 NOTE。
- DESCRIPTION 现在写明代码所需的最低版本：ggplot2 4.0.0、patchwork 1.3.2、scales 1.4.0、dplyr 1.1.4、tidyr 1.3.0、ggsci 2.7 和 ggridges 0.5.5，测试需要 testthat 3.1.8。TMB 的最低版本由 1.9.21 改为 1.9.17，因为包用到的功能都不需要更高的版本，而 1.9.17 是 CRAN 为 Windows 和 macOS 上的 R 4.3 保留的 TMB 二进制包。R 的最低版本仍为 4.1。R-CMD-check 工作流现在还用依赖包的当前版本检查 R 4.1，并用依赖包的最低版本检查 R 4.1.0。
- 安装页按 R 版本说明 R 会安装什么、R 询问是否从源码安装软件包时是否回答 yes，以及在 Windows 上用 R 4.1 至 4.2.2 时如何安装（这些版本无法构建 TMB 1.9.22 及更高版本）。
- 一次拟合的所有初值都失败、且 TMB 构建时用的 Matrix ABI 版本与已安装的 Matrix 不同时，报错信息现在建议先用 `install.packages(c("Matrix", "TMB"))` 更新这两个包；只有 TMB 加载时仍给出警告，才从源码重新安装 TMB。

#### 打印输出

- `print(fit)` 给出简短概览：模型、时间步、F 结构、数值检查的结论及未通过的检查、目标函数值和被估计参数的个数。`summary(fit)` 给出详细内容：各项检查的表，然后用两张表分别列出被估计的和被固定的参数，参数名用文字写出（例如 "Median recruitment"），旁边是代码中的名称。`summary()` 和打印方法返回的对象不变。
- `diagnose_model()` 打印的表中，检查结果显示为 TRUE 或 FALSE，数值保留 4 位有效数字，表下简要说明各拟合统计量；梯度在打印行和表中用同一个名称。返回的表中有几行改了名："Boundary Hit" 改为 "Parameter boundary hit"，"Model Converged" 改为 "Optimizer converged"，"Final Outer mgc" 改为 "Maximum absolute gradient"，"Positive Definite Hessian" 改为 "Positive-definite Hessian"，"Numerical Screen Passed" 改为 "Numerical checks passed"，"Natural Scale Boundary" 改为 "Natural-scale boundary"，"Covariance Condition" 改为 "Covariance condition number"，"Highly Correlated Pairs" 改为 "Highly correlated parameter pairs"，"Parameters At Limit In Practice" 改为 "Parameters at their limit in practice"，"Plausibility Notes" 改为 "Plausibility notes"。按旧行名读取的脚本需要更新；`run_acl()` 和 `run_alscl()` 在 `output = TRUE` 时写出的 `output/tables/diagnostics.csv` 也同样改变。Value 列仍为数值。
- `compare_models()` 把优化器代码和信息打印在同一格中，例如 "code 0, relative convergence"，各表不超出控制台的宽度，最后一节 "Numerical checks" 给出每次拟合的检查结论。
- `check_alscl_data()` 指出最先出现的非数字单元格，例如 `Not a number in length bin 10, time step 2002: "abc"`。提示和打印文字中原来写 "period" 的地方改写为 "time step"，例如 "No positive observations in time steps: 2004"。
- `?ALSCL` 是一个简短的入门页：软件包的用途、入门函数、`YTF_example` 的示例和教程的链接。

#### 修复

- `acl_theme_set()` 在保存任何值之前检查所有的值，拒绝无效的值（例如负的文字大小或 `compare_legend_pos = "middle"`），并在信息中指出是哪一项设置。
- `extract_estimates()` 把最后一个有调查观测的时间步之后的所有量都标为外推，而不只是 F 和渔获量。
- Linf、k 和 t0 都被固定时，`plot_VB(se = TRUE)` 给出警告，不画区间带。
- 主题设置 `legend_position`（以及用 `"none"` 隐藏图例）作用于所有带图例的图，包括 `plot_CatL()`、`plot_VB()`、`plot_retro()` 和 `plot_survey_catchability()`。
- `plot_survey_catchability()` 按拟合的时间步给出每条曲线适用的连续时间步。
- 全局 `line_color` 不再改变 SSB、F、补充量和渔获量图中区间带的颜色；全局 `se_color` 与调色板的区间颜色不同时才改变它。
- `compare_facet_ncol` 和 `compare_facet_scales` 作用于所有带分面的比较图。`plot_compare_growth()` 的热图现在采用 `compare_facet_scales`（默认 "free_y"），2.5.1 中为固定尺度；`plot_compare_CatL(facet_scales = )` 的默认值改为 NULL，即采用该设置。
- `plot_compare_growth(age_range = )` 同时限定热图和左图的年龄。
- 给出 `x_breaks` 时 `x_angle` 同样生效；全局 `x_breaks` 也作用于 `plot_compare_CatL()` 和 `plot_compare_selectivity()` 的体长轴。
- `plot_residuals(resid_cap = )` 报告实际的截断阈值和被截断的体长组。
- `plot_CatL(facet_by = "year")` 图例中的线宽与面板中变细的线一致。
- `years`、`metrics` 等选择中的未知项会在警告中列出并被忽略；没有剩下有效项时报错。
- `acl_save_plot()` 新增参数 `units`（"in"、"cm"、"mm" 或 "px"），例如 `acl_save_plot(p, "SSB.png", width = 16, units = "cm")`。
- `run_acl()` 和 `run_alscl()` 在 `output = TRUE, silent = TRUE` 时保存图和表，不再打印数值检查。
- `simulate_example_data(save_csv = TRUE)` 在 `output_dir` 中写出 `data.CatL.csv`、`data.wgt.csv` 和 `data.mat.csv`，即 `read_survey_csv(output_dir)` 读取的文件，数字以小数形式写出。
- 对数等变换尺度在软件包整理坐标轴时保留该变换的刻度和标签。
- 坐标轴刻度标签为普通小数，并带千位分隔符；轴上有小于 0.0001 或不小于 1,000,000,000 的值时，整条轴用 10 的幂标注，例如 1 × 10⁻⁹。标签中不再出现 E 记数法。
- `exp(mean_log_R)` 和 `exp(mean_log_F)` 在 `summary()` 和 `plot_self_test()` 中称为 "Median recruitment" 和 "Median fishing mortality rate"，因为对数过程均值的指数是该过程的中位数。
- 关于初始总死亡率低于 M 的合理性提示，原来说第一个时间步之前补充量在增加，现在改为在下降：各龄数量随年龄下降得比只有 M 时还慢，说明较老的世代相对较多。
- `self_test()` 的帮助现在说，AR(1) 过程的均值参数接近（而不是等于）拟合过程的加权平均。

#### 文档与仓库

- 准备调查数据一页用可滑动的表格展示三张示例表，数值从 CSV 文件读取、以小数显示，取代原来的电子表格截图。示例 CSV 文件中不再有 E 记数法的数字，示例工作簿以小数显示数值；数值本身不变。
- 人要读的数字都写成小数或 3 × 10⁻⁹ 的形式，网站、手册和函数参考中不再用 E 记数法。
- 应用案例已对照代码和文献复核。主要更正包括：`exp(mean_log_F)` 和完整模拟器的 `F_mean` 是 F 过程的中位数，不是均值；只拟合调查数据时，固定的 M 决定 F 的水平，而不是生物量的尺度；牙鳕案例取自 Fraser et al. (2007) 的体长别可捕性针对第三季度。
- 删除了没有页面使用的图（`man/figures`）、与软件包 GPL-3 许可冲突的一个多余的 MIT 许可文件（`inst/COPYRIGHTS`），以及 2.2.2 和 2.4.3 的排查记录和工具。

# ALSCL 2.5.1

- The default plot style and its palette are now named "default": `acl_theme_set(style = "default")` and `acl_theme_set(palette = "default")`. ALSCL 2.5.0 named them "standard"; that name is still accepted and gives a warning once per session. Figures and all other settings are unchanged.

### 2.5.1 · 简体中文

- 默认绘图样式及其调色板现在名为 "default"：`acl_theme_set(style = "default")` 和 `acl_theme_set(palette = "default")`。ALSCL 2.5.0 中它们名为 "standard"，这个名称仍可使用，每个会话给出一次警告。图和其他所有设置都不变。

# ALSCL 2.5.0

### Default look of the figures

- The default plot style changed, so figures made with the default settings look different from those of 2.4.5. Estimates, standard errors and saved fits are unchanged. Spawning stock biomass, total biomass and abundance are teal lines with a shaded 95% band, fishing mortality is an orange line with a band, total recruitment is drawn as light-blue bars and total catch as dark-blue bars, both with thin dark-grey error bars with a light outline when `se = TRUE`, and panels at age or at length are lines in the color of their quantity. Lines are thinner: the default `line_size` is 1 and `compare_line_size` 0.9, in place of 1.5 and 1.2. The y axes of these plots, and of `plot_compare_ts()` and `plot_compare_F_ts()`, start at zero. Titles are black, bold and left aligned, facet labels are bold text without a box, legends are below the plot and, as before, no grid lines are drawn. The other plots draw estimates in dark blue and observations in orange, the two fits of a comparison are dark blue and orange, heat maps run from white to dark blue, and in `plot_retro()` the full fit is orange and the earlier fits are grey.
- `acl_theme_set(style = "classic")` brings back the look of 2.4.5 in one call: the npg palette, lines for every series, the line widths 1.5 and 1.2, centered plain titles, facet labels in grey boxes, y axes that follow the data and the legend position of each plot. It does not bring back the former texts inside the figures, the former number of facet columns or the former tick labels, because the rules for texts, time axes and layout below apply under both styles. `acl_theme_set(style = "standard")` or `acl_theme_reset()` returns to the new default.
- Each feature of a style is also a setting of its own, so one feature can be changed and the others kept: `acl_theme_set(bars = FALSE)` draws total recruitment and total catch as lines, `acl_theme_set(y_zero = FALSE)` lets the y axes follow the data, `acl_theme_set(palette = "npg")` brings back the npg colors of lines, observations, comparisons and heat maps, `acl_theme_set(title_color = "quantity")` gives the titles of the stock size, fishing mortality, recruitment and catch plots the color of their quantity, and `acl_theme_set(grid = "y")` adds horizontal grid lines. The new settings are `style`, `grid`, `title_face`, `title_color`, `show_title`, `stock_color`, `F_color`, `recruitment_color`, `catch_color`, `bars`, `y_zero`, `strip`, `legend_position`, `axis_color` and `x_angle`. `palette` accepts `"standard"`, the palette of the default style, next to the five ggsci palettes, and a style also sets `title_hjust`, `line_size`, `compare_line_size`, `se_alpha` and `compare_se_alpha`. The function reference lists the value of every setting under both styles.

### Titles, texts and time axes

- Every plot function takes `title`: `NULL` draws the default title, `FALSE` (also `NA` or `""`) draws no title, and a character string is drawn as given. The eight comparison plots `plot_compare_ts()`, `plot_compare_F()`, `plot_compare_F_ts()`, `plot_compare_CatL()`, `plot_compare_growth()`, `plot_compare_selectivity()`, `plot_compare_residuals()` and `plot_compare_metrics()` have this argument now. `acl_theme_set(show_title = FALSE)` removes the default titles of all plots and keeps the titles given in a call and the titles that name the panels of a multi-panel figure. The titles of the three `check_fit()` panels are now keys of `titles` (`check_residuals`, `check_lag` and `check_qq`), so they can be changed or removed.
- The default texts inside the figures changed: titles, axis titles, facet labels, legends and panel texts use the full names of the quantities, without code names or undefined abbreviations. For example "Estimated spawning stock biomass (SSB) with 95% CI" is now "Spawning stock biomass with 95% confidence intervals", the y axis "Catch numbers" is "Catch in numbers", and the title "{m1} vs {m2}" of `plot_compare_ts()` is "Time series of {m1} and {m2}". The panels of `plot_retro()` are named "Total biomass", "Recruitment", "Spawning stock biomass (SSB)" and "Total abundance", with the y axis "Estimate" and the text "Mohn's rho = ..."; `plot_self_test()` names the parameters in words, such as "Asymptotic length (Linf)" for `log_Linf`; and `plot_CatL()` has a legend for the observed and fitted series. Texts set with `acl_theme_set(titles = , xlab = , ylab = )` or with the arguments of a plot are used unchanged.
- Time axes follow one rule in all plots. A single panel labels every year up to 12 years, every second year up to 30, every fifth year up to 60 and every tenth year beyond, with unlabelled minor ticks at the other years or time steps. In a figure with several panels the label step follows the width of a panel, and labels that would touch are slanted by 45 degrees instead of being dropped. The new setting `x_angle`, also an argument of `theme_acl()`, sets the angle: `NULL` chooses it, `0` keeps the labels horizontal and thins them, and another number fixes the angle. `x_breaks` in a call or in the settings still wins.

### Layout and saved figures

- The default number of facet columns follows the number of panels, for example 4 panels as 2 x 2, 15 as 5 x 3, 20 as 5 x 4 and 23 as 6 x 4; `facet_ncol` and `facet_nrow` in a call win. The defaults of the setting `compare_facet_ncol` and of `plot_compare_CatL(facet_ncol = )` changed from 2 and 4 to `NULL`, which chooses the columns in the same way; set them to keep the former layout.
- `plot_compare_ts()` with five quantities and `plot_compare_metrics()` put the legend in the empty cell of the grid. `plot_SSB_Rec()` and the quantile-quantile panel of `check_fit()` are square. Reference lines at zero and one and lines of equality are thin and drawn under the data. Unless `line_size` is given, lines are thinner in figures with many panels: full width up to 4 panels, two thirds for 5 to 12 panels and half beyond. Tick labels are thinned by the number of panel rows, drop trailing zeros and do not overlap, text inside the plots is at least 8 pt, also when a smaller `text_size` of `plot_VB()` or `label_size` of `plot_compare_metrics()` is given, and long legends wrap. `plot_compare_metrics()` draws horizontal bars and writes the value of each bar beside it without rotating it, with room for these values, and `plot_retro()` leaves room in each panel for the Mohn's rho text. Plots that draw points keep about a point radius between a point and the panel border on the x axis, and in short facet panels on the y axis too, so that no point is cut by the border, unless `x_expand` or the expansion of the plot itself is set. Caps of error bars on points or lines are a quarter of the spacing of the x values and stay short when a plot has a single time step; caps on bars are a third of the bar width. The defaults of `se_width` in `plot_deviance()` and `errorbar_width` in `plot_compare_residuals()` changed from 0.5 and 0.3 to `NULL`, which chooses this width; a value given in the call is used as before. The default size of the growth annotation of `plot_VB()`, `text_size`, is 3.5 in place of 5.
- New functions `acl_figure_size()` and `acl_save_plot()`. `acl_figure_size(plot)` returns the recommended width and height in inches for saving a plot, computed from its layout: about 8 x 4.5 inches for a single time series and 10 inches wide for figures with panels; `width =` fixes the width and returns the matching height. `acl_save_plot(plot, filename)` saves a plot at that size, on a white background and at 300 dpi by default. The figures written by `output = TRUE` are saved with it at the recommended size of each plot, instead of 12 x 7 inches, and the code in the documentation saves figures at 300 dpi.

### Theme helpers and new arguments

- New functions `theme_acl()` and `acl_palette()`, so ALSCL now exports 81 functions. `theme_acl()` returns the theme layers of the package plots under the current settings (base theme, text sizes, grid lines, title, facet labels and legend position), so that `ggplot(...) + theme_acl()` gives a figure of your own the look of the package plots. `acl_palette()` returns the colors of the active palette or of a named one, `n` of them when `n` is given, and with `role` the colors that the plots use for stock size, F, recruitment, catch, lines, observations, smoothers and reference lines.
- `plot_recruitment()` and `plot_catch()` have a new argument `geom`: `"bar"` or `"line"` for one call, while the default `NULL` follows the setting `bars`. Catch at age and at length stay lines. The default of `se_type` in `plot_recruitment()` is now `NULL`, which draws error bars on bars and a ribbon around a line; 2.4.5 drew a ribbon. The default of `palette` in `plot_ridges()` is now `NULL`, which gives a ramp from light to dark blue under the standard palette and, as before, viridis under any other palette; `palette = "viridis"` gives the former ramp under either style.

### Intervals and messages

- `extract_estimates()` and `summarize_simulations()` have a new argument `interval`, and its default is the lognormal interval `exp(log(estimate) -/+ z * SE / estimate)`, the interval that the plots and `self_test()` already used. Tables, coverage and figures therefore show the same interval, and the interval of a positive quantity stays above zero. By default the `conf_low` and `conf_high` columns of `extract_estimates()` and the coverage of `summarize_simulations()` differ from those of 2.4.5; `interval = "wald"` gives the former bounds `estimate -/+ z * SE`. An estimate of zero keeps the Wald bounds with the lower bound stopped at zero, and a negative estimate keeps the Wald bounds. Estimates and standard errors are unchanged. `self_test()` now builds its intervals with the same code; its results for positive estimates are unchanged.
- The message of an ALSCL fit about the t0 that a supplied `log_t0` means (`t0 = t0_lower + exp(log_t0)`) is now given only when `t0_lower` and `log_t0` come from different places: one from the arguments of the call and the other from the input bundle or the `recipe` of a saved fit. `run_alscl(YTF_example, t0_lower = -1)` still gives it, because the bundle stores `log_t0 = log(1/60)`, chosen for `t0_lower = 0`, which then means a t0 of -0.983 years. A bundle that stores both, such as `whiting_example`, and a call that gives both no longer give the message. The message for a positive `t0_lower` that is not below the default t0 is unchanged.

### 2.5.0 · 简体中文

#### 图的默认外观

- 默认绘图样式已改变，所以用默认设置画出的图与 2.4.5 不同。估计值、标准误和保存的拟合结果不变。产卵生物量、总生物量和丰度是带阴影 95% 区间带的青绿色线，捕捞死亡率是带区间带的橙色线，总补充量画成浅蓝色柱，总渔获量画成深蓝色柱，`se = TRUE` 时两者都带浅色描边的细深灰色误差线；按年龄或按体长分面板的图是该数量颜色的线。线条变细：`line_size` 默认为 1，`compare_line_size` 默认为 0.9，原来分别为 1.5 和 1.2。这些图以及 `plot_compare_ts()` 和 `plot_compare_F_ts()` 的纵轴从零开始。标题为黑色粗体、左对齐，分面标签是不带框的粗体文字，图例在图的下方；与以前一样，不画网格线。其他图用深蓝色画估计值、橙色画观测值，比较图中两个拟合分别为深蓝色和橙色，热图从白色过渡到深蓝色，`plot_retro()` 中完整拟合为橙色，较早的拟合为灰色。
- `acl_theme_set(style = "classic")` 一次调用即恢复 2.4.5 的外观：npg 调色板、每个序列都画成线、线宽 1.5 和 1.2、居中的普通字体标题、灰框分面标签、纵轴随数据变化，以及各图原来的图例位置。它不恢复图中原来的文字、原来的分面列数和原来的刻度标签，因为下面关于文字、时间轴和版面的规则在两种样式下都适用。`acl_theme_set(style = "standard")` 或 `acl_theme_reset()` 回到新的默认样式。
- 样式的每一项特征也是一个单独的设置，所以可以只改一项、保留其余：`acl_theme_set(bars = FALSE)` 把总补充量和总渔获量画成线，`acl_theme_set(y_zero = FALSE)` 让纵轴随数据变化，`acl_theme_set(palette = "npg")` 恢复线、观测值、比较图和热图的 npg 颜色，`acl_theme_set(title_color = "quantity")` 让种群大小、捕捞死亡率、补充量和渔获量图的标题取其数量的颜色，`acl_theme_set(grid = "y")` 加上水平网格线。新的设置有 `style`、`grid`、`title_face`、`title_color`、`show_title`、`stock_color`、`F_color`、`recruitment_color`、`catch_color`、`bars`、`y_zero`、`strip`、`legend_position`、`axis_color` 和 `x_angle`。`palette` 在五种 ggsci 调色板之外还接受默认样式的调色板 `"standard"`；样式还设定 `title_hjust`、`line_size`、`compare_line_size`、`se_alpha` 和 `compare_se_alpha`。函数参考列出了两种样式下每项设置的取值。

#### 标题、文字和时间轴

- 每个绘图函数都有参数 `title`：`NULL` 画默认标题，`FALSE`（以及 `NA` 或 `""`）不画标题，字符串按原样画出。`plot_compare_ts()`、`plot_compare_F()`、`plot_compare_F_ts()`、`plot_compare_CatL()`、`plot_compare_growth()`、`plot_compare_selectivity()`、`plot_compare_residuals()` 和 `plot_compare_metrics()` 这八个比较图现在也有这个参数。`acl_theme_set(show_title = FALSE)` 去掉所有图的默认标题，保留调用中给出的标题，也保留多面板图中为各面板命名的标题。`check_fit()` 三个面板的标题现在是 `titles` 的键（`check_residuals`、`check_lag` 和 `check_qq`），可以修改或去掉。
- 图中的默认文字已改变：标题、坐标轴标题、分面标签、图例和面板文字使用数量的全称，不用代码名，也不用图中未定义的缩写。例如 "Estimated spawning stock biomass (SSB) with 95% CI" 改为 "Spawning stock biomass with 95% confidence intervals"，纵轴 "Catch numbers" 改为 "Catch in numbers"，`plot_compare_ts()` 的标题 "{m1} vs {m2}" 改为 "Time series of {m1} and {m2}"。`plot_retro()` 的面板名为 "Total biomass"、"Recruitment"、"Spawning stock biomass (SSB)" 和 "Total abundance"，纵轴为 "Estimate"，面板文字为 "Mohn's rho = ..."；`plot_self_test()` 用文字给出参数名，例如 `log_Linf` 写作 "Asymptotic length (Linf)"；`plot_CatL()` 增加了观测序列和拟合序列的图例。用 `acl_theme_set(titles = , xlab = , ylab = )` 或绘图参数设定的文字原样使用。
- 所有图的时间轴遵循同一规则。单面板图在 12 年以内每年标注，30 年以内每 2 年标注，60 年以内每 5 年标注，更长时每 10 年标注，其余年份或时间步画不带标签的次刻度。多面板图的标注间隔随面板宽度确定，会相互接触的标签倾斜 45 度显示，而不是被删去。新设置 `x_angle`（也是 `theme_acl()` 的参数）设定角度：`NULL` 自动选择，`0` 保持标签水平并减少标签数，其他数值固定该角度。调用或设置中的 `x_breaks` 仍然优先。

#### 版面与保存的图

- 默认分面列数由面板数决定，例如 4 个面板排成 2 x 2，15 个排成 5 x 3，20 个排成 5 x 4，23 个排成 6 x 4；调用中的 `facet_ncol` 和 `facet_nrow` 优先。设置 `compare_facet_ncol` 和 `plot_compare_CatL(facet_ncol = )` 的默认值分别由 2 和 4 改为 `NULL`，按同样的方式选择列数；要保持原来的版面，请显式设定。
- `plot_compare_ts()` 画五个数量时以及 `plot_compare_metrics()` 把图例放在网格的空格中。`plot_SSB_Rec()` 和 `check_fit()` 的分位数-分位数面板为正方形。零值和一值处的参考线以及 1:1 等值线画得较细，并画在数据之下。未给出 `line_size` 时，面板多的图线条较细：4 个面板以内为原宽度，5 到 12 个面板为三分之二，更多时为一半。刻度标签按面板行数减少，去掉末尾的零，互不重叠；图中文字不小于 8 pt，给出更小的 `plot_VB()` 的 `text_size` 或 `plot_compare_metrics()` 的 `label_size` 时也是如此；较长的图例会换行。`plot_compare_metrics()` 画横向的柱，把每根柱的数值写在柱旁，不再旋转，并为这些数值留出空间；`plot_retro()` 在每个面板中为 Mohn's rho 文字留出空间。画点的图在横轴上、以及较矮的分面面板在纵轴上，都在点与面板边框之间留出约一个点半径的距离，点不再被边框截断；设定了 `x_expand` 或图本身设定了扩展范围时除外。点或线上误差线的端帽宽度为横轴取值间隔的四分之一，只有一个时间步时保持较短；柱上误差线的端帽为柱宽的三分之一。因此 `plot_deviance()` 的 `se_width` 和 `plot_compare_residuals()` 的 `errorbar_width` 的默认值由 0.5 和 0.3 改为 `NULL`，即自动选择这一宽度；调用中给出的值照旧使用。`plot_VB()` 生长参数标注的默认大小 `text_size` 由 5 改为 3.5。
- 新函数 `acl_figure_size()` 和 `acl_save_plot()`。`acl_figure_size(plot)` 根据图的版面返回保存该图时建议的宽和高（英寸）：单条时间序列约 8 x 4.5 英寸，带分面的图宽 10 英寸；给出 `width =` 时固定宽度并返回相应的高度。`acl_save_plot(plot, filename)` 按这个尺寸保存图，背景为白色，默认分辨率为 300 dpi。`output = TRUE` 写出的图用它保存，每张图取各自的建议尺寸，不再是 12 x 7 英寸；文档中的代码都以 300 dpi 保存图。

#### 主题辅助函数和新参数

- 新函数 `theme_acl()` 和 `acl_palette()`，ALSCL 现在导出 81 个函数。`theme_acl()` 返回当前设置下包内绘图所用的主题图层（基础主题、文字大小、网格线、标题、分面标签和图例位置），所以 `ggplot(...) + theme_acl()` 可以让你自己的图具有包内绘图的外观。`acl_palette()` 返回当前调色板或指定调色板的颜色，给出 `n` 时返回 `n` 种颜色；给出 `role` 时返回绘图中种群大小、F、补充量、渔获量、线、观测值、平滑曲线和参考线所用的颜色。
- `plot_recruitment()` 和 `plot_catch()` 新增参数 `geom`：取 `"bar"` 或 `"line"` 只作用于本次调用，默认 `NULL` 跟随设置 `bars`。按年龄和按体长的渔获量仍画成线。`plot_recruitment()` 中 `se_type` 的默认值改为 `NULL`，柱上画误差线，线的周围画区间带；2.4.5 画的是区间带。`plot_ridges()` 中 `palette` 的默认值改为 `NULL`：在 standard 调色板下为由浅蓝到深蓝的渐变，在其他调色板下与以前一样为 viridis；`palette = "viridis"` 在两种样式下都给出原来的渐变。

#### 区间和提示

- `extract_estimates()` 和 `summarize_simulations()` 新增参数 `interval`，默认是对数正态区间 `exp(log(estimate) -/+ z * SE / estimate)`，也就是绘图和 `self_test()` 原本使用的区间。因此表格、覆盖率和图给出的是同一个区间，正值数量的区间不会低于零。默认情况下，`extract_estimates()` 的 `conf_low` 和 `conf_high` 列以及 `summarize_simulations()` 的覆盖率与 2.4.5 不同；`interval = "wald"` 给出原来的区间 `estimate -/+ z * SE`。估计值为零时保留 Wald 区间，但下限截在零；估计值为负时保留 Wald 区间。估计值和标准误不变。`self_test()` 现在用同一段代码计算区间；估计值为正时它的结果不变。
- ALSCL 拟合中说明给出的 `log_t0` 对应哪个 t0（`t0 = t0_lower + exp(log_t0)`）的提示，现在只在 `t0_lower` 和 `log_t0` 来自不同地方时给出：一个来自调用的参数，另一个来自输入列表或保存的拟合结果中的 `recipe`。`run_alscl(YTF_example, t0_lower = -1)` 仍然给出这条提示，因为输入列表中保存的 `log_t0 = log(1/60)` 是按 `t0_lower = 0` 选定的，此时对应的 t0 为 -0.983 年。同时保存两者的输入列表（如 `whiting_example`）和同时给出两者的调用不再给出这条提示。正的 `t0_lower` 不低于默认 t0 时的提示不变。

# ALSCL 2.4.5

- `self_test()` keeps the estimate of the source fit as the truth of mean_log_F and mean_log_R in conditional mode, as in 2.4.4, and its help and the model validation article now explain why. At the estimate, the mean parameter of an AR(1) process equals a weighted mean of the fitted process in which the first and last time steps weigh more, not its arithmetic mean, and a refit that recovers the process recovers this weighted mean. A development version after 2.4.4 used the source estimate plus the arithmetic mean of the fitted deviations; that truth compared unlike quantities and reversed the sign of the bias. In a self-test with 20 data sets (YTF_example, ALSCL) the median relative error of mean_log_F was -4.2% against that truth, +12.7% against the source estimate and +7.1% when the arithmetic means of the fitted and refitted log F are compared. The level of F and recruitment is measured by the time series.
- With `structure = list(initial_deviations = "independent")` the recruitment reported for the first time step (`Rec` and its standard error, and so `plot_recruitment()`, `plot_SSB_Rec()`, `extract_estimates()` and the truth of `self_test()`) is the number of the first age class in that step, which includes its initial deviation; it omitted that deviation. The estimates and fits with the default form are unchanged.
- `run_acl()` and `run_alscl()` give a message when `survey_q_age` changes the default start of mean_log_R by `-log(survey_q_age[1])`, and say how to supply a start. The message is given once per call and not with `silent = TRUE`.
- `compare_models()$growth` has been a table with the columns Model, Parameter, Estimate and Meaning since 2.4.4. Code written for the earlier table, such as `cmp$growth$ALSCL`, now stops with an error that shows `subset(cmp$growth, Model == "ALSCL")`, instead of returning NULL. Printing and `write.csv()` are unchanged.
- `plot_VB(fit, se = TRUE)` for an ALSCL fit still draws no interval. Its warning now says how to draw the interval of the figure before 2.4.4: scripts that relied on that interval must add `parameter_curve = TRUE`, which draws the curve computed from Linf, k and t0 with its interval.
- References: the help of `self_test()` lists all authors of Deroba et al. (2015). The help of `survey_catchability()` cites Thompson (1994) only for the confounding of a selectivity that declines at older ages with the natural mortality rate, and Cook (2013) for the survey index alone. The help of `whiting_example` states that `ices$M` and `ices$maturity` equal Tables 22.15 and 22.14 of the WGNSSK 2026 report in every cell.
- `run_alscl()` with `t0_lower` and no supplied start of `log_t0`: the default start is converted so that t0 keeps its default value of 1/60 year, as default correlation starts keep theirs under the symmetric range. It was read as `t0_lower + 1/60`, so with `t0_lower = -1` the fit fixed t0 at -0.98 years without a message. Fits that supply `log_t0`, and fits with the default `t0_lower = 0`, are unchanged.
- `self_test()` divides the error by the absolute value of the truth, so a positive relative error is an overestimate also for a negative truth, such as a negative t0 or correlation. Relative errors of positive truths are unchanged.
- `hindcast_model()` accepts negative fitted correlations of recruitment and F, which `structure = list(correlation_range = "symmetric")` allows; such folds were reported as failed predictions. `profile_model()` drops map entries of an archive saved by 2.4.3 that release a parameter the model does not have, as `refit_model()` and `summary()` do; every grid fit of such an archive failed.
- `project_model()` and `simulate_fit()` reject an older fit without stored diagnostics when one of its stored fields shows a failure (a nonzero convergence code, a gradient of 0.001 or more, a Hessian that is not positive definite or a bound reached); such fits were used with status "unknown". `allow_failed_fit = TRUE` still allows them.
- Whole-number time steps of a quarterly fit are labelled as first quarters ("2004 Q1"), not "Year 2004", in the legend of `plot_retro()` (for example with `peel_step = 4` when the data end in a first quarter) and in the subtitles of `plot_relative_catch()`, `plot_VB()` and `plot_length_at_age()`.
- `plot_self_test()`: with `what = "both"` the figure title follows `font_family`, `title_size` and `title_hjust`, and the new argument `facet_scales` (default `"free_y"`) sets the scales of the time-series panels.
- Failure records of batch fits (class `alscl_fit_error`) have `logLik()`, `nobs()` and `fitted()` methods: `AIC()` and `BIC()` give NA, so a loop over a batch no longer stops at a failed fit. The plots, `extract_estimates()`, `extract_parameters()`, `refit_model()`, `project_model()` and `simulate_fit()` stop on a failure record with its error message, instead of a message about missing metadata.
- `run_acl()`, `run_alscl()`, `retro_model()` and the batch functions give a message when `structure = list(correlation_range = "symmetric")` reads a supplied correlation start on the symmetric scale. For example the `logit_log_R` start of `YTF_example`, a correlation of 0.1 under the default range, becomes a fixed correlation of -0.8; the message names the value and says how to keep it. Not with `silent = TRUE`.
- An ALSCL fit with `t0_lower` different from 0 gives a message when it reads a supplied `log_t0`, with the t0 that the value means. For example `YTF_example` fixes `log_t0 = log(1/60)`, which becomes a t0 of -0.983 years with `t0_lower = -1`. A positive `t0_lower` that is not below the default t0 of 1/60 year also gives a message. `run_acl()`, `run_alscl()`, `refit_model()`, `retro_model()`, `hindcast_model()` and `fit_scenarios()` give a message when a `parameters` list in the call leaves out stored parameter values: the list replaces the stored one, and the message names the values that are no longer used and those that the map still fixes at their defaults. For example `run_alscl(YTF_example, parameters = list(logit_log_R = qlogis(0.2)))` fixes Linf at 55, the default, in place of the stored 60. The note on correlation starts under the symmetric range now says to set the value in the parameters list that the fit uses. Not with `silent = TRUE`.
- `sim_model()` and `sim_alscl()` take `t0_lower`, so replicates generated with a negative t0 can be fitted with the true growth. `simulate_example_data(seed = )` uses the random-number generator of `sim_data()`, so a seed gives the same data in any session; with the default generator the data are unchanged. Restoring a session that uses `RNGversion("3.5.0")` after `sim_data()`, `simulate_fit()` or `self_test()` no longer repeats R's warning about the "Rounding" sampler.
- When every start of a fit fails, the error says whether TMB was built with another Matrix ABI version than that of the installed Matrix package, and gives the remedy, `install.packages("TMB", type = "source")`. Such a TMB binary can make every start fail. This applies to `run_acl()`, `run_alscl()` and the functions that call them. ALSCL now requires TMB 1.9.21 or later, the oldest version used in its checks; earlier versions were allowed but are not covered by the checks. The installation page and the troubleshooting table describe the warning that TMB gives as it loads. The R-CMD-check workflow also checks the package with the previous R release on Windows, and the installation page says what to do when the available TMB is older than 1.9.21.
- A fit whose covariance matrix is not positive definite no longer gives the R warning "NaNs produced" from the calculation of the standard errors. The standard errors are unchanged, with NaN where a variance is negative. The failed numerical checks name the Hessian as before. An example is the fit in the diagnostics article that releases the correlation of F across ages, `cfg$map["logit_log_F_a"] <- list(NULL)` followed by `run_acl(x, map = cfg$map)`.
- Documentation: the help pages of `run_acl()` and `run_alscl()` are regenerated from their source; they still described the first-period recruitment before the change above. The help of `polish` (the second refinement pass), `t0_lower`, `inspect_parameters()` and `extract_parameters()` (the transforms of the symmetric range and of `t0_lower`) and `simulation_to_tables()` (pass `len_border = sm$len_border` when the length bins have unequal widths) is corrected. The R-CMD-check workflow fails when the help pages differ from the roxygen comments. `citation("ALSCL")` gives the model paper and the package (new `inst/CITATION`), and the package description cites the model paper. The README counts seven worked cases. English text uses hyphens for ranges and compounds, and `website/check.py` rejects en and em dashes on English pages and verifies the plot-function, worked-case and chapter counts quoted in the READMEs.

### 2.4.5 · 简体中文

- 条件模式下，`self_test()` 仍以源拟合的估计值作为 mean_log_F 和 mean_log_R 的真值（与 2.4.4 相同），帮助和模型验证文章现在说明了原因。在估计值处，AR(1) 过程的均值参数等于拟合过程的加权平均，其中第一个和最后一个时间步的权重较大，而不是算术平均；重新拟合若找回了这个过程，也就找回了这个加权平均。2.4.4 之后的一个开发版曾以源估计值加上拟合偏差的算术平均作为真值；这个真值比较的不是同一个量，并把偏差的符号弄反了。在 20 套数据的自检中（YTF_example，ALSCL），mean_log_F 的中位相对误差对那个真值为 -4.2%，对源估计值为 +12.7%，比较拟合与重新拟合的对数 F 算术平均时为 +7.1%。F 和补充量的水平由时间序列衡量。
- 取 `structure = list(initial_deviations = "independent")` 时，第一个时间步报告的补充量（`Rec` 及其标准误，因而还有 `plot_recruitment()`、`plot_SSB_Rec()`、`extract_estimates()` 和 `self_test()` 的真值）是该时间步第一个年龄组的尾数，包含它的初始偏差；原来不含这个偏差。估计值和默认形式的拟合不变。
- `survey_q_age` 使 mean_log_R 的默认初值改变 `-log(survey_q_age[1])` 时，`run_acl()` 和 `run_alscl()` 给出一条提示，并说明如何自行给出初值。每次调用只提示一次，`silent = TRUE` 时不提示。
- 自 2.4.4 起，`compare_models()$growth` 是含 Model、Parameter、Estimate 和 Meaning 四列的表。为原来的表编写的代码（如 `cmp$growth$ALSCL`）现在会报错并给出 `subset(cmp$growth, Model == "ALSCL")`，而不是返回 NULL。打印和 `write.csv()` 不变。
- 对 ALSCL 拟合，`plot_VB(fit, se = TRUE)` 仍不画区间。警告现在说明如何画出 2.4.4 之前图中的区间：依赖该区间的脚本必须加上 `parameter_curve = TRUE`，它画出由 Linf、k 和 t0 计算的曲线及其区间。
- 文献：`self_test()` 的帮助列出 Deroba et al. (2015) 的全部作者。`survey_catchability()` 的帮助只在随年龄增大而下降的选择性与自然死亡率相互混淆这一点上引用 Thompson (1994)，只用调查指数的情形引用 Cook (2013)。`whiting_example` 的帮助说明 `ices$M` 和 `ices$maturity` 与 WGNSSK 2026 报告的表 22.15 和表 22.14 逐格相同。
- `run_alscl()` 设了 `t0_lower` 而没有给出 `log_t0` 的初值时，默认初值会换算，使 t0 保持默认值 1/60 年，与对称范围下默认相关系数初值保持原值的做法相同。原来这个初值被读作 `t0_lower + 1/60`，所以 `t0_lower = -1` 时拟合把 t0 固定在 -0.98 年，且没有提示。给出 `log_t0` 的拟合和默认 `t0_lower = 0` 的拟合不变。
- `self_test()` 用真值的绝对值去除误差，所以相对误差为正总表示高估，真值为负（如负的 t0 或相关系数）时也是如此。真值为正时相对误差不变。
- `hindcast_model()` 接受负的补充量和 F 相关系数拟合值，`structure = list(correlation_range = "symmetric")` 允许出现这种值；原来这些折被记为预测失败。`profile_model()` 与 `refit_model()`、`summary()` 一样，去掉 2.4.3 存档中释放模型并不具有的参数的 map 条目；原来这类存档的每个网格拟合都会失败。
- 没有存档诊断信息的旧拟合，若某个存档字段显示失败（收敛码非零、梯度不小于 0.001、Hessian 非正定或参数到达边界），`project_model()` 和 `simulate_fit()` 现在会拒绝它；原来这类拟合以 "unknown" 状态照常使用。`allow_failed_fit = TRUE` 仍可使用它们。
- 季度拟合中取整数的时间步标为第一季度（"2004 Q1"），而不是 "Year 2004"：见 `plot_retro()` 的图例（例如数据止于第一季度、`peel_step = 4` 时），以及 `plot_relative_catch()`、`plot_VB()` 和 `plot_length_at_age()` 的副标题。
- `plot_self_test()`：`what = "both"` 时，总标题遵循 `font_family`、`title_size` 和 `title_hjust`；新参数 `facet_scales`（默认 `"free_y"`）设定时间序列分面的坐标尺度。
- 批量拟合的失败记录（类 `alscl_fit_error`）新增 `logLik()`、`nobs()` 和 `fitted()` 方法：`AIC()` 和 `BIC()` 返回 NA，对批量结果循环时不再停在失败的拟合上。各绘图函数、`extract_estimates()`、`extract_parameters()`、`refit_model()`、`project_model()` 和 `simulate_fit()` 遇到失败记录时给出其错误信息并停止，不再给出缺少元数据之类的提示。
- 取 `structure = list(correlation_range = "symmetric")` 时，若给出的相关系数初值按对称尺度解读，`run_acl()`、`run_alscl()`、`retro_model()` 和批量函数会给出提示。例如 `YTF_example` 的 `logit_log_R` 初值在默认范围下是相关系数 0.1，在对称范围下变成固定的 -0.8；提示给出这个值并说明如何保持原值。`silent = TRUE` 时不提示。
- 设定 `t0_lower` 不为 0 的 ALSCL 拟合读取给出的 `log_t0` 时会给出提示，说明该值对应的 t0。例如 `YTF_example` 固定 `log_t0 = log(1/60)`，取 `t0_lower = -1` 时它对应的 t0 是 -0.983 年。`t0_lower` 为正且不小于默认 t0（1/60 年）时也会给出提示。调用中的 `parameters` 列表漏掉保存的参数值时，`run_acl()`、`run_alscl()`、`refit_model()`、`retro_model()`、`hindcast_model()` 和 `fit_scenarios()` 会给出提示：该列表替换保存的列表，提示列出不再使用的值以及 map 仍把哪些参数固定在默认值上。例如 `run_alscl(YTF_example, parameters = list(logit_log_R = qlogis(0.2)))` 把 Linf 固定在默认值 55，而不是保存的 60。对称范围下相关系数初值的提示现在说明应在拟合使用的 parameters 列表中设定该值。`silent = TRUE` 时不提示。
- `sim_model()` 和 `sim_alscl()` 新增 `t0_lower`，用负 t0 生成的模拟重复可以用真实的生长参数拟合。`simulate_example_data(seed = )` 使用与 `sim_data()` 相同的随机数发生器，同一种子在任何会话中给出相同数据；使用默认发生器时数据不变。会话使用 `RNGversion("3.5.0")` 时，`sim_data()`、`simulate_fit()` 或 `self_test()` 恢复会话设置时不再重复 R 关于 "Rounding" 抽样器的警告。
- 一次拟合的所有初值都失败时，报错信息会说明 TMB 构建时用的 Matrix ABI 版本是否与已安装的 Matrix 不同，并给出解决办法 `install.packages("TMB", type = "source")`。这样的 TMB 二进制包可能使所有初值都失败。这适用于 `run_acl()`、`run_alscl()` 及调用它们的函数。ALSCL 现在要求 TMB 1.9.21 或更高版本，即检查中用过的最早版本；原来也允许更早的版本，但检查不覆盖它们。安装页和故障排查表说明了 TMB 加载时给出的警告。R-CMD-check 工作流还在 Windows 上用上一个 R 发行版检查软件包，安装页说明了可用的 TMB 低于 1.9.21 时的处理办法。
- 协方差矩阵非正定的拟合在计算标准误时不再给出 R 警告“NaNs produced”。标准误不变，方差为负处仍为 NaN。未通过的数值检查仍与以前一样指出 Hessian 的问题。例如诊断一文中放开 F 年龄间相关系数的拟合：`cfg$map["logit_log_F_a"] <- list(NULL)` 之后调用 `run_acl(x, map = cfg$map)`。
- 文档：`run_acl()` 和 `run_alscl()` 的帮助页按源码重新生成；原来仍描述上面那项改动之前的首期补充量。更正了 `polish`（第二轮精修）、`t0_lower`、`inspect_parameters()` 和 `extract_parameters()`（对称范围和 `t0_lower` 的变换）以及 `simulation_to_tables()`（体长组宽度不等时传入 `len_border = sm$len_border`）的帮助。帮助页与 roxygen 注释不一致时，R-CMD-check 工作流会报错。`citation("ALSCL")` 给出模型论文和软件包两条文献（新增 `inst/CITATION`），包描述引用了模型论文。README 中应用案例数改为七个。英文文本中的范围和复合词使用连字符，`website/check.py` 拒绝英文页面中的 en dash 和 em dash，并核对 README 中引用的绘图函数数、应用案例数和章节数。

# ALSCL 2.4.4

- Fixes from a full code review. Default fits keep their estimates; changes that alter results are listed first. Changed results: (1) `sim_model()`, `sim_acl()` and `sim_alscl()` fit each replicate with the natural mortality rate recorded in its file (the default was `M = 0.2`); a supplied `M` that differs is an error unless `allow_M_mismatch = TRUE`. (2) In `retro_model()`, a `mean_log_R` fixed through `map` without a value uses the full-data value in every peel. (3) Interval plots draw lognormal intervals by default (see below). (4) `plot_SSB_Rec()` pairs SSB with recruitment at the youngest fitted age, so quarterly fits with `rec.age = 0.25` use a lag of one quarter, not four, and annual fits with a recruitment age other than 1 use that age. (5) `run_acl()` uses data-based Linf start and bounds when its defaults do not suit the length bins, and for M above 0.7 its default init_Z start is no longer moved onto the upper bound.
- New `structure` argument of `run_acl()`, `run_alscl()` and `retro_model()` selects optional model structures; the default is the original structure, that of the package as first released. `initial_plus_group = "equilibrium"` makes the first-period plus group the sum of all older cohorts at init_Z. For ALSCL, `initial_length = "growth"` builds the first-period lengths at age from the growth transition, `growth_increment = "von_bertalanffy"` uses the von Bertalanffy increment over the time step, and `growth_transition = "bin"` integrates the transition over the source length bin. With `initial_length = "growth"` and `initial_plus_group = "equilibrium"` together, a population with constant recruitment and no fishing stays constant; with the original structure it does not. `sim_cal()` and `sim_data()` take the same list as `params$structure`.
- A map that ties or fixes entries of dev_log_R, dev_log_F or dev_log_N0 is rejected when the matching standard deviation or correlation is estimated, because those estimates were biased (the standard deviation could run to its bound). With these parameters fixed the map is accepted, and the fit lists the arrays in `restricted_random`. Use `F_structure = "year"` for one F deviation per time step.
- The ACL defaults for Linf (start 60, bounds 10 to 100) are replaced by data-based values when they do not suit the length bins, for example tuna lengths in cm: the start is 1.1 times the length below which 99 percent of the summed survey index lies, the upper bound is twice the largest bin midpoint, and the lower bound is not raised above the default. Starting values moved into their bounds are reported (a warning for supplied starts, a message for default starts) and listed in `clamped_starts`. The default init_Z start no longer sits on its upper bound for large M.
- New `start_spread` argument sets the spread of the second and later starts. Fits record `start_summary`; converged starts that differ by more than 2 objective units are added to `diagnostics$issues`. The help pages explain that a single start can stop at a local optimum that passes every numerical check. Sequential multistart fits reuse one TMB object with identical results.
- Fits report the number of zero survey observations treated as missing. Numeric length labels with unequal spacing and no `len_border` give a warning. Logical survey, weight or maturity columns are rejected. `create_parameters()` errors name the unknown parameter and its name in the other model. `read_survey_excel()` stops on Excel error cells (#DIV/0!, #N/A) and names the sheet and cells. `len_lower` and `len_upper` are deprecated in `prepare_alscl_data()`, `retro_model()` and bundles fitted with ACL (they cannot change a fit); `run_alscl()` still accepts them without a warning.
- `sim_data()` and `simulate_example_data(seed = )` no longer change the caller's random-number stream. Replicates record their seed, generator settings and package version, and a replicate ID gives the same data under any session generator. Replicate files are written only after every replicate is valid, with integer names (`sim_rep100000`). A zero AR(1) coefficient no longer warns, `initialize_params()$years` ends at the last observation period, and a discontinuous dome selectivity gives a warning. `simulate_example_data()` reports with `message()`.
- Results of `sim_model()`, `sim_acl()` and `sim_alscl()` no longer hold the TMB object (about 0.9 GiB per ALSCL replicate); use `refit_model()` when one is needed. New `simulation_to_tables()` converts a `sim_data()` replicate to fitting tables. `summarize_simulations()` also returns `summary_converged` and `failures`. Failure records of batch fits have class `alscl_fit_error` with print, summary, coef and vcov methods.
- `print()`, `summary()`, `extract_parameters()` and `refit_model()` work again on assessments saved by 2.4.3. A fit has one numerical-screen verdict in all summaries. `save_assessment(x = )` keeps the observations and time metadata of an older fit; archives use RDS version 3. `vcov()` returns NULL when the covariance is not finite or not positive definite. New `fitted()`, `logLik()` (so `AIC()` and `BIC()`) and `nobs()` methods. `extract_estimates()` has a new last column `extrapolated` for terminal-period F and catch, which no observation informs.
- `retro_model()`: new `peel_step` (for example 4 for annual peels of a quarterly model); per-fit warnings in `fit_diagnostics$warnings`; `retro_acl(x, 3)` is accepted; the full fit runs in the same batch as the peels; delta-method standard errors that the retrospective does not use are skipped (also in `hindcast_model()` without `save_fits`). `plot_retro()` draws fits that failed the numerical screen with dashed lines, keeps fits without estimates in the legend, keeps colours with the peel and labels quarterly peels as "2001 Q4".
- `compare_models()` records `delta_aic`, `aic_threshold` and `reason`, and reports a failed fit as such. A bundle whose `fit_config` has an entry for one model can be fitted with the other; misplaced top-level fitting arguments give a warning. `check_fit()` describes the QQ reference correctly: standardized conditional residuals have a standard deviation below 1 under a correct model.
- Plots: intervals of abundance, biomass, SSB, recruitment, catch and fishing mortality are lognormal by default, `exp(log(estimate) +/- 1.96 * SE / estimate)`, and cannot fall below zero; use `interval = "wald"` or `acl_theme_set(interval = "wald")` for the previous interval. Age panels and axes show fitted ages and mark the plus group ("Age 15+"). `plot_compare_F_ts()` gains `basis = "age"` for a common age basis. A global `x_breaks` applies only to axes it lies on. Faceted survey plots no longer overprint year labels. Error bars are opaque by default. `plot_ridges()` has one figure title and quarter labels. Shared F is drawn as one panel. Labels state the time basis of F and spell out SSB. `acl_theme_set()` rejects unsupported settings.
- Speed and infrastructure: the compile cache key includes the platform and C++ settings and builds are installed atomically (existing persistent caches are rebuilt once). `sd_cores = "auto"` respects `SLURM_CPUS_PER_TASK` and `options(mc.cores)` and avoids forking with a threaded BLAS. Sequential batch fits use the session's `sd_cores`. A malformed speed option stops the fit with a message that names it. Diagnostics report unfinished refinement and standard deviations close to zero. Socket workers stop when they load a different TMB version. Internal options `ALSCL.se_level` and `ALSCL.delta_method` are available.
- The development version is 2.4.3.9000. `reshape2` and `cowplot` are no longer required. The built package no longer contains unused figures. Documentation states that outputs are on the scale of the survey index unless the index is absolute, corrects the `growth_step` default and the description of process maps, and maintainer scripts check that the loaded package has the code of the checkout.
- Tests compare the joint likelihood, the growth transition matrix, the population dynamics and Mohn's rho with independent R implementations, check that the operating models reproduce the templates, and fit `YTF_example` to check recovery of the simulated truth.
- `structure` has a fifth setting, `correlation_range`, for ACL and ALSCL. `"positive"` (default) keeps the AR(1) correlations of recruitment and F between 0 and 1, the logistic transform of the `logit_*` parameters. `"symmetric"` lets them lie between -1 and 1 (2 * logistic - 1), so a correlation of zero is no longer a boundary in the numerical checks and a negative correlation can be estimated. Under `"symmetric"` a correlation rho is `qlogis((rho + 1) / 2)` on the optimizer scale; default starts keep their natural value, and `inspect_parameters()`, `extract_parameters()`, `profile_model()` and `simulate_fit()` use the same transform. Use it when recruitment has no or negative autocorrelation: with the default range such a fit runs to the lower boundary and fails the numerical checks.
- `structure` accepts the name of a set: `"original"` or `"von_bertalanffy"`. `"original"` is the default structure: the structure of the package as first released, which implements the model of Zhang and Cadigan (2022). Two details of its growth increment are in the code and not in the paper: the lengths at which the logistic increment is 50% and 95% of its maximum (0.5 Linf and 0.05 Linf) and the multiplication of the increment by the time step. `"von_bertalanffy"` selects `growth_increment = "von_bertalanffy"`, `growth_transition = "bin"`, `initial_length = "growth"` and `initial_plus_group = "equilibrium"` together (for ACL, the plus-group setting). A list can name a set and add settings, for example `list(set = "von_bertalanffy", correlation_range = "symmetric")`. `"published"` and `"consistent"` are accepted as the earlier names of `"original"` and `"von_bertalanffy"`. Use the four settings together: in simulation tests with quarterly time steps and 5 cm length bins, fits with only some of them failed the numerical checks or were strongly biased. `"von_bertalanffy"` is also a value of the single setting `growth_increment`. `structure = list(growth_increment = "von_bertalanffy")` changes one setting, and `structure = "von_bertalanffy"` changes all four. An ALSCL fit whose `structure` list changes one, two or three of the four settings gives a message that names the settings left at their original values (not with `silent = TRUE`; `fit_scenarios()`, `hindcast_model()` and `retro_model()` give it once per call). A list that names the set and replaces one of its settings, for example `list(set = "von_bertalanffy", growth_transition = "midpoint")`, gives no message. `run_alscl()` stores `growth_check`. When growth under `growth_transition = "midpoint"` stops below 90% of the estimated Linf, that is, when fish stay in a length bin with a probability of at least 0.99 per time step, the fit reports it in a message and `summary()` prints it. A fit that would fail the gradient check (largest component 0.001 or more) gets a second pass of refinement steps. This pass accepts a step that lowers the gradient when the objective rises by no more than its working precision, which matters when the likelihood is very sharp in one parameter, such as Linf under the von Bertalanffy increment. Fits that pass the gradient check after the first pass are unchanged.
- New argument `t0_lower` (default 0) of `run_alscl()` and `retro_model()`. ALSCL uses t0 = t0_lower + exp(log_t0), so a negative t0 can be fixed or estimated, for example with `t0_lower = -1` and `parameters = list(log_t0 = log(t0 + 1))`. Reported t0 values are on the natural scale. In an input bundle, store it under `fit_config$alscl`.
- ALSCL F at age is shown for every age, including the plus group, and for every period: by `extract_estimates(fit, "FA")`, by `plot_fishing_mortality(type = "age")` without intervals and by `plot_compare_F_ts(basis = "age")`. The fitted report (`fit$report$FA`) is unchanged and holds the ages before the plus group and the periods before the last, with standard errors; the other cells are computed from the reported numbers at length and age by the same formula and have no standard errors, so plots with intervals keep the reported cells. `extract_estimates()` marks the terminal-period rows of FA as `extrapolated`. When the last periods have no positive survey observation, it also marks F and catch from the last period with an observation onwards.
- `extract_estimates()` accepts `N_at_age` as an alias of `NA` (numbers at age), because a table labelled "NA" loses the label when it is written to a CSV file and read back with the defaults of `read.csv()`.
- New argument `random_numbers` of `initialize_params()`. With `"by_process"`, `sim_data()` draws recruitment, F, initial numbers and survey errors from separate streams with a fixed number of draws each, so scenarios that differ in one process share the random numbers of the others. `"sequential"` (default) draws as before. The two settings give different data for the same replicate ID, and each replicate records the setting in `provenance$random_numbers`.
- Changed results: `YTF_example$fit_config` fixes the standard deviation of log F at the marginal SD of the generating AR(1) process, F_sd / sqrt(1 - F_ar^2) = 0.302, for both models; it was the innovation SD 0.2. The data tables are unchanged. Fits of `YTF_example` with its stored configuration change: the ACL and ALSCL objectives are -335.14 and -28.59 (were -335.69 and 22.29) and the AIC difference is 613.09 (was 715.96). The tables and figures of the documentation were regenerated, and the articles quote the new values.
- `plot_retro()` labels quarterly terminal periods ("2004 Q4") also when `peel_step` is above 1. The lower bound of a lognormal interval never falls below zero for a nonnegative estimate. `plot_compare_F_ts(basis = "age")` stops when the two fits have different time steps. `plot_pla()` labels the axis "Age group" for a result without age metadata. `sim_model()`, `sim_acl()` and `sim_alscl()` read replicate files written under their earlier names (`sim_rep1e+05`). `profile_model()` reports the same numerical verdict as `summary()` for older fits. Help pages of the exported functions have examples that run in the package checks.
- Natural mortality and survey catchability accept more forms in `run_acl()`, `run_alscl()`, `retro_model()`, `hindcast_model()`, `fit_scenarios()`, `refit_model()` and input bundles. Fits that do not use them are unchanged. `M` can be a single number, a matrix with one row per age class and one column per time step (or one column used for every time step), or, for ALSCL, a numeric vector with one value per length bin. The `dim` attribute tells the last two apart: M by age that is constant over time is `matrix(M_at_age, ncol = 1)`. With M by age or by length in ALSCL, F at age is total mortality at age minus the mean of M weighted by numbers at length, `ZL` is F at length plus the mean of M weighted by numbers at age, and the report holds the rates as `M_LAY`. New `lorenzen_M()` returns M by length as `M_ref * (length / L_ref)^exponent` with a default exponent of -1 (Lorenzen 2022; Lorenzen et al. 2022). New argument `survey_q` supplies survey catchability directly, as a vector by length or a matrix by length and time step (for example after a change of survey gear), in place of `sel_L50` and `sel_L95`, which now default to `NULL`; supplying both is an error. New `survey_catchability()` computes logistic and dome-shaped curves for `survey_q`. New argument `survey_q_age` is a survey catchability multiplier by age; when it is supplied, the default start of `mean_log_R` is raised by `-log(survey_q_age[1])`. `project_model()` accepts future M by age and requires it when the fitted M varies over time. `summary()` and `print()` name the non-default input forms. `plot_compare_selectivity()` draws the supplied catchability. Simulation functions keep a single M and say so in their error. M, `survey_q` and `survey_q_age` are assumptions: the survey index does not inform the split of total mortality into fishing and natural mortality, nor the level or the descending part of survey catchability.
- Fit diagnostics. The numerical screen now fails a fit in which a parameter is at its limit in practice although it has not reached an optimizer bound: `log_t0` below -10 (ALSCL; t0 equals `t0_lower`), the logarithm of a standard deviation below -9 (a variance of zero), or a logit correlation with an absolute value above 15. Such fits passed the screen before, so their verdict changes; fits saved by earlier versions keep their stored verdict. `diagnostics$limit_parameters` lists these parameters with their values on the natural scale, and `diagnostics$advice` says what to do (fix the parameter with `map` at a chosen value and refit; for a correlation at zero, use `structure = list(correlation_range = "symmetric")`). `diagnostics$plausibility` lists notes that do not change the verdict: the mean length of recruits lies more than two length-bin widths below the lower border of the second length bin; the estimated standard deviation of the observation error on the log scale is above 0.9; an estimated cv_len or cv_grow is above 0.3; the estimated initial total mortality rate is below the smallest natural mortality rate. The thresholds are in `diagnostics$check_thresholds`. The messages of a fit, `summary()` and `print()` show the advice and the notes. `diagnose_model()` reports their numbers, and `summarize_simulations()` has the failure reason "parameter at its limit in practice".
- A fit with one start (`nstarts = 1`, the default) gives a message, unless `silent = TRUE`, that a single start can stop at a local optimum and that at least three starts with a wider `start_spread` are recommended for results that will be reported. Functions that run several fits give the message once per call. The default number of starts is unchanged.
- `run_acl()`, `create_parameters()` and `retro_model()` have the new argument `bounds = c("default", "wide")`. `"wide"` gives ACL the bounds of ALSCL for the initial total mortality rate (upper bound 10 instead of 1), the mean fishing mortality rate (2 instead of 1), the standard deviations of the initial numbers at age and of recruitment (10 instead of 1) and the von Bertalanffy growth rate k (0.05 to 2 instead of 0.1 to 1 per year). The default bounds are unchanged. An ACL fit that stops at one of the default upper bounds is told about this argument, and a fit in which t0 stops at its upper bound is told what the bound means.
- New outputs for comparing a fit with age readings and with external assessments, all computed from a fitted or saved result. `length_at_age()` returns the mean and standard deviation of length for each age class and time step, in the population and as the survey sees it (numbers at length multiplied by survey catchability at length). Use it to compare growth: in ALSCL, Linf, k and t0 set the growth increment at length and the length of recruits and are not the parameters of a von Bertalanffy curve of mean length at age. `ssb_at_age()` returns spawning stock biomass from a maturity ogive by age (vector, or matrix by age and time step) and biomass at age, next to the model SSB from maturity at length; mean weight at age can be supplied. `relative_catch()` returns catch in numbers and in weight divided by its mean over the time steps; a fit to survey data alone has no information on the absolute level of catch or F, which depend on the assumed natural mortality rate and survey catchability, so only the trend should be compared with reported catch. Changed output of `compare_models()`: `growth` lists the parameters in a separate block of rows for each model with their meaning (columns Model, Parameter, Estimate, Meaning) instead of one column per model; the new element `length_at_age` holds mean length at age of both fits; the catch rows of `correlation` are labelled "CN (relative)" and "CB (relative)" and have no `Ratio_Mean`; catch in weight of an ACL fit is now included.
- Documentation: the model principles article has the new section "Differences between the package and the paper". It covers the marginal standard deviations of the F and recruitment processes (Equation 7 of Zhang and Cadigan 2022 uses the innovation variance), the standard deviation of the F process that is fixed by default, the two lengths of the logistic growth increment, the multiplication of the increment by the time step, and the deviations of the initial numbers at age that accumulate over ages. The articles, the function reference and the manuals describe the inputs, checks and outputs of the five entries above, and state that the level of F from a fit to survey data depends on the assumed natural mortality rate and survey catchability.
- New data set `whiting_example`: the survey index by length and year of North Sea whiting from the quarter 1 hauls of the North Sea International Bottom Trawl Survey, 1983 to 2026 (18 length bins of 2 cm, 44 years), with weight and maturity at length, the settings of a fit of ACL and ALSCL, and three tables for checks that do not enter a fit: mean length and index at age from age readings, the natural mortality rate and maturity at age of the ICES assessment, and the results of that assessment. The data are derived from the ICES Database of Trawl Surveys (DATRAS), the ICES Stock Assessment Database and ICES (2026) under CC BY 4.0; `?whiting_example` gives the citations. New case study "What can a fit to a real survey be used for?" fits both models to these data with several starts, follows the advice of the numerical checks, compares the fits with the age readings and the assessment, and refits with natural mortality by age and year and with a survey catchability that declines with length.
- Plots of mean length at age, relative catch and the fixed inputs of a fit. Estimates are unchanged. Changed default figures: for an ALSCL fit, `plot_VB()` now shows mean length at age calculated from the fitted numbers by length bin and age class (`length_at_age()`, population basis, mean over the time steps) and has no annotation of Linf and k. It showed the curve computed from Linf, k and t0, which in ALSCL set the growth increment at length and the mean length of recruits and are not the parameters of a von Bertalanffy curve of mean length at age. `parameter_curve = TRUE` adds that curve as a dashed reference line, named in the legend and explained in the caption, with its annotation and, with `se = TRUE`, its interval; `se = TRUE` without it gives a warning and the estimate only, because the model reports no standard error for mean length at age from the fitted numbers; scripts that relied on the interval of the earlier figure must add `parameter_curve = TRUE`. The figure of an ACL fit, the von Bertalanffy curve, is unchanged. The left panel of `plot_compare_growth()` now compares mean length at age of the two fits on one basis (ACL from its age-length key, ALSCL from its fitted numbers), and its subtitle states the basis and the time steps and no longer lists Linf and k of the two models. It drew one curve from the growth parameters of each model. The right panel shows, for an ALSCL fit, the proportion of each age class in each length bin from the fitted numbers. In both functions `age_range` now selects age classes for these values and may start before t0, and a result without ages, time steps, length-bin midpoints or, for ALSCL, numbers by length and age gives an error. Both functions have the new arguments `observed` (mean length at age from age readings, drawn as points with an optional standard deviation or interval), `basis` (`"population"`, or `"survey"` for a comparison with age readings of fish caught in the survey) and `years`. New functions: `plot_length_at_age()` draws mean length at age by time step, with optional age readings by time step; `plot_relative_catch()` draws the model catch in numbers or in weight divided by its mean, with an optional reported catch series divided by its mean over the same time steps; `plot_natural_mortality()` and `plot_survey_catchability()` draw the natural mortality rate and the survey catchability that a fit used. The new arguments `maturity_at_age` and `weight_at_age` of `plot_SSB()` add the SSB from a maturity ogive by age (`ssb_at_age()`); without them the figure is unchanged. The theme has title and label keys for the new figures, and the default title of `plot_compare_growth()` is "Mean length at age".
- New setting `initial_deviations` of the `structure` argument of `run_acl()` and `run_alscl()`, for ACL and ALSCL. `"cumulative"` (default) keeps the deviations of the initial numbers at age accumulated over age classes, as before. `"independent"` gives every age class, the first included, its own deviation, as in Equation 11 of Zhang and Cadigan (2022); `dev_log_N0` then has `nage` entries, and the setting is stored in the `structure` element of the fit. The setting is not part of the set `"von_bertalanffy"` and combines with `initial_plus_group` and `initial_length`. `sim_data()` generates either form when `pa$structure` sets it, `simulate_fit()` draws new deviations in the form of the fit, and `sim_model()` and `sim_acl()` have a new argument `structure`. Default fits and simulated data are unchanged. In a simulation test (`"flatfish"` preset without burn-in, standard deviation of the initial deviations 0.4, 20 data sets per form) the form of the estimation model changed the errors of SSB, recruitment and F little, the standard deviation was estimated at zero in 40% to 55% of the fits with the cumulative form and in 25% to 30% with the independent form, and the objective did not identify the generating form. The section "Differences between the package and the paper" of the model principles article gives these results and refits of Norway pout, dab and whiting.
- New function `self_test()` checks whether a fitted model can estimate its parameters from data like the observed ones. It simulates data sets from the fit with `simulate_fit()`, either keeping the fitted population (`process = "conditional"`) or drawing new recruitment, F and initial deviations from their estimated distribution (`"resample"`), refits the same model with the settings of the fit to each data set on parallel workers, starting from the starting values of the fit (default) or from its estimates (`start = "estimates"`), and compares the estimates with the values used to simulate them. It returns, for each refit, the numerical checks and the relative errors of SSB, recruitment, F and the estimated parameters, and over the refits the median relative error, the median absolute relative error, the share of refits that pass the numerical checks and the coverage of the approximate 95% intervals. `print()` and `summary()` show these summaries, and `plot_self_test()` draws the relative errors by year with a percentile band. A self-test does not test the assumed natural mortality rate, survey catchability or growth form. The model validation article has a new section with an example. Fits and estimates are unchanged.
- Draw single estimates as points with error bars when intervals are requested. Keep the full length range in ridge panels and the full time range in mean-residual comparisons when boundary observations are missing. Validate ridge-height multipliers; add rendering regression tests and bilingual examples without gridlines.
- Keep gaps in mean-residual comparison lines and observed ridge polygons, show isolated observations, and align ridge panels and time colors. Support Brewer palettes for two-period results; add rendering regression tests and refresh affected figures without gridlines.
- Use the checked parallel Hessian during optimizer refinement where forked processes are selected, with sequential fallback and per-step method records. Simulate fitted processes without constructing unused derivative tapes; fitting interfaces and model equations are unchanged.
- Revised some wording to make the documentation more precise.
- Compare positive survey observations cell by cell before reporting fit metrics or choosing a model by AIC. Protect archives from overlapping writes to the same path.
- Check every map name, including named NULL releases, and normalize unused factor levels before fitting. Preflight and fitting now validate the same optimizer controls.
- Preserve small positive probabilities in the simulated age-length key and growth transitions. In age-based simulations, average dome-shaped fishery selectivity over length at each age.
- Show isolated survey observations and residuals as points and keep gaps in observed lines and trends. Preserve scientific-notation length labels and use the fitted ages on ACL fishing mortality heatmaps.
- Preserve an actually converged optimization pass when a numerically equivalent restart reports false convergence; retain all original pass records and still select materially lower objectives.
- Retain optimizer messages, selected passes and refinement evidence in retrospective diagnostics; missing legacy records remain missing.
- Preserve native numeric precision when survey, weight or maturity tables mix numeric, text and factor columns; use the same conversion in diagnostics and reject complex cells.
- Require one-dimensional real numeric time coordinates and quantity vectors in simulation summaries; reject matrices and arrays before they can be recycled into misleading statistics.
- Validate retrospective plot/silent flags before fitting. Reject plots without any finite time/estimate pair while retaining gaps in partially observed series.

### 2.4.4 · 简体中文

- 完整代码审查后的修复。默认拟合的估计值不变；会改变结果的改动列在前面。结果有变的地方：(1) `sim_model()`、`sim_acl()` 和 `sim_alscl()` 用每个重复文件中记录的自然死亡率拟合（原默认 `M = 0.2`）；给定的 `M` 与记录不同时报错，除非 `allow_M_mismatch = TRUE`。(2) `retro_model()` 中，通过 `map` 固定但未给值的 `mean_log_R` 在每个 peel 中都使用全数据的值。(3) 区间图默认绘制对数正态区间（见下）。(4) `plot_SSB_Rec()` 按最小拟合年龄配对 SSB 与补充量，`rec.age = 0.25` 的季度拟合滞后一个季度，而不是四个；补充年龄不为 1 的年度拟合按该年龄滞后。(5) ACL 的 Linf 默认值不适合体长组时，`run_acl()` 使用按数据推导的起点和边界；M 大于 0.7 时，init_Z 的默认起点不再被移到上界。
- `run_acl()`、`run_alscl()` 和 `retro_model()` 新增 `structure` 参数，用于选择可选的模型结构；默认为原始结构，即本包最初发布时的结构。`initial_plus_group = "equilibrium"` 使第一期的 plus group 等于在 init_Z 下所有更老世代之和。ALSCL 另有三项：`initial_length = "growth"` 由生长转移推算第一期各年龄的体长分布，`growth_increment = "von_bertalanffy"` 采用一个时间步长内的 von Bertalanffy 增量，`growth_transition = "bin"` 在原体长组内对转移概率积分。同时使用 `initial_length = "growth"` 和 `initial_plus_group = "equilibrium"` 时，补充量恒定且无捕捞的种群保持不变；原始结构做不到这一点。`sim_cal()` 和 `sim_data()` 通过 `params$structure` 接受同一列表。
- map 把 dev_log_R、dev_log_F 或 dev_log_N0 的元素设为共享值或固定值时，如果对应的标准差或相关系数仍在估计，现在会报错，因为这些估计有偏（标准差可能落到边界）。这些参数固定时仍然接受，拟合结果在 `restricted_random` 中列出涉及的数组。每个时间步长只用一个 F 偏差时，请用 `F_structure = "year"`。
- ACL 的 Linf 默认值（起点 60，边界 10 到 100）不适合数据的体长组时（例如以 cm 计的金枪鱼体长），改用按数据推导的值：起点为累计调查指数 99% 处体长的 1.1 倍，上界为最大体长组中点的 2 倍，下界不高于原默认值。被移入边界的起点会报告（用户给定的起点给出警告，默认起点给出提示），并列在 `clamped_starts` 中。M 较大时，init_Z 的默认起点不再落在上界。
- 新增 `start_spread` 参数，控制第二个及之后起点的离散程度。拟合结果记录 `start_summary`；收敛的起点之间目标函数相差超过 2 时，写入 `diagnostics$issues`。帮助页说明单个起点可能停在通过全部数值检查的局部最优。顺序多起点拟合共用一个 TMB 对象，结果完全相同。
- 拟合时报告被当作缺失的零观测个数。数值型体长标签间距不等且未提供 `len_border` 时给出警告。拒绝逻辑型的调查、体重或成熟度列。`create_parameters()` 的报错指出未知参数名及其在另一模型中的名称。`read_survey_excel()` 遇到 Excel 错误单元格（#DIV/0!、#N/A）时停止，并指出工作表和单元格。`len_lower` 和 `len_upper` 在 `prepare_alscl_data()`、`retro_model()` 和用 ACL 拟合的数据包中已弃用（它们不会改变拟合结果）；`run_alscl()` 仍接受它们且不给出警告。
- `sim_data()` 和 `simulate_example_data(seed = )` 不再改变调用者的随机数流。每个重复记录种子、随机数发生器设置和包版本，相同的重复编号在任何会话设置下给出相同数据。全部重复通过检查后才写文件，文件名为整数形式（`sim_rep100000`）。AR(1) 系数为零时不再出现警告，`initialize_params()$years` 结束于最后一个观测期，穹顶形选择性不连续时给出警告。`simulate_example_data()` 改用 `message()` 报告。
- `sim_model()`、`sim_acl()` 和 `sim_alscl()` 的结果不再保存 TMB 对象（每个 ALSCL 重复约 0.9 GiB）；需要时用 `refit_model()`。新增 `simulation_to_tables()`，把一个 `sim_data()` 重复转换为拟合用的表。`summarize_simulations()` 另外返回 `summary_converged` 和 `failures`。批量拟合的失败记录属于 `alscl_fit_error` 类，有 print、summary、coef 和 vcov 方法。
- 对 2.4.3 保存的评估结果，`print()`、`summary()`、`extract_parameters()` 和 `refit_model()` 恢复可用。各处汇总对同一拟合只给出一个数值检查结论。`save_assessment(x = )` 保留旧拟合的观测数据和时间信息；存档使用 RDS 第 3 版。协方差非有限或非正定时，`vcov()` 返回 NULL。新增 `fitted()`、`logLik()`（因此可用 `AIC()` 和 `BIC()`）和 `nobs()` 方法。`extract_estimates()` 新增最后一列 `extrapolated`，标出没有观测支持的末期 F 和渔获量。
- `retro_model()`：新增 `peel_step`（例如季度模型按年剥离时设为 4）；各拟合的警告记录在 `fit_diagnostics$warnings`；接受 `retro_acl(x, 3)`；全数据拟合与各 peel 在同一批中运行；跳过回溯用不到的 delta 方法标准误（`hindcast_model()` 不保存拟合时同样跳过）。`plot_retro()` 用虚线绘制未通过数值检查的拟合，图例保留没有估计值的拟合，颜色随 peel 固定，季度 peel 标为"2001 Q4"。
- `compare_models()` 记录 `delta_aic`、`aic_threshold` 和 `reason`，并如实报告失败的拟合。`fit_config` 只含一个模型设置的数据包可以用另一个模型拟合；放错位置的顶层拟合参数给出警告。`check_fit()` 正确说明 QQ 图的参照：模型正确时，标准化条件残差的标准差小于 1。
- 绘图：丰度、生物量、SSB、补充量、渔获量和捕捞死亡率的区间默认为对数正态区间 `exp(log(estimate) +/- 1.96 * SE / estimate)`，不会低于零；用 `interval = "wald"` 或 `acl_theme_set(interval = "wald")` 恢复原区间。年龄分面和坐标轴显示拟合年龄，并标出 plus group（"Age 15+"）。`plot_compare_F_ts()` 新增 `basis = "age"`，在共同的年龄基础上比较。全局 `x_breaks` 只作用于包含这些值的坐标轴。分面调查图的年份标签不再重叠。误差线默认不透明。`plot_ridges()` 只有一个总标题，并使用季度标签。共享 F 只画一个分面。标签注明 F 的时间基准，SSB 写出全称。`acl_theme_set()` 拒绝不支持的设置。
- 速度与基础设施：编译缓存的键包含平台和 C++ 设置，编译结果以原子方式安装（已有的持久缓存会重建一次）。`sd_cores = "auto"` 遵守 `SLURM_CPUS_PER_TASK` 和 `options(mc.cores)`，使用多线程 BLAS 时不 fork。顺序批量拟合使用会话的 `sd_cores`。速度选项写错时，拟合停止并指出该选项。诊断报告未完成的收尾和接近零的标准差。socket worker 加载的 TMB 版本与主进程不同时停止。提供内部选项 `ALSCL.se_level` 和 `ALSCL.delta_method`。
- 开发版本号为 2.4.3.9000。不再依赖 `reshape2` 和 `cowplot`。构建的包不再包含未使用的图片。文档说明：除非指数是绝对丰度，输出都在调查指数的尺度上；更正了 `growth_step` 默认值和过程偏差 map 的说明；维护脚本会检查已加载的包与当前代码一致。
- 测试用独立的 R 实现核对联合似然、生长转移矩阵、种群动态和 Mohn's rho，检查操作模型与模板一致，并拟合 `YTF_example` 检查能否恢复模拟真值。
- `structure` 新增第五项设置 `correlation_range`，ACL 和 ALSCL 都可使用。`"positive"`（默认）使补充量和 F 的 AR(1) 相关系数在 0 和 1 之间，是 `logit_*` 参数的 logistic 变换。`"symmetric"` 使相关系数在 -1 和 1 之间（2 * logistic - 1），因此相关系数为零在数值检查中不再是边界，也可以估计负相关。`"symmetric"` 下相关系数 rho 在优化器尺度上为 `qlogis((rho + 1) / 2)`；默认起点保持原来的自然尺度取值，`inspect_parameters()`、`extract_parameters()`、`profile_model()` 和 `simulate_fit()` 使用同一变换。补充量没有自相关或呈负自相关时请使用它：默认范围下这样的拟合会落到下界，无法通过数值检查。
- `structure` 可以取一组设置的名称：`"original"` 或 `"von_bertalanffy"`。`"original"` 是默认结构，即本包最初发布时的结构，它实现了 Zhang 和 Cadigan (2022) 的模型。它的生长增量有两处细节只在代码里，论文没有给出：logistic 增量等于最大值 50% 和 95% 时的体长（0.5 Linf 和 0.05 Linf），以及增量乘以时间步长。`"von_bertalanffy"` 同时选用 `growth_increment = "von_bertalanffy"`、`growth_transition = "bin"`、`initial_length = "growth"` 和 `initial_plus_group = "equilibrium"`（ACL 只有 plus group 一项）。列表可以先指定一组设置再追加，例如 `list(set = "von_bertalanffy", correlation_range = "symmetric")`。`"published"` 和 `"consistent"` 是 `"original"` 和 `"von_bertalanffy"` 以前的名称，仍然可以使用。四项设置要一起使用：在季度时间步、组宽 5 cm 的模拟检验中，只用其中一部分的拟合不能通过数值检查或有很大偏差。`"von_bertalanffy"` 也是单项设置 `growth_increment` 的一个取值：`structure = list(growth_increment = "von_bertalanffy")` 只改一项，`structure = "von_bertalanffy"` 四项都改。ALSCL 拟合的 `structure` 列表只改了四项中的一项、两项或三项时，拟合给出一条提示，列出仍为原始取值的设置（`silent = TRUE` 时不显示；`fit_scenarios()`、`hindcast_model()` 和 `retro_model()` 每次调用只提示一次）。先指定这组设置再替换其中一项的列表，例如 `list(set = "von_bertalanffy", growth_transition = "midpoint")`，不给提示。`growth_transition = "midpoint"` 下，如果生长在 Linf 估计值的 90% 以下停止（个体每个时间步留在某个体长组的概率不低于 0.99），`run_alscl()` 给出提示，`summary()` 也会显示，拟合结果中保存 `growth_check`。不能通过梯度检查的拟合（最大梯度分量不低于 0.001）会再做一轮精修。这一轮在目标函数的上升不超过其计算精度时接受能降低梯度的步长；似然在某个参数方向上非常陡时需要这样做，例如 von Bertalanffy 增量下的 Linf。第一轮之后已通过梯度检查的拟合不变。
- `run_alscl()` 和 `retro_model()` 新增参数 `t0_lower`（默认 0）。ALSCL 使用 t0 = t0_lower + exp(log_t0)，因此可以固定或估计负的 t0，例如设 `t0_lower = -1` 和 `parameters = list(log_t0 = log(t0 + 1))`。报告的 t0 在自然尺度上。在数据包中请把它存在 `fit_config$alscl` 之下。
- ALSCL 的年龄别 F 现在覆盖每个年龄（包括 plus group）和每个时期：`extract_estimates(fit, "FA")`、不带区间的 `plot_fishing_mortality(type = "age")` 以及 `plot_compare_F_ts(basis = "age")` 都如此。拟合报告（`fit$report$FA`）没有变化，包含 plus group 之前的年龄和最后一期之前的时期，并带有标准误；其余单元格按同一公式由报告的体长—年龄别尾数算出，没有标准误，因此带区间的图只显示报告中的单元格。`extract_estimates()` 把 FA 的末期各行标为 `extrapolated`。最后几期没有正的调查观测时，从最后一个有观测的时期起的 F 和渔获量也会被标记。
- `extract_estimates()` 接受 `N_at_age` 作为 `NA`（年龄别尾数）的别名，因为标签为 "NA" 的表写入 CSV 文件后，用 `read.csv()` 的默认设置读回时会丢失标签。
- `initialize_params()` 新增参数 `random_numbers`。取 `"by_process"` 时，`sim_data()` 从各自独立、抽取次数固定的随机数流中抽取补充量、F、初始尾数和调查误差，因此只在一个过程上不同的情景在其他过程上使用相同的随机数。`"sequential"`（默认）与以前相同。两种设置对同一重复编号给出不同的数据，每个重复把所用设置记录在 `provenance$random_numbers` 中。
- 结果有变：`YTF_example$fit_config` 把两个模型对数 F 的标准差固定在生成数据的 AR(1) 过程的边际标准差 F_sd / sqrt(1 - F_ar^2) = 0.302；原来是新息标准差 0.2。数据表没有变化。用保存的配置拟合 `YTF_example` 的结果因此改变：ACL 和 ALSCL 的目标函数值为 -335.14 和 -28.59（原为 -335.69 和 22.29），AIC 之差为 613.09（原为 715.96）。文档中的表格和图已重新生成，文章引用的是新值。
- `peel_step` 大于 1 时，`plot_retro()` 也把季度末期标为 "2004 Q4" 这样的形式。估计值非负时，对数正态区间的下限不会低于零。两个拟合的时间步长不同时，`plot_compare_F_ts(basis = "age")` 停止。结果没有年龄元数据时，`plot_pla()` 的坐标轴标签为 "Age group"。`sim_model()`、`sim_acl()` 和 `sim_alscl()` 能读取以早期名称（`sim_rep1e+05`）写出的重复文件。对旧拟合，`profile_model()` 给出的数值检查结论与 `summary()` 一致。导出函数的帮助页带有在包检查中实际运行的示例。
- `run_acl()`、`run_alscl()`、`retro_model()`、`hindcast_model()`、`fit_scenarios()`、`refit_model()` 和输入列表中的自然死亡率和调查可捕性可以取更多形式。不使用这些形式的拟合结果不变。`M` 可以是一个数，一个每个年龄组一行、每个时间步一列的矩阵（或只有一列并用于所有时间步），或者（仅 ALSCL）每个体长组一个值的数值向量。后两种形式由 `dim` 属性区分：不随时间变化的年龄别 M 写作 `matrix(M_at_age, ncol = 1)`。ALSCL 中 M 按年龄或按体长给出时，年龄别 F 等于年龄别总死亡率减去 M 按体长别尾数加权的平均值，`ZL` 等于体长别 F 加上 M 按年龄别尾数加权的平均值，报告以 `M_LAY` 保存所用的死亡率。新增 `lorenzen_M()`，按 `M_ref * (length / L_ref)^exponent` 返回按体长的 M，默认指数为 -1（Lorenzen 2022；Lorenzen 等 2022）。新增参数 `survey_q`，直接给出调查可捕性：按体长的向量，或按体长和时间步的矩阵（例如用于调查网具更换之后），用来代替 `sel_L50` 和 `sel_L95`（这两个参数现在默认为 `NULL`）；两者同时给出会报错。新增 `survey_catchability()`，为 `survey_q` 计算 logistic 和穹顶形曲线。新增参数 `survey_q_age`，是按年龄的调查可捕性系数；给出它时，`mean_log_R` 的默认初值提高 `-log(survey_q_age[1])`。`project_model()` 接受按年龄的未来 M；拟合的 M 随时间变化时必须给出。`summary()` 和 `print()` 指出非默认的输入形式。`plot_compare_selectivity()` 绘制给定的可捕性。模拟函数仍只使用单一的 M，并在报错中说明。M、`survey_q` 和 `survey_q_age` 都是假定：调查指数不能把总死亡率分成捕捞死亡率和自然死亡率，也不能确定调查可捕性的水平和下降段。
- 拟合诊断。参数实际上已到极限但没有碰到优化器边界时，数值检查现在判拟合不通过：`log_t0` 低于 -10（ALSCL；t0 等于 `t0_lower`）、标准差的对数低于 -9（方差为零），或 logit 相关系数的绝对值大于 15。这样的拟合以前是通过检查的，所以结论有变；早期版本保存的拟合保留其原有的检查结论。`diagnostics$limit_parameters` 列出这些参数及其自然尺度上的值，`diagnostics$advice` 给出处理建议（用 `map` 把该参数固定在选定的值上并重新拟合；相关系数为零时，用 `structure = list(correlation_range = "symmetric")`）。`diagnostics$plausibility` 列出不改变检查结论的合理性提示：补充个体的平均体长比第二个体长组的下界低两个体长组宽度以上；对数尺度上观测误差标准差的估计值大于 0.9；cv_len 或 cv_grow 的估计值大于 0.3；估计的初始总死亡率低于最小的自然死亡率。阈值保存在 `diagnostics$check_thresholds` 中。拟合的提示信息、`summary()` 和 `print()` 显示这些建议和提示。`diagnose_model()` 报告它们的个数，`summarize_simulations()` 增加失败原因 "parameter at its limit in practice"。
- 只用一个起点（`nstarts = 1`，默认）的拟合会给出提示（`silent = TRUE` 时不显示）：单个起点可能停在局部最优，用于报告的结果建议至少使用三个起点和更大的 `start_spread`。一次运行多个拟合的函数每次调用只提示一次。默认的起点个数不变。
- `run_acl()`、`create_parameters()` 和 `retro_model()` 新增参数 `bounds = c("default", "wide")`。`"wide"` 让 ACL 的下列参数采用 ALSCL 的边界：初始总死亡率（上界由 1 改为 10）、平均捕捞死亡率（由 1 改为 2）、初始年龄别尾数和补充量的标准差（由 1 改为 10），以及 von Bertalanffy 生长率 k（由每年 0.1 到 1 改为 0.05 到 2）。默认边界不变。ACL 拟合停在某个默认上界时，提示中会指出这个参数；t0 停在上界时，提示中会说明这个上界的含义。
- 新增用于把拟合与年龄鉴定资料和外部评估相比较的输出，都由拟合结果或保存的结果算出。`length_at_age()` 返回每个年龄组和时间步的平均体长及标准差，分种群口径和调查口径（体长别尾数乘以体长别调查可捕性）。比较生长时请用它：在 ALSCL 中，Linf、k 和 t0 决定体长别生长增量和补充个体的体长，不是各年龄平均体长的 von Bertalanffy 曲线参数。`ssb_at_age()` 按年龄别成熟比例（向量，或按年龄和时间步的矩阵）和年龄别生物量返回产卵生物量，并同时给出模型按体长别成熟比例算出的 SSB；可以给出各年龄的平均体重。`relative_catch()` 返回尾数和重量计的渔获量除以其在各时间步上的均值；只拟合调查数据时，渔获量和 F 的绝对水平无法确定，它们取决于所假定的自然死亡率和调查可捕性，所以只应把趋势与上报渔获量比较。`compare_models()` 的输出有变：`growth` 把参数按模型各列成一组行并注明含义（列为 Model、Parameter、Estimate、Meaning），不再是每个模型一列；新增元素 `length_at_age`，给出两次拟合各年龄的平均体长；`correlation` 中渔获量的两行标为 "CN (relative)" 和 "CB (relative)"，没有 `Ratio_Mean`；现在包含 ACL 拟合的重量计渔获量。
- 文档：模型原理一文新增“包与论文的差别”一节，说明 F 过程和补充量过程的边际标准差（Zhang 和 Cadigan 2022 的式 7 用的是创新方差）、默认固定的 F 过程标准差、logistic 生长增量的两个体长、增量乘以时间步长，以及初始年龄别尾数的偏差沿年龄累积。各篇文章、函数参考和手册说明了以上五项中的输入、检查和输出，并指出只拟合调查数据时 F 的水平取决于所假定的自然死亡率和调查可捕性。
- 新增数据集 `whiting_example`：北海牙鳕的调查体长指数，取自北海国际底拖网调查（NS-IBTS）第一季度的网次，1983 至 2026 年（18 个 2 cm 体长组，44 年），附各体长的体重和成熟度、ACL 和 ALSCL 的拟合设置，以及三张不进入拟合、只用于核对的表：由年龄鉴定得到的各龄平均体长和各龄指数，ICES 评估采用的各龄自然死亡率和成熟度，以及该评估的结果。数据由 ICES 拖网调查数据库（DATRAS）、ICES 资源评估数据库和 ICES（2026）整理得到，按 CC BY 4.0 许可使用；引用格式见 `?whiting_example`。新增案例“真实调查数据的拟合结果，哪些可以用？”：用多个初值对这组数据拟合两个模型，按数值检查给出的建议处理，把拟合结果与年龄鉴定资料和评估结果比较，并分别改用按年龄和年份的自然死亡率、随体长下降的调查可捕性重新拟合。
- 年龄别平均体长、相对渔获量和拟合所用固定输入的绘图。估计值不变。默认图有变：对 ALSCL 拟合，`plot_VB()` 现在画由拟合的体长组、年龄组尾数算出的各年龄平均体长（`length_at_age()`，种群口径，各时间步的均值），不再标注 Linf 和 k。原来画的是由 Linf、k 和 t0 计算的曲线，而在 ALSCL 中这些参数决定体长别生长增量和补充个体的平均体长，不是各年龄平均体长的 von Bertalanffy 曲线的参数。`parameter_curve = TRUE` 把这条曲线加画为虚线参考线，在图例中标名并在图注中说明，同时画出标注；再设 `se = TRUE` 时画它的区间。不画这条曲线而设 `se = TRUE` 时，函数给出警告并只画估计值，因为模型不报告由拟合尾数算出的平均体长的标准误；依赖原图区间的脚本必须加上 `parameter_curve = TRUE`。ACL 拟合的图（von Bertalanffy 曲线）不变。`plot_compare_growth()` 的左图现在按同一口径比较两次拟合的各年龄平均体长（ACL 来自年龄体长概率矩阵，ALSCL 来自拟合尾数），副标题给出口径和时间步，不再列出两个模型的 Linf 和 k。原来是按每个模型的生长参数各画一条曲线。右图对 ALSCL 拟合显示拟合尾数中各年龄组在各体长组的比例。两个函数中，`age_range` 对这些数值改为选取年龄组，起点可以早于 t0；结果缺少年龄、时间步、体长组中点或（ALSCL 的）体长别年龄别尾数时报错。两个函数新增参数 `observed`（年龄鉴定得到的各年龄平均体长，画成点，可带标准差或区间）、`basis`（`"population"`，或与调查中采集的年龄鉴定资料比较时用的 `"survey"`）和 `years`。新增函数：`plot_length_at_age()` 画各时间步的年龄别平均体长，可加画各时间步的年龄鉴定均值；`plot_relative_catch()` 画模型渔获尾数或渔获重量除以其均值后的序列，可加画除以同样时间步均值后的上报渔获量；`plot_natural_mortality()` 和 `plot_survey_catchability()` 画拟合所用的自然死亡率和调查可捕性。`plot_SSB()` 新增参数 `maturity_at_age` 和 `weight_at_age`，加画按年龄别成熟比例算出的 SSB（`ssb_at_age()`）；不给这两个参数时图形不变。主题新增这些图的标题和标签键，`plot_compare_growth()` 的默认标题改为 "Mean length at age"。
- `run_acl()` 和 `run_alscl()` 的 `structure` 参数新增设置 `initial_deviations`，ACL 和 ALSCL 都可用。`"cumulative"`（默认）与以前相同，初始年龄别尾数的偏差沿年龄组累加。`"independent"` 让每个年龄组（包括第一个）各有一个偏差，与 Zhang 和 Cadigan (2022) 的式 11 相同；这时 `dev_log_N0` 有 `nage` 个元素，拟合结果的 `structure` 中记录这项设置。它不属于 `"von_bertalanffy"` 这组设置，可以与 `initial_plus_group` 和 `initial_length` 组合。`pa$structure` 设置它时，`sim_data()` 按相应形式生成数据；`simulate_fit()` 按拟合的形式抽取新的偏差；`sim_model()` 和 `sim_acl()` 新增参数 `structure`。默认拟合和模拟数据不变。在一项模拟检验中（`"flatfish"` 预设、不设预热期、初始偏差标准差 0.4、每种形式 20 组数据），估计模型的形式对 SSB、补充量和 F 的误差影响很小；初始偏差的标准差被估计为零的拟合，累积形式占 40% 到 55%，独立形式占 25% 到 30%；目标函数不能识别生成数据的形式。模型原理一文“包与论文的差别”一节给出这些结果，以及挪威长臂鳕、黄盖鲽和牙鳕重新拟合的结果。
- 新增函数 `self_test()`，检查拟合模型能否从与观测数据类似的数据估计其参数。它用 `simulate_fit()` 从拟合结果模拟数据：或保留拟合的种群（`process = "conditional"`），或按估计的分布重新抽取补充量、F 和初始偏差（`"resample"`）；再用拟合的设置在并行进程上对每套数据重新拟合同一模型，从拟合的初值（默认）或从其估计值（`start = "estimates"`）出发；然后把估计值与模拟所用的值比较。结果给出每次重新拟合的数值检查以及 SSB、补充量、F 和估计参数的相对误差，并给出各次重新拟合的中位相对误差、中位绝对相对误差、通过数值检查的比例和近似 95% 区间的覆盖率。`print()` 和 `summary()` 显示这些汇总，`plot_self_test()` 画出各年份的相对误差及其百分位数带。自检不检验所假定的自然死亡率、调查可捕性或生长形式。模型验证一文新增一节及示例。拟合和估计值不变。
- 单个估计值显示为点，请求区间时显示误差棒。边界观测缺失时，山脊图保留完整体长范围，平均残差比较图保留完整时间范围。校验山脊高度缩放参数，补充实际渲染回归测试和无网格线的双语示例。
- 平均残差比较线和观测山脊图在缺测处断开，保留孤立观测，并统一山脊图两栏的坐标与时间配色。Brewer 配色支持两个时期的结果；补充绘图回归测试，重新生成受影响配图并保持无网格线。
- 选择 fork 进程的会话中，优化收尾使用已验证的并行 Hessian，失败时退回顺序计算，并逐次记录计算方法。拟合过程模拟省去未使用的导数构建；拟合接口和模型方程保持不变。
- 修订了一些表述，让说明更加精确。
- 报告拟合指标或按 AIC 选择模型前，逐格核对调查正观测。多个进程向同一路径存档时会检查写入冲突。
- 校验全部映射参数名，包括具名 NULL 释放项，并在拟合前清除未使用的因子水平。预检和拟合采用相同的优化器控制项校验。
- 保留模拟年龄–体长概率和生长转移中的微小正概率。年龄结构模拟按每个年龄的体长分布对穹顶形渔业选择性加权。
- 调查图和残差图显示孤立观测，遇到缺测会断开观测线和趋势线。保留科学计数法的体长标签，ACL 捕捞死亡率热图按拟合年龄标注。
- 数值上等价的重启报告 false convergence 时，保留实际收敛的轮次；保留全部原始记录，目标函数有实质改善时仍按较低值选择。
- 回溯诊断保留优化器消息、所选轮次及收尾证据；旧结果缺少的信息继续保留为缺失值。
- 调查、体重和成熟度表混合数值、文本与因子列时保留原有数值精度；诊断采用相同转换，并拒绝复数单元格。
- 模拟汇总要求时间坐标和各量为一维实数数值向量；提前拒绝矩阵和数组，避免回收或拆列产生误导统计。
- 回溯开始拟合前校验 plot/silent；没有有限时间与估计值配对时拒绝绘图，部分有效序列仍保留缺失间隔。

# ALSCL 2.4.3

- Check that simulation biology matches the supplied parameters and arrays before drawing data or writing files. Reject inconsistent saved survey catchability before fitting; matching legacy simulation objects remain supported.
- Correct the worked simulation cases to use the marginal F standard deviation implied by the operating model's innovation SD and temporal correlation. Regenerate the data, fitted results and figures, and explain the remaining differences between generating and fitted process assumptions.
- Make the growth comparison reference example self-contained, with its reference data defined in the example. Execute the English and Chinese website examples in isolated environments.
- Preserve the `alscl_fit` class when the own-data example saves results without the live TMB object, so `summary()` retains its diagnostic output after reading the file.
- Apply the global comparison legend position to F heatmaps and growth probability panels, and the global point size to lag and QQ diagnostics. Refresh affected figures without gridlines.
- Clarify that process resampling recomputes survey predictions from the new population states, and that shared F is one time series across groups. Add regression checks and execute the complete fitting and validation examples.

### 2.4.3 · 简体中文

- 在抽样或写文件前核对模拟生物学数组与参数的一致性；拟合前拒绝已保存调查可捕性与元数据不一致的模拟。内容匹配的旧模拟对象仍可使用。
- 模拟案例的 F 标准差改为由操作模型的创新标准差和时间相关系数换算的边际标准差。重新生成数据、拟合结果和配图，并说明生成过程与拟合过程仍有哪些不同假设。
- 生长比较函数的参考示例直接定义所需参考数据，可独立运行；在独立环境中执行中英文网站示例。
- 正式数据示例去掉当前会话的 TMB 对象后仍保留 `alscl_fit` 类，使保存后读取的结果继续通过 `summary()` 输出诊断。
- F 热图和生长概率面板统一采用全局比较图例位置，lag 和 QQ 诊断统一采用全局散点大小。重新生成受影响的配图，保持无网格线。
- 说明过程重抽样会从新种群状态重新计算调查预测，共用 F 指各组共用一条时间序列。补充回归检查并实际执行完整拟合及验证示例。


# ALSCL 2.4.2

- Allow `plot_compare_selectivity()` to use saved assessments without refitting, recovering fixed survey catchability from the retained input recipe.
- Restore nullable theme settings, including automatic axis breaks and survey labels, when a saved `acl_theme()` snapshot is applied. Retrospective rho and comparison metric labels inherit the chosen font.
- Use fitted ages for comparative growth plots and reject explicit ranges before either model's `t0`, preventing negative-length extrapolation. Existing valid explicit ranges remain supported.
- Accept replicate ID 0 consistently in simulation generation and fitting; require distinct nonnegative integer IDs.
- Execute the current plotting tutorial blocks and check the `facet_by` examples, with grid-free checks included in the automated workflow.
- Preserve every executable line when merging bilingual code examples with different comment or blank-line counts; add generator regression checks.

### 2.4.2 · 简体中文

- `plot_compare_selectivity()` 可直接使用保存后读取的评估结果，从保留的输入配方恢复固定调查可捕性，无须重新拟合。
- 应用保存的 `acl_theme()` 设置时，可恢复自动坐标刻度和调查标签等可为空的设置。回溯图 rho 和比较图数值标注继承所选字体。
- 生长比较图默认采用拟合年龄，显式范围不得早于任一模型的 `t0`，避免负体长外推；原有有效的显式范围仍可使用。
- 模拟生成和拟合统一接受编号 0，重复编号须为互不重复的非负整数。
- 绘图教程检查执行当前的多个代码块，并按 `facet_by` 检查示例，将无网格线验证纳入自动检查流程。
- 合并中英文代码示例时，即使注释或空行数不同，也保留全部可执行代码，并新增生成器回归检查。


# ALSCL 2.4.1

- `README.md` is an English entry page: what the package does, documentation links, installation, a ten-line example with figures and the citation. `README.zh-CN.md` is the Chinese version, and `website/check.py` verifies the counts and version strings in both files.
- Preserve effective fixed scalar values in each `simulate_fit()` input bundle, including a data-derived `mean_log_R` that was fixed without an explicit value. Refit the simulated data under the same fixed assumptions while retaining the original starting-value strategy for free parameters.
- Record `dev_log_N0` in new ALSCL reports so conditional simulations retain all three process-deviation arrays, including after saving and reading an assessment. Older saved reports with missing deviations remain readable.
- Complete `point_size` support in comparison plots. Unset point sizes inherit the global value (2.5); explicit legacy `obs_size` and `compare_point_size` settings remain supported, and a per-call `point_size` takes priority. Refresh affected figures without gridlines.
- Preserve positional `base_theme` calls to `plot_fishing_mortality()` by appending new typography arguments after the existing arguments.
- Stop the own-data example before fitting when ALSCL is older than 2.4.0. Align the declared minimum R version and installation instructions at R 4.1.
- Explain that process deviations are estimated by default but may be fixed or tied through `map`; document the restrictions for process resampling and hindcast validation.
- Separate data loading from source-model fitting in the validation tutorial, so the hindcast-only route needs `x` and no full-data fit. Add regression checks for the tutorial route and early version gate.

### 2.4.1 · 简体中文

- `README.md` 改为英文入口页：软件包功能、文档链接、安装、带图的十行示例和引用。`README.zh-CN.md` 是中文版，`website/check.py` 核对两个文件中的数量和版本号。
- `simulate_fit()` 返回的输入列表保存实际固定的标量参数值，包括未显式提供、由数据计算后固定的 `mean_log_R`。模拟数据重新拟合时保持相同固定假设，自由参数仍使用原来的初值策略。
- 新 ALSCL 报告保存 `dev_log_N0`，使条件模拟保留三组过程偏差，保存和读取评估后也可使用。缺少该偏差的旧报告仍能读取。
- 补齐比较图的 `point_size`。未设置时继承全局值（2.5）；显式设置的旧参数 `obs_size` 和 `compare_point_size` 仍有效，调用中的 `point_size` 优先。重新生成受影响的配图，继续保持无网格线。
- 将新增字体参数放在原参数之后，保留 `plot_fishing_mortality()` 按位置传入 `base_theme` 的旧写法。
- 正式数据示例在拟合前检查 ALSCL 至少为 2.4.0；软件包声明和安装说明统一要求 R 4.1 或更高版本。
- 说明过程偏差默认参与估计，也可通过 `map` 固定或绑定，并列出过程重抽样和预测检验对此的限制。
- 模型验证教程拆开数据加载与源模型拟合，仅做预测检验时只需 `x`，不再要求完整数据拟合通过。新增教程路径和提前版本检查的回归测试。


# ALSCL 2.4.0

- Plot functions share one set of argument names. The facet layout is `facet_ncol` and `facet_scales` in every plot (the comparison plots used `ncol` and `scales`; the retrospective plots used `facet_col` and `facet_row`, now `facet_nrow`). The line width is `line_size` everywhere (the comparison plots used `linewidth`; the theme key `compare_linewidth` is now `compare_line_size`). Every plot that draws points takes `point_size = NULL`, which inherits the new theme key `point_size` (2.5). `se = FALSE` is the default in every plot, including `plot_deviance()`. `plot_CatL()` and `plot_residuals()` choose their layout with `facet_by` ("length" or "year") instead of `type`, which names the plotted quantity in the other functions. The former names still work and warn once per session; a later release removes them.
- The population plots `plot_SSB()`, `plot_biomass()`, `plot_abundance()` and `plot_catch()`, and `plot_deviance()`, take the same `title`, `xlab` and `ylab` arguments and the same typography arguments (`font_family`, `title_size`, `axis_title_size`, `axis_text_size`, `strip_text_size`, `legend_text_size`, `x_breaks`, `base_theme`, `title_hjust`) as the other single-model plots; `plot_fishing_mortality()` gains the five typography arguments it lacked. A value given in the call replaces the theme setting, and the defaults are unchanged.
- `plot_compare_annual_F()` is renamed `plot_compare_F_ts()`: it summarizes F per model time step and never annualized quarterly values. The former name warns once per session.
- Plot titles use sentence case, so every title reads the same way ("Estimated total abundance (N)"). The title keys `CatL_by_length` and `CatL_by_year` replace `CatL_year` and `CatL_year_dist`, whose names were inverted; `compare_F_ts` replaces `compare_annualF`; `plot_retro()` uses the `retro` key; `plot_pla()` uses the new `ylab$length`; the unused `ylab$deviance` is removed. Time-step panels are labelled "Year 2000" in every plot, or "2000 Q2" for quarterly fits, and age panels "Age bin".
- `docs/SPEED.md` now also holds the change report of the 2.1.0 release (commits, files, cross-platform checks, open points, reproduction steps), so `SPEED_REPORT.md` is removed; `RELEASE_2.2.2.md` is removed as the other release notes were. The function reference no longer carries version subsections or dated notes. `website/check.py` also flags former argument names and deprecated functions in documented code, full-width punctuation on English pages and broken links in the Markdown manuals, and it verifies the reference index, the function and figure counts quoted in the manuals and the version strings.
- Rewrite the website tutorials as task pages: each page states its goal, then numbered steps with the code to run, why, what to expect and what to do when it fails, and a closing table of next steps. Version history is kept in this file only. The English and Chinese pages share one block structure.
- Generate the bilingual manuals (`docs/USER_GUIDE.md`, `ASSESSMENT_WORKFLOWS.md`, `MODEL_VALIDATION.md`, `CASE_STUDIES.md`, `PLOT_STYLE.md`, `SPEED_GUIDE.md`, `ADVANCED_WORKFLOWS.md` and the new `CASES.md`), the book and the Wiki from the article pairs with `scripts/build_manual.py`, so every tutorial is written once per language. Remove `MATHEMATICAL_FRAMEWORK.md`, `BOOK_THEORY_NOTES.md` and the `RELEASE_2.2.x.md` notes, whose content is in the theory page and in this file.
- Example figures: every plotting function's reference page, and the reference entries of `check_fit()`, `fit_scenarios()`, `profile_model()`, `project_model()`, `hindcast_model()`, `simulate_fit()`, `sim_data()` and the retrospective functions, show the figure their example produces. `acl_theme_set()` shows the five palettes with the role of each colour (`docs/figures/palettes/`, drawn by `scripts/palette_swatches.R`), and the colours page shows the same plot under every palette.
- Plot labels name each quantity the same way everywhere: "Spawning biomass (SSB)", "Catch numbers (CN)", "Abundance"; `plot_recruitment()` labels its axis "Recruitment". The gallery figures are regenerated with these labels and every figure description says what the figure shows, when to use it and what a pattern means.
- Tidy the fitting code without changing results: one helper runs batches on socket workers for scenarios, profiles, hindcasts, retrospective peels and simulation replicates; one helper saves and restores the random-number state; one helper checks TRUE/FALSE arguments. `retro_model()` reports progress through `message()` so `suppressMessages()` silences it, and `profile_model()` runs its grid fits silently. Core input errors omit the internal call and the survey-index message names the survey index.

### 2.4.0 · 简体中文

- 绘图函数统一参数名。所有图的分面布局用 `facet_ncol` 和 `facet_scales`（比较图原来用 `ncol`、`scales`；回溯图原来用 `facet_col`、`facet_row`，后者现为 `facet_nrow`）。线宽统一为 `line_size`（比较图原来用 `linewidth`；主题键 `compare_linewidth` 改为 `compare_line_size`）。画点的图都接受 `point_size = NULL`，继承新的主题键 `point_size`（2.5）。所有图默认 `se = FALSE`，包括 `plot_deviance()`。`plot_CatL()` 和 `plot_residuals()` 用 `facet_by`（"length" 或 "year"）选择布局，不再用 `type`；`type` 在其他函数中表示所画的量。旧参数名仍可用，每个会话警告一次，以后的版本将删除。
- 种群图 `plot_SSB()`、`plot_biomass()`、`plot_abundance()`、`plot_catch()` 和 `plot_deviance()` 与其他单模型图一样接受 `title`、`xlab`、`ylab` 和字体参数（`font_family`、`title_size`、`axis_title_size`、`axis_text_size`、`strip_text_size`、`legend_text_size`、`x_breaks`、`base_theme`、`title_hjust`）；`plot_fishing_mortality()` 补上缺少的五个字体参数。调用中给出的值替换主题设置，默认值不变。
- `plot_compare_annual_F()` 更名为 `plot_compare_F_ts()`：它按模型时间步汇总 F，从未把季度值年化。旧名每个会话警告一次。
- 图标题改为句首大写（如 "Estimated total abundance (N)"），所有标题格式一致。标题键 `CatL_by_length`、`CatL_by_year` 取代名称写反的 `CatL_year`、`CatL_year_dist`；`compare_F_ts` 取代 `compare_annualF`；`plot_retro()` 使用 `retro` 键；`plot_pla()` 使用新增的 `ylab$length`；删除未使用的 `ylab$deviance`。时间步面板在所有图中标为 "Year 2000"，季度拟合标为 "2000 Q2"；年龄面板统一标为 "Age bin"。
- `docs/SPEED.md` 并入 2.1.0 发布时的改动报告（提交、文件、三平台检查、未决问题、复现步骤），删除 `SPEED_REPORT.md`；`RELEASE_2.2.2.md` 与其他发布说明一样删除。函数参考不再保留版本小节和带版本号的说明。`website/check.py` 还会检查文档代码中的旧参数名和已弃用函数、英文页面中的全角标点，以及 Markdown 手册中的失效链接，并核对参考索引、手册中引用的函数和图数量以及版本号。
- 网站教程改写为任务页：每页先说明目的，再按编号步骤给出要运行的代码、原因、应看到的结果和出错时的处理，最后列出下一步。版本历史只保留在本文件中。中英文页面采用相同的段落结构。
- 双语手册（`docs/USER_GUIDE.md`、`ASSESSMENT_WORKFLOWS.md`、`MODEL_VALIDATION.md`、`CASE_STUDIES.md`、`PLOT_STYLE.md`、`SPEED_GUIDE.md`、`ADVANCED_WORKFLOWS.md` 和新增的 `CASES.md`）、书稿和 Wiki 由 `scripts/build_manual.py` 从中英文章对生成，每篇教程每种语言只写一次。删除 `MATHEMATICAL_FRAMEWORK.md`、`BOOK_THEORY_NOTES.md` 和 `RELEASE_2.2.x.md`，其内容已在模型原理页和本文件中。
- 示例图：每个绘图函数的参考页，以及 `check_fit()`、`fit_scenarios()`、`profile_model()`、`project_model()`、`hindcast_model()`、`simulate_fit()`、`sim_data()` 和回溯函数的参考条目，都展示示例代码生成的图。`acl_theme_set()` 展示五种色板及各颜色的用途（`docs/figures/palettes/`，由 `scripts/palette_swatches.R` 生成），配色页展示同一张图在每种色板下的效果。
- 绘图标签对同一个量使用同一名称："Spawning biomass (SSB)"、"Catch numbers (CN)"、"Abundance"；`plot_recruitment()` 的坐标轴标为 "Recruitment"。图谱按新标签重新生成，每张图的说明都写明图中内容、何时使用和图形规律的含义。
- 整理拟合代码，结果不变：情景、剖面、预测检验、回溯各轮和模拟重复共用一个 socket 批处理函数；随机数状态的保存与恢复、TRUE/FALSE 参数检查各用一个辅助函数。`retro_model()` 改用 `message()` 报告进度，`suppressMessages()` 可以关闭；`profile_model()` 的网格拟合不再打印进度。核心输入错误不再显示内部调用，调查指数的错误信息改为指明调查指数。

# ALSCL 2.3.0

- Release the nineteen assessment-workflow functions added since 2.2.9 (data preparation and checks, result extraction and archives, sensitivity scenarios, profiles, projections, fitted-model simulation and hindcast validation): 64 exported functions.
- `run_alscl()` and `retro_alscl()` infer `growth_step` like `run_acl()`: NULL uses rec.age when it is below one, otherwise one. Pass `growth_step = 1` explicitly for annual ALSCL data with rec.age below one.
- `fit_scenarios()` defaults to `model = "acl"`, like the other workflow functions, and uses one start per scenario unless the bundle or the call sets `nstarts`, the rule of `hindcast_model()` and `retro_model()`. `retro_model()` accepts `model` as well as `model_type`.
- Simulated bundles from `simulate_fit()` no longer carry the source fit's `output`, `ncores` and `silent` settings; choose them when the bundle is fitted.
- Every worker count respects the two-process limit of `R CMD check` (`_R_CHECK_LIMIT_CORES_`), so checks no longer fail or fall back on it.
- The example script uses the exported `read_survey_csv()`, `prepare_alscl_data()` and `check_alscl_data()`; the legacy helper script now calls the exported readers instead of masking them. The gallery lists 44 figures: the ACL F-at-length entry duplicated the F-at-age figure. Stale statements in the speed documents, the user guide's gradient values and chapter count, the function reference index and argument tables, and four website pages are corrected.

### 2.3.0 · 简体中文

- 正式发布 2.2.9 之后新增的 19 个评估工作流函数（数据准备与检查、结果提取与存档、敏感性情景、剖面、投影、拟合模型模拟与留出预测检验），共 64 个导出函数。
- `run_alscl()` 和 `retro_alscl()` 与 `run_acl()` 一样推断 `growth_step`：NULL 时 rec.age 小于 1 取 rec.age，否则取 1。年度 ALSCL 数据若 rec.age 小于 1，请显式传入 `growth_step = 1`。
- `fit_scenarios()` 默认 `model = "acl"`，与其他工作流函数一致；每个情景只用一个初值，除非 x 或调用设置了 `nstarts`，与 `hindcast_model()`、`retro_model()` 规则相同。`retro_model()` 同时接受 `model` 和 `model_type`。
- `simulate_fit()` 生成的输入列表不再携带源拟合的 `output`、`ncores` 和 `silent` 设置；在拟合时自行指定。
- 所有工作进程数都遵守 `R CMD check` 的两进程限制（`_R_CHECK_LIMIT_CORES_`），检查不再因此失败或回退。
- 示例脚本改用导出的 `read_survey_csv()`、`prepare_alscl_data()` 和 `check_alscl_data()`；旧辅助脚本的读取函数改为调用包函数，不再遮蔽它们。图谱改为 44 张：ACL 体长别 F 条目与年龄别 F 图重复。修正速度文档中的过时表述、使用指南的梯度数值和章节数、函数参考索引和参数表，以及四个网页。

- Add fitted-model survey simulation with conditional observations or resampled stationary process deviations, retained truth and directly reusable input bundles. Add expanding-window time-held-out survey prediction checks with numerical screening, paired persistence baselines, log-scale scores and explicit denominators. Document both in a new bilingual worked case with grid-free figures.

- Reject deterministic projections from known failed fits unless explicitly overridden with a warning; preserve unknown legacy status. Add independent starts to simulation batches while keeping one fitting worker per replicate.
- Record available source revisions, core/R source fingerprints and runtime provenance in assessment recipes, and warn on known implementation changes when refitting.

- Align model names and descriptions with the implemented population, observation and growth processes. Clarify survey catchability, simulation F baselines and innovation standard deviations, natural parameter scales and nominal confidence levels without changing existing argument names or calculations.
- Correct residual facet documentation, document the shared ACL/ALSCL simulation entry points, complete Chinese return-value descriptions, remove escaped paragraph artifacts and organize current tutorials by task. Probability-matrix and survey-catchability plot titles use the same terminology as the manuals.

- Add public CSV/Excel preparation and compilation-free data/parameter checks, using the same effective starts, bounds and maps as fitting; preserve original numeric precision and validate scalar logical controls consistently.
- Add fitted-result summaries and extraction, portable assessment archives and recipe-based refitting; retain legacy list access and fitting syntax.
- Add standardized conditional residual tables and grid-free heatmap, actual-time lag and QQ diagnostics, without claiming calibrated tests.
- Add named sensitivity batches and free-scalar parameter profiles with per-fit numerical status, warnings and errors; parallelize independent fits without nested workers.
- Add deterministic ACL/ALSCL projections with explicit future F, recruitment and biology, correct terminal-mortality timing and no implied uncertainty, MSY or TAC calculation.
- Add shared ACL/ALSCL simulation fitting and bias/RMSE/coverage summaries with aligned truth, failure rates and explicit denominators. Document all six workflows in English, Simplified Chinese, the website and Wiki chapter 16, with six new grid-free figures.

### 新增评估能力 · 简体中文

- 新增拟合模型调查模拟，可固定状态模拟观测或重新抽取平稳过程，保留真值及可直接拟合的输入列表；新增扩展窗口时间留出预测检验，包含数值检查、配对持平基准、对数评分及明确分母，配中英文完整案例与无网格图。

- 默认拒绝已知数值失败拟合的确定性投影；显式覆盖会警告，旧结果缺失的状态保持未知。模拟批次新增独立多初值，每个重复仍使用单个拟合进程。
- 评估配方记录可取得的源码提交、核心／R 源码摘要与运行环境；重新拟合时提示已知实现变化。

- 统一模型名称，分别说明种群数量、调查观测、存活和生长过程；明确调查可捕性、模拟 F 基准与创新标准差、自然参数尺度和名义置信水平，保留现有参数名与计算方式。
- 修正残差图分面说明，介绍统一的 ACL／ALSCL 模拟入口，补齐中文返回字段解释，清理段落转义符，并按当前操作重组教程。概率矩阵及调查可捕性图标题与说明书保持一致。

- 新增公开 CSV／Excel 导入、无须编译的数据与参数检查，和核心拟合共用实际初值、上下界及 map；保留原始数值精度，并统一检查逻辑控制参数。
- 新增拟合结果汇总与提取、可移植评估文件和基于记录的重新拟合，保留旧列表访问及拟合语法。
- 新增条件标准化残差表及无网格热图、实际时间滞后图和 QQ 图，不宣称为校准过的统计检验。
- 新增具名敏感性批次和自由标量参数剖面，逐项保留数值状态、警告与错误；只并行独立拟合，避免嵌套进程。
- 新增确定性 ACL／ALSCL 投影，显式提供未来 F、补充与生物学输入，正确处理末期死亡率时序，不隐含不确定性、MSY 或 TAC 计算。
- 新增统一 ACL／ALSCL 模拟拟合与偏差、RMSE、覆盖率汇总，按真值对齐并报告失败率及各项分母；中英文文档、网站及 Wiki 第 16 章完整说明六类工作流，配六张新无网格图。

### Existing development fixes

- Growth plots default to fitted ages and reject explicit pre-t0 ranges, preventing negative-length extrapolations and reversed intervals. Parameter annotations, fonts and growth-axis labels are consistent with and without intervals.
- Fishing-mortality plots inherit global titles, axis labels, breaks and expansion. Theme names and existing theme objects are both supported with grid-free panels.
- Survey comparison axes use survey-index labels independently of fishery catch; the new survey label takes precedence while preserving legacy custom abundance labels.
- Retrospective tutorials correctly show that saved observations and reports support ridge plots without a live TMB object.
- Growth-reference labels must be nonempty and distinct from both model labels, preventing unrelated curves from being connected.
- Residual smoothers choose their method and span independently in each facet; a sparse group no longer removes or changes trends in other groups.
- All SSB, biomass, abundance and catch plot modes inherit global titles, axis labels, breaks and expansion, including interval variants.
- Process-deviation labels distinguish log deviations from multiplicative factors; survey-index and composition titles describe the plotted quantities.
- Bilingual examples define the retrospective result before use and use the effective year-profile line-width arguments. Manual figures are regenerated with no gridlines.

### 既有功能修正 · 简体中文

- 生长曲线图默认使用拟合年龄范围，并拒绝显式的 t0 之前区间，避免负体长外推和区间反向；有无区间时的参数标注、字体和生长坐标轴标签一致。
- 捕捞死亡率图继承全局标题、坐标轴标签、刻度和扩展；主题名称和已有主题对象都可使用，面板不带网格。
- 调查比较图的坐标轴使用调查指数标签，与渔业捕获量无关；新的调查标签优先，同时保留旧的自定义丰度标签。
- 回溯教程正确说明：已保存的观测和报告无需活跃 TMB 对象即可绘制山脊图。
- 生长参照标签必须非空且与两个模型标签不同，避免把无关曲线连在一起。
- 残差平滑曲线在每个分面内独立选择方法和跨度；稀疏分组不再删除或改变其他分组的趋势。
- SSB、生物量、丰度和捕获量的所有绘图模式（含区间变体）继承全局标题、坐标轴标签、刻度和扩展。
- 过程偏差标签区分对数偏差与乘数；调查指数和组成图的标题描述所绘数量。
- 双语示例在使用前先定义回溯结果，并使用有效的年份剖面线宽参数；手册图形重新生成，不带网格线。

# ALSCL 2.2.9

- In 2.2.9, omitted generic `line_size` and `se_alpha` inherit `acl_theme_set()` (defaults 1.5 and 0.2); explicit function arguments take priority. Comparison curves honor `linetypes` and `compare_linetypes`. Combined residual/metric titles and F facet labels inherit the global typography. Grid lines remain absent by default. ACL F-deviation age panels use numeric order. `plot_pla(x_breaks = c(1, 5, 10, 15))` selects age-bin ticks without removing heatmap cells.
- The default `plot_CatL(exp_transform = FALSE)` displays natural-log survey indices and labels that scale explicitly. `exp_transform = TRUE` displays original-scale survey indices; curves are fitted medians. An explicit `ylab` overrides the automatic label. Ridge compositions are normalized stably on the log scale, including very large or small finite log predictions; nonfinite predictions are rejected.
- `sim_acl()` saves the status of every replicate, including failures, to `result_rep_<iter>`. Reusing an output directory replaces an earlier success with the current failure record; inspect `converge` and `error` before summarizing results. Output write failures are reported and must not be treated as saved results. `simulation_to_tables(sm, pa)` uses the simulation length coordinates and rejects conflicting parameter coordinates instead of relabeling observations; legacy simulations without coordinates can use matching parameter metadata.
- `create_parameters(species = "krill", model_type = "acl")` supplies a Linf start of 90 and bounds, but does not fix Linf or change M, nage or the time step. To fix it, explicitly pass `map = list(log_Linf = factor(NA))` with the chosen starting value. Biological settings still belong in the fitting arguments.
- Both compiled models evaluate the Baranov catch fraction stably for very small total mortality, consistently with the simulator. This prevents cancellation to zero at extreme values; ordinary-scale results may differ only at floating-point precision.

- After standard-error calculation, the returned live TMB objective is restored to the final fitted parameters. In the fitting R session, `fit$obj$report()` therefore describes the same fitted state as `fit$report`, including sequential standard errors and a fallback from parallel calculation. This does not change the saved estimates or standard errors. Serialized fits still require refitting before using a live TMB objective.
- `plot_compare_residuals()` and `plot_compare_CatL()` verify known observations and their positive-observation mask as well as time and length metadata. Pass the original fitting table; changing its values or turning a missing cell into an observation is an error. Older fits without stored observations remain usable, but their observation alignment cannot be fully verified. Zero and NA observations are omitted from the comparison points, consistently with fitting; prediction curves remain available at those positions.
- Full simulations retain genuine zero and very small positive survey observations; they no longer replace values below 10⁻⁶ with 10⁻⁶. Survey biomass equals survey abundance times weight, including extinction scenarios. This changes only newly generated data that previously hit that floor; saved datasets are not rewritten. The fitting convention is unchanged: zero observations are missing with `zero_action = "missing"` and rejected with `"error"`; an entirely zero survey contains no positive observations and cannot be fitted by the current lognormal model.
- Simulation length midpoints must lie within their corresponding bins, using the same containment rules as fitting. The first and last bins absorb the tails. Invalid bin geometry is rejected during parameter preparation and rechecked before biological calculations or simulation, including manually modified inputs, before random draws or output files.
- The checked TMB versions are 1.9.21 and 1.9.25. TMB 1.9.25 passed the strict, no-fallback parallel-equivalence tests for both models and both AD frameworks in the existing Windows, macOS and Linux checks; Windows uses socket workers and skips Unix-fork tests. Other TMB versions retain the sequential safety fallback. This extends eligibility for acceleration, without promising a speed-up for small fits; inspect `fit$sd_info` for the actual method.

### 简体中文

- 2.2.9 中，省略的通用 `line_size` 与 `se_alpha` 继承 `acl_theme_set()`（默认 1.5 与 0.2），函数显式参数优先。比较曲线遵守 `linetypes` 与 `compare_linetypes`，残差／指标组合图标题及 F 分面文字继承全局字体设置。默认仍无网格。ACL F 偏差图按年龄数字排序；`plot_pla(x_breaks = c(1, 5, 10, 15))` 选择年龄组刻度，不删除热图单元。
- 默认 `plot_CatL(exp_transform = FALSE)` 绘制自然对数调查指数，并在纵轴标明尺度；`exp_transform = TRUE` 绘制原尺度调查指数，预测曲线为中位数。显式 `ylab` 覆盖自动标签。山脊图在对数尺度稳定归一化，极大或极小的有限对数预测仍可绘制；非有限预测会报错。
- `sim_acl()` 将每次重复的结果（包括失败状态）保存到 `result_rep_<iter>`。复用输出目录时，本轮失败记录会替换旧成功结果；汇总前检查 `converge` 和 `error`。写入失败会明确报告，不能视为已经保存。`simulation_to_tables(sm, pa)` 使用模拟结果的长度坐标，并拒绝与参数不一致的坐标，不再给观测重新贴错标签；没有坐标的旧模拟可使用匹配的参数元数据。
- `create_parameters(species = "krill", model_type = "acl")` 提供 Linf 初值 90 和边界，不会自动固定 Linf，也不更改 M、nage 或时间步长。需要固定时，显式传入 `map = list(log_Linf = factor(NA))` 和选定初值；生物设置仍需在拟合参数中提供。
- 两个编译模型在极小总死亡率下稳定计算 Baranov 渔获比例，与模拟器一致，避免相减抵消为零；普通量级结果仅可能在浮点精度上变化。

- 标准误计算结束后，返回的可执行 TMB 对象会恢复到最终拟合参数。在拟合所在的 R 会话中，`fit$obj$report()` 与 `fit$report` 因此描述同一个拟合状态，包括顺序计算及并行失败后的回退。已保存的估计值和标准误不因此改变。序列化保存的结果仍需重新拟合后才能使用可执行 TMB 对象。
- `plot_compare_residuals()` 和 `plot_compare_CatL()` 除时间及体长元数据外，也核对已知观测值及正观测掩码。请传原始拟合表；修改数值或将缺失单元改为观测会报错。没有保存观测的旧结果仍可使用，但无法完整核验观测匹配。比较图的观测点排除零值和 NA，与拟合约定一致；这些位置仍可显示预测曲线。
- 完整模拟保留真实零值和极小正调查观测，不再把小于 10⁻⁶ 的值替换为 10⁻⁶。调查生物量等于调查尾数乘以重量，零资源情形也保持一致。只有原先触发下限的新模拟数据会变化，旧保存数据不改写。拟合规则不变：`zero_action = "missing"` 将零视为缺失，`"error"` 拒绝零值；全零调查没有正观测，不能使用当前对数正态模型拟合。
- 模拟体长中点必须落在对应组内，检查规则与拟合一致；首尾组仍吸收分布尾部。参数准备阶段会拒绝无效分组，生物量计算和模拟前还会再次检查，包括用户手动修改的输入；错误发生在随机抽样和写文件前。
- 已验证的 TMB 版本为 1.9.21 和 1.9.25。现有 Windows、macOS、Linux 检查已在 1.9.25 上通过两模型、两种 AD 框架的严格并行一致性测试，不允许用单核回退代替通过；Windows 使用 socket，并跳过 Unix fork 测试。其他 TMB 版本继续使用顺序计算保护。这扩大了可启用加速的版本范围，不保证小模型也会提速；实际方法请看 `fit$sd_info`。

# ALSCL 2.2.8

- Align survey observations and predictions independently of matrix names; validate residual caps and full-simulator process inputs before random draws or file writes.
- Match quick-simulation tail probabilities to the model core; validate biological inputs, generated outputs and full-simulator probability sums before saving.
- Normalize tibble and factor survey inputs consistently across fitting, diagnostics and comparison; slice time-dependent maps for retrospective peels.
- Validate all requested F/comparison uncertainty, retain numeric age ordering and matrix-position coordinates, and honor residual labels and title alignment.
- Direct F time-series comparisons to the explicit apical/mean helper instead of silently omitting F. Keep grid-free defaults and refresh affected manual figures.
- Load the same source checkout on development socket workers; check source and installed workflows in CI.

### 简体中文

- 调查拟合图不受矩阵行列名影响；残差截断必须为正，完整模拟过程参数在随机抽样及写文件前验证。
- 快速模拟的尾部概率与核心一致；保存前检查生物输入、生成结果及完整模拟器概率和。
- 拟合、诊断与比较统一解析 tibble 和因子观测；回溯同步截短按时期设置的 map。
- F 和比较图检查完整不确定性，统一年龄顺序及矩阵位置坐标，残差图遵守标签和标题位置。
- F 时间序列比较明确转用最大值／均值汇总函数，不再静默丢弃；保留默认无网格并刷新相关配图。
- 开发模式的 socket 进程加载同一源码目录；CI 检查源码及安装模式。

# ALSCL 2.2.7

- Reject explicitly finite outer length bounds with an actionable message; the model retains tail-absorbing first/last bins, existing interval labels and default inputs.
- Align abundance plots by matrix positions and fitted time/length metadata, independent of matrix dimnames.
- Validate complete, finite, nonnegative standard errors for abundance, recruitment and deviation intervals. Estimate-only deviation plots use reported estimates without requiring a standard-error table.
- Honor ylab in every growth-plot mode and retain text sizes, breaks, themes and annotations when covariance is unavailable. Synchronize bilingual documentation, website, Wiki and help pages; retain grid-free defaults.

### 简体中文

- 显式有限外体长边界会明确报错；模型继续以首尾组吸收分布尾部，原有区间标签及默认输入保持兼容。
- 丰度图按矩阵位置与拟合年份、体长标签对齐，行列名称不会造成坐标丢失或组别错配。
- 丰度、补充量和偏差区间检查标准误的完整性、有限性及非负性；偏差图在 se = FALSE 时可直接使用报告估计，不依赖标准误表。
- 生长曲线在所有模式遵守 ylab；没有可用协方差时，保留字号、刻度、主题和标注设置。同步中英文文档、网站、Wiki 与帮助页，保留默认无网格样式。

# ALSCL 2.2.6

- Version 2.2.6 also keeps SSB, abundance, biomass, catch, deviation and fishing-mortality plots grid-free if theme loading fails. Explicit theme choices remain available. Manual ggplot exports check major and minor grids in every panel; a visible grid stops export without replacing an existing file. The 2.2.6 release archive includes the refreshed help images.

### 简体中文

- 2.2.6 进一步保证 SSB、丰度、生物量、捕获量、偏差和捕捞死亡率图在主题加载失败后的回退路径也不显示网格。显式指定的主题仍优先。说明书的 ggplot 导出统一检查各子图的主、次网格；发现网格时停止导出并保留原文件。正式 2.2.6 下载包包含更新后的帮助图片。

# ALSCL 2.2.5

- Refresh every documentation plot, including legacy help assets, simulation cases, own-data examples and benchmark PNG/SVG files. Check gallery panel themes before export and version website/Wiki image URLs by content to avoid stale cached figures. / 补齐所有文档绘图，含旧帮助图、模拟案例、正式数据示例及基准图的 PNG/SVG；导出前检查图库主题，网站及 Wiki 图片按内容添加版本标记，避免旧图缓存。

- All package plots now omit major and minor panel gridlines by default. Explicit ggplot2 theme overrides remain available. / 所有包内绘图默认无主、次网格线，仍可显式使用 ggplot2 主题添加。
- Use the same package installation on socket workers, validate fitted-data alignment in diagnostics, share robust comparison metrics, stabilize steep logistic curves and zero-mortality simulations, honor available biomass intervals and explain unsupported plots. Synchronize bilingual guides and executable help examples; homepage installation versions follow DESCRIPTION.

### 简体中文

- 统一 socket 进程安装库，诊断核对拟合数据，共用稳健比较指标，修正陡峭 logistic 与零死亡率模拟，绘制可用生物量区间并明确不支持的绘图；同步双语指南及可运行帮助例子，网站安装版本由 DESCRIPTION 生成。

# ALSCL 2.2.4

- Resolve path and parameter variables before socket batch fitting; retain diagnostics when all retrospective fits fail, including with plotting requested.
- Give same-model configurations distinct comparison labels, preserve each trajectory's calendar and validate metadata for observation-paired plots.
- Preserve missing/zero observation masks in ridges and residual plots, including portable saved results; convert recruitment ages in years to the correct model-step lag.
- Make quick-simulator mean_F match the actual trajectory mean and allow zero F. Newly generated examples change; previously bundled data retain their original truth.
- Validate burn-in and simulation durations against the time step, preserve one-period matrix dimensions and carry first.year through simulation, tables and batch fitting.
- Update English and Simplified Chinese documentation, reference pages, book and Wiki.

### 简体中文

- 在 socket 批次拟合前求值路径及参数变量；全部回溯拟合失败时仍返回诊断，包括请求绘图的情况。
- 同模型不同配置使用独立图例，轨迹保留各自年份，与观测配对的图核对元数据。
- 山脊图、残差图及保存结果保留缺测和零值掩码；补充年龄按年换算成正确时间步滞后。
- 快速模拟器的 mean_F 等于实际轨迹平均值，并支持零 F；新生成示例会改变，原内附数据保留原始真值。
- 核对预热与模拟时长是否对齐时间步，单期输出保持矩阵，并在模拟、转表及批次拟合中保留 first.year。
- 同步中英文文档、函数参考、书稿与 Wiki。

# ALSCL 2.2.3

- Check time-column spacing against growth_step in both fitting functions; missing periods must remain on the time grid.
- Validate matching observations, masks, bins and periods before comparing models. Retain raw AIC but withhold automatic preferences for failed numerical screens or unverifiable older results.
- Accept the same input bundle in retro_acl(x, nyear = 3) and retro_alscl(x, nyear = 3), preserving legacy calls and explicit overrides. Forward zero handling, optimizer controls and starts; keep peel workers separate from fitting workers.
- Retain full-fit and per-peel diagnostics and errors. Mark authoritative Mohn's rho unavailable if any required fit or endpoint is invalid, while retaining explicitly labelled raw estimates for inspection.
- Share diagnostic calculations with comparison plots so NA observations are handled consistently. Plot ALSCL F against actual length midpoints in length mode; preserve the ACL legacy length alias with a warning.
- Add multiple-parameter regression fits for both F structures, annual and quarterly inputs, missing observations and boundary diagnostics. Update the bilingual manual, website and Wiki sources.

### 简体中文

- 两个拟合入口核对时间列间隔与 growth_step；缺失时段必须保留在完整时间轴中。
- 模型比较核对观测、缺失掩码、体长组及时间。不合格拟合或无法核验的旧结果保留原始 AIC，但不自动给出模型偏好。
- 回溯支持同一份 x，保留旧写法及显式覆盖，并转送零值处理、优化控制和起点数；回溯并行与单轮拟合并行分开。
- 保留完整拟合和逐轮诊断、错误。任一必要拟合或末端比较不合格时，正式 Mohn rho 为 NA，并保留明确标记的原始结果供排查。
- 比较图共用诊断指标计算，正确排除 NA。ALSCL 的 length 模式以实际体长为横轴；ACL 旧 length 别名保留并警告。
- 新增两个模型、两种 F 结构、年度及季度、缺失值和边界的多参数回归测试，同步双语文档、网站及 Wiki 来源。

# ALSCL 2.2.2

- Add safeguarded Newton refinement (`polish = TRUE`) and preserve every raw optimizer pass. An unchanged failed restart no longer replaces an earlier successful result. Raw convergence codes remain available.
- Add `F_structure = "year"` to both fitting functions, retrospectives and simulation fitting: one shared F per time step with a correctly normalized 1D AR(1) likelihood. The default remains the original group-by-time field; legacy calls and speed settings remain supported.
- Add natural-scale boundaries, covariance conditioning, high parameter correlations and an independent numerical screen. Shared-F deviation plots use one series. See the [complete survey example](https://fanzhang-lab-shou.github.io/ALSCL/articles/case-fit-survey.html).
- Update English and Simplified Chinese documentation, website and Wiki. Refinement can change estimates at numerical precision; the old speed benchmark is not a promise of cross-version identity. The numerical checks of this release (gradient before and after refinement for four model and F-structure combinations) are in `docs/results/convergence-2.2.2.csv`, produced by `scripts/check_convergence_222.R`.

### 简体中文

- 默认新增受保护的 Newton 收尾（`polish = TRUE`），保留每轮原始优化结果；同一点后续误报失败不再覆盖先前成功结果，原始收敛代码仍可核查。
- 两个拟合函数、回溯分析及模拟拟合新增 `F_structure = "year"`：每时间步共用一个 F，使用正确归一化的一维 AR(1) 似然。默认保留原来的组别 × 时间结构，旧调用写法和加速设置继续支持。
- 新增自然尺度边界、协方差条件数、高参数相关和独立数值筛查。共用 F 偏差图显示单一序列，详见[完整调查案例](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/case-fit-survey.html)。
- 同步中英文文档、网站及 Wiki。收尾可能改变数值精度层面的估计；旧加速基准不构成跨版本逐位一致的承诺。

# ALSCL 2.2.1

- Documentation update: distinguish required inputs, starting values and estimable parameters; document default maps and explicit NULL releases. The own-data script now uses model-default maps (10 / 13 free scalars), with fresh fit diagnostics and figures. / 文档更新：区分必需输入、初值和可估计参数，说明默认 map 与具名 NULL 的解除方法；正式数据脚本改用模型默认 map（10 / 13 个自由标量参数），重新验证拟合并生成配图。

- Add `scripts/fit_own_data_example.R`: import aligned CSV or Excel inputs, build a structured input bundle for both models, inspect diagnostics, save PNG figures and portable results. / 新增三表导入、组装 x、双模型拟合、诊断、配图与保存的完整脚本。
- Expand the English and Simplified Chinese own-data article, Wiki and book with the complete example, explicit adaptation instructions and figures generated from the synthetic CSV workflow. / 同步中英文正式数据案例、Wiki 与书稿，包含完整代码、修改说明及实际运行生成的图。
- Preserve model likelihoods, interfaces and acceleration defaults. / 模型似然、接口和默认加速设置保持不变。

# ALSCL 2.2.0

ALSCL 2.2.0 accepts `run_acl(x)` and `run_alscl(x)` directly. For `YTF_example`, each function selects its model-specific `fit_config` automatically; explicit call arguments override stored settings. The original separate-argument and `do.call()` forms remain valid. Both use the same built-in acceleration; inspect `a$sd_info` or `b$sd_info` for actual execution.

ALSCL 2.2.0 支持直接使用 `run_acl(x)` 和 `run_alscl(x)`。对于 `YTF_example`，函数自动选择对应模型的 `fit_config`，显式传参可覆盖已有设置。原来的逐项传参和 `do.call()` 写法继续有效。两种写法共用内置加速，可查看 `a$sd_info` 或 `b$sd_info` 确认实际执行方式。

- Validate input bundles and preserve explicit overrides, including NULL; keep simulation parameters separate from model fitting settings. / 检查输入列表，保留显式覆盖设置（包括 NULL），并区分模拟与拟合参数。
- Update bilingual examples, R help, function references and workflow scripts. / 更新双语示例、R 帮助、函数参考与工作流脚本。
- Avoid starting a socket worker when only one delta-method quantity remains; compute it directly instead of encountering a one-chunk splitting error. / delta 方法只剩一项待算量时直接计算，避免单进程分组出错。

# ALSCL 2.1.0

- Standard errors now also use several cores on Windows and in GUI front-ends (RStudio, R.app, RGui, Positron), where forked processes are unavailable or discouraged: socket workers compute the delta method when it would take more than about 3 seconds, with results identical to `TMB::sdreport()`. Each fit records how its standard errors were computed in `fit$sd_info` (and prints it when `silent = FALSE`), and the new `alscl_speed_info()` shows what the speed settings mean on the current computer. A new user guide, `docs/SPEED_GUIDE.md` (also on the website), explains every setting, how to check and record them, and when to use TMBad.
- Faster fits, set with the new `alscl_speed()`. By default, standard errors are computed in parallel within one fit (the fixed-effect Hessian by column and the delta method by ADREPORT quantity), with results identical to `TMB::sdreport()` and to ALSCL 2.0.0; fits were 1.13-1.24 times faster in the benchmark. `alscl_speed(framework = "TMBad")` compiles the models with TMB's TMBad library, which made fits 1.25-1.68 times faster, but estimates differ slightly from CppAD (by up to 2.7 × 10⁻⁸, relative, in the fits tested). See `docs/SPEED.md`.
- Separate total optimization starts (`nstarts`) from socket workers (`ncores`), preserving `nstarts = ncores` by default. Record per-start PIDs, elapsed and CPU time, and optimizer diagnostics. / 分开控制总起点数与并行进程数，并返回逐起点执行证据。
- Add reproducible equal-work ACL/ALSCL benchmarks and parallel regression tests. / 新增相同工作量的并行实测与回归测试。

# ALSCL 2.0.0

- ACL 与 ALSCL 两种调查体长模型，支持年度及季度时间步。 / Two survey catch-at-length models with annual or quarterly steps.
- 内置 YTF 教学数据、完整模拟器、Excel 示例及实测数据导入说明。 / Built-in YTF teaching data, simulation, worksheets and observation import.
- 拟合诊断、模型比较、回溯分析，以及可调节的 ggsci 配色。山脊图默认使用 viridis 年份渐变。 / Diagnostics, comparisons, retrospectives and customizable ggsci colors; ridges use sequential viridis by default.
- 简体中文与英文对照的主页及 15 章 Wiki，包含全部公开函数和可复现 R 示例。 / Bilingual README and 15-chapter Wiki with all public functions and reproducible R examples.

安装 / Installation: `remotes::install_github("FanZhang-LAB-SHOU/ALSCL")`.
