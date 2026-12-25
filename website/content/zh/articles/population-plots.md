# 调查与种群图

本页为一次拟合画出对调查的拟合和种群估计。每节一张图，显示总量、各年龄组或各体长组的调查丰度指数、丰度、生物量、产卵生物量、渔获量或补充量。代码使用[理解第一次拟合](first-model.html)中的输入列表 `x` 和 ALSCL 拟合 `b`；会话中没有它们时，第一个代码块会建立它们。每节说明图中要看什么，并链接到该函数的全部参数。

```r
library(ALSCL)
x <- YTF_example
b <- run_alscl(x, silent = TRUE)  # 约需 15 秒；会话中已有 b 时跳过这一行
b$diagnostics$numerical_ok
```

`type` 等选项参数不区分大小写，`plot_SSB(b, type = "sbl")` 与 `type = "SBL"` 画出同一张图。时间轴总会标出第一年和最后一年。最后一次调查观测之后的丰度、生物量、产卵生物量和补充量是预测值，画法与下文预测的渔获量相同，即虚线加空心点，或颜色较浅、轮廓为虚线的柱；`YTF_example` 的最后一个时间步有调查观测，所以这些图没有预测值。

## 各体长组的调查丰度指数（对数尺度）

```r
# 绘制本图
plot_CatL(b, facet_by = "length", exp_transform = FALSE,
  point_size = 1, ylab = "Log survey index")
```

[![各体长组的调查丰度指数（对数尺度）](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/CatL_length_FALSE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/CatL_length_FALSE.png?raw=true)

每个体长组一个面板，横轴为时间，纵轴为对数调查指数。橙色点（图例“Observed”）为观测的对数指数，深蓝色线（“Fitted”）为拟合的 `Elog_index`。用它逐组检查拟合；点连续偏在线的一侧（如本例的 16 cm 组和 50 cm 组）说明该组被系统低估或高估，对数尺度让大小体长组的偏离同样可读。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_CatL)

## 各体长组的调查丰度指数（原尺度）

```r
# 绘制本图
plot_CatL(b, facet_by = "length", exp_transform = TRUE,
  point_size = 1, ylab = "Survey index")
```

[![各体长组的调查丰度指数（原尺度）](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/CatL_length_TRUE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/CatL_length_TRUE.png?raw=true)

同样的面板改为原尺度。深蓝色线为 `exp(Elog_index)`，即拟合对数正态分布的中位数，橙色点为观测指数。用它按指数单位读取偏差；误差是乘性的，高值处看似很大的差距与低值处的小差距可能是相同的相对偏差。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_CatL)

## 各时间步的调查丰度指数（对数尺度）

```r
# 绘制本图
plot_CatL(b, facet_by = "year", exp_transform = FALSE,
  line_size1 = 0.6, line_size2 = 0.4,
  ylab = "Log survey index")
```

[![各时间步的调查丰度指数（对数尺度）](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/CatL_year_FALSE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/CatL_year_FALSE.png?raw=true)

每个时间步一个面板，横轴为体长，纵轴为对数调查指数。细橙色线（“Observed”）为观测对数指数随体长的变化，粗深蓝线（“Fitted”）为拟合的 `Elog_index`。用它检查同一时间步内的拟合形状；深蓝线没有跟上的突起（如本例后几年最大体长组处）就是拟合未能解释的体长结构。

按年份分面时，`line_size1` 设置拟合线宽，`line_size2` 设置观测线宽。遇到缺测会断开观测线，孤立的观测以点显示，大小由 `point_size` 控制；图例中观测序列的图标与图中一致，显示线、点或两者。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_CatL)

## 各时间步的调查丰度指数（原尺度）

```r
# 绘制本图
plot_CatL(b, facet_by = "year", exp_transform = TRUE,
  line_size1 = 0.6, line_size2 = 0.4,
  ylab = "Survey index")
```

[![各时间步的调查丰度指数（原尺度）](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/CatL_year_TRUE.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/CatL_year_TRUE.png?raw=true)

曲线表示调查指数在原尺度上的拟合中位数 `exp(Elog_index)`，观测值按体长组显示。比较观测指数和拟合指数峰值所在的体长组，再查看这些体长组的残差。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_CatL)

## 丰度 N

```r
# 绘制本图
plot_abundance(b, type = "N", se = TRUE)
```

[![丰度 N](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_abundance_N.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_abundance_N.png?raw=true)

总丰度是每个时间步各组估计尾数之和。阴影为近似 95% 区间，默认是对数正态区间 `exp(log(estimate) +/- 1.96 * SE / estimate)`，其中 SE 是估计值的标准误。该区间不会低于零；`interval = "wald"` 绘制对称区间 `estimate +/- 1.96 * SE`。本例总丰度在 2012 年上升，同年估计补充量达到峰值。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_abundance)

## 丰度 NA

```r
# 绘制本图
plot_abundance(b, type = "NA", se = TRUE)
```

[![丰度 NA](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_abundance_NA.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_abundance_NA.png?raw=true)

每个面板显示一个年龄组的估计尾数和近似 95% 区间。面板用拟合年龄标注，最大的年龄组是附加年龄组（plus group），用加号标出（“Age 15+”）。追踪同一世代时，将某期该年龄组的尾数与下一期相邻较高年龄组的尾数对照。各面板使用各自的纵轴尺度。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_abundance)

## 丰度 NL

```r
# 绘制本图
plot_abundance(b, type = "NL", se = TRUE)
```

[![丰度 NL](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_abundance_NL.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_abundance_NL.png?raw=true)

每个面板显示一个体长组的估计尾数和近似 95% 区间。本例中，小体长组在 2012 年前后先出现峰值，大体长组的峰值出现得较晚。一个体长组可包含多个年龄组的个体。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_abundance)

## 生物量 B

```r
# 绘制本图
plot_biomass(b, type = "B", se = TRUE)
```

[![生物量 B](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_biomass_B.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_biomass_B.png?raw=true)

总生物量随时间步变化，带近似 95% 区间。与总丰度对照，可看出平均个体体重如何影响生物量估计。补充个体从进入模型的第一个时间步就贡献生物量，其贡献可随生长增加。生物量不一定比丰度更平滑。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_biomass)

## 生物量 BA

```r
# 绘制本图
plot_biomass(b, type = "BA", se = TRUE)
```

[![生物量 BA](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_biomass_BA.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_biomass_BA.png?raw=true)

各年龄组的生物量，每个年龄组一个面板，纵轴各自取值，带 95% 区间。用它看生物量集中在哪些年龄；注意各面板的纵轴刻度，自由刻度会让数量很小的老龄组看起来和大的年轻组一样多变。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_biomass)

## 生物量 BL

```r
# 绘制本图
plot_biomass(b, type = "BL", se = TRUE)
```

[![生物量 BL](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_biomass_BL.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_biomass_BL.png?raw=true)

每个面板显示一个体长组的生物量和近似 95% 区间。按各面板纵轴的数值比较体长组对总生物量的贡献。本例中，多个较大体长组的生物量在 2013 年后上升。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_biomass)

## 产卵生物量 SSB

```r
# 绘制本图
plot_SSB(b, type = "SSB", se = TRUE)
```

[![产卵生物量 SSB](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_SSB_SSB.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_SSB_SSB.png?raw=true)

产卵生物量（SSB）由各组尾数乘以平均体重和成熟比例后求和得到，阴影为近似 95% 区间。本次拟合的 SSB 在 2010 年达到低点，随后回升。用 SSB 判断资源状态时，还需说明所采用的参考点。SSB 的水平取决于拟合时给定的调查可捕系数。要与采用各年龄组性成熟比例的评估比较趋势，请用 `ssb_at_age()` 按各年龄组性成熟比例计算产卵生物量。

`plot_SSB(b, maturity_at_age = ogive)` 把按各年龄组性成熟比例算出的 SSB（`ssb_at_age()`）加画为虚线，与模型按各体长组性成熟比例算出的 SSB 并列；`ogive` 给出每个年龄组的成熟比例（[评估工作流](assessment-workflows.html#outputs)）。不给这个参数时图形不变。

同时绘制两种成熟比例对应的 SSB 时，预测段都用点线，颜色区分两条曲线。单个估计值用实心点，预测值用空心点。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_SSB)

## 产卵生物量 SBA

```r
# 绘制本图
plot_SSB(b, type = "SBA", se = TRUE)
```

[![产卵生物量 SBA](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_SSB_SBA.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_SSB_SBA.png?raw=true)

各年龄组的产卵生物量，每个年龄组一个面板，带 95% 区间。用它看产卵来自哪些年龄；最小的几个年龄组接近零，因为成熟比例表几乎不给它们成熟个体，比较面板时看纵轴数值而不是曲线形状。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_SSB)

## 产卵生物量 SBL

```r
# 绘制本图
plot_SSB(b, type = "SBL", se = TRUE)
```

[![产卵生物量 SBL](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_SSB_SBL.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_SSB_SBL.png?raw=true)

各体长组的产卵生物量，每个体长组一个面板，带 95% 区间。用它看产卵来自哪些体长；小体长组同样接近零，30 cm 以上的成熟组走势与总产卵生物量一致。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_SSB)

## 渔获尾数 CN

```r
# 绘制本图
plot_catch(b, type = "CN", se = TRUE)
```

[![渔获尾数 CN](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_catch_CN.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_catch_CN.png?raw=true)

模型推导的渔获尾数（`CN`）按时间步画成柱，误差线为近似 95% 区间；`geom = "line"` 改画带阴影区间带的线。最后一个时间步（2019 年）的柱颜色较浅、轮廓为虚线，因为该时间步的 F 没有调查观测提供信息，其渔获量是预测值，图注说明了这一点。它根据丰度和捕捞死亡系数计算；`YTF_example` 中的模拟数据不含实测渔获量。与独立渔获资料比较前，须统一量的定义、单位、丰度尺度、时期和区域。上岸量可能不包括丢弃的渔获，所以还要核对它是否涵盖全部捕捞移除量（[FAO 定义](https://www.fao.org/4/x8923e/X8923E03.htm)）。区间较宽表示给定拟合假设下不确定性较大；仅凭宽度不能确定其原因。只拟合调查指数时渔获量的水平无法确定，它取决于给定的自然死亡系数和调查可捕系数。`relative_catch()` 返回渔获量除以其在各时间步上的均值，用于与上报渔获量比较趋势。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_catch)

## 渔获尾数 CNA

```r
# 绘制本图
plot_catch(b, type = "CNA", se = TRUE)
```

[![渔获尾数 CNA](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_catch_CNA.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_catch_CNA.png?raw=true)

每个面板显示一个年龄组的估计渔获尾数和近似 95% 区间。每条线的最后一个时间步画成空心点，因为它的渔获量是没有调查观测提供信息的预测值；这些面板较窄，通向该点的虚线段太短，看不出是虚线。本例中，较年轻的年龄组渔获尾数较高。比较时请看各面板纵轴的数值。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_catch)

## 渔获尾数 CNL

```r
# 绘制本图
plot_catch(b, type = "CNL", se = TRUE)
```

[![渔获尾数 CNL](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_catch_CNL.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/plot_catch_CNL.png?raw=true)

每个面板显示一个体长组的预期渔获尾数和近似 95% 区间。每条线的最后一个时间步画成空心点，因为它的渔获量是没有调查观测提供信息的预测值；这些面板较窄，通向该点的虚线段太短，看不出是虚线。设组内期初尾数为 N，F 和 M 分别为每个时间步的瞬时捕捞死亡系数和自然死亡系数。按 Baranov 渔获方程，`C = N × (F/Z) × (1 − exp(−Z))`，其中 `Z = F + M`。ALSCL 将同一体长组各年龄的渔获尾数相加。[Baranov 渔获方程，式（15）](https://repository.library.noaa.gov/view/noaa/4847/noaa_4847_DS1.pdf#page=11)。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_catch)

## 渔获量除以其均值

```r
# 绘制本图
plot_relative_catch(b,
  observed = data.frame(year = b$year, catch = x$truth$CB),
  type = "weight", observed_name = "Simulated catch")
```

[![渔获量除以其均值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/relative_catch.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/relative_catch.png?raw=true)

线是模型渔获重量除以它在各时间步上的均值，数值来自 `relative_catch()`。点是生成 `YTF_example` 的模拟中的渔获重量，除以它在同样时间步上的均值。用自己的数据时，把上报渔获量作为 `observed` 传入，它是含 `year` 和 `catch` 两列的数据框，单位不限。只拟合调查指数时，渔获量的绝对水平无法确定，它取决于假定的自然死亡系数和调查可捕系数，所以本图只比较趋势。纵轴标签写明每条序列都除以其均值，副标题给出计算均值的时间步，点线标出 1。上报序列只覆盖部分时间步时，均值取两条序列共有的时间步，`years` 可进一步限定。最后一个时间步的渔获量是预测值，因为该时间步的 F 没有观测提供信息，所以通向它的一段线画成虚线，该时间步画成空心点，图注说明了这一点。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_relative_catch)

## 补充量

```r
# 绘制本图
plot_recruitment(b, se = TRUE)
```

[![补充量](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/recruitment.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/recruitment.png?raw=true)

补充量表示每个时间步进入最小年龄组的估计尾数。柱为估计值，误差线为近似 95% 区间；`geom = "line"` 改画带阴影区间带的线。本例估计补充量在 2012 年达到峰值。`rec.age` 指定个体进入模型的年龄。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_recruitment)

## 产卵生物量与补充量

```r
# 绘制本图
plot_SSB_Rec(b, age_at_recruitment = 1)
```

[![产卵生物量与补充量](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/SSB_Rec.png?raw=true)](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/SSB_Rec.png?raw=true)

每个点把产卵生物量与 `age_at_recruitment` 年后的补充量配对。默认 `age_at_recruitment = NULL` 使用最小拟合年龄，本例的年度拟合为 1 年，`rec.age = 0.25` 的季度拟合为一个季度。散点显示拟合序列中两者的关联。评估模型用 AR(1) 过程描述补充量的对数偏差，绘图函数只绘制配对值，不拟合亲体-补充量关系曲线。

[参数及默认值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/FUNCTION_REFERENCE.md#plot_SSB_Rec)

## 季度网格上的补充滞后

`age_at_recruitment` 的单位是年，默认 NULL 取最小拟合年龄（没有年龄元数据的结果用 1 年）。`plot_SSB_Rec()` 把给定的值除以拟合的 `growth_step`，要求在规则时间网格上对应整数个时间步。季度数据中，0.25 表示滞后一季度，1 表示四季度。允许零滞后；拒绝负值、非有限值及非整数步滞后。没有 `growth_step` 的结果使用规则年份间隔；两类时间元数据都没有时沿用年度步长。

```r
q <- list(year = 2000 + (0:7)/4, growth_step = 0.25,
          report = list(SSB = 1:8, Rec = 101:108))
paired <- plot_SSB_Rec(q, age_at_recruitment = 0.25, return_data = TRUE)$data
stopifnot(identical(paired$SSB, 1:7), identical(paired$Rec, 102:108))
paired
```

## 显示一个已保存的估计值

面板或模型组只有一个估计值时显示为点。设置 `se = TRUE` 后，以误差线显示 95% 区间（默认为对数正态区间，见 `interval` 参数），因为只有一个点的带状区间没有可见宽度。该规则适用于种群与捕捞死亡系数图，也分别适用于 `plot_compare_ts()` 中的每个模型。点的大小取 `acl_theme_set()` 的全局 `point_size` 设置（默认 2.5）；`plot_compare_ts()` 中取全局 `compare_point_size` 设置，该设置为 `NULL` 时取 `point_size`。单模型图的点取该图线条的颜色，误差线取区间的颜色。网格线由 `acl_theme_set()` 的 `grid` 设置决定。

此列表仅用于显示 `b` 最后一期的产卵生物量及其标准误，不表示只用一个观测拟合了模型，也不能作为模拟或预测的输入。点与近似 95% 区间均保持可见，不改变原估计值。

```r
# 不重新拟合，只显示一个已保存的估计值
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

![显示一个已保存的估计值](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/sparse-panels/single-period-SSB.png?raw=true)
