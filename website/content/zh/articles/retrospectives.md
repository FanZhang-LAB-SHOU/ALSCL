# 运行回溯性分析

读完本页，你会得到每个模型的 Mohn's rho（生物量、产卵生物量、补充量和丰度）、重拟合序列的图和每次重拟合的收敛诊断（梯度、Hessian 矩阵和协方差矩阵，以及参数是否触及边界或极限）。你需要[理解第一次拟合](first-model.html)中的输入列表 `x` 和 ALSCL 拟合结果 `b`。

回溯性分析从序列末端逐轮删去一段数据，每轮重新拟合一次。每次较短的拟合在英文中称为 peel，本页称为“一轮”。把各轮末期的估计值与使用全部数据的拟合（full model，即用全部时间步做的那次拟合，下文简称“全部数据的拟合”）在同一时间步的估计值比较，可以看出加入后续观测后，近期估计值改变了多少。如果各轮变化方向一致，应进一步调查原因。

<h2 id="run">1. 运行分析</h2>

```r
ra <- retro_acl(x, nyear = 3, silent = TRUE)
rb <- retro_alscl(x, nyear = 3, silent = TRUE)
```

`retro_acl()` 拟合 ACL，`retro_alscl()` 拟合 ALSCL。函数先做一次全部数据的拟合，再做 `nyear` 轮回溯。每一轮比前一次拟合多去掉 `peel_step` 个时间步。默认每轮去掉一个时间步，季度数据就是一个季度。第 5 步介绍如何每轮去掉一年。

**确定全部数据的拟合截止到何时。** 默认设置 `retro_end = "last_observed"` 以至少有一个体长组的调查丰度指数为正的最后一个时间步，作为全部数据的拟合的截止时间。例如，数据表列到 2019 年，但最后一次有正值的调查在 2017 年，函数会发出警告，在拟合前去掉 2018 和 2019 年。对于年度数据，第 1 轮回溯就截至 2016 年。三张输入表、参数映射（`map`）以及随时间变化的 M 和调查可捕系数仍须覆盖原来的全部时间步。

要复现旧版结果，设置 `retro_end = "last_step"`。在上例中，全部数据的拟合就截至 2019 年，前两轮分别截至 2018 和 2017 年，这两轮都没有删去调查观测值。函数会发出警告。只要拟合通过检查，这两轮的相对差仍计入 Mohn's rho，接近零的相对差可能使平均变化幅度变小。图注会标出最后一次调查指数为正的时间步，并列出没有再删去观测值的轮次。

每次拟合都使用输入列表中保存的设置，与 `run_acl(x)` 相同，初值组数取列表中保存的 `nstarts`，没有保存时为一组；调用时给出的参数会覆盖保存的值，并用于每次拟合。`ncores` 让全部数据的拟合和各轮在工作进程上运行；输入列表中为单次拟合设置的 `ncores` 会被忽略，一次拟合内部从多组初值开始的优化依次运行。`silent = FALSE` 时控制台每次拟合打印一行。

调查指数表的时间标签必须是递增的数字（[准备调查数据](data-preparation.html)）。每一轮至少要保留两个时间步。数出全部数据的拟合截止时共有多少个时间步，减去 2 就得到 `nyear * peel_step` 的上限。某次拟合在优化时失败，函数会记录错误并继续分析。如果所有拟合都失败，函数会停止并说明原因。

<h2 id="tables">2. 读返回的表</h2>

```r
rb$fit_diagnostics[, c("Peel", "RetrospectiveYear", "last_observed",
                       "positive_removed", "positive_removed_total", "numerical_ok")]
rb$rho_by_peel
rb$rho_text
rb$raw_rho_text
rb$errors
```

返回值是一个由表组成的列表，`ra` 的元素与 `rb` 相同：

| 元素 | 每行对应 | 内容 |
|---|---|---|
| `fit_diagnostics` | 一次拟合 | `Peel`（0 表示全部数据的拟合）、截止时间、调查观测值数、耗时、`numerical_ok`、`issues`、`error` 和 `warnings` |
| `rho_by_peel` | 一轮和一个量 | `RawRho` 是该轮末期的相对差。`Valid` 为真时，`Rho` 等于 `RawRho`，否则为 `NA`。 |
| `rho_text` | 一个量 | Mohn's rho，即各轮 `Rho` 的平均值，附 `Valid`、`ValidPeels` 和 `RequestedPeels`；`Year` 只是标签位置 |
| `raw_rho_text` | 一个量 | 不经检查的 `RawRho` 平均值，仅供诊断；任一比较缺失时为 `NA` |
| `errors` | 一次失败的拟合 | `Peel`、`RetrospectiveYear` 和错误信息；所有拟合都运行完成时为零行 |

先比较 `RetrospectiveYear` 和 `last_observed`。前者是该次拟合保留的最后一个时间步，后者是其中最后一次调查指数为正的时间步。一个体长组在一个时间步的调查指数为正，计作一个观测值。`positive_removed` 表示相对前一次拟合又删去了多少个正观测值，`positive_removed_total` 表示相对全部数据的拟合累计删去了多少个。对全部数据的拟合，这两项均为 0。`rb$trailing_steps_removed` 表示拟合前从末端去掉的时间步数。

如果序列中间缺测，使某轮的 `positive_removed = 0`，默认设置会保留原定的回溯间隔，发出警告并将 Mohn's rho 记为 `NA`。先检查缺测时段，再根据调查频率判断是否适合增大 `peel_step`。仍可查看 `RawRho` 诊断各轮的变化。

`rb$results` 中的序列包括总生物量 `B`、补充量 `Rec`、产卵生物量 `SSB` 和丰度 `N`。任一次拟合未通过收敛诊断，也会使 rho 缺失。末期比较值缺失，或全部数据的拟合给出的估计值为零时，相应的量无法计算 rho。请查看 `fit_diagnostics$issues` 和 `errors`，再[检查并重新拟合模型](diagnostics.html)。

<h2 id="plot">3. 绘制重拟合序列</h2>

```r
plot_retro(rb, rho_digits = 3)
```

![示例的 ALSCL 回溯性分析](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/retro_ALSCL.png?raw=true)

`plot_retro()` 直接绘制保存的序列，无需重拟合，每个量一个面板（“Total biomass”、“Recruitment”、“Spawning stock biomass (SSB)”和“Total abundance”，纵轴名为“Estimate”），默认排成两列。每条线是一次拟合，颜色按它的最后一个时间步区分。全部数据的拟合止于 2019 年，各轮止于 2018、2017 和 2016 年。在默认样式下，全部数据的拟合为橙色并画在最上层，各轮为灰色，第一轮最深，每个面板在线的上方为 Mohn's rho 标注留出空间。年度时间步的图例标题为“Terminal year”，更短的时间步为“Terminal period”，季度标为“2019 Q4”这样的形式，`peel_step` 大于 1 时也是如此。未通过收敛诊断的拟合用虚线绘制，并另加图例“Convergence diagnostics”，其中有“Passed”和“Failed”两项；没有估计值的拟合仍留在图例中，标为“(no estimates)”；副标题给出未通过检查或没有估计值的拟合的末端时间步。空心点标出每次拟合的末端估计，也就是计算 Mohn's rho 时与全部数据的拟合比较的那个值；面板标签为“Mohn's rho = ”加上保留 `rho_digits` 位小数的数值。本页的图另加了 `rho_size = 3` 和 `point_size = 1`。

![示例的 ACL 回溯性分析](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/retro_ACL.png?raw=true)

两张图中，各轮与全部数据的拟合之间较明显的差异集中在序列末期。其他时间步的修订幅度可通过保存的估计值计算。Mohn's rho 为 `NA` 时，面板显示“Mohn's rho not available”，图注给出有效的轮数，例如“Mohn's rho is not available (2 of 3 peels valid); see the fit diagnostics.”若没有任何拟合给出估计值，`plot_retro()` 会停止并提示读 `fit_diagnostics` 和 `errors`。标题、标签、字号和各次拟合的颜色（`palette`、`colors`）见[配色与导出](plot-customization.html)；全部参数见 [plot_retro 参考](../reference/plot_retro.html)。

`plot` 和 `silent` 都必须是单个 `TRUE` 或 `FALSE`，无效值会在任何拟合开始前报错。如果没有一行同时包含有限时间和有限估计值，`plot_retro()` 会停止并提示检查诊断；存在有效估计时，序列内部的缺失值继续保留为断点，不跨缺失处连接。

<h2 id="rho">4. 解释 Mohn's rho</h2>

先计算每一轮的末端估计相对于全部数据的拟合在同一时间步的估计的相对差，再对各轮取平均，就得到 Mohn's rho：

```math
\rho=\frac{1}{K}\sum_{k=1}^{K}\frac{\hat\theta^{(-k)}_{T-k}-\hat\theta^{(0)}_{T-k}}{\hat\theta^{(0)}_{T-k}}.
```

`K` 是 `nyear`，`T` 是全部数据的拟合的最后一个时间步；默认 `peel_step = 1` 时第 `k` 轮止于 `T-k`，否则止于 `T` 减去 `k` 乘 `peel_step`。ρ 为 +0.03 表示各轮的末端估计平均比全部数据的拟合在同一时间步的估计高 3%。ρ 为负表示平均偏低。符号相反的项会抵消，所以也要读 `rho_by_peel`；全部数据的拟合给出的估计为零时，该项没有定义。Mohn's rho 衡量的是加入后来的观测后末端估计被修订的程度；预测准确度由[后向预报检验（hindcast cross-validation）](case-model-validation.html)来回答。按评估量分别报告修订的方向和幅度。

<h2 id="adapt">5. 用于自己的评估</h2>

```r
rb2 <- retro_alscl(x, nyear = 3, nstarts = 2, ncores = 3, silent = TRUE)
rb2$fit_diagnostics
```

用基准模型（即你报告其结果的那次拟合）的设置运行分析，这样各轮之间的差异只来自去掉的观测。调用中的参数会传给每次拟合。`nstarts = 2` 让每次拟合从两组初值开始优化，并保留目标函数值较低的结果，`ncores = 3` 让全部数据的拟合和三轮回溯在三个工作进程上运行（工作进程最多 `nyear + 1` 个），`map`、`parameters` 或 `control` 参数会整体替换保存的列表（[选择拟合设置](fitting-controls.html)）。输入列表中保存的或调用中给出的可选模型结构、`start_spread`、ACL 的 `bounds`、ALSCL 的 `t0_lower`，以及以 `survey_q` 或 `survey_q_age` 给出的调查可捕系数，也会传给每次拟合。对自己的输入列表有五条规则：

- `dev_log_R` 和 `dev_log_F`（补充量偏差和捕捞死亡系数偏差）的 map 必须覆盖完整数据表的全部时间步，先排一个时间步的所有组再排下一个（`F_structure = "year"` 时只有一组）；每一轮保留其时间步对应的 map 项，长度不符的 map 会终止分析。[选择拟合设置](fitting-controls.html#map)中对固定项和重复水平的限制适用于每一轮；不符合这一限制的 map 会使每次拟合都失败，调用随之停止并说明原因。
- 随年龄和时间步变化的自然死亡系数，以及随体长和时间步变化的调查可捕系数，要为完整数据表的每个时间步提供一列。每一轮使用它所保留的时间步对应的各列。
- 使用与基准模型相同的 F 结构。保存的 `F_structure` 会被使用，调用中显式给出的则作用于每次拟合。
- 最短的一轮至少保留两个观测时间步，序列较短时要保留更多，因为较短的一轮要用更少的观测估计同样多的参数。
- 用 `peel_step` 选择每轮的长度。季度数据默认每轮去掉一个季度，`retro_alscl(x, nyear = 3, peel_step = 4)` 每轮去掉一年，第 `k` 轮止于全部数据的拟合截止时间之前 `k` 年，Mohn's rho 是各个按年截短的轮次的均值。`RetrospectiveYear` 显示保留的最后一个时间步。

在 ACL 中，若 `map` 固定了 `log_Linf`，而 `parameters` 未指定其值，每轮都沿用全部数据的拟合的取值。这样即使最大个体只出现在最后一次调查中，渐近体长也保持不变。若释放 `log_Linf`，各轮仍可分别估计它。

<h2 id="record">6. 记录结果</h2>

```r
save_assessment(b, "ytf_alscl.rds")
saveRDS(rb, "ytf_alscl_retro.rds")
plot_retro(readRDS("ytf_alscl_retro.rds"), rho_digits = 3)
```

回溯性分析的结果只包含表，没有只在当前会话有效的 TMB 对象，所以 `saveRDS()` 能完整保存它，`plot_retro()` 能在新会话中绘制重新读入的对象。`save_assessment()` 用于拟合结果，它将 `b` 连同重新拟合所需的输入和设置一起保存，供 `refit_model()` 使用。传入回溯性分析的结果时，它停止并给出 `fit is the result of a retrospective analysis (retro_model(), retro_acl() or retro_alscl()), not one fit. save_assessment() saves one fit with its refit recipe; save this result with saveRDS() and read it with readRDS().`，意思是回溯性分析的结果不是单个拟合结果，`save_assessment()` 只保存单个拟合结果及其重新拟合所需的信息，这类结果应用 `saveRDS()` 保存、用 `readRDS()` 读取。把这两个文件放在一起；[复现结果与排除故障](reproducibility.html)说明如何记录软件包版本和会话。

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 完整做一遍案例 | [移除近期数据后，估计结果会怎样变化？](case-retrospective-bias.html) |
| 修复失败的一轮 | [判断拟合是否可用](diagnostics.html) |
| 更改 map、F 结构或初值 | [选择拟合设置](fitting-controls.html) |
| 检验对后来时间步的预测 | [模型能重现观测并预测留出时间步吗？](case-model-validation.html) |
| 用更多核运行各轮 | [速度设置](speed.html) |
| 更改颜色和标签 | [配色与导出](plot-customization.html) |
| 查阅全部参数 | [retro_model](../reference/retro_model.html)、[retro_acl](../reference/retro_acl.html)、[retro_alscl](../reference/retro_alscl.html)、[plot_retro](../reference/plot_retro.html) |
