# 生长、死亡与残差图

本页为一次拟合绘制生长、捕捞死亡系数、固定的自然死亡系数和调查可捕系数、残差、补充量与捕捞死亡系数的偏差，以及体长组成。你需要[理解第一次拟合](first-model.html)中的拟合结果 `a` 和 `b`。下面的代码块加载部分小节要用的 ggplot2 和 patchwork。

```r
library(ggplot2)
library(patchwork)
```

## 各年龄组的平均体长

```r
# 模拟的年龄鉴定资料，并非论文实测
set.seed(42)
ref <- data.frame(Age = rep(1:15, each = 5))
ref$Length <- VB_func(60, .2, 1/60, ref$Age) + rnorm(nrow(ref), 0, 2)
# 先把每个体长归入模型的体长组，再求均值
ref$Mid <- b$len_mid[findInterval(ref$Length, b$len_border) + 1]
readings <- data.frame(age = 1:15,
  mean_length = as.numeric(tapply(ref$Mid, ref$Age, mean)),
  sd_length = as.numeric(tapply(ref$Mid, ref$Age, sd)))
# 绘制本图
plot_VB(b, observed = readings, parameter_curve = TRUE)
```

[![各年龄组的平均体长](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/VB.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/VB.png?raw=true)

对 ALSCL 拟合，`plot_VB()` 画由拟合的各年龄组、各体长组尾数算出的各年龄平均体长，并取各时间步的均值（实线，数值与 `length_at_age()` 相同）。在 ALSCL 中，`Linf` 和 `k` 决定各体长组的生长增量，`Linf`、`k` 和 `t0` 决定补充个体的平均体长，所以它们不是各年龄平均体长的 von Bertalanffy 曲线的参数（[模型原理](model-theory.html#paper-differences)）。默认图 `plot_VB(b)` 只画实线，不标注 `Linf` 和 `k`。`parameter_curve = TRUE` 把由 `Linf`、`k` 和 `t0` 计算的曲线加画为灰色虚线，图例和标注中称为“Curve from the growth parameters”，标注给出 `Linf` 和 `k`；原始结构下，这条曲线给出第一个时间步各年龄的平均体长，也给出各时间步补充个体的平均体长。`observed` 把年龄鉴定得到的各年龄平均体长加画为点（“Age readings”），本例带两侧各一个标准差的误差线。对 ACL 拟合，`plot_VB(a)` 画 von Bertalanffy 曲线，它就是该模型的各年龄平均体长，并标注 `Linf` 和 `k`。

每个体长组用其中点代表。本例最后一个体长组包含 49 cm 以上的全部个体，中点为 50 cm，所以高龄组的平均体长在 50 cm 处持平，低于虚线。与年龄鉴定资料比较时，请像上面的代码那样，先把鉴定个体的体长归入模型的体长组，两者才按同样的方法计算。与调查中采集的鉴定资料比较时用 `basis = "survey"`，此时各体长组的尾数先乘以该组的调查可捕系数。`years` 选择求均值的时间步。

`se = TRUE` 画由 `Linf`、`k` 和 `t0` 计算的曲线的 95% 区间，对 ACL 拟合是图中的曲线，对 ALSCL 拟合是虚线。本例中这三个参数都固定，所以曲线没有区间，`se = TRUE` 会给出警告，图中不画区间。模型不报告由拟合尾数算出的平均体长的标准误，所以不画虚线而设 `se = TRUE` 时，函数同样给出警告，不画区间。若生长参数的协方差不可用或无法使用，函数同样会警告且不画区间，保留传入的标签、字号、刻度和主题。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_VB)

## 各时间步各年龄组的平均体长

```r
# 绘制本图
plot_length_at_age(b, ages = c(2, 5, 8, 11))
```

[![各时间步各年龄组的平均体长](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/length_at_age.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/length_at_age.png?raw=true)

每个面板显示一个年龄组在各时间步的平均体长，数值来自 `length_at_age()`。原始结构的 ALSCL 拟合中，第一个时间步各年龄组的体长分布由 `Linf`、`k` 和 `t0` 给出。之后各时间步的体长由生长增量和各体长组的死亡决定，所以平均体长在最初几年发生变化，随后随补充和捕捞而变动。ACL 拟合只用一个年龄-体长转换矩阵，得到水平线。各面板有各自的纵轴时（默认的 `facet_scales = "free"` 或 `"free_y"`），这样的面板纵轴范围为该值上下各 5%，只在该值处有一个刻度标签；`facet_scales = "fixed"` 或 `"free_x"` 时，各面板共用一个纵轴，刻度照常标注。`observed` 接受年龄鉴定得到的各时间步、各年龄平均体长（列 `year`、`age` 和 `mean_length`，可加 `sd_length`），画成所属年龄组面板中的点；与调查中采集的鉴定资料比较时用 `basis = "survey"`。`ages` 和 `years` 选择年龄组和时间步，`facet_by = "none"` 把全部年龄组画在一个面板中。

月步长模型即使只选取 1、4、7、10 月，横轴仍按月步长标注。年龄用年表示。如果年龄组间隔为一个月且包含 1 月龄，`ages = 0.083` 和 `observed` 中的年龄 0.083 都对应 1 月龄组。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_length_at_age)

## 给定年龄的体长分布

```r
# 绘制本图
plot_pla(b)
```

[![给定年龄的体长分布](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/pla.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/pla.png?raw=true)

静态矩阵 `pla` 的每一列给出一个年龄组的体长组概率，列内概率之和为 1。ACL 在每个时间步用它将各年龄组的尾数转换为各体长组的尾数。ALSCL 在每个时间步用它的第一列分配补充个体的体长，后续体长分布由生长和存活过程决定。采用原始结构的 ALSCL 拟合在第一个时间步中，每个年龄组使用各自的列。设置 `structure = list(initial_length = "growth")`（属于 `structure = "von_bertalanffy"`）时只使用第一列，每个较大的年龄组由前一个年龄组经过存活和一个生长步得到，模型不使用图中的其他列。要得到 ALSCL 拟合中某年龄组在某时间步的体长分布，将 `report$NLA` 中对应的体长向量除以其总和。它可能与图不同：在一个固定参数、`initial_length = "growth"` 的测试中，第一个时间步附加年龄组（plus group）的平均体长由 `pla` 计算为 37.9，由 `NLA` 计算为 45.4。颜色表示各组概率，最后一个体长组包含分布的上尾。横轴显示拟合年龄，最大的年龄是附加年龄组，标为“15+”。保存时没有年龄元数据的结果按年龄组的位置绘制，横轴标签为 Age bin。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_pla)

面板或模型组只有一个估计值时显示为点。设置 `se = TRUE` 后，以误差线显示 95% 区间（默认为对数正态区间，见 `interval` 参数），因为只有一个点的带状区间没有可见宽度。该规则适用于种群与捕捞死亡系数图，也分别适用于 `plot_compare_ts()` 中的每个模型。点的大小取 `acl_theme_set()` 的全局 `point_size` 设置（默认 2.5）；`plot_compare_ts()` 中取全局 `compare_point_size` 设置，该设置为 `NULL` 时取 `point_size`。单模型图的点取该图线条的颜色，误差线取区间的颜色。网格线由 `acl_theme_set()` 的 `grid` 设置决定。

## ACL 各年龄组捕捞死亡系数随时间的变化

`plot_fishing_mortality()` 从 `acl_theme_set()` 取标题、坐标轴标签、`x_breaks` 和 `x_expand`，标题键为 `F_year`、`F_age`、`F_length`（区间图加 `_se`），标签为 `xlab$year`、`xlab$age` 或 `xlab$length` 以及 `ylab$F`。年龄模式的横轴显示拟合年龄，附加年龄组标为“15+”这样的形式；带区间（`se = TRUE`）的 ALSCL 图只显示附加年龄组之前的年龄。保存时没有年龄元数据的结果按年龄组的位置绘制，未设置 `xlab$age` 时默认标签为 Age bin。默认的 `ylab$F` 标签注明捕捞死亡系数的时间基准，例如“Fishing mortality rate (per year)”；调用中给出的标签和刻度优先。`base_theme` 接受 `"theme_bw"`、`"bw"` 等主题名、ggplot2 主题对象或 `NULL`（全局设置），各种情况下网格线都由 `grid` 设置决定。

```r
# 绘制本图
plot_fishing_mortality(a, type = "year", se = TRUE)
```

[![ACL 各年龄组捕捞死亡系数随时间的变化](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ACL_year.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ACL_year.png?raw=true)

每个面板显示 ACL 一个年龄组的瞬时捕捞死亡系数（`F`）及其近似 95% 区间。F 的时间单位由模型时间步决定，本例为一年，季度拟合则为一个季度。每条线的最后一个时间步（2019 年）画成空心点，因为该时间步的 F 没有调查观测提供信息；这些面板较窄，通向该点的虚线段太短，看不出是虚线。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_fishing_mortality)

## ACL 各时间步各年龄组的捕捞死亡系数

```r
# 绘制本图
plot_fishing_mortality(a, type = "age", se = TRUE)
```

[![ACL 各时间步各年龄组的捕捞死亡系数](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ACL_age.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ACL_age.png?raw=true)

每个面板显示 ACL 在一个时间步的估计值及其近似 95% 区间，横轴为拟合年龄（附加年龄组标为“15+”）。本例中多数年份的曲线较平，表示各年龄组捕捞死亡系数的估计值相近；2007 至 2010 年低龄组的估计值较高。2019 年面板的线为虚线，因为最后一个时间步的 F 是没有调查观测提供信息的预测值。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_fishing_mortality)

## ALSCL 各体长组捕捞死亡系数随时间的变化

```r
# 绘制本图
plot_fishing_mortality(b, type = "year", se = TRUE)
```

[![ALSCL 各体长组捕捞死亡系数随时间的变化](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_year.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_year.png?raw=true)

每个面板显示一个体长组的捕捞死亡系数（`FL`）随时间的变化及其近似 95% 区间。本例在 2008 年前后的高值以中等体长组最为明显。每条线的最后一个时间步（2019 年）画成空心点，因为该时间步的 F 没有调查观测提供信息；这些面板较窄，通向该点的虚线段太短，看不出是虚线。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_fishing_mortality)

## ALSCL 各时间步各年龄组的捕捞死亡系数

```r
# 绘制本图
plot_fishing_mortality(b, type = "age", se = TRUE)
```

[![ALSCL 各时间步各年龄组的捕捞死亡系数](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_age.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_age.png?raw=true)

ALSCL 将同一年龄组各体长组的存活尾数相加，再除以该年龄组的期初尾数，得到存活比例。本例中 M 为常数，各年龄组的捕捞死亡系数为 `FA = -log(存活比例) - M`。

每个面板显示一个时间步。设置 `se = TRUE` 时，图中显示 2000 至 2018 年 1 至 14 龄的估计值及近似 95% 区间。它们对应 `report$FA` 中有标准误的单元格。`report$ZA` 保存相应的各年龄组总死亡系数。

设置 `se = FALSE` 时，图中还显示附加年龄组（15+）和最后一个时间步。M 为常数时，函数用各年龄组、各体长组的尾数（`report$NLA`）和各体长组的总死亡系数（`report$ZL`）补算这些值。拟合报告含有 `report$M_LAY` 时，函数使用 `report$NLA`、各体长组的捕捞死亡系数（`report$FL`）和按体长、年龄及时间步给出的自然死亡系数（`report$M_LAY`）。计算各年龄组的 F 时，从该年龄组的总死亡系数中减去按各体长组尾数加权的平均 M。各年龄组的 F 是汇总量，模型中的存活和渔获量使用各体长组的 F。M 随体长变化时，各年龄组的 F 可以为负，图中的面板此时会低于零（[模型原理](model-theory.html#growth)）。

最后一个面板用虚线表示 F 过程的预测值，因为没有后续调查观测这一时间步的存活情况。`extract_estimates(b, "FA")` 返回所有年龄和时间步的估计值，附加年龄组和最后一个时间步的标准误为 `NA`。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_fishing_mortality)

## ALSCL 各时间步各体长组的捕捞死亡系数

```r
# 绘制本图
plot_fishing_mortality(b, type = "length", se = TRUE)
```

[![ALSCL 各时间步各体长组的捕捞死亡系数](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_length.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/F_ALSCL_length.png?raw=true)

每个面板显示一个时间步各体长组的捕捞死亡系数及其近似 95% 区间。横轴按体长组中点（`len_mid`）的实际间距绘制。本例中，体长约 20 至 35 cm 的体长组捕捞死亡系数估计值较高。2019 年面板的线为虚线，因为最后一个时间步的 F 是没有调查观测提供信息的预测值。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_fishing_mortality)

## 拟合所用的自然死亡系数和调查可捕系数

```r
# 绘制本图
(plot_natural_mortality(b, title = "Natural mortality rate") +
   expand_limits(y = 0)) |
  plot_survey_catchability(b, point_size = 1.5,
    title = "Survey catchability at length")
```

[![拟合所用的自然死亡系数和调查可捕系数](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/inputs.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/inputs.png?raw=true)

两个面板显示的都是你给定的输入，不是估计值。`plot_natural_mortality()` 的图形随 `M` 的形式而定。单个数值画成水平线（如本例，副标题为“One value for all age classes and time steps”）；按年龄组给定时画 M 随年龄的变化，随时间变化时改为画 M 随时间步的变化，每个年龄组一个面板；按体长给定（ALSCL）时画 M 随体长的变化。`plot_survey_catchability()` 显示由 `sel_L50` 和 `sel_L95` 或由 `survey_q` 给出的可捕系数随体长的变化。`survey_q` 各时间步不同时，每条不同的曲线画一条线并标出其适用的时间步；`type = "age"` 显示各年龄组的调查选择性（`survey_q_age`）。调查丰度指数不能确定总死亡中捕捞死亡和自然死亡各占多少，也不能确定可捕系数的水平，所以 F、渔获量和丰度的水平取决于这两项输入（[选择拟合设置](fitting-controls.html)）。报告中请把它们与估计值一并给出。

当图例列出的年份较多时，年份会分行显示，便于查阅每条曲线对应的调查年份。

绘图时，若两条曲线在各体长组的数值取 15 位有效数字后相同，图中只画先出现的一条。这样，`0.1 + 0.2` 和 `0.3` 的舍入差异就不会使图例重复。模型仍使用输入的原始数值。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_natural_mortality)

## 按体长组分面的对数残差

```r
# 绘制本图
plot_residuals(b, facet_by = "length")
```

[![按体长组分面的对数残差](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/residuals_length.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/residuals_length.png?raw=true)

对数残差，即观测对数调查指数减拟合值，每个体长组一个面板，横轴为时间。深蓝线连接残差，灰线为零，青绿色虚线为平滑线。用它找模型拟合不好的体长组（零值和缺失观测没有残差）；多年同号的残差（如本例 16 cm 组为正、20 cm 组为负）说明系统性偏差，序列末端的趋势（如 50 cm 组）提示模型没有跟上的变化。

每个分面内，缺失或排除的观测会断开残差线和趋势线。单个有效观测画成点。连续 2 到 5 个观测用直线拟合趋势，连续至少 6 个观测用 loess。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_residuals)

## 按时间步分面的对数残差

```r
# 绘制本图
plot_residuals(b, facet_by = "year")
```

[![按时间步分面的对数残差](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/residuals_year.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/residuals_year.png?raw=true)

同一组残差按体长排列，每个时间步一个面板，横轴为体长，带零线和平滑线。观察哪些体长范围的残差持续高于或低于零。本例 2015 年起最大体长组的正尖峰表示那几年的观测指数高于拟合值。重复出现的符号变化可提示偏差随体长变化；平滑线在某个体长穿过零线，本身不表示该体长存在偏差。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_residuals)

## 补充量的对数偏差

```r
# 绘制本图
plot_deviance(b, type = "R", log = TRUE, se = TRUE, point_size = 1.2)
```

[![补充量的对数偏差](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_R_TRUE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_R_TRUE.png?raw=true)

点表示估计的补充量对数偏差，误差线表示近似 95% 区间。对数偏差为零时，补充量等于拟合过程的中位数 `exp(mean_log_R)`。负值表示该期补充量低于这个中位数。

最后一次调查指数为正的时间步之后，补充量偏差为预测值，图中用虚线表示。本例中，调查资料可用于估计截至 2019 年的补充量。下文的比值图也按此规则标示。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_deviance)

## 补充量与其中位数之比

```r
# 绘制本图
plot_deviance(b, type = "R", log = FALSE, se = TRUE, point_size = 1.2)
```

[![补充量与其中位数之比](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_R_FALSE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_R_FALSE.png?raw=true)

设置 `log = FALSE` 后，每个点表示该期补充量与其中位数 `exp(mean_log_R)` 之比。2012 年的比值为 1.77，表示估计补充量比中位数高 77%。区间端点由对数尺度的端点取指数得到。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_deviance)

## 捕捞死亡系数的对数偏差

```r
# 绘制本图
plot_deviance(b, type = "F", log = TRUE, se = TRUE, point_size = 1.2)
```

[![捕捞死亡系数的对数偏差](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_F_TRUE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_F_TRUE.png?raw=true)

点和近似 95% 区间表示各期捕捞死亡系数的对数偏差。偏差为零对应 F 过程在原尺度上的中位数 `exp(mean_log_F)`。ALSCL 按体长组分面，ACL 按年龄组分面。各组共用 F 时只有一个面板，标为“All length bins”（ALSCL）或“All age classes”（ACL）。

F 影响下一个时间步的资源量，因此虚线比补充量图提前一个时间步，连接到最后一次调查指数为正的时间步。本例中，2019 年的点是预测值，误差线也画成虚线。在对数和原始尺度的图形数据中，`extrapolated` 都标记预测值。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_deviance)

## 捕捞死亡系数与其中位数之比

```r
# 绘制本图
plot_deviance(b, type = "F", log = FALSE, se = TRUE, point_size = 1.2)
```

[![捕捞死亡系数与其中位数之比](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_F_FALSE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/deviation_F_FALSE.png?raw=true)

每个点表示捕捞死亡系数与其中位数 `exp(mean_log_F)` 之比。比值为 0.5 表示该期该组的捕捞死亡系数为中位数的一半。误差线为对数尺度区间端点取指数后得到的近似 95% 区间。虚线线段和虚线误差线标出 2019 年的预测值。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_deviance)

## 体长组成山脊图

```r
# 绘制本图
plot_ridges(b) # 默认蓝色渐变
```

[![体长组成山脊图](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/ridges.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/ridges.png?raw=true)

每条曲线表示一个时间步各体长组调查指数的相对组成，左图为观测值，右图为拟合值。`plot_ridges()` 返回 patchwork 对象，整张图有一个总标题，两个面板各有标题；`p[[1]]` 和 `p[[2]]` 分别取出观测面板和拟合面板。时间轴在年度拟合中显示年份，在季度拟合中显示季度（如“2000 Q2”）。2013 年之后，体长组成中较大体长的个体比 2010-2012 年多，但多数年份的峰值仍在 20 到 22 cm 附近。可比较两图的峰值位置和分布宽度。某期全部缺测时不绘制该期的观测曲线，部分缺测时仅用有观测的体长组计算观测比例。

缺失或被排除的体长组会断开观测轮廓和填色。孤立的观测体长组在缩放后的组成高度处画为点；归一化仍使用该时间步的全部正观测。左右面板使用相同的时间位置、纵轴范围和时间配色，包括完全缺测的时间步。`spectral` 等 Brewer 配色也支持只有两个时间步的结果。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_ridges)

山脊图的两个面板均保留模型的完整体长范围，包括最小或最大体长组缺测以及全部观测缺失的情况。自定义 `x_breaks` 和全局 `x_expand` 同时作用于两个面板。`ridges_scale` 必须为 `NULL`（自动高度）或一个有限正数；零、负数、缺失值、无穷大和向量均会报错。

## 边界体长组缺测

这个合成绘图示例的最小两个和最大两个体长组均缺测，第一个时间步也全部缺测。两个面板仍显示 10 到 90 个长度单位的范围，并保留四个时间步的位置。观测组成用剩余体长组归一化，拟合组成用全部体长组归一化，两者的归一化总量不同。空白区域不代表零观测。

```r
# 边界体长组缺测的合成绘图示例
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

![边界体长组缺测](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/sparse-panels/ridges-missing-edges.png?raw=true)
