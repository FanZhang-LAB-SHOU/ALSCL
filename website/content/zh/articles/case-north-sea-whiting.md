# 真实调查数据的拟合结果，哪些可以用？

本例用 1983 至 2026 年北海牙鳕（*Merlangius merlangus*）的调查丰度指数拟合 ALSCL 和 ACL。两种模型都能反映产卵生物量和补充量的部分变化，但捕捞死亡系数的估计对自然死亡系数和调查可捕系数的假设很敏感。

我们用年龄鉴定资料和国际海洋考察理事会（ICES）的种群评估结果，检查两种模型在哪些方面与这些资料一致。两项比较都涉及拟合所用的第一季度调查，因此只能检验一致性，不能独立验证估计是否准确。

请先[安装 ALSCL](getting-started.html)，并熟悉[理解第一次拟合](first-model.html)中的收敛诊断（梯度、Hessian 矩阵和协方差矩阵，以及参数是否触及边界或极限）。在 Apple M2 Pro 上，完整序列每组初值约需 3 分钟，所以第 1 步先用较短的序列。

运行 [whiting_case.R](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/whiting_case.R) 和 [whiting_case_report.R](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/whiting_case_report.R) 可复现分析。各项结果见 [numbers.csv](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/whiting-case/numbers.csv)。

<h2 id="quick">1. 先拟合一段较短的序列</h2>

```r
library(ALSCL)
x <- whiting_example
short <- x
for (tab in c("data.CatL", "data.wgt", "data.mat")) short[[tab]] <- x[[tab]][, 1:21]
check_alscl_data(short, "alscl")$summary
quick <- run_alscl(short, nstarts = 3, ncores = 3, start_spread = 0.5)
quick$start_diagnostics[, c("start_id", "objective", "convergence")]
quick$diagnostics$numerical_ok
```

`whiting_example` 是一个输入列表，包含 18 个体长组、44 年的调查指数表 `data.CatL`、体重表 `data.wgt` 和成熟比例表 `data.mat`，`fit_args` 和 `fit_config` 中的设置，以及第 5、6 步核对时用到的表。`short` 保留 `LengthBin` 列和前 20 年（1983-2002），设置不变。它只是为了节省时间而截取的子集。先用几分钟把本页的代码跑通，再开始拟合完整序列。

`check_alscl_data()` 应显示 18 个体长组、20 个时间步、360 个正观测和 13 个待估计的固定效应参数。在记录的这次运行中，三组初值得到相同的目标函数值（负对数似然）245.56，`numerical_ok` 为 `TRUE`。在 Apple M2 Pro 上，三组初值在三个核上并行，共用 52 秒，其中约 25 秒用于编译模型，以后的拟合不再需要这一步。核数较少时减小 `ncores`，从各组初值开始的优化依次运行。后面各步的结果来自完整序列 `x`，与 `short` 的结果不同。

还可以用同一段 20 年的数据拟合 ACL。如果电脑无法启动并行进程，可将两次拟合的 `ncores` 都设为 `1`，保留三组初值。

```r
a_short <- run_acl(short, nstarts = 3, ncores = 1, start_spread = 0.5, silent = TRUE)
a_short$start_diagnostics[, c("start_id", "objective", "convergence")]
a_short$diagnostics[c("numerical_ok", "issues", "advice")]
pair <- compare_models(a_short, quick, short$data.CatL)
pair$comparison[c("eligible", "issues", "preferred")]
```

在一次单核运行中，ACL 的三组初值都返回收敛码 0，但 `numerical_ok` 为 `FALSE`。各年龄组初始资源尾数的偏差的标准差和补充量的自相关系数都接近零。遇到这种警告，先查看 `issues` 和 `advice`，再解释估计结果。由于 ACL 未通过收敛诊断，比较结果仍列出 AIC，但 `preferred` 为空（`NULL`）。完整序列需要单独检查。

<h2 id="data">2. 了解数据和固定输入的来源</h2>

```r
x$provenance[c("survey", "areas", "gear", "index", "incomplete_years")]
subset(x$survey_coverage, hauls_missing > 2)
x$fit_args[c("rec.age", "nage", "M", "sel_L50", "sel_L95")]
as.list(x$provenance$settings)
as.list(x$provenance$citation)
```

第一季度的北海国际底拖网调查（NS-IBTS）记录来自 [ICES 拖网调查数据库（DATRAS）](https://datras.ices.dk/)。本例采用调查分区（roundfish areas）1 至 7 中网具登记为 GOV（Grande Ouverture Verticale）底拖网的网次。

按年份和 1 cm 体长组，先在每个 ICES 统计方格内计算各网次每小时渔获尾数的平均值，未捕到牙鳕的网次记为零。再对方格均值求平均，**每个有调查记录的方格权重相同**。最后将同一体长组内各 1 cm 分组的指数相加。数据来源、提取日期及这些公开数据适用的 CC BY 4.0 许可见 `x$provenance` 和 `?whiting_example`。

拟合只用一项调查的一个季度，未纳入商业渔获量。以所有分区和网具为统计范围，DATRAS 的单位努力渔获量数据在 2009 年的 398 个有效网次中缺少 63 个，2012 年的 389 个中缺少 56 个。`x$survey_coverage$hauls_missing` 记录的是按分区和网具筛选前的全调查缺失网次数。

调查从 2025 年起更换拖网。2025 和 2026 年的指数没有单独区分使用新网具的网次。各年还采用相同的体长体重关系和体长成熟曲线。

两个模型都拟合分体长组的调查指数。指数的大小同时受资源尾数和可捕系数影响。为了估计捕捞死亡系数（F），本例在每次拟合时都给定自然死亡系数（M）和调查可捕系数曲线（[Zhang and Cadigan 2022](https://doi.org/10.1111/faf.12673)）。`x$provenance$settings` 记录了这些设置的依据。

| 输入 | 取值 | 怎样确定 |
|---|---|---|
| 体长组 | 2 cm，标签 9 至 43 | 在 1、2、5 cm 中，取能使指数中间 98% 的范围不超过 24 组的最小宽度；第一组和最后一组分别包含所有更小和更大的鱼 |
| `rec.age`、`nage` | 1、10 | 1 龄是第一季度指数中最小的年龄；取 10 个年龄组时，最后一组是附加年龄组（plus group），在只有 M 的情况下约含一个世代的 1% |
| `M` | 每年 0.50 | 采用 [Then et al. (2015)](https://doi.org/10.1093/icesjms/fsu136) 的公式 4.899 × `tmax^(-0.916)`。本例约定只考虑至少有 3 条年龄鉴定记录的年龄，取其中最大值 12 岁作为 tmax |
| `sel_L50`, `sel_L95` | 10 cm、14 cm | 本例假设第一季度相对可捕系数在这两个体长处分别升至 50% 和 95%。第 7 步保留这一假设 |
| `cv_len`（各龄体长的变异系数） | 固定为 0.15 | 根据年龄鉴定资料计算的 1 至 3 龄各龄体长变异系数的均值为 0.148 |
| 生长参数 Linf（渐近体长）、k（生长系数）和 t0（体长为零时的理论年龄） | 估计 | 初值来自年龄鉴定资料；`t0_lower = -2` 使 ALSCL 的 t0 可以为负 |

![北海牙鳕各年、各体长组的调查丰度指数](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/index.png?raw=true)

热图显示各年、各体长组调查指数的 log10 值。各体长组指数之和最低为 2007 年的每小时 339 尾，最高为 1989 年的 2360 尾；每年的网次数在 192 至 491 之间。

<h2 id="fit">3. 用多组初值拟合完整序列</h2>

```r
b <- run_alscl(x, nstarts = 5, ncores = 2, start_spread = 0.5)
b$start_diagnostics[, c("start_id", "objective", "convergence")]
b$start_summary[c("converged", "agree_with_best", "objective_range")]
b$diagnostics[c("numerical_ok", "issues", "advice")]
b$diagnostics$plausibility
plot_residuals(b, facet_by = "length", facet_ncol = 6)
```

`nstarts = 5` 从五组不同的初值出发各拟合一次，`ncores = 2` 每次同时运行其中两组。`start_spread = 0.5` 是在优化时使用的变换尺度（对数或 logit 尺度）上加到第二组及以后各组初值上的正态随机数的标准差，默认值为 0.15。拟合保留目标函数值最低的那次优化的结果。

每组初值的优化约需 5 GB 内存，所以这一次调用共需约 10 GB。如果有约 24 GB 空闲内存，可以用 `ncores = 5` 让五组同时运行，用时更短。结果与进程数无关（见[用 TMBad 拟合所需的内存](speed.html#memory)）。

四组初值得到的目标函数值均为 722.59。另一组停在 755.72，生长增量的变异系数 cv_grow 落在下界 0.01，这个解无法通过收敛诊断。在 Apple M2 Pro 上用两个进程时，这次拟合用了 6.6 分钟。

`b$diagnostics$issues` 中的 “runs from different starting values reached different optima” 表示不同初值得到的解存在分歧。最终保留的解通过了收敛诊断（`numerical_ok` 为 `TRUE`）。`advice` 和 `plausibility` 均为空。

用 `b$start_summary$agree_with_best` 查看有几组初值达到最低目标函数值。如果只有一组，建议增加初值组数。多组初值得到相同的解说明可以重复得到该解，仍不能证明这是全局最优解。若 `advice` 列出建议，重新拟合前请先查看，做法见第 4 步。

![ALSCL 各体长组调查指数的对数残差](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/residuals.png?raw=true)

几个体长组的残差连续多年同号。9 cm 组的平均残差为 0.53，23 至 29 cm 各组为 0.27，13 至 17 cm 各组为 -0.40。

同一年相邻体长组残差的平均相关系数为 0.54，而模型假定观测误差相互独立。收敛诊断不检验这些残差特征，报告的标准误可能低估实际的不确定性。

<h2 id="acl">4. 拟合 ACL 并按建议修改</h2>

```r
a <- run_acl(x, nstarts = 5, ncores = 5, start_spread = 0.5)
a$diagnostics[c("numerical_ok", "issues", "advice")]
a$diagnostics$plausibility$note
a2 <- run_acl(x,
  parameters = c(x$fit_config$acl$parameters, list(log_std_log_N0 = -3)),
  map = c(x$fit_config$acl$map, list(log_std_log_N0 = factor(NA))),
  nstarts = 5, ncores = 5, start_spread = 0.5)
a2$diagnostics[c("numerical_ok", "issues")]
```

ACL 的五组初值都得到相同的目标函数值 736.88，Hessian 矩阵正定，但拟合仍然没有通过收敛诊断。各年龄组初始资源尾数的偏差的标准差估计为 0.00002，实际上等于零。这样的参数没有碰到优化器的边界，但数据无法确定它。`a$diagnostics$advice` 建议用 `map` 把 `log_std_log_N0` 固定在选定的值上，然后重新拟合。

第二次调用按这一建议把标准差固定为 exp(-3) = 0.05。显式给出的 `map` 或 `parameters` 参数会替换输入列表中存储的内容，所以第二次调用在这两个参数中都重复了已存储的条目。目标函数值变化了 0.08，Linf、k 和 t0 的估计值变化都小于 0.001，`numerical_ok` 为 `TRUE`。`issues` 中还剩三项，它们不会使检查失败：k 与 t0 估计值的相关系数为 0.96；优化结束后再做的牛顿（Newton）迭代停在最大梯度 0.00001 处，高于其梯度容差；有一组初值停在目标函数值 1308 处。

两次 ACL 拟合都留有一条合理性提示。初始总死亡系数估计为每年 0.34，低于假定的 M（0.5）。这意味着 1983 年的各年龄组尾数随年龄下降的速度比只有自然死亡时还慢，原因可能在假定的 M、假定的调查可捕系数，或者 1983 年以前的补充量在下降。这条提示不改变收敛诊断的结论，报告拟合结果时应一并说明。ALSCL 的估计值为每年 0.88。

ALSCL 估计了 13 个固定效应参数，目标函数值为 722.59。重新拟合的 ACL 估计了 9 个，目标函数值为 736.96。仅凭目标函数值较低，不能判断哪个模型更好地描述了种群。第 5、6 步分别与调查的年龄鉴定资料和 ICES 评估结果对照。

<h2 id="growth">5. 与年龄鉴定资料对比各龄平均体长</h2>

```r
by_age <- function(fit) {
  la <- length_at_age(fit, "survey")
  tapply(la$mean_length, la$age, mean)
}
readings <- subset(x$age_readings$length_at_age, period == "1983-2026")
round(cbind(readings = readings$mean_length, ALSCL = by_age(b), ACL = by_age(a2)), 1)
```

调查按体长组采集耳石。直接对鉴定过年龄的鱼求平均体长，得到的结果可能偏离调查渔获物的均值。计算 `x$age_readings$length_at_age` 时，先用当年的年龄体长换算表，将每个 1 cm 体长组的指数乘以各龄比例。再以分配给各龄的指数为权重，计算各龄的体长组中值加权平均数。

对应的模型输出为 `length_at_age(fit, "survey")`，计算时按调查可捕系数对各体长组尾数加权。似然函数使用体长组指数，年龄鉴定资料则参与了 M、`cv_len` 和生长参数初值的确定，因此这里检验的是结果的一致性。

代码对模型估计值取全部 44 年的平均值。年龄鉴定资料只纳入该年龄至少有 5 尾鱼完成年龄鉴定的年份。1 至 6 龄各有 44 年，7、8、9 龄分别只有 43、36、21 年。模型把 10 龄及以上合为一组，因此下表不列 10 龄。

比较两种模型的生长结果时，宜用各龄平均体长。ACL 的 Linf、k 和 t0 描述各龄平均体长的 von Bertalanffy 生长曲线。ALSCL 的 Linf 和 k 决定不同体长下的生长增量，并与 t0 共同决定补充群体的平均体长。两种模型中参数的作用不同，解读 Linf（ALSCL 为 53.1 cm，ACL 为 33.9 cm）和 k（分别为每年 0.17 和 0.43）时要考虑这一点。

| 年龄（龄） | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|
| 年龄鉴定资料（cm） | 17.0 | 23.2 | 27.3 | 30.0 | 32.0 | 33.1 | 33.8 | 35.0 | 34.1 |
| ALSCL（cm） | 15.8 | 22.1 | 27.1 | 30.5 | 33.5 | 36.2 | 38.5 | 40.4 | 41.8 |
| ACL（cm） | 15.7 | 22.0 | 26.2 | 28.9 | 30.6 | 31.8 | 32.5 | 33.0 | 33.3 |

![北海牙鳕的各龄平均体长：年龄鉴定资料、ALSCL 和 ACL](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/length_at_age.png?raw=true)

1 至 4 龄时，ALSCL 与年龄鉴定资料的差别在 1.3 cm 以内。从 5 龄起 ALSCL 偏大，5 龄偏大 1.5 cm，9 龄偏大 7.7 cm。ACL 在每个年龄都比年龄鉴定资料小 0.9 至 2.0 cm，曲线形状与之相近。1 龄和 2 龄时，两个模型都比年龄鉴定资料小 1 cm 以上。

大龄鱼的体长分布相互重叠。生长缓慢或大鱼的死亡系数高，都可能导致调查中大鱼较少。本例中，ALSCL 估计的大龄鱼体长和 2 至 5 龄捕捞死亡系数都较高（第 6 步）。从 6 龄起，ACL 的平均体长更接近年龄鉴定资料的结果。

不同年代的 5 龄平均体长介于 30.2 和 33.5 cm 之间。两个模型在整个时期都采用同一组生长参数。就本例而言，年龄鉴定资料对 ALSCL 估计的 1 至 4 龄平均体长支持较强。解释大龄鱼的差异时，还应考虑可用年龄鉴定资料覆盖的年份较少。

<h2 id="assessment">6. 与评估对比趋势和死亡系数</h2>

```r
ices <- x$ices$assessment
at <- function(v, lag = 0) v[match(b$year - lag, ices$year)]
cor(log(b$report$SSB), log(at(ices$ssb)))
cor(log(b$report$Rec), log(at(ices$recruitment_age0, lag = 1)))
maturity <- x$ices$maturity[c(1:6, 6, 6, 6, 6), as.character(pmin(pmax(b$year, 1991), 2021))]
cor(log(ssb_at_age(b, maturity)$SSB), log(at(ices$ssb)))
catch <- relative_catch(b, years = 1983:2025)
keep <- !catch$extrapolated
cor(log(catch$catch_weight[keep]), log(at(ices$catch)[keep]))
```

[ICES 2026 年评估](https://standardgraphs.ices.dk/ViewSourceData.aspx?key=22488)覆盖北海和英吉利海峡东部（第 4 亚区和 7.d 区）的牙鳕，使用分年龄渔获量及用模型估计的第一和第三季度调查指数。第一季度的调查资料与本例重叠（[ICES 2026，第 22.5 节](https://doi.org/10.17895/ices.pub.32676345.v2)）。

`x$ices$assessment` 中，产卵生物量（SSB）和渔获量以吨计，0 龄补充量以千尾计，F 为每年 2 至 5 龄的平均捕捞死亡系数。调查拟合得到的 SSB 和补充量是相对值，这里用对数序列的相关系数比较趋势。为对齐同一世代，调查当年的 1 龄补充量对应 ICES 前一年的 0 龄补充量。

`ssb_at_age()` 用 ICES 各龄成熟比例（表 22.14）重算 SSB。6 龄起采用 6 龄及以上合并组的值，1991 至 2021 年以外的年份取最近可用年份的值。`relative_catch()` 将拟合渔获量除以 1983 至 2025 年的均值。ICES 未列出 2026 年的渔获量和 F，比较这两项时跳过该年。

| 与评估的对比 | ALSCL | ACL | ICES |
|---|---|---|---|
| SSB 对数值的相关系数 | 0.74 | 0.72 | |
| SSB 对数值的相关系数，用评估的各龄成熟比例 | 0.74 | 0.71 | |
| 补充量对数值的相关系数 | 0.67 | 0.67 | |
| 渔获重量对数值的相关系数 | 0.62 | 0.71 | |
| 2 至 5 龄平均 F（每年），1983-1999 | 0.62 | 0.57 | 0.51 |
| 2 至 5 龄平均 F（每年），2000-2012 | 0.44 | 0.31 | 0.21 |
| 2 至 5 龄平均 F（每年），2013-2025 | 0.36 | 0.12 | 0.18 |

![北海牙鳕的产卵生物量、补充量和平均捕捞死亡系数：ALSCL 与 ICES 评估](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/ices_comparison.png?raw=true)

SSB 和补充量的趋势与评估部分一致，ALSCL 的相关系数为 0.67 至 0.74。SSB 的最低值在 ALSCL 拟合中出现在 2006 年，在评估中出现在 2009 年，此后两者都回升。两者在近期水平上不同。2017-2026 年的平均 SSB 与 1983-1992 年的平均 SSB 之比，ALSCL 为 0.87，评估为 1.22。把按体长的成熟比例换成评估的各龄成熟比例，相关系数的变化不到 0.01。

ALSCL 估计的 F 在三个时期都高于 ICES，2000 年以后约为 ICES 的两倍。两个序列的秩相关系数为 0.31。ACL 的结果在前两个时期更接近 ICES，在最后一个时期低于 ICES。

总死亡系数的估计取决于假定的调查可捕系数。总死亡系数减去假定的 M 得到 F。第 7 步检验 F 对这两项假设的敏感性。

要看同一世代的调查指数下降多快，用第 t 年 a 龄的指数除以第 t + 1 年 a + 1 龄的指数，再将比值取自然对数，对 2 至 5 龄和表中所列的起始年份求平均。前三项估计分别用年龄体长换算表推算的各龄指数（`x$age_readings$index_at_age`）和两种模型拟合的各龄指数计算，反映不同方法怎样把同一调查的信息分配到各龄。

最后一列将 ICES 资料中 2 至 5 龄的平均 F 和平均 M 相加。最后一行的 F 覆盖 2013 至 2025 年，而 M 表只到 2022 年。两者涵盖的年份不同，因此 0.73 仅供粗略比较。

| 起始年份 | 年龄鉴定资料 | ALSCL | ACL | ICES 平均 F 加平均 M |
|---|---|---|---|---|
| 1983-1999 | 1.05 | 1.12 | 1.07 | 1.03 |
| 2000-2012 | 0.78 | 0.94 | 0.81 | 0.76 |
| 2013-2025 | 0.95 | 0.86 | 0.62 | 0.73 |

ALSCL 在各时期与年龄鉴定资料推算值的差别都在每年 0.17 以内。ACL 在前两个时期的差别在每年 0.04 以内，最后一个时期则降至 0.62，年龄鉴定资料推算值为 0.95。若同一世代的调查可捕系数随年龄而变化，指数下降率就可能偏离种群的总死亡系数。

<h2 id="sensitivity">7. 改变两项固定输入</h2>

```r
M_age <- x$ices$M[c(1:6, 6, 6, 6, 6), ]
M_ices <- cbind(M_age, M_age[, rep("2022", 4)])
dimnames(M_ices) <- list(age = 1:10, year = 1983:2026)
b_M <- run_alscl(x, M = M_ices, nstarts = 3, ncores = 3, start_spread = 0.5)
q_dome <- survey_catchability(x$fit_args$len_mid, "dome", L50 = 10, L95 = 14,
                              L50_desc = 29.5, L95_desc = 22, minimum = 0.22)
b_q <- run_alscl(x, survey_q = q_dome, sel_L50 = NULL, sel_L95 = NULL,
                 nstarts = 3, ncores = 2, start_spread = 0.5)
c(M_ices = b_M$diagnostics$numerical_ok, q_dome = b_q$diagnostics$numerical_ok)
```

M 随年龄变化时，第一个拟合的每组初值预计需要约 10 GB 内存，超过 8 GB 的上限，所以 ALSCL 改用 TMB 的压缩形式，所需内存不到 1 GB，但用时更长。第二个拟合的每组初值约需 5 GB，所以只让两组同时运行。

**改变自然死亡系数。** 基准模型是第 3 步的 ALSCL 拟合 `b`，本页报告的就是它的结果。用 `x$ices$M` 中多物种模型估计的分年龄、分年份的自然死亡系数替代其中固定不变的 M（[ICES 2026，表 22.15](https://doi.org/10.17895/ices.pub.32676345.v2)）。矩阵每个年龄组一行，每年一列。6 至 10 龄取 6 龄及以上合并组的值。1983 至 2022 年的平均 M 在 1 龄为每年 1.18，2 龄为 0.66，6 龄及以上为 0.40。

本例的敏感性分析将 2022 年的值沿用至 2026 年。ICES 则在种群评估模型（SAM）中用高斯马尔可夫随机场推算后续年份的 M（第 22.5.5 节）。

**降低大鱼的调查可捕系数。** [Fraser et al. (2007)](https://doi.org/10.1093/icesjms/fsm145) 的附录给出 GOV 拖网在**第三季度**对牙鳕的分段可捕系数曲线。21 cm 及以下为常数，22 至 37 cm 线性下降，38 cm 起保持在初始水平的约 0.224 倍。

本例为**第一季度**设定一条平滑的双 logistic 曲线，用于敏感性分析。曲线上升的部分保留本例假定的 10 和 14 cm，下降的部分取 `L95_desc = 22`、`L50_desc = 29.5` 和 `minimum = 0.22`，近似描述较大体长处的变化。这些参数是本例的情景设置。`survey_catchability()` 将曲线的峰值归一化为 1。指定 `survey_q` 时，需将 `sel_L50` 和 `sel_L95` 均设为 `NULL`。

![基准模型与两次敏感性拟合中各体长组的调查可捕系数和各年龄组的自然死亡系数](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/sensitivity_inputs.png?raw=true)

| 结果 | 基准模型 | 按年龄和年份变化的自然死亡系数 | 可捕系数随体长下降 |
|---|---|---|---|
| 目标函数值 | 722.59 | 857.41 | 752.76 |
| 达到最低目标函数值的初值组数 | 5 组中 4 组 | 3 组中 3 组 | 3 组中 2 组 |
| 2 至 5 龄平均 F（每年），1983-1999 | 0.62 | 0.54 | 0.37 |
| 2 至 5 龄平均 F（每年），2000-2012 | 0.44 | 0.33 | 0.21 |
| 2 至 5 龄平均 F（每年），2013-2025 | 0.36 | 0.28 | 0.08 |
| 与基准模型的 SSB 对数值相关系数 | | 0.99 | 0.97 |
| 与基准模型的补充量对数值相关系数 | | 0.99 | 1.00 |
| 平均 SSB 与基准模型之比 | 1 | 0.92 | 1.66 |
| 平均补充量与基准模型之比 | 1 | 1.48 | 1.13 |
| 7 龄平均体长（cm）；年龄鉴定资料为 33.8 | 38.5 | 38.3 | 38.6 |

![基准模型与两次敏感性拟合的产卵生物量、补充量和平均捕捞死亡系数](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/whiting-case/sensitivity_results.png?raw=true)

两次敏感性分析的拟合都没有通过收敛诊断。补充量自相关系数（`logit_log_R`）的 95% Wald 区间几乎覆盖 0 到 1 的整个范围，说明调查数据无法确定这个参数。其余检查均符合要求。基准模型的这一区间通过了检查，但范围仍有 0.00005 到 0.98。

这两次拟合在这里只用来观察估计结果如何随输入变化。要报告这类拟合，应先用 `profile_model()` 检查似然，或固定该相关系数后重新拟合。

SSB 和补充量的对数序列与基准模型的相关系数为 0.97 到 1.00，但均值变化较大。M 按年龄和年份变化时，平均补充量为基准模型的 1.48 倍。降低大鱼的可捕系数时，平均 SSB 为基准模型的 1.66 倍。

2013 至 2025 年，三次拟合中 2 至 5 龄平均 F 分别为每年 0.36、0.28 和 0.08，ICES 评估值为 0.18。三次拟合的 7 龄平均体长均比年龄鉴定资料的均值高 4 至 5 cm。

两次拟合的目标函数值分别增加了 135 和 30。仅用调查数据时，自然死亡系数、渔业选择性和调查可捕系数的影响可能相互混淆（[Cook 2013](https://doi.org/10.1016/j.fishres.2013.01.003)）。选择 M 和可捕系数曲线时，应结合生物学和调查资料。

[Zhang and Cadigan (2022)](https://doi.org/10.1111/faf.12673) 在绝对尺度上给出 F。本例中 F 的估计范围说明，报告 F 时应同时交代对 M 和调查可捕系数的假设。

<h2 id="use">8. 决定报告哪些结果</h2>

```r
estimates <- extract_estimates(b)
subset(estimates, quantity %in% c("SSB", "Rec") & year >= 2022,
       c(quantity, year, estimate, conf_low, conf_high))
tail(relative_catch(b), 3)
save_assessment(b, "whiting_alscl.rds")
```

`extract_estimates()` 返回 SSB、补充量及其区间。`relative_catch()` 将各年的渔获量除以均值。由于缺少下一年的调查观测，最后一年的渔获量标为 `extrapolated = TRUE`。`save_assessment()` 可将拟合结果存入文件。

下表总结 ALSCL 基准模型结果的适用范围。若改用其他调查资料，解读结果前请重新进行这些检查。

| 输出 | 用法 | 本页的依据 |
|---|---|---|
| 各年补充量 | 趋势 | 1 龄调查指数的对数值在模型拟合与年龄体长换算表推算之间的相关系数为 0.77。补充量对数值与 ICES 的相关系数为 0.67，基准模型与第 7 步另外两次拟合之间为 0.99 和 1.00 |
| 产卵生物量 | 趋势，作为相对序列 | 与评估的相关系数为 0.74，基准模型与另外两次拟合之间为 0.97 和 0.99 |
| 1 至 4 龄平均体长 | 调查所见的值 | 与年龄鉴定资料的差别在 1.3 cm 以内 |
| 2 至 5 龄调查所见的总死亡系数 | 作为指数的下降率，不作为种群的总死亡系数 | 每个时期与年龄鉴定资料的差别都在每年 0.17 以内 |
| F 和渔获量的水平 | 不要使用 | F 等于总死亡系数减去假定的 M；2013-2025 年三次拟合的 F 为每年 0.08 至 0.36 |
| SSB 和补充量的绝对水平 | 报告相对序列 | 调查提供的是相对尺度。第 7 步中平均 SSB 和平均补充量最高分别为基准模型的 1.66 倍和 1.48 倍 |
| Linf 和 5 龄及以上的平均体长 | 谨慎解读生长结果 | 5 至 9 龄的拟合平均体长比年龄鉴定资料推算的均值高 1.5 至 7.7 cm |
| 标准误和区间 | 仅反映给定输入和误差模型下的不确定性 | 计算未考虑固定输入的不确定性。相邻体长组残差的相关性（0.54）也可能影响精度 |

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 整理自己的表和设置 | [如何拟合自己的调查数据？](case-fit-survey.html) |
| 读收敛诊断、建议和合理性提示 | [判断拟合是否可用](diagnostics.html) |
| 选择初值、边界和要固定的参数 | [选择拟合设置](fitting-controls.html) |
| 在真值已知的数据上比较 ACL 和 ALSCL | [ACL 与 ALSCL 的评估结果有什么不同？](case-compare-assessments.html) |
| 把其他 M 取值作为情景来拟合 | [评估对假设有多敏感，未来 F 情景会怎样改变结果？](case-sensitivity-projection.html) |
| 去掉最后几年后重新拟合 | [运行回溯性分析](retrospectives.html) |
