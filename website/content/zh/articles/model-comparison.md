# 模型比较

本页用图比较同一调查数据的两次拟合，包括种群序列、捕捞死亡系数、残差、生长、调查拟合、拟合统计量和调查可捕系数。你需要[理解第一次拟合](first-model.html)中的输入列表 `x` 和拟合结果 `a`、`b`。下面的代码块加载最后一节要用的 ggplot2，并把调查表命名为 `dat`。

```r
library(ggplot2)
dat <- x$data.CatL
```

面板或模型组只有一个估计值时显示为点。设置 `se = TRUE` 后，以误差线显示 95% 区间（默认为对数正态区间，见 `interval` 参数），因为只有一个点的带状区间没有可见宽度。该规则适用于种群与捕捞死亡系数图，也分别适用于 `plot_compare_ts()` 中的每个模型。点的大小取 `acl_theme_set()` 的全局 `point_size` 设置（默认 2.5）；`plot_compare_ts()` 中取全局 `compare_point_size` 设置，该设置为 `NULL` 时取 `point_size`。单模型图的点取该图线条的颜色，误差线取区间的颜色。网格线由 `acl_theme_set()` 的 `grid` 设置决定。

## 种群时间序列比较

```r
# 绘制本图
plot_compare_ts(a, b, se = TRUE)
```

[![种群时间序列比较](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_ts.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_ts.png?raw=true)

两次拟合的产卵生物量、补充量、总生物量、总丰度和渔获尾数时间序列，每个量一个面板，纵轴各自取值。ACL 为深蓝实线，ALSCL 为橙色虚线（`compare_colors`、`compare_linetypes`），`se = TRUE` 时加上各自的 95% 区间。渔获尾数面板中，最后一个时间步（2019 年）是没有调查观测提供信息的预测值，所以通向它的一段画成点线，该时间步的点为空心，图注说明了这一点。用它看两个模型在哪里分歧。本例 ACL 和 ALSCL 的总生物量和产卵生物量序列在 2014 年后分开，2015 年起 ALSCL 的产卵生物量比 ACL 低 11% 到 16%；2000 年和 2010-2011 年 ALSCL 的产卵生物量则比 ACL 高 12% 到 16%。自由纵轴使振幅只能在面板内比较，不能跨面板比较。

渔获尾数（`CN`）、渔获重量（`CB`）和补充量（`Rec`）均为每个模型时间步的总量。请查看图注中的单位。年度总量与季度总量对应的时长不同，图中保留各自的原始尺度。即使两组月数据的起始月份不同，经过舍入的月份也会对齐。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_ts)

## 捕捞死亡系数矩阵比较

```r
# 绘制本图
plot_compare_F(a, b)
```

[![捕捞死亡系数矩阵比较](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F.png?raw=true)

F 是每个时间步的捕捞死亡系数，因此 `plot_compare_F()` 和 `plot_compare_F_ts()` 都要求两个模型的时间步长相同。热图用虚线框标出预测的 F，对应图中数据的 `extrapolated = TRUE`。绘制热图或按原年龄组、体长组汇总的时间序列前，函数会检查所有 F 值是否有限。检查未通过时，请先检查拟合结果和收敛诊断（梯度、Hessian 与协方差矩阵以及参数边界），再比较模型。

两次拟合各一张捕捞死亡系数热图，横轴为时间，纵轴为各自的组（ACL 为年龄组，ALSCL 为体长组），共用一个捕捞死亡系数色标。用它看每个模型中捕捞在何时、哪些组最重；两图的行是不同维度，所以比较深色列的时间（本例 2007 至 2010 年）而不是逐格比较，F 汇总图可比较各模型的组间最大值或均值，解读时须区分年龄组和体长组的定义。ACL 热图按拟合使用的年龄标示各行，季度数据可显示小数年龄；最大的年龄组是附加年龄组（plus group），用加号标出（“Age 15+”）。拟合缺少年龄坐标时，行标签为“Age bin 1”、“Age bin 2”等。要在相同年龄上汇总两次拟合，使用 `plot_compare_F_ts(basis = "age")`。两次拟合都是 ALSCL 且体长组不同时，每张热图按各自拟合的顺序排列体长组，最短的体长组在最上方。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_F)

## 残差联合诊断

```r
# 绘制本图
plot_compare_residuals(a, b, dat)
```

[![残差联合诊断](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_residuals.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_residuals.png?raw=true)

四个面板显示两次拟合的样本内对数残差：以直方图表示的对数残差分布、正态分位数-分位数图、各时间步的平均对数残差及两侧各一个标准差的误差线，以及以箱线图表示的各体长组对数残差绝对值。ACL 为深蓝，ALSCL 为橙色。直方图较宽表示离散程度较大；分位数-分位数图中看点的弯曲和不对称，它们提示偏斜或重尾，不要看斜率，因为这些残差以拟合的随机效应为条件。从 ACL 和 ALSCL 对 `YTF_example` 的拟合模拟数据并重新拟合 48 次，其中 47 次通过收敛诊断，这 47 次的标准化条件残差的标准差都小于 1（0.94 到 0.98；[residual-sd-refits.csv](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/residual-sd-refits.csv)）。对数残差绝对值较大的体长组拟合较差，例如本例 ALSCL 的 16 cm 组和 50 cm 组。误差线表示残差的离散程度，不是均值的置信区间。

某个时间步全部缺测会断开平均残差线，孤立的有观测时间步仍显示为点。只有该时间步至少有两个观测体长组时才绘制误差线；仅有一个观测时仍保留残差点。

平均残差面板保留拟合的全部时间范围，包括第一个或最后一个时间步全部缺测的情况。这些时间步保留横轴位置，但不会补造残差或误差线。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_residuals)

## 两模型各年龄组的平均体长

第一个代码块模拟参考曲线所用的年龄鉴定资料，第二个代码块绘制本图。

```r
# 模拟的年龄鉴定资料，并非论文实测
set.seed(42)
ref <- data.frame(Age = rep(1:15, each = 5))
ref$Length <- VB_func(60, .2, 1/60, ref$Age) + rnorm(nrow(ref), 0, 2)
head(ref)
```

```r
# 绘制本图
plot_compare_growth(a, b, age_range = c(1, 15), ref_data = ref,
  ref_name = "Simulated age readings",
  nls_start = list(Linf = 60, k = 0.2, t0 = 1/60))
```

[![两模型各年龄组的平均体长](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_growth.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_growth.png?raw=true)

左图是两次拟合按同一口径计算、并取各时间步均值的各年龄平均体长（ACL 深蓝实线，来自年龄-体长转换矩阵；ALSCL 橙色虚线，来自拟合的各年龄组、各体长组尾数），另有 `nls()` 对 `ref_data` 拟合的深灰色点划线参考曲线及该数据的灰点。副标题给出口径和时间步，以及参考曲线的 `Linf` 和 `k`。右图是两次拟合按同一口径的给定年龄的体长分布热图，横轴为拟合年龄，纵轴为体长，每个格子从体长组的下界画到上界；ALSCL 的热图是拟合尾数中各年龄组在各体长组的比例。两图都把最大的年龄组（附加年龄组）标为 15+。左图不画由两次拟合的生长参数计算的曲线。在 ACL 中，`Linf`、`k` 和 `t0` 是各年龄平均体长曲线的参数；在 ALSCL 中，它们决定各体长组的生长增量和补充个体的平均体长，所以两个模型的参数含义不同。本图采用默认的 `basis = "population"`。`compare_models(a, b, dat)$length_at_age` 以表格给出各年龄平均体长，但按调查口径计算（`Basis` 列），即各体长组的尾数先乘以该组的调查可捕系数，所以表中的数值就是 `plot_compare_growth(a, b, basis = "survey")` 所画的数值。两次拟合的线在 50 cm 附近持平，因为最后一个体长组包含 49 cm 以上的全部个体，并用其中点代表。参考数据的体长没有归入体长组，所以参考曲线继续上升。

`observed` 把年龄鉴定得到的各年龄平均体长加画为点，可带标准差或区间，例如 `plot_compare_growth(a, b, observed = readings, basis = "survey")`，其中 `readings` 见[生长、死亡与残差图](growth-mortality.html)。与调查中采集的鉴定资料比较时用 `basis = "survey"`。省略 `age_range` 时画两次拟合的全部年龄组；显式范围须为两个有限且递增的年龄，选取其中的年龄组。`years` 选择求均值的时间步。

拟合参考曲线至少需要三个不同年龄的完整年龄和体长观测对。曲线从拟合的 `t0` 和 `age_range` 下限两者中较大的值开始绘制，止于 `age_range` 的上限。默认上下限取自两次模型拟合的全部年龄组。如果默认初值导致拟合失败，函数会根据观测年龄和体长重新选择初值，再拟合一次参考曲线。如果曲线仍然拟合失败，请核对 `ref_data` 中 `Age` 和 `Length` 的单位是否与模型拟合所用单位一致。要更换初值，可参照示例，通过 `nls_start` 传入命名列表或命名数值向量。如果上限小于或等于拟合的 `t0`，可扩大 `age_range` 以包含更大的年龄。省略参考曲线时，图中仍可显示模型估计和观测点。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_growth)

## 两模型调查拟合

```r
# 绘制本图
plot_compare_CatL(a, b, dat, years = c(2000, 2005, 2010, 2015))
```

[![两模型调查拟合](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_CatL.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_CatL.png?raw=true)

所选时间步（`years`，省略则显示全部）的调查丰度指数随体长变化，每个时间步一个面板。灰点（“Observed”）为观测指数，深蓝实线为 ACL 拟合，橙色虚线为 ALSCL 拟合，均为 `exp(Elog_index)` 中位数，零值和缺失观测不画点。用它看哪个模型跟得上观测的体长组成；本例两者都跟上 20 cm 附近的峰，ALSCL 曲线的局部起伏更多。可结合各体长组的 F 和其他设置检查这些起伏的原因。

纵轴标签来自 `ylab$survey`，默认为 Survey index；用 `acl_theme_set(ylab = list(survey = "Survey index (relative units)"))` 可一次改好所有调查拟合图的标签，单模型对数图会加上前缀 Log。`ylab$catch` 只用于渔获量图。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_CatL)

## 拟合指标比较

```r
# 绘制本图
plot_compare_metrics(a, b, dat)
```

[![拟合指标比较](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_metrics.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_metrics.png?raw=true)

柱图显示 `diagnostic_metrics()` 的样本内拟合统计量，即调查指数的均方根误差和平均绝对误差、R 平方、平均绝对百分比误差、赤池信息准则和贝叶斯信息准则、负对数似然以及估计参数的个数。ACL 为深蓝，ALSCL 为橙色。按各统计量的定义解读。误差较低、R 平方较高表示拟合值与这些观测更接近；AIC 和 BIC 还惩罚参数数量。信息准则只应在同一观测、相容似然的拟合之间比较。本例 ACL 的数值较好；一个模拟数据集不能证明普遍优势，也不能确定差异原因。

柱图与 `diagnostic_metrics()` 使用同一计算。只纳入有限的正观测，观测单元处的非有限预测或维度不一致会报错，常数观测的 R 平方等无定义指标不画柱，在该行起点标为 `NA`。先运行 `compare_models()` 核对两次拟合是否可比。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_metrics)

## 固定调查可捕系数

```r
# 绘制本图
plot_compare_selectivity(a, b)
```

[![固定调查可捕系数](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_selectivity.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_selectivity.png?raw=true)

每次拟合所输入的各体长组调查可捕系数 `q`（`sel_L50` 和 `sel_L95`，或 `survey_q`），ACL 为深蓝实线加点，ALSCL 为橙色虚线加点。用它确认每次拟合用的可捕系数曲线；本例两条曲线重合，因为输入相同；这些值是固定输入而不是估计的选择性，两次拟合若不同，只说明输入不同。`survey_q` 按体长和时间步给出时，每条不同的曲线各画一条线，并在图注中说明。各年龄组的调查选择性（`survey_q_age`）不显示。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_selectivity)

## 每个时间步捕捞死亡系数的最大值

```r
# 绘制本图
plot_compare_F_ts(a, b, method = "apical",
  title = "Maximum fishing mortality rate by time step")
```

[![每个时间步捕捞死亡系数的最大值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F_apical.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F_apical.png?raw=true)

设置 `method = "apical"` 时，每个点代表一个时间步内最大的 F。默认情况下，ACL 取各年龄组捕捞死亡系数的最大值（apical F），ALSCL 取各体长组捕捞死亡系数的最大值。各年龄组的 F 综合了各体长组的存活情况，因此即使针对同一种群，两个最大值也可能不同。此时宜比较变化趋势。点线和空心点标出最后一个时间步（2019 年），这一年的 F 由 F 过程预测。参见 [BAM 模型中的 apical F，式 14b](https://repository.library.noaa.gov/view/noaa/4847/noaa_4847_DS1.pdf#page=11)。

设置 `basis = "age"` 可按两个拟合共有的年龄组和时间步比较各年龄组的 F。对于 ALSCL，函数会补算附加年龄组和最后一个时间步的 F。M 为常数时，使用各年龄组、各体长组的尾数（`report$NLA`）和各体长组的总死亡系数（`report$ZL`）。拟合报告含有 `report$M_LAY` 时，使用 `report$NLA`、各体长组的捕捞死亡系数（`report$FL`）和按体长、年龄及时间步给出的自然死亡系数（`report$M_LAY`）。如果缺少 `report$NLA`，两条序列都会排除附加年龄组和最后一个时间步。

F 是每个模型时间步的瞬时死亡系数，每季度的 F 和每年的 F 不能共用一个纵轴。无论 `basis` 取哪个值，两个拟合的时间步长都必须相同，否则函数会停止；此时可用 `plot_fishing_mortality()` 分别绘制每个拟合，或用相同的 `growth_step` 拟合两个模型。按季度拟合时，纵轴显示每季度的 F。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_F_ts)

## 每个时间步的平均捕捞死亡系数

```r
# 绘制本图
plot_compare_F_ts(a, b, method = "mean",
  title = "Mean fishing mortality rate by time step")
```

[![每个时间步的平均捕捞死亡系数](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F_mean.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_F_mean.png?raw=true)

两次拟合的平均捕捞死亡系数，即每个时间步各组 `F` 的非加权平均，样式同上，最后一个时间步的预测值也与上图一样画成点线和空心点。当关心 F 在各组间的整体分布而不是其峰值时用它；平均值取决于模型有多少低 F 的组（本例 15 个年龄组对 23 个体长组），所以看时间模式（两者都在 2008 年达峰）而不是水平高低。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_compare_F_ts)

## 模拟值与条件估计

```r
# 将真值与报告中的估计对齐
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
# 绘制本图
quantity_names <- c(B = "Total biomass", SSB = "Spawning stock biomass (SSB)",
                    Rec = "Recruitment")
series <- rbind(estimates, data.frame(Year = truth$Year, Quantity = truth$Quantity,
                                      Value = truth$Truth, Model = "Simulated value"))
series$Quantity <- factor(quantity_names[series$Quantity], levels = quantity_names)
series$Model <- factor(series$Model, levels = c("ACL", "ALSCL", "Simulated value"))
ggplot(series, aes(Year, Value, color = Model, linetype = Model)) + geom_line() +
  expand_limits(y = 0) +
  # 与软件包的图一样，标出第一年和最后一年
  scale_x_continuous(breaks = c(seq(2000, 2016, by = 2), 2019)) +
  scale_color_manual(values = c(setNames(acl_theme("compare_colors"), c("ACL", "ALSCL")),
                                "Simulated value" = "black")) +
  scale_linetype_manual(values = c(ACL = "solid", ALSCL = "solid",
                                   "Simulated value" = "dashed")) +
  facet_wrap(~Quantity, scales = "free_y", ncol = 1) + theme_acl() +
  labs(x = "Year", y = "Estimate", color = NULL, linetype = NULL,
       title = "Estimated and simulated population of YTF_example")
```

[![模拟值与条件估计](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/truth.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/truth.png?raw=true)

模拟种群的总生物量、产卵生物量和补充量（“Simulated value”，黑色虚线）与 ACL（深蓝）、ALSCL（橙色）拟合的对照，每个量一个面板，按此顺序排列。第一个代码块由 `x$truth` 和两份报告构造 `truth` 与 `estimates`。本例 ACL 紧贴模拟值，ALSCL 的总生物量和产卵生物量在 2013 年后低于模拟值。这是年龄结构操作模型的一次模拟及给定设置下的拟合。要评估表现如何随模型结构变化，需要在不同生成假设下开展重复模拟。

