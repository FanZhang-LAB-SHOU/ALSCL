# 评估工作流：从输入列表到保存结果

本页带你把一个拟合好的模型走完评估报告包含的各项分析：保存估计值、检查残差、检验对固定输入的敏感性、对一个被估计的参数做剖面似然（profile likelihood）分析、投影未来情景、拟合模拟重复，最后得到一份用 `save_assessment()` 保存的拟合结果和一个结果表文件夹。你需要已安装软件包（[安装 ALSCL 并完成第一次拟合](getting-started.html)）；使用自己的数据时，按[准备调查数据](data-preparation.html)建立输入列表 `x`。第 4、6、7 步每步都要多次拟合模型，第 5 步直接用第 1 步的拟合做投影，不重新拟合；按需要选做，顺序不限，都从第 1 步的对象开始。

<h2 id="fit-teaching-models">1. 拟合一次，保留对象</h2>

```r
library(ALSCL)
library(ggplot2)
data("YTF_example")
x <- YTF_example
a <- run_acl(x, silent = TRUE)
b <- run_alscl(x, silent = TRUE)
summary(a)
summary(b)
```

ACL 拟合 `a` 用于情景和剖面似然分析，因为一次 ACL 重新拟合不到十秒；ALSCL 拟合 `b` 用于结果提取、残差和投影。`summary()` 打印模型、时间步、F 结构、收敛诊断的结论（`Convergence diagnostics: passed`）和各项检查（梯度、Hessian 与协方差矩阵、边界以及达到极限的参数）的表，然后用两张表列出自然尺度上的固定效应参数，一张列被估计的参数，一张列取固定值的参数，参数名用文字写出，旁边是代码中的名称。F 结构用不到的参数列在取固定值的参数中，并注明未使用。适用时还会在 `Issues` 下列出未通过的检查，在拟合通过检查而 `nlminb()` 以非零收敛码停止时打印一条 `Note`，打印 `Fixed inputs` 一行，说明用了按年龄或按体长给定的自然死亡系数、以 `survey_q` 给出的各体长组调查可捕系数，或以 `survey_q_age` 给出的各年龄组调查选择性；以及来自收敛诊断的 `Advice` 和 `Plausibility notes` 两个列表（[判断拟合是否可用](diagnostics.html#limits)）。先读收敛诊断，因为后面的每个函数都会记录它，`project_model()` 会拒绝未通过检查的拟合。若 `numerical_ok` 为 `FALSE`，按[判断拟合是否可用](diagnostics.html)改一项设置并重新拟合。

<h2 id="section-4">2. 提取结果，保存拟合结果</h2>

```r
parameter_estimates <- extract_parameters(b)
parameter_estimates
estimates <- extract_estimates(b, quantities = c("SSB", "Rec", "F"))
head(estimates)
write.csv(estimates, "ytf_alscl_estimates.csv", row.names = FALSE)
save_assessment(b, "ytf_alscl.rds")
saved <- read_assessment("ytf_alscl.rds")
summary(saved)
saved$recipe$versions
plot_SSB(saved, se = TRUE)
b_again <- refit_model(saved, silent = TRUE)
```

`extract_parameters()` 每个固定效应参数返回一行：`status`（`estimated`、`fixed` 或 `inactive`）、自然尺度上的估计值、标准误和 95% 区间（固定参数为 `NA`）；`exp(mean_log_F)` 是 F 过程的中位数，即第 4 步做剖面似然分析的捕捞死亡系数中位数，每个 F 等于它乘以所在组和时间步的偏差的指数。`extract_estimates()` 返回种群量的长表，带 `year`、`age` 或 `length` 和每个值的区间（默认为对数正态区间，与图中的区间相同；`interval = "wald"` 给出对称区间 `estimate +/- 1.96 * SE`）；ALSCL 的 `F` 按体长组给出（`report_name` 为 `FL`），ACL 按年龄给出，不取平均。`extrapolated` 列在最后一个时间步的捕捞死亡系数和渔获量上为 `TRUE`，没有更晚的调查观测为它们提供信息。F 偏差自由估计时（本例即如此），它们是由 F 过程得到的预测，其标准误同时包含过程误差和前一个时间步的不确定性。若 `map` 把最后的 F 偏差与较早的偏差绑定或将其固定，这些值的得出方式随之改变，但标记不变（[模型原理](model-theory.html#fishing)）。最后几个时间步没有正的调查观测时，捕捞死亡系数和渔获量从最后一个有观测的时间步起都会被标记，其他量从其后一个时间步起被标记。`plot_SSB()`、`plot_biomass()`、`plot_abundance()`、`plot_recruitment()`、`plot_catch()` 和 `plot_fishing_mortality()` 把被标记的时间步画成预测值，并在图注中说明。其他量按名称请求。`extract_estimates(b, c("FA", "N_at_age"))` 返回 ALSCL 各年龄组在每个时间步的 F 和尾数。拟合报告（`b$report$FA`）只包含附加年龄组（plus group）以下各年龄组在最后一个时间步之前的 F，并带有标准误；其余单元格由 `extract_estimates()` 用报告中各年龄组、各体长组的尾数算出，标准误为 `NA`。各年龄组的 F 是由拟合结果推算的汇总量，M 随体长变化时可以为负；存活和渔获量使用各体长组的 F（[模型原理](model-theory.html#growth)）。`N_at_age` 是 `NA` 的别名；标签为“NA”的表写入 CSV 文件后再用 `read.csv()` 的默认设置读回时，这个标签会丢失。`fitted(b)`、`logLik(b)`、`AIC(b)`、`BIC(b)` 和 `nobs(b)` 也可用于拟合结果；保存的协方差非有限或非正定时，`vcov(b)` 返回 `NULL`。

`save_assessment()` 写出一个文件，其中包括 `b` 中除 TMB 对象 `b$obj` 以外的全部内容，以及重新拟合所需的信息（三张表、设置、`map`、边界、初值、软件版本和模型源文件的 MD5 值）。`summary()`、提取函数和绘图函数都能直接用于 `read_assessment()` 读回的对象，同事无需重新拟合就能读你的结果；需要带有当前会话 TMB 对象的拟合结果时，`refit_model()` 使用保存的输入和设置重新拟合，例如用 `refit_model(saved, M = 0.25)` 改变一项假设，并在模型源文件、源码的 Git 修订号，或 ALSCL、TMB、Matrix、RcppEigen 的版本与保存的记录不同时给出警告（各项何时比较，见[复现结果与排除故障](reproducibility.html#reproduce)）。文件已存在时 `save_assessment()` 会停止（传入 `overwrite = TRUE`），拟合结果缺少原始输入和设置时也会停止（把它的输入列表作为 `x` 传入）。

并行保存时，请给每个拟合指定不同文件名。若两个会话用默认的 `overwrite = FALSE` 写入同一新路径，只有一个能成功。如果会话意外中断后仍提示锁错误，请先确认写入进程已停止，再删除报错中列出的锁目录。

<h3 id="outputs">用于与年龄鉴定资料和其他评估比较的输出</h3>

```r
growth <- length_at_age(b)
subset(growth, year == max(year) & age %in% c(1, 5, 10))
# 假定的各年龄组性成熟比例：第四个年龄组有一半个体成熟
ogive <- pmin(1, pmax(0, (seq_along(b$age) - 3) / 2))
ssb <- ssb_at_age(b, maturity = ogive)
head(ssb, 3)
cor(log(ssb$SSB), log(ssb$SSB_model))
catch <- relative_catch(b)
tail(catch, 3)
```

有三个函数返回可以用模型之外的资料核对的量：各年龄平均体长对照年龄鉴定资料，按年龄结构评估模型所用的各年龄组性成熟比例计算的产卵生物量，以及渔获量的趋势对照上报渔获量。它们可用于拟合结果，也可用于保存的拟合结果。

`length_at_age()` 返回各年龄在各时间步的平均体长及其标准差。查看整个种群时用 `"population"`。与同一调查中做过年龄鉴定的鱼比较时用 `"survey"`，此时各体长组的尾数按调查可捕系数加权。

在示例最后一年，1 龄鱼在种群中的平均体长为 10.7 cm，在调查中为 12.8 cm。调查捕到的 1 龄小个体相对较少。到 5 龄时，两种平均体长一致。

**检查首尾体长组。** 计算时用组中点代表组内所有个体。10 龄鱼的平均体长为 49.5 cm，接近最后一组的中点 50 cm。如果大量个体落在没有下限的第一个体长组或没有上限的最后一个体长组，估计的平均值会向该组中点偏移，标准差也可能低估实际离散程度。

**比较同一年龄的平均体长。** ACL 在各时间步使用同一个年龄-体长转换矩阵。ALSCL 则根据每个时间步各年龄组、各体长组的尾数计算平均体长。[Francis（1988）](https://doi.org/10.1139/f88-115)解释了拟合生长增量与拟合各年龄体长的区别。[模型方程](model-theory.html#difference-increment)说明了直接比较两个模型拟合的 `Linf` 和 `k` 为何可能产生误导。

`ssb_at_age()` 把各年龄组的生物量乘以各年龄组的性成熟比例后求和，得到产卵生物量，并同时给出 `SSB_model`，即模型按拟合时给定的各体长组性成熟比例算出的产卵生物量。`maturity` 是每个年龄组一个值的向量，或按年龄组和时间步的矩阵；`weight` 可以给出各年龄的平均体重。要比较的评估按各年龄组的性成熟比例定义产卵生物量时，用这个函数。两条序列都在模型生物量的尺度上，而这个尺度取决于给定的调查可捕系数，所以比较趋势，不比较水平。本例两条对数序列的相关系数为 0.999。

`relative_catch()` 返回渔获尾数和渔获重量，各自除以它在各时间步上的均值，或在 `years` 指定的时间步上的均值。请给出有上报渔获量的时间步，并把上报渔获量除以它在同样时间步上的均值。函数只返回相对值，因为只拟合调查丰度指数时渔获量的水平无法确定（[模型原理](model-theory.html#survey)）。`extrapolated` 列在最后一个时间步为 `TRUE`，该时间步的渔获量取决于没有更晚调查观测提供信息的 F。

```r
plot_VB(b, basis = "survey")
plot_length_at_age(b, basis = "survey", ages = c(1, 5, 10))
plot_SSB(b, maturity_at_age = ogive)
plot_relative_catch(b)
```

有四个绘图函数显示这些输出。`plot_VB()` 画各时间步平均后的各年龄平均体长，`plot_length_at_age()` 按时间步画；两者都接受 `basis`，并可在 `observed` 中给出年龄鉴定得到的各年龄平均体长，画成点。`plot_SSB()` 加上 `maturity_at_age` 后，在模型的产卵生物量旁加画按各年龄组性成熟比例算出的产卵生物量。`plot_relative_catch()` 画渔获量除以各时间步均值所得的比值，通向预测时间步的一段为虚线，预测时间步画成空心点；给出 `observed` 时，加画除以同样时间步均值后的上报渔获量。`plot_natural_mortality()` 和 `plot_survey_catchability()` 显示拟合所用的自然死亡系数和调查可捕系数，渔获量和丰度的水平取决于这两项输入（[生长、死亡与残差图](growth-mortality.html)）。

<h2 id="section-5">3. 按模型时间轴检查残差</h2>

```r
checks <- check_fit(b, max_lag = 4)
head(residuals(b, type = "standardized"))
checks$lag_correlations
checks$plots$heatmap
checks$plots$lag
checks$plots$qq
```

![按体长组和年份排列的调查指数标准化条件残差](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/workflows/residual-heatmap.png?raw=true)

![同一体长组残差相隔一到四个时间步的相关系数](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/workflows/residual-lag.png?raw=true)

![合并标准化残差的正态分位数-分位数图](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/workflows/residual-qq.png?raw=true)

`check_fit()` 把对数残差标准化（观测减拟合的对数指数，再除以拟合的观测 SD），并画三种图。热图按体长组和时间步排列（被排除的零值和空白为灰色），同色成块表示相邻体长组或时间步的残差方向一致。滞后图对每个体长组画出相隔一到 `max_lag` 个时间步的残差相关系数；没有调查的时间步仍是空缺，`checks$lag_correlations` 给出每个点背后的配对数。正态分位数-分位数图（QQ 图）把合并后的残差与标准正态分布 N(0,1) 比较。即使模型设定正确，标准化条件残差的标准差也略小于 1。从 ACL 和 ALSCL 对 `YTF_example` 的拟合模拟数据并重新拟合 48 次，其中 47 次通过收敛诊断，这 47 次的标准化条件残差的标准差都小于 1（0.94 到 0.98；[重新拟合的记录](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/residual-sd-refits.csv)）。因此两端的点略微落在参考线内侧属于预期。示例拟合中，16 cm 体长组几乎每年都是正残差，最大体长组从 2013 年起为正且滞后一步的相关系数为 0.75，QQ 图正尾偏重。虽然拟合通过了收敛诊断，这些规律仍值得查看。残差以拟合的随机效应为条件，所以把这些图当作提示而不是检验；[判断拟合是否可用](diagnostics.html)说明某种规律通常指向哪项设置。

<h2 id="section-6">4. 敏感性情景与剖面似然</h2>

`fit_scenarios()` 在具名的改动下重新拟合同一观测，改动的是模型视为给定的输入（自然死亡系数、调查可捕系数、F 结构、某项 `map`），显示假设改变时结果移动多少。`profile_model()` 把一个被估计的固定效应参数依次固定在网格的每个值上并重新估计其余参数，显示该参数在当前模型及固定值下受到的约束。下面的情景检验示例拟合的两项假设：

| 情景 | 相对基准模型的改动 | 检验什么 |
|---|---|---|
| `reference` | 无：每时间步 `M` = 0.20，`F_structure = "group_year"` | 第 1 步的设置 |
| `low_M` | `M = 0.15` | 自然死亡系数是固定值，F 的水平依赖于它 |
| `shared_F` | `F_structure = "year"`：每个时间步一个 F，各年龄共用 | 是否需要按年龄组分别估计 F |

```r
scenarios <- fit_scenarios(x, list(
  reference = list(),
  low_M = list(M = 0.15),
  shared_F = list(F_structure = "year")
), model = "acl", ncores = 2, F_summary = "mean", silent = TRUE)
scenarios$status
head(scenarios$estimates)
scenario_ids <- c("reference", "low_M", "shared_F")
scenario_ssb <- subset(scenarios$estimates, quantity == "SSB")
# 按 scenario_ids 的顺序画线，先画基准模型
scenario_ssb$scenario <- factor(scenario_ssb$scenario, levels = scenario_ids)
p_scenarios <- ggplot(scenario_ssb, aes(year, estimate, color = scenario)) +
  geom_line(linewidth = 0.8) +
  # 与软件包的图一样，标出第一年和最后一年，并在每一年画刻度线
  scale_x_continuous(breaks = c(seq(2000, 2016, by = 2), 2019), minor_breaks = 2000:2019,
                     guide = guide_axis(minor.ticks = TRUE),
                     expand = expansion(mult = acl_theme("x_expand"))) +
  labs(x = "Year", y = "Spawning stock biomass (SSB)", color = "Scenario",
       title = "ACL spawning stock biomass under three model settings") +
  scale_colour_manual(values = setNames(acl_palette(3), scenario_ids), breaks = scenario_ids,
    labels = c(reference = "Base model",
      low_M = "Natural mortality rate 0.15 per year",
      shared_F = "Fishing mortality by year only")) +
  expand_limits(y = 0) + theme_acl(quantity = "stock") +
  # 与软件包的图相同的右边距为最后一年的标签留出空间
  theme(plot.margin = margin(5.5, 13, 5.5, 5.5))
p_scenarios
acl_save_plot(p_scenarios, "scenario-SSB.png")
```

![三种模型设置下 ACL 的产卵生物量](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/workflows/scenario-SSB.png?raw=true)

每个情景是一个具名的参数列表，用来替换 `x` 中的设置；空列表（`reference`）保留基准模型的设置，`map` 这类列表会整体替换保存的列表，三张表保持不变。情景也可以给出按年龄组或按体长组的 `M`，或者以 `survey_q` 给出调查可捕系数，同时设 `sel_L50 = NULL` 和 `sel_L95 = NULL`（[判断拟合是否可用](diagnostics.html#sensitivity)）。先看 `scenarios$status` 再看曲线。它每个情景一行，记录耗时、错误、警告和收敛诊断结果。未通过检查的情景仍留在 `scenarios$estimates` 中且 `numerical_ok = FALSE`；因错误停止的情景没有估计值。估计值表按情景和年份给出产卵生物量、补充量和 F，其中 F 由 `F_summary = "mean"` 在每个时间步内对各年龄（或体长组）取平均，或由 `"apical"` 取最大值。`ncores` 把各情景放在不同的工作进程上运行，每个情景使用 `x` 中保存的初值组数，`x` 中没有这项设置时只用一组初值。这里三条曲线几乎重合。较低的 M 和共用的 F 使产卵生物量至多变动百分之几；换成自己的数据，曲线之间的差距就是要报告的敏感性。`theme_acl()` 让这张图的外观与软件包的图相同，`acl_palette()` 给出这些图所用的颜色，`acl_save_plot()` 以 300 dpi 保存这张图，尺寸取 `acl_figure_size()` 按图形布局给出的推荐值。

<h3 id="section-7">对被估计的参数做剖面似然分析</h3>

```r
profile_values <- exp(a$opt$par[["mean_log_F"]]) * c(0.9, 1, 1.1)
profile_F <- profile_model(a, "mean_log_F", profile_values,
                           scale = "natural", ncores = 1)
profile_F$grid
p_profile <- ggplot(profile_F$grid, aes(value, delta_nll)) +
  geom_line(linewidth = 0.8, colour = acl_palette(role = "primary")) +
  geom_point(size = 2.5, colour = acl_palette(role = "primary")) +
  labs(x = "Median fishing mortality rate (per year)",
       y = "Change in negative log likelihood",
       title = "ACL likelihood profile of the median fishing mortality rate",
       caption = "Other parameters are refitted at each point; no interval is inferred.") +
  theme_acl()
p_profile
acl_save_plot(p_profile, "profile-F.png")
```

![捕捞死亡系数中位数在三个网格值上的剖面似然](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/workflows/profile-F.png?raw=true)

`profile_model()` 接受 `names(a$opt$par)` 中的一个名称，即拟合估计的固定效应参数；`YTF_example` 固定了 `log_Linf`，对它做剖面似然分析会以“parameter must name one estimated fixed-effect parameter”停止。`scale = "natural"` 时网格按自然尺度给出，且必须落在优化器边界内。`profile_F$grid` 列出每个值的目标函数值、`delta_nll`（相对原拟合 `a` 的负对数似然增量）和该次重新拟合的收敛诊断结果。两侧陡升表示该参数在当前模型及固定参数设置下受到较强约束；这里 F 的中位数变动 10% 使负对数似然上升 0.35 到 0.43。`delta_nll` 小于 -10⁻⁶ 时会警告，表示某个网格拟合得到更低的目标函数值。解读剖面似然前，应检查该次拟合的收敛诊断结果，并用更多组初值重新拟合原模型；很小的负差值可能来自舍入误差。用于报告的剖面似然需要更密的网格，并且每个点的拟合都通过检查。

<h2 id="section-8">5. 投影未来情景</h2>

```r
h <- 4L
w <- as.matrix(x$data.wgt[-1L])
mat <- as.matrix(x$data.mat[-1L])
future_w <- matrix(w[, ncol(w)], nrow(w), h)
future_mat <- matrix(mat[, ncol(mat)], nrow(mat), h)
future_rec <- rep(tail(b$report$Rec, 1), h)
low_F <- project_model(b, F = rep(0.10, h), recruitment = future_rec,
                       weight = future_w, maturity = future_mat)
higher_F <- project_model(b, F = rep(0.25, h), recruitment = future_rec,
                          weight = future_w, maturity = future_mat)
low_F$summary
low_F$assumptions
projection_ssb <- rbind(
  transform(low_F$summary, scenario = "0.10"),
  transform(higher_F$summary, scenario = "0.25"))
p_projection <- ggplot(projection_ssb, aes(year, SSB, color = scenario)) +
  geom_line(linewidth = 0.8) + geom_point(size = 2) +
  # 与软件包的图一样，标出每一年，并在两端为点留出空间
  scale_x_continuous(breaks = 2020:2023, expand = expansion(mult = 0.03)) +
  labs(x = "Year", y = "Spawning stock biomass (SSB)",
       color = "Future fishing mortality rate (per year)",
       title = "ALSCL projection of spawning stock biomass",
       caption = paste("Biomass at the start of each year. Recruitment, weight and maturity are held",
                       "at their last values by assumption; no uncertainty bands are shown.")) +
  scale_colour_manual(values = acl_palette(2)) +
  expand_limits(y = 0) + theme_acl(quantity = "stock") +
  # 与软件包的图相同的右边距为最后一年的标签留出空间
  theme(plot.margin = margin(5.5, 13, 5.5, 5.5))
p_projection
acl_save_plot(p_projection, "projection-SSB.png")
```

![两种未来捕捞死亡系数下 ALSCL 产卵生物量的投影](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/workflows/projection-SSB.png?raw=true)

`project_model()` 用你提供的值把最后一个拟合的种群向未来时间步推进：`F`（每步一个值、各组共用，或组乘时间步的矩阵）、`recruitment`（它的长度决定投影期数），以及完整的 `weight` 和 `maturity` 矩阵，每个未来时间步一列。函数不替你延续任何值；代码重复最后一列观测的体重和成熟比例以及最后一个拟合的补充量，这是需要在报告中说明的选择。`M` 保持拟合时的值，除非另外传入一个数、每个未来时间步一个值，或者每个年龄组一行、每个未来时间步一列的矩阵（也可以只有一列并用于所有时间步）。拟合时按年龄给定且各时间步相同的 M，以及 ALSCL 中按体长给定的 M，都按原样使用。拟合时的 M 随时间变化时，函数不延续任何值，`project_model()` 会停止，直到你给出 `M`。`low_F$summary` 对每个未来时间步列出丰度、生物量、产卵生物量、补充量、渔获尾数和渔获重量以及 F 的平均值和最大值；`low_F$assumptions` 记录每项选择。

每一行描述一个时间步的期初。第一个未来状态是最后一个拟合种群经最后一个拟合的 F 和 M 存活后加上第一个提供的补充量，未来的 `F[t]` 决定第 `t` 步的渔获和进入第 `t + 1` 步的存活。因此第一个提供的 F 不会改变第一个未来产卵生物量；两条曲线从第二步起才分开。投影是确定性的，并以拟合为条件，没有区间、亲体-补充量关系或参考点。用于投影的拟合未通过收敛诊断时 `project_model()` 会停止，除非 `allow_failed_fit = TRUE`，这时覆盖会记录在 `assumptions` 中；出现“weight must be a finite nonnegative 23-by-4 matrix”这类信息，说明某个矩阵的行数（体长组）或列数（未来时间步）不对。

<h2 id="section-9">6. 拟合模拟重复，报告失败率</h2>

```r
pa <- x$parameters
bio <- sim_cal(pa)
iterations <- 1:2
simulation_dir <- tempfile("assessment-sim-")
sm <- sim_data(bio, pa, iter_range = iterations,
               return_iter = iterations[1], output_dir = simulation_dir)
cfg <- x$fit_config$alscl
simulation_fits <- sim_model(iterations, simulation_dir,
  file.path(simulation_dir, "fits_alscl"), model = "alscl", ncores = 1,
  parameters = cfg$parameters, parameters.L = cfg$parameters.L,
  parameters.U = cfg$parameters.U, map = cfg$map, M = pa$M)
simulation_truth <- setNames(lapply(iterations, function(i) {
  e <- new.env(parent = emptyenv())
  load(file.path(simulation_dir, paste0("sim_rep", i)), envir = e)
  s <- e$sim.data
  list(year = s$years, SSB = as.numeric(s$SSB), Rec = as.numeric(s$Rec))
}), paste0("result_rep_", iterations))
stopifnot(identical(names(simulation_fits), names(simulation_truth)))
performance <- summarize_simulations(simulation_fits, simulation_truth,
                                     quantities = c("SSB", "Rec"))
performance$replicates
performance$summary
```

这一步问的是模型能否找回一个已知的种群。`x$parameters` 保存生成 `YTF_example` 的模拟器设置；`sim_cal()` 由它推导生物学量，`sim_data()` 为每个重复写一个文件 `sim_rep<i>`，其中的列表 `sim.data` 含调查表以及逐年的真实 `SSB` 和 `Rec`。`sim_model()` 用所选模型及该模型的初值和 `map`（这里是 `x` 中保存的 ALSCL 配置）拟合每个文件，把每个结果保存为 `result_rep_<i>` 并以命名列表返回，因错误停止的重复连同错误信息一起保留。真值列表必须与拟合使用相同的名称和年份，所以代码逐个读取模拟文件；否则 `summarize_simulations()` 会以“identical unique replicate names”或“time coordinates differ”停止。

读 `performance$summary` 的统计量时同时读它的分母：`n_replicates` 是尝试的拟合数，`n_valid_fits` 是通过收敛诊断的拟合数（`failure_rate` 是未通过的比例），`n_valid_pairs` 是 `bias`、`relative_bias` 和 `rmse` 所用的估计值与真值配对数，`n_intervals` 是 `coverage` 所用的、标准误有限的区间数，`coverage` 是其中包含真值的比例；区间默认为对数正态区间，与图中相同，`interval = "wald"` 给出对称区间的覆盖率。缺少标准误的区间不计入覆盖率；`relative_bias` 跳过真值为零的年份。`performance$replicates` 列出每个重复的检查和耗时，`performance$estimates` 列出每个重复的每一年，包括失败的重复。两个重复只演示用法；正式研究需要足够多的重复，失败率和覆盖率才有意义。

<h2 id="section-11">7. 模拟拟合模型并验证预测</h2>

```r
simulated <- simulate_fit(b, nsim = 2, seed = 42, process = "conditional")
names(simulated$simulations[[1]])
validation <- hindcast_model(x, model = "acl", horizon = 1, nfolds = 3, ncores = 2)
validation$diagnostics
validation$scores
```

另外两项检查从拟合本身出发。`simulate_fit()` 由拟合模型模拟数据，生成新的调查观测。可以固定拟合的种群状态（`"conditional"`）或先抽取新的随机效应（`"resample"`），并为每个重复返回一个 `run_alscl()` 可接受的输入列表 `x`，供你重新拟合并与保存的真值（`truth`）比较；该列表保留 `b` 的拟合配置，但不含 `output`、`ncores` 和 `silent`。`hindcast_model()` 做后向预报（hindcasting）检验。它只用较早的时间步拟合，从最近的 `nfolds` 个预测起点各预测随后 `horizon` 个时间步的调查指数，并把预测与留出的观测对照评分，同时给出朴素预测的分数。按年龄和时间步的自然死亡系数，或按体长和时间步的调查可捕系数，要按完整的时间网格给出。每次训练拟合使用到预测起点为止的各列，预测使用留出时间步的各列。[模型能重现观测并预测留出时间步吗？](case-model-validation.html)完整演示这两项检查。

<h3 id="save-workflow">保存完成的工作流</h3>

```r
record_dir <- "assessment-record"
dir.create(record_dir)
write.csv(scenarios$status, file.path(record_dir, "scenario_status.csv"), row.names = FALSE)
write.csv(profile_F$grid, file.path(record_dir, "profile_F.csv"), row.names = FALSE)
write.csv(performance$summary, file.path(record_dir, "simulation_summary.csv"), row.names = FALSE)
saveRDS(list(input = x, scenarios = scenarios, profile = profile_F,
  projections = list(low_F = low_F, higher_F = higher_F),
  simulation_truth = simulation_truth, performance = performance,
  validation = validation), file.path(record_dir, "workflow_record.rds"))
writeLines(capture.output(sessionInfo()), file.path(record_dir, "session.txt"))
list.files(record_dir)
```

做完所用的步骤后运行这段代码，或只保存已有的对象。第 2 步保存的拟合结果就是评估本身；记录另外加入情景和剖面似然的拟合（不含 TMB 对象的列表）、带假设的投影、模拟的真值与估计表现、检验分数和会话信息，连同输入列表，评估就可以复现。

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 找出残差规律指向的设置 | [判断拟合是否可用](diagnostics.html) |
| 查看去掉近期时间步后估计值的变化 | [运行回溯性分析](retrospectives.html) |
| 带图完整演练模拟与后向预报检验 | [模型能重现观测并预测留出时间步吗？](case-model-validation.html) |
| 针对自己的种群提出敏感性或投影问题 | [评估对假设有多敏感，未来 F 情景会怎样改变结果？](case-sensitivity-projection.html) |
| 复现结果或排除故障 | [复现结果与排除故障](reproducibility.html) |
