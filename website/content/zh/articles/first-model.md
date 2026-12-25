# 理解第一次拟合

[安装软件包](getting-started.html)之后，你已经有了输入列表 `x`（存放 `YTF_example` 三张表和各项设置的列表）和拟合好的 ACL 模型 `a`。本页说明拟合结果包含什么、怎样判断它可用、怎样读估计值，以及第二个模型 ALSCL 与它有何不同。请在同一个 R 会话中按步骤运行；后面的页面会继续使用 `x`、`a` 和 `b`。

`YTF_example` 是模拟数据，23 个体长组、20 个年份的数据由一个已知的种群生成。它保存的设置固定了生长参数和部分过程参数，因此你看到的不确定性区间是在这些固定值之下得到的。先用它熟悉流程，再为自己的种群选择假设。

<h2 id="fit">1. 拟合两个模型</h2>

```r
library(ALSCL)
data("YTF_example")
x <- YTF_example
a <- run_acl(x, silent = TRUE)
b <- run_alscl(x, silent = TRUE)
summary(a)
```

本软件包对同一套调查数据拟合两个模型。ACL（`run_acl()`）追踪每个年龄的尾数，用年龄-体长转换矩阵把年龄换算成体长。ALSCL（`run_alscl()`）追踪每个体长和年龄的尾数，用生长转移矩阵（growth transition matrix）把存活个体在体长组之间推进，适合难以鉴定年龄的种群。在 Apple M2 Pro 上，本例 ACL 拟合约 5 秒，ALSCL 拟合约 15 秒，不含每个模型只做一次的编译；较慢的计算机需要更长时间。`summary(a)` 打印收敛诊断（检查梯度、Hessian 与协方差矩阵、参数边界以及是否有参数已到极限，见第 2 步）的结果和估计的参数及其 95% 置信区间。不设 `silent = TRUE` 时，每次拟合会打印进度，并提示只用了一组初值；什么时候该用多组初值，见[选择拟合设置](fitting-controls.html#optimizer)。

两次调用读取同一个 `x`，其中有三张表、`x$fit_args` 中两个模型共用的生物学设置（补充年龄、年龄组数、自然死亡系数 `M`、调查可捕系数 `sel_L50` 和 `sel_L95`、体长组和时间步），以及 `x$fit_config$acl` 或 `x$fit_config$alscl` 中各模型自己的初值和 `map`。[输入列表一节](#bundle)详细说明 `x`。

<h2 id="checks">2. 读收敛诊断</h2>

```r
diagnose_model(x$data.CatL, a)
a$diagnostics$numerical_ok
a$diagnostics$issues
a$diagnostics$advice
a$diagnostics$plausibility$note
```

解释估计值之前先读收敛诊断。`diagnose_model()` 打印优化器原始收敛码（0 表示正常结束）、最大绝对梯度、Hessian 和协方差状态，以及参数边界检查。`Convergence diagnostics` 一行与 `a$diagnostics$numerical_ok` 相同，要求梯度小于 0.001、Hessian 和协方差矩阵正定，没有标记出的参数边界问题，也没有实际上已到极限的参数。这些检查不使用优化器原始收敛码，也不考虑强参数相关。`a$diagnostics$issues` 列出强参数相关；非零收敛码在拟合未通过检查时列在其中，在拟合通过检查时连同 `nlminb()` 的消息记在 `a$diagnostics$notes` 中。`diagnose_model()` 在其检查结果末尾打印这条说明，`summary()` 在其检查表下方打印。通过这些检查说明可以继续检查这次拟合，但不能据此确认唯一解或全局最优解。

参数“实际上已到极限”，是指它在优化时使用的变换尺度（对数或 logit 尺度）上走得很远，自然尺度上的值已等于极限值，但并没有碰到优化器的边界，例如方差被估计为零，相关系数落在取值范围的端点，或者 ALSCL 的生长参数 `t0` 等于下限 `t0_lower`。这时 `a$diagnostics$advice` 给出处理建议，其中也会指出 ACL 可以放宽的边界。`a$diagnostics$plausibility$note` 存放合理性提示，针对通过了收敛诊断但数值不合理的估计值，例如估计的初始总死亡系数低于自然死亡系数。这些提示不改变检查结论。`diagnose_model()` 以 `Parameters at their limit in practice` 和 `Plausibility notes` 两行打印这类参数和提示的个数。本例两者都是 0，`numerical_ok` 为 `TRUE`，代码块最后三行都打印 `character(0)`，表示没有问题提示、处理建议和合理性提示。每项检查的说明见[判断拟合是否可用](diagnostics.html#numerical)。

| 未通过的检查 | 可能原因 | 可以尝试 |
|---|---|---|
| 收敛码不是 0，或梯度很大 | 优化器提前停止，或目标函数面很平 | 多用几组初值，`a4 <- run_acl(x, nstarts = 4, ncores = 2)`，在 `a4$start_diagnostics` 中比较各次优化的目标函数值 |
| Hessian 不正定 | 拟合尚未到达极小值、参数尺度造成数值困难，或部分参数识别较弱 | 先检查梯度和尺度，并从其他初值出发拟合；结合剖面似然（profile likelihood）或敏感性分析，再决定固定参数或简化 F（[选择拟合设置](fitting-controls.html)） |
| 参数落在边界上 | 约束下的最优点位于边界，或拟合尚未达到稳定解 | 检查边界及其生物学依据，尝试其他初值，并结合剖面似然判断是否调整 |
| 自然尺度边界 | 标准差接近 0，或相关系数接近 0 或 1（`correlation_range = "symmetric"` 时为接近 -1 或 1） | 检查梯度、边界、从其他初值出发的拟合和剖面似然；相关系数接近 0 时，改用 -1 到 1 之间的相关系数重新拟合（[选择拟合设置](fitting-controls.html#correlation-range)）；结合生物学依据，再决定固定取值或简化 F |
| 参数实际上已到极限 | 数据不足以确定该参数，或模型缺少该参数所描述的过程 | 按 `a$diagnostics$advice` 处理：用 `map` 把该参数固定在有依据的值上并重新拟合；相关系数为零时，允许负相关（[选择拟合设置](fitting-controls.html#correlation-range)）；`t0` 到下限时，用 `t0_lower` 允许更小的值 |
| ACL 的参数停在默认上界 | ACL 有五个参数的默认上界低于 ALSCL | 用 `run_acl(x, bounds = "wide")` 重新拟合（[选择拟合设置](fitting-controls.html#starts)） |
| 合理性提示 | `rec.age`、`M` 或调查可捕系数等输入与数据不相称，或生长难以确定 | 检查提示中指出的输入；拟合仍通过收敛诊断 |
| 检查通过但残差有规律 | 模型漏掉了数据中的某种特征 | 继续阅读[判断拟合是否可用](diagnostics.html) |

<h2 id="estimates">3. 读估计值</h2>

```r
estimates <- extract_estimates(a)
head(estimates)
subset(estimates, quantity == "SSB")
extract_parameters(a)
plot_SSB(a, se = TRUE)
```

`extract_estimates()` 把种群量整理成一张表：产卵生物量 `SSB`、补充量 `Rec`、总生物量 `B`、丰度 `N`、渔获尾数 `CN` 和捕捞死亡系数 `F`，每行有年份、该量所在的年龄或体长（如有）、估计值、标准误和 95% 区间（默认为对数正态区间，与图中的区间相同；`interval = "wald"` 给出对称区间 `estimate +/- 1.96 * SE`）。最后一列 `extrapolated` 在最后一个时间步的捕捞死亡系数和渔获尾数上为 `TRUE`，因为没有更晚的调查观测为它们提供信息。在这次拟合中，它们是由 F 过程得到的预测，其标准误也包含前一个时间步的不确定性。最后几个时间步没有正的调查观测时，从最后一个有观测的时间步起的各行也会被标记。绑定或固定 F 偏差的 `map` 会改变这些值的得出方式，但不改变这一标记（[模型原理](model-theory.html#fishing)）。

`extract_parameters()` 列出固定效应参数（随机效应以外的参数；随机效应是补充量偏差、F 的偏差和各年龄组初始资源尾数的偏差）的状态（`estimated`、`fixed` 或 `inactive`）和自然尺度上的估计值。各行沿用参数在优化时使用的变换尺度上的名称，所以 `log_init_Z` 一行给出的是初始总死亡系数本身，即每个时间步 0.49，而不是它的对数。`plot_SSB()` 画出产卵生物量及其区间，其他绘图函数用法相同。

区间只来自被估计参数的标准误；`x$fit_config` 中固定的值不贡献不确定性。表格背后的原始数组在 `a$report` 中（例如 `a$report$SSB`），`a$sd_info` 记录标准误的计算方式。

拟合只用到调查丰度指数，所以 `F` 和 `CN` 的水平取决于你给定的自然死亡系数和调查可捕系数。指数提供的是总死亡系数的信息，F 等于总死亡系数减去 `M`。与其他评估比较时，比较趋势和总死亡系数；报告 F 的水平时，同时说明这些输入（[模型原理](model-theory.html#survey)）。

<h2 id="fit-to-data">4. 检查对观测的拟合</h2>

```r
plot_CatL(a, facet_by = "year", facet_ncol = 5)
plot_residuals(a, facet_by = "year", facet_ncol = 5)
```

`plot_CatL()` 按年份分面显示各体长组的观测与拟合调查指数。`plot_residuals()` 显示相应面板中对数尺度的观测值减去拟合值。检查残差是否以零附近为中心，以及是否沿体长或时间持续同号。这些规律可提示检查生长、世代动态或调查可捕系数，但不能唯一确定原因；[判断拟合是否可用](diagnostics.html)说明如何进一步检查。

<h2 id="compare">5. 比较 ACL 与 ALSCL</h2>

```r
plot_compare_ts(a, b, se = TRUE)
comparison <- compare_models(a, b, x$data.CatL)
comparison$comparison
comparison$length_at_age
```

![ACL 与 ALSCL 的产卵生物量、补充量、总生物量、总丰度和渔获尾数](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/ytf/compare_ts.png?raw=true)

图中是两个模型的产卵生物量、补充量、总生物量、总丰度和渔获尾数及其 95% 置信区间，ACL 为深蓝色实线，ALSCL 为橙色虚线。最后一个时间步的渔获尾数是没有调查观测提供信息的预测值，画成点线和空心点。轨迹相似说明两种种群结构对趋势的判断一致；若两者的水平持续不同，应进一步比较两种结构在生长、死亡和年龄-体长转换方面的假设。

`compare_models()` 先核对两次拟合使用的观测相同，再打印 AIC、BIC 和拟合统计量。`comparison$comparison` 记录 `data_verified`、`eligible`（两次拟合都通过收敛诊断，且 M、调查可捕系数和随机效应的 `map` 相同，偏差受限制的过程所固定的标准差和相关系数也相同）、`preferred`（AIC 较低的模型，仅在两者都合格且 AIC 相差至少 2 时给出）和 `issues`。本例两次拟合都合格，`preferred` 为 `"ACL"`，它的 AIC 低 613。AIC 在似然拟合与参数数量之间作权衡；在对同一观测、可以相互比较的拟合之间，AIC 较低表示按这一准则更支持该候选模型。它的假设是否适合这个种群，是另一个需要用生物学知识回答的问题。

`comparison$length_at_age` 给出两次拟合各年龄的平均体长（对各时间步取平均）。比较生长要看这张表，而不是比较生长参数，因为在 ACL 中 `Linf`、`k` 和 `t0` 是各年龄平均体长的 von Bertalanffy 曲线参数，在 ALSCL 中它们决定各体长组的生长增量和补充个体的平均体长（[模型原理](model-theory.html#difference-increment)）。本例两次拟合固定的生长参数相同，但从 2 龄起各年龄平均体长就有差别，10 龄时相差最大，为 2.3 cm。比较结果中的其他表，包括生长参数和两次拟合各序列之间的相关系数，见[判断拟合是否可用](diagnostics.html#compare)。

<h2 id="save">6. 保存拟合结果</h2>

```r
save_assessment(a, "ytf_acl.rds")
saved <- read_assessment("ytf_acl.rds")
plot_SSB(saved, se = TRUE)
```

`save_assessment()` 保存拟合结果中除 `a$obj` 以外的全部内容（`a$obj` 是只在当前会话有效的 TMB 对象指针），并保存重新拟合所需的信息（数据表、设置和软件版本），以后可用 `refit_model(saved)` 重新拟合，得到带有当前会话 TMB 对象的拟合结果。绘图和提取函数都能直接使用这样保存的拟合。文件已存在时调用会停止；传入 `overwrite = TRUE` 即可覆盖。

<h2 id="bundle">run_acl(x) 如何读取输入列表</h2>

输入列表 `x` 是一个命名列表。三张表 `data.CatL`、`data.wgt` 和 `data.mat` 存放观测。`x$fit_args` 存放两个模型共用的设置：`rec.age`、`nage`、`M`、`sel_L50` 和 `sel_L95`（或 `survey_q`）、`len_mid`、`len_border` 和 `growth_step`。`x$fit_config$acl` 和 `x$fit_config$alscl` 存放各模型的初值（`parameters`）和 `map`。这种输入列表的其他元素，拟合函数不会读取，其中包括 `YTF_example` 顶层的 `parameters`（它存放生成数据的模拟设置，不是初值），以及真值 `truth` 和来源 `provenance`。

设置按这个顺序读取：数据表，然后 `fit_args`，然后所选模型的 `fit_config`，最后是调用时给出的参数。因此调用中的参数会覆盖保存的值，而 `map` 这类列表参数会整体替换保存的列表。调用中的 `parameters` 列表会替换保存的列表，拟合会列出不再使用的保存值。

```r
# 用两个工作进程从四组初值出发优化；保存的 M 仅在本次调用中换成 0.25
a4 <- run_acl(x, nstarts = 4, ncores = 2, M = 0.25)
# 给定的调查可捕系数代替保存的 logistic 曲线
q_dome <- survey_catchability(x$fit_args$len_mid, "dome", L50 = 15, L95 = 20,
                              L50_desc = 42, L95_desc = 34, minimum = 0.2)
a_dome <- run_acl(x, survey_q = q_dome, sel_L50 = NULL, sel_L95 = NULL, silent = TRUE)
summary(a_dome)
```

也可以把每张表和每项设置作为单独参数传入，如 `do.call(run_acl, args)`；两种写法使用同一套拟合代码。包含三张表和 `rec.age`、`nage`、`M`、`sel_L50`、`sel_L95` 的扁平命名列表同样可以作为输入列表。

`survey_q` 代替 logistic 曲线，与 `sel_L50` 或 `sel_L95` 同时给出会报错。输入列表里存有这两项，所以第二个调用把它们都设为 `NULL`。`summary(a_dome)` 在收敛诊断下方显示一行 `Fixed inputs: survey catchability at length supplied as survey_q`。凡是用了按年龄或按体长的自然死亡系数、`survey_q` 或 `survey_q_age` 的拟合，`summary()` 都显示这一行。这里的钟形（dome-shaped）曲线只用来演示参数的用法，因为示例数据是按 logistic 曲线生成的。这些输入的说明见[准备调查数据](data-preparation.html#mortality-catchability)。

<h2 id="data-provenance">内置数据说明</h2>

| 对象 | 内容 |
|---|---|
| `YTF_example` | 三张表（23 个体长组、20 个年份）、`fit_args`、`fit_config`、模拟设置 `parameters`、真值 `truth` 和来源 `provenance` |
| `YTF` | 原有的 26 项生物参数列表，不含调查表 |
| `example_data` | 三张 ALSCL 数据表（9 个体长组，2001-2021），来源未核实，只用于试运行函数 |

`YTF_example` 由 ALSCL 2.0.0 的模拟器生成（种子 4，预热 80 年，保留 20 年，调查对数 SD 0.1），不是 Zhang 和 Cadigan (2022) 的实测数据。它的 `fit_config` 把两个模型对数 F 偏差的标准差都固定在 0.302。这是生成数据的 AR(1) 过程的边缘标准差 `F_sd / sqrt(1 - F_ar^2)`，其中 `F_sd` = 0.2，`F_ar` = 0.75。[生成脚本](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/data-raw/YTF_example.R)包含这次模拟；用之后的版本重跑，表格只在浮点舍入误差内相同，所以脚本保存数据时保留原来的表格。复现本说明书中的数值时，请读取软件包随附的数据。

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 把示例换成自己的数据表 | [准备调查数据](data-preparation.html) |
| 决定哪些参数固定、哪些估计 | [选择拟合设置](fitting-controls.html) |
| 检查残差、比较不同设置 | [判断拟合是否可用](diagnostics.html) |
| 绘制某个种群量 | [调查与种群图](population-plots.html) |
| 做敏感性分析、剖面似然和投影 | [评估工作流](assessment-workflows.html) |
| 从拟合模型模拟调查数据，或检验对未来年份的预测 | [模型能重现观测并预测留出时间步吗？](case-model-validation.html) |
