# 判断拟合是否可用

请准备[理解第一次拟合](first-model.html)中的输入列表 `x`、ACL 拟合 `a` 和 ALSCL 拟合 `b`。先检查数值结果，再检查残差、比较拟合并改变固定输入。第 5 节介绍如何检查结果随时间的稳定性。单个模型的检查以 `b` 为例，换成 `a` 即可检查 ACL。

<h2 id="numerical">1. 数值检查</h2>

```r
diagnose_model(x$data.CatL, b)
b$diagnostics$issues
b$diagnostics$notes
b$diagnostics$high_correlations
b$refinement$status
b$start_diagnostics
```

**先看 `b$diagnostics$numerical_ok`。** 要通过数值检查，最大绝对梯度必须有限且小于 0.001，Hessian 矩阵和协方差矩阵都必须正定。参数触及边界或实际上已接近极限，也会使检查不通过。

`diagnose_model()` 打印这些检查结果和 `nlminb()` 的原始收敛码。仅凭收敛码无法判断检查是否通过。例如，`nlminb()` 达到迭代上限后停止，后续的 Newton 步仍可能把梯度降到容差之内。

| 查看位置 | 需要核对的内容 |
|---|---|
| `b$diagnostics$issues` | 逐条查看诊断提示。若检查未通过且优化器收敛码非零，首条会给出收敛码和消息。 |
| `b$diagnostics$notes` | 若检查通过但收敛码非零，可在这里或 `summary(b)` 中查看原因。 |
| `b$diagnostics$high_correlations` | 查看估计相关系数绝对值至少为 0.95 的参数对。仅有强相关不会导致检查不通过。 |
| `b$refinement$status` | `"gradient_tolerance"` 表示收尾优化达到了更严格的梯度容差 1 × 10⁻⁶。 |
| `b$start_diagnostics` | 比较不同初值下的目标函数值。 |

本例中，`b` 的 `issues` 和 `notes` 都为空，`high_correlations` 没有记录，收尾状态为 `"gradient_tolerance"`。示例仅用了一组初值，所以 `start_diagnostics` 只有一行。

**若检查未通过**，每次只改一项设置。可以增加初值组数（`nstarts = 4`），检查参数尺度和边界，用似然剖面考察难以确定的参数。有依据时再固定某个参数，或让各组在同一时间步共用 F（`F_structure = "year"`）。具体做法见[选择拟合设置](fitting-controls.html)，然后按第 3 步比较拟合结果。

**即使检查通过**，也可能只找到了局部最优解，或仍有参数难以辨识。报告结果前，请使用多组初值、加大 `start_spread`，再查看 `b$start_summary`（[优化器设置](fitting-controls.html#optimizer)）。[Carvalho 等（2021）第 2.1 节](https://repository.library.noaa.gov/view/noaa/32687/noaa_32687_DS1.pdf)解释了为何需要结合多项诊断。

<h3 id="limits">已到极限的参数、处理建议和合理性提示</h3>

```r
# 估计 F 在年龄间的相关系数。本例中的估计值接近 1。
cfg <- x$fit_config$acl
cfg$map["logit_log_F_a"] <- list(NULL)
a_limit <- run_acl(x, map = cfg$map, silent = TRUE)
a_limit$diagnostics$numerical_ok
a_limit$diagnostics$limit_parameters[, c("parameter", "estimate", "natural")]
a_limit$diagnostics$advice
# 通过检查但带有提示的拟合：M 设得高于初始总死亡率
a_note <- run_acl(x, M = 0.5, silent = TRUE)
a_note$diagnostics$numerical_ok
a_note$diagnostics$plausibility[, c("check", "parameter", "value", "threshold")]
a_note$diagnostics$plausibility$note
a_note$diagnostics$check_thresholds
```

**参数接近极限。** 在 `a_limit` 中，F 在年龄间的相关系数在 logit 尺度上的估计值为 19.1，换算后非常接近 1。该拟合的协方差矩阵也未通过正定性检查，因此 `numerical_ok` 为 `FALSE`。

即使参数没有触及优化器边界，换算到自然尺度后也可能已接近极限。`diagnostics$limit_parameters` 列出两种尺度上的值。除了自然尺度上的边界检查，软件包还检查下列变换后的值。

| 优化器尺度上的参数 | 阈值的含义 |
|---|---|
| ALSCL 的 `log_t0` 低于 -10 | `t0` 高出 `t0_lower` 不到 0.00005 年。 |
| 标准差或变异系数的对数低于 -9 | 标准差或变异系数小于 0.00013。 |
| 相关系数经 logit 变换后的绝对值大于 15 | 相关系数非常接近取值范围的某一端。 |

在自然尺度上，相关系数与任一端点的距离不超过 0.0001，或标准差、变异系数不超过 0.0001，也会触发边界检查。

**如何处理。** 请查看 `diagnostics$advice` 或 `summary()`。参数停在边界上可能提示数据或模型结构有问题（[Carvalho 等 2021](https://doi.org/10.1016/j.fishres.2021.105959)）。仅凭很小的方差估计值，无法断定该过程没有变异。

- 若有独立资料支持某个固定值，用 `map` 固定该参数后重新拟合。
- 若相关系数接近下限 0，且负相关在生物学上合理，可用 `structure = list(correlation_range = "symmetric")` [允许负相关](fitting-controls.html#correlation-range)。
- 若 `t0` 接近 `t0_lower`，可考虑调低下限。若触及上界，请核对该值对应的补充个体平均体长。
- ACL 有五个参数的默认上界低于 ALSCL。若拟合停在其中之一，请核对[参数边界](fitting-controls.html#starts)，再考虑使用 `bounds = "wide"`。

**通过检查但带有合理性提示。** 在 `a_note` 中，`M = 0.5` 高于估计的初始总死亡率（每个时间步 0.49）。这次拟合通过了数值检查，但仍需核对输入。

下表中的四类提示均不改变 `numerical_ok`。除补充个体的平均体长外，这些检查只针对由模型估计的参数。

| 检查 | 何时给出提示 | 应核查什么 |
|---|---|---|
| `recruit_length` | 由 `Linf`、`k`、`t0` 和 `rec.age` 算出的补充个体平均体长，比第二个体长组的下界低两个体长组宽度以上 | `rec.age` 是否为调查指数中最小个体的年龄，以及生长参数 |
| `observation_sd` | 对数尺度上观测误差标准差的估计值大于 0.9 | 残差，以及生长和调查可捕性的设置 |
| `growth_cv` | 年龄别体长的变异系数（`cv_len`）或生长增量的变异系数（ALSCL 的 `cv_grow`）估计值大于 0.3 | 用[独立的年龄鉴定资料](assessment-workflows.html#outputs)核对拟合的年龄别体长。有资料支持时再固定该参数。 |
| `initial_Z` | 估计的初始总死亡率低于最小的自然死亡率 | `M`、调查可捕性，以及第一个时间步之前补充量是否在下降 |

`cv_len` 提示中提到的 0.10 到 0.25，来自 [Stock Synthesis 3.30.26 手册第 8.5.10 节](https://nmfs-ost.github.io/ss3-doc/SS330_User_Manual_release.html#read-biology-parameters)示例中低龄鱼和高龄鱼的参数上下界。该范围仅适用于这个示例。请用本种群的年龄鉴定资料判断拟合的年龄别体长变异是否合理。

阈值保存在 `diagnostics$check_thresholds` 中。它们是本软件包选定的筛查值，并非取自文献。`diagnose_model()` 报告已到极限的参数个数和提示条数，`summarize_simulations()` 把参数到达极限计入失败原因。保存的拟合保留拟合时存下的检查结论。

<h2 id="residuals">2. 残差规律</h2>

```r
plot_residuals(b, facet_by = "year", facet_ncol = 5)
plot_residuals(b, facet_by = "length", facet_ncol = 4)
checks <- check_fit(b, max_lag = 4)
checks$plots$heatmap
checks$plots$lag
checks$plots$qq
checks$lag_correlations
```

残差等于调查指数观测值的对数减去拟合值的对数。用 `facet_by = "year"` 查看各年内残差随体长的变化，用 `facet_by = "length"` 查看各体长组内残差随时间的变化。

| `check_fit()` 的图 | 标准化残差中应关注的特征 |
|---|---|
| `heatmap` | 不同体长组和时间步中是否有成片的正残差或负残差 |
| `lag` | 滞后 1 到 `max_lag` 个时间步的相关系数 |
| `qq` | 相对于标准正态分布的偏离，尤其是不对称或单侧厚尾 |

**解读分位数图时要注意。** 对角线表示两个分位数相等。即使按拟合模型生成数据，标准化条件残差的标准差也可能小于 1，因为拟合的过程偏差吸收了部分观测误差。此时两端的点都可能略向直线内侧偏移。

根据 ACL 和 ALSCL 对 `YTF_example` 的拟合结果模拟数据，再拟合 48 次，其中 47 次通过数值检查。这 47 次的残差标准差介于 0.94 和 0.98 之间。详见[重新拟合脚本](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/residual_sd_refits.R)和[逐次拟合结果](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/residual-sd-refits.csv)。

根据这些规律选择需要检验的假设。最小体长组中的规律可提示检查调查可捕性（`sel_L50`、`sel_L95`）的敏感性；斜向规律可提示检查生长与世代动态。这两种规律都不能唯一确定原因，短滞后相关本身也不能证明缺少年份效应。残差以拟合的过程偏差为条件，这些图没有校准的显著性阈值。解释生物学原因前，应比较不同假设。

<h2 id="compare">3. 比较设置和模型</h2>

```r
comparison <- compare_models(a, b, x$data.CatL)
comparison$comparison
comparison$fit_metrics
comparison$length_at_age
comparison$growth
comparison$correlation
plot_compare_residuals(a, b, x$data.CatL)
plot_compare_ts(a, b, quantities = c("SSB", "Rec"), se = TRUE)
```

用 `compare_models()` 比较对同一批观测拟合的 ACL 与 ALSCL，或同一模型的两种设置。先看 `comparison$comparison`。

| 字段 | 如何解读 |
|---|---|
| `data_verified` | 是否已确认两个拟合使用相同的调查观测。 |
| `eligible` | 两个拟合是否都通过数值检查，且软件包能确认它们的假设可比。 |
| `delta_aic` | 第二个拟合的 AIC 减去第一个拟合的 AIC。差为正时，第一个拟合的 AIC 较低。 |
| `preferred` | 两个拟合都符合比较条件且 AIC 相差至少 2 时，给出 AIC 较低的拟合。 |

请确保 `dev_log_R`、`dev_log_F` 和 `dev_log_N0` 的 `map` 设置相同。两次拟合还应使用相同的 M、体长别调查可捕性（`survey_q` 或 `sel_L50` 和 `sel_L95`）及 `survey_q_age`。若要考察 M 或调查可捕性假设的影响，请做[敏感性分析](#sensitivity)。

若 map 固定了某些过程偏差，或让多个偏差取相同值，两次拟合还须对该过程使用相同的标准差和实际参与计算的相关系数。否则，即使两次拟合预测的调查指数相同，该过程的概率密度也可能使 AIC 不同。若某个过程的偏差均未受限，Laplace 近似会将这些偏差积分掉，因此可以用 AIC 比较固定和估计该过程标准差或相关系数的拟合。

**若 `preferred` 为空**，请查看 `reason` 和 `issues`。检查未通过、假设不可比或缺少 `recipe` 时，即使列出了 AIC 和 BIC，也不会推荐模型。若两个拟合可比而 AIC 相差不足 2，`issues` 为空。差异小并不能证明两个模型等价。

`comparison$summary` 列出 AIC 差值。`comparison$fit_metrics` 保留七项拟合统计量的完整精度，打印表格显示四位有效数字。`SD_log_resid` 是对数残差围绕其均值的样本标准差。观测误差的标准差是另一个模型参数。

| 表格 | 比较什么 |
|---|---|
| `comparison$length_at_age` | 各年龄的平均体长，按时间步取平均。两次拟合均有调查可捕性信息时，`Basis` 为 `"survey"`，否则为 `"population"`。 |
| `comparison$growth` | 各模型的 `Linf`、`k`、`t0`、`cv_len`、`cv_grow`（仅 ALSCL）和观测误差标准差。 |
| `comparison$correlation` | 比较两次拟合的产卵生物量（SSB）、补充量、生物量和丰度序列的相关性。`Ratio_Mean` 是第二次拟合的均值除以第一次拟合的均值。 |

比较生长时请看年龄别体长。在 ACL 中，`Linf`、`k` 和 `t0` 决定年龄别平均体长的 von Bertalanffy 生长曲线。在 ALSCL 中，这些参数决定各体长的生长增量和补充个体的平均体长（[模型原理](model-theory.html#difference-increment)）。

渔获尾数和渔获重量对应的 `CN (relative)` 与 `CB (relative)` 两行仅报告相关系数。仅凭相对调查指数无法确定渔获量的绝对水平。

比较时请提供两次拟合共同使用的调查表。`compare_models()` 逐格把每个正的调查指数与两次拟合的观测核对，相对容差为 10⁻¹²；两者不一致时，它在给出优选之前停止。

<h2 id="sensitivity">4. 对固定值的敏感性</h2>

```r
scenarios <- fit_scenarios(x, list(reference = list(), low_M = list(M = 0.15), high_M = list(M = 0.25)),
                           model = "acl", ncores = 2)
scenarios$status
subset(scenarios$estimates, quantity == "SSB" & year == max(year))
# 输入的其他形式：按年龄组的 M 和穹顶形调查可捕性
q_dome <- survey_catchability(x$fit_args$len_mid, "dome", L50 = 15, L95 = 20,
                              L50_desc = 42, L95_desc = 34, minimum = 0.2)
inputs <- fit_scenarios(x, list(
  reference = list(),
  M_by_age = list(M = matrix(c(0.4, 0.3, rep(0.2, 13)), ncol = 1)),
  dome = list(survey_q = q_dome, sel_L50 = NULL, sel_L95 = NULL)),
  model = "acl", ncores = 2, F_summary = "mean", silent = TRUE)
inputs$status[, c("scenario", "numerical_ok")]
mean_F <- subset(inputs$estimates, quantity == "F")
tapply(mean_F$estimate, mean_F$scenario, mean)
ssb <- subset(inputs$estimates, quantity == "SSB")
tapply(ssb$estimate, ssb$scenario, mean)
tapply(ssb$estimate, ssb$scenario, function(v) v[length(v)] / mean(v))
```

`fit_scenarios()` 按各情景给定的输入重新拟合同一批观测。比较估计值前先查看 `status`。未通过数值检查的情景仍保留在表中，并带有标记。第一个例子比较三种 `M` 取值下最后一年的 SSB。似然剖面和预测见[评估工作流](assessment-workflows.html)。

**选择 M 的变化范围。** 示例以 0.20 为参考值，另选 0.15 和 0.25 演示敏感性分析。根据最大年龄估计 M 时，[Hamel 和 Cope（2022）](https://doi.org/10.1016/j.fishres.2022.106477)建议为年 M 设定对数正态先验分布，中位数为 5.40 除以最大年龄（年）。他们假设一半残差方差来自原始 M 的估计误差，据此得到 M 的自然对数的先验标准差为 0.31。

按该先验，在自然对数尺度上向下和向上各取一个标准差，相当于将中位数分别乘以 0.73 和 1.36。若中位数为 0.20，对应的值约为 0.147 和 0.273。两个模型都使用各情景给定的 M，不会自动应用这一先验。

**比较调查可捕性曲线。** 第二个例子在穹顶形曲线情景中用 `survey_q` 代替 logistic 曲线。请将 `sel_L50` 和 `sel_L95` 设为 `NULL`，清除输入列表中保存的这两个值，再与使用 logistic 曲线的参考拟合比较。估计值变化的方向和幅度取决于数据与假设。

在这个 ACL 例子中，各年龄和年份的平均 F 以及平均 SSB 都随可捕性曲线的假设而变。最后一列将最后一年的 SSB 与同一情景的多年平均值比较。

| 情景 | 平均 F | 平均 SSB | 末年 SSB / 平均 SSB |
|---|---|---|---|
| 参考拟合 | 0.32 | 57 | 1.33 |
| 提高最年轻两个年龄组的 M | 0.28 | 57 | 1.34 |
| 穹顶形调查可捕性 | 0.12 | 141 | 1.19 |

仅凭调查指数，难以区分 F 和 M 对总死亡率的贡献，也难以确定可捕性的整体水平（[模型原理](model-theory.html#survey)）。报告 F 时，请同时说明采用的假设，并列出各情景下的趋势和总死亡率。

<h2 id="stability">5. 随时间的稳定性</h2>

另外两项检查针对时间维度。回溯分析依次去掉最后 1、2、3 个时间步后重新拟合，报告末端估计值的变化幅度（Mohn's rho），见[运行回溯分析](retrospectives.html)。预测检验用较早的时间步拟合，再用留出的观测给之后时间步的预测评分；[模型能重现观测并预测留出时间步吗？](case-model-validation.html)完整演示这项检验。

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 修改检查指出的设置 | [选择拟合设置](fitting-controls.html) |
| 运行回溯分析 | [运行回溯分析](retrospectives.html) |
| 做参数剖面或向前投影 | [评估工作流](assessment-workflows.html) |
| 检验对未来时间步的预测 | [模型能重现观测并预测留出时间步吗？](case-model-validation.html) |
| 绘制其他比较图 | [模型比较](model-comparison.html) |
