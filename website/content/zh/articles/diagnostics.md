# 判断拟合是否可用

请准备[理解第一次拟合](first-model.html)中的输入列表 `x`、ACL 拟合 `a` 和 ALSCL 拟合 `b`。先看收敛诊断，它检查梯度、Hessian 矩阵和协方差矩阵，以及参数是否触及边界或极限；再检查残差、比较拟合并改变固定输入。第 5 节介绍如何检查结果随时间的稳定性。单个模型的检查以 `b` 为例，换成 `a` 即可检查 ACL。

<h2 id="numerical">1. 收敛诊断</h2>

```r
diagnose_model(x$data.CatL, b)
b$diagnostics$issues
b$diagnostics$notes
b$diagnostics$high_correlations
b$refinement$status
b$start_diagnostics
```

**先看 `b$diagnostics$numerical_ok`。** 它为 `TRUE` 表示拟合通过了收敛诊断：最大绝对梯度有限且小于 0.001，Hessian 矩阵和协方差矩阵都正定，模型输出中没有非有限值，也没有参数触及边界或实际上已接近极限。

`diagnose_model()` 打印这些检查结果和 `nlminb()` 的原始收敛码。仅凭收敛码无法判断检查是否通过。例如，`nlminb()` 达到迭代上限后停止，优化结束后再做的牛顿（Newton）迭代仍可能把梯度降到容差之内。`self_test()` 和 `summarize_simulations()` 返回的 `converged` 列检查的内容较少：拟合没有报错，目标函数值有限，最大绝对梯度小于 0.001。

| 查看位置 | 需要核对的内容 |
|---|---|
| `b$diagnostics$issues` | 逐条查看诊断提示。若检查未通过且优化器收敛码非零，首条会给出收敛码和消息。 |
| `b$diagnostics$notes` | 若检查通过但收敛码非零，可在这里或 `summary(b)` 中查看原因。 |
| `b$diagnostics$high_correlations` | 查看估计相关系数绝对值至少为 0.95 的参数对。仅有强相关不会导致检查不通过。 |
| `b$refinement$status` | `"gradient_tolerance"` 表示 `nlminb()` 之后的这些牛顿迭代达到了更严格的梯度容差 1 × 10⁻⁶。 |
| `b$start_diagnostics` | 比较不同初值下的目标函数值。 |

本例中，`b` 的 `issues` 和 `notes` 都为空，`high_correlations` 没有记录，牛顿迭代的状态为 `"gradient_tolerance"`。示例仅用了一组初值，所以 `start_diagnostics` 只有一行。

**若检查未通过**，每次只改一项设置。可以增加初值组数（`nstarts = 4`），检查参数尺度和边界，用剖面似然（profile likelihood）考察难以确定的参数。有依据时再固定某个参数，或让各组在同一时间步共用 F（`F_structure = "year"`）。具体做法见[选择拟合设置](fitting-controls.html)，然后按第 3 步比较拟合结果。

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
# 通过检查但带有提示的拟合：M 设得高于初始总死亡系数
a_note <- run_acl(x, M = 0.5, silent = TRUE)
a_note$diagnostics$numerical_ok
a_note$diagnostics$plausibility[, c("check", "parameter", "value", "threshold")]
a_note$diagnostics$plausibility$note
a_note$diagnostics$check_thresholds
```

**参数接近极限。** 在 `a_limit` 中，F 在年龄间的相关系数在 logit 尺度上的估计值为 19.1，换算后非常接近 1。该拟合的协方差矩阵也未通过正定性检查，因此 `numerical_ok` 为 `FALSE`。

使用估计值前先查看 `fit$diagnostics$report_ok`。模型输出、估计值或要求计算的标准误含非有限值时，拟合未通过收敛诊断。按所选输出级别省略的标准误不参加此项检查。

若相关系数估计值与任一端点的距离不超过 0.0001，或 logit 尺度的 95% Wald 区间同时覆盖 −15 和 15，拟合未通过收敛诊断。`extract_parameters()` 和 `summary()` 保留该估计值，将其标准误和区间标为 `NA`。原始协方差矩阵保留在 `fit$vcov` 中。若有理由考虑负相关，可另用 `structure = list(correlation_range = "symmetric")` 拟合并比较。这个设置会改变所有 AR(1) 相关系数的取值范围，需要用户明确指定。

即使参数没有触及优化器边界，换算到自然尺度后也可能已接近极限。`diagnostics$limit_parameters` 列出参数在自然尺度和优化时使用的变换尺度（对数或 logit 尺度）上的值。除了自然尺度上的边界检查，软件包还检查下列变换后的值。

| 参数（优化时使用的变换尺度） | 阈值的含义 |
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

**通过检查但带有合理性提示。** 在 `a_note` 中，`M = 0.5` 高于估计的初始总死亡系数（每个时间步 0.49）。这次拟合通过了收敛诊断，但仍需核对输入。

下表中的四类提示均不改变 `numerical_ok`。除补充个体的平均体长外，这些检查只针对由模型估计的参数。

| 检查 | 何时给出提示 | 应核查什么 |
|---|---|---|
| `recruit_length` | 由 `Linf`、`k`、`t0` 和 `rec.age` 算出的补充个体平均体长，比第二个体长组的下界低两个体长组宽度以上 | `rec.age` 是否为调查丰度指数中最小个体的年龄，以及生长参数 |
| `observation_sd` | 对数尺度上观测误差标准差的估计值大于 0.9 | 残差，以及生长和调查可捕系数的设置 |
| `growth_cv` | 各年龄组体长的变异系数（`cv_len`）或生长增量的变异系数（ALSCL 的 `cv_grow`）估计值大于 0.3 | 用[独立的年龄鉴定资料](assessment-workflows.html#outputs)核对拟合的各年龄组体长。有资料支持时再固定该参数。 |
| `initial_Z` | 估计的初始总死亡系数低于最小的自然死亡系数 | `M`、调查可捕系数，以及第一个时间步之前补充量是否在下降 |

`cv_len` 提示中提到的 0.10 到 0.25，来自 [Stock Synthesis 3.30.26 手册第 8.5.10 节](https://nmfs-ost.github.io/ss3-doc/SS330_User_Manual_release.html#read-biology-parameters)示例中低龄鱼和高龄鱼的参数上下界。该范围仅适用于这个示例。请用本种群的年龄鉴定资料判断拟合的各年龄组体长变异是否合理。

阈值保存在 `diagnostics$check_thresholds` 中。它们是本软件包选定的筛查值，并非取自文献。`diagnose_model()` 报告已到极限的参数个数和提示条数，`summarize_simulations()` 把参数到达极限计入失败原因。用 `save_assessment()` 保存的拟合即使通过了旧版的收敛诊断，若某个相关系数的 Wald 区间同时覆盖两个实际界限，按当前标准也会判为未通过。原来未通过的拟合仍判为未通过。

<h3 id="recruitment-ci">平均对数补充量的区间对计算方法有多敏感？</h3>

调查时间序列较短时，可用 `mean_log_R_ci = "t"` 与默认的 Wald 区间比较。只有平均对数补充量的区间发生变化。换算到自然尺度后，区间对应补充量的中位数 `exp(mean_log_R)`。逐年补充量的区间和报告的标准误保持不变。

使用此近似方法时，拟合必须通过收敛诊断，同时估计 `mean_log_R` 和补充量过程标准差，固定补充量的 AR(1) 相关系数（`logit_log_R`），并让每个时间步有单独的补充量偏差。每个时间步至少要有一个正的调查观测值。只有独立资料支持该相关系数的取值时才将其固定。

```r
wald <- extract_parameters(b, scale = "internal")
small <- extract_parameters(b, scale = "internal", mean_log_R_ci = "t")
rbind(wald = subset(wald, parameter == "mean_log_R"),
      t = subset(small, parameter == "mean_log_R"))
```

设模型有 n 个时间步，对数尺度上的区间半宽为 `qt((1 + conf_level) / 2, n - 1) * sqrt(n / (n - 1)) * SE`。推导假设直接观测到服从正态分布的对数补充量，且相关矩阵已知。平方根因子将方差的分母从 n 调整为 n − 1。ACL 和 ALSCL 从调查数据推断补充量，实际覆盖率可能偏离名义置信水平。

检验平均对数补充量的区间覆盖率时，设置 `process = "resample"`，让每次模拟重新抽取补充量偏差。用相同的种子和模拟次数比较 `mean_log_R_ci = "wald"` 和 `mean_log_R_ci = "t"`。查看 `parameter_summary` 中的 `mean_log_R` 行，同时核对 `screen` 中通过检查的拟合次数。未通过检查的拟合不提供 t 区间，也不计入覆盖率。

<h3 id="recruitment-ar1">同时估计补充量的相关系数</h3>

如果模型同时估计 `mean_log_R` 和 `logit_log_R`，短时间序列往往低估相关系数。`mean_log_R` 的 Wald 标准误因此偏小，Wald 区间覆盖真实均值的比例低于名义水平。剖面似然区间让相关系数和过程标准差随均值一起变化。

下面用 `x` 中的同一份模拟调查数据重新拟合 ACL。在 `map` 中解除对 `logit_log_R` 的固定，并允许相关系数取正值或负值。在这个尺度上，初值 0 对应相关系数 0。原来的拟合 `a` 保持不变。

```r
cfg <- x$fit_config$acl
cfg$map["logit_log_R"] <- list(NULL)
cfg$parameters$logit_log_R <- 0
fit <- run_acl(x, parameters = cfg$parameters, map = cfg$map,
               structure = list(correlation_range = "symmetric"), silent = TRUE)
fit$diagnostics$numerical_ok
p <- extract_parameters(fit, scale = "internal", mean_log_R_ci = "profile")
subset(p, parameter == "mean_log_R")
attr(p, "profile_n")
attr(p, "cutoff")
attr(p, "profile_endpoints")
attr(p, "profile_info")
attr(p, "profile")
```

`attr(p, "profile_info")$full_values` 列出计算完整标准误的重拟合点（对数尺度），默认包括所有搜索点。如果保存的拟合所附的设置未经核实，或模型实现已经改变，程序会先检查在原估计值处重新拟合能否重现原目标函数值。无论偏高还是偏低，差异超过 0.000001 都会停止计算。参见[剖面似然搜索的计算方法](speed.html)。

使用 `mean_log_R_ci = "profile"` 时，每次重新拟合固定 `mean_log_R`，估计其余自由参数，包括未固定的补充量相关系数。`attr(p, "profile")` 中的 r 为负对数似然相对原最优点增量两倍的带符号平方根。区间包含 |r| 不超过 `c = sqrt(n * log(1 + q^2 / (n - 1)))` 的取值，其中 `q = qt((1 + conf_level) / 2, n - 1)`。对 n 个独立、方差未知的正态观测，这个临界值给出均值的 t 区间。用于这里的资源评估模型时，这是近似区间。

`profile_n` 从首个模型时间步数到最后一个调查指数为正的时间步。调查期间的缺测仍计入时间跨度，后续纯预测期不计入。先向两侧搜索到 10 个标准误，未达到临界值的一侧逐次将搜索距离加倍，直至碰到参数边界或达到 320 个标准误。重新拟合次数取决于剖面似然的形状。默认使用单核。设为 `ncores = 2` 时，同一区间内的各批并行拟合共用两个工作进程。

逐行查看 `attr(p, "profile_endpoints")`，端点按对数尺度给出。`verified` 表示重新拟合通过检查，且 `cutoff_error`（|r| 与 c 之差的绝对值）不超过 0.001。`nuisance_bound` 表示其他参数达到边界，请查看 `at_bound` 并检查区间对该边界的敏感性。`parameter_bound` 和 `search_limit` 分别表示搜索到达参数边界或距离上限仍未找到交点。此时输出开放端点，无法据此认定区间无界。`refit_failed` 或 `unverified` 时，相应端点返回 `NA`。请检查诊断结果，并用 `profile_model()` 在附近加密取值后再解释区间。

在默认的正相关范围下，短时间序列常把相关系数估计在范围下端 0，拟合因此未通过收敛诊断。如果负相关是合理的，可用 `structure = list(correlation_range = "symmetric")` 重新拟合。估计值通常会落在范围以内。

**模拟检验了什么？** 每种情景模拟 300 份 ALSCL 调查数据，拟合时设 `correlation_range = "symmetric"`。在真实均值处计算似然比，并与名义 95% 区间的临界值比较。下表最后一列只统计原拟合和真值处重新拟合都通过收敛诊断的样本。重新拟合失败的次数单列。这项计算无需先求出两个端点。

| 年数 | 真实相关系数 | 原拟合通过数 | 真值处重新拟合失败数 | 真值落在临界值范围内的比例 |
|---|---|---|---|---|
| 8 | 0.25 | 289/300 | 2 | 275/287（95.8%） |
| 12 | 0.25 | 298/300 | 2 | 282/296（95.3%） |
| 20 | 0.25 | 300/300 | 0 | 286/300（95.3%） |
| 12 | 0.80 | 284/300 | 6 | 248/278（89.2%） |
| 20 | 0.60 | 300/300 | 0 | 270/300（90.0%） |

早期统计计入所有有限的似然比，包括真值处重新拟合未通过收敛诊断的结果。相关系数为 0.80 时，原统计为 249/284（87.7%）。两种统计方法都显示覆盖率偏低。另选 19 组 ACL 和 ALSCL 调查数据检查端点，其中包含特意选出的困难案例。6 组至少有一端未能确认，不能据此估计一般失败率。实际评估时请逐一检查两端。

另一种区间（`mean_log_R_ci = "bootstrap"`，英文称 bootstrap t interval）用参数自助法（parametric bootstrap）确定临界值：从拟合模型模拟多份调查数据并重新拟合，由这些重拟合得到临界值。参数 `calibration` 用来传入这些重拟合。生成它们时，在 `self_test()` 中设置 `process = "resample"`，沿用原始初值和缺失观测位置。每次拟合都重新估计相关系数。比较区间前，先根据独立资料选择合理的模拟相关系数。省略 `recruitment_rho` 时，模拟采用拟合得到的相关系数。短时间序列中这个估计值可能很不准确。

用来确定临界值的重拟合必须与目标拟合一致，包括调查的时间步和体长组、缺失观测的位置、模型设置、实际采用的固定参数值和优化边界。例如，两次拟合都用相同的 `map` 固定 `log_Linf`，但根据数据确定的固定值可能不同。若这些条件不一致，或较早的重拟合缺少记录，请用目标拟合重新运行 `self_test()`。

```r
compare_recruitment_ci <- function(fit, rho, nsim = 500L, seed = 123L) {
  runs <- lapply(seq_along(rho), function(i) {
    self_test(fit, nsim = nsim, seed = seed + i, process = "resample",
              recruitment_rho = rho[i], quantities = "Rec")
  })
  w <- extract_parameters(fit, scale = "internal")
  s <- extract_parameters(fit, scale = "internal",
                          mean_log_R_ci = "bootstrap", calibration = runs)
  list(intervals = rbind(wald = subset(w, parameter == "mean_log_R"),
                         bootstrap = subset(s, parameter == "mean_log_R")),
       scenarios = attr(s, "calibration"), critical = attr(s, "critical_value"))
}
```

前面的示例拟合 `b` 固定了相关系数。若自己的拟合通过收敛诊断且这两个参数均为自由参数，可在两个相关系数符合种群实际情况时调用 `compare_recruitment_ci(fit, c(0.20, 0.65))`。示例中每个情景重新拟合 500 次。在模拟的 12 年 ALSCL 调查中，对相关系数 0.20 和 0.65 各重新拟合 200 次，真实相关系数为 0.25 时，这种区间在全部 39 次通过检查的拟合中覆盖真实均值；为 0.8 时在 36 次中覆盖 32 次。

每次重新拟合通过检查后，将平均对数补充量的绝对估计误差除以该次拟合在对数尺度上的标准误。将 m 个有效比值从小到大排序，取第 `ceiling((m + 1) * conf_level)` 个作为临界值。若序号超过 m，需要更多通过检查的拟合。计算区间时取各情景临界值和正态分位数中的最大值。只有 `mean_log_R` 的区间端点改变，相关系数本身仍采用 Wald 区间。

每个情景可先模拟数百次，再换种子检查结果是否稳定。请核对各情景中通过检查的次数。覆盖率只针对通过收敛诊断的拟合，并取决于模拟假设。临界值来自强相关情景的区间，在弱相关时可能偏宽；若各情景的相关系数都低于真实值，区间可能偏窄。请用独立模拟的调查数据验证覆盖率，用来确定临界值的模拟数据不计入验证。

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

**解读分位数图时要注意。** 对角线表示两个分位数相等。即使按拟合模型生成数据，标准化条件残差的标准差也可能小于 1，因为拟合的随机效应吸收了部分观测误差。此时两端的点都可能略向直线内侧偏移。

根据 ACL 和 ALSCL 对 `YTF_example` 的拟合结果模拟数据，再拟合 48 次，其中 47 次通过收敛诊断。这 47 次的残差标准差介于 0.94 和 0.98 之间。详见[重新拟合脚本](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/residual_sd_refits.R)和[逐次拟合结果](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/residual-sd-refits.csv)。

根据这些规律选择需要检验的假设。最小体长组中的规律可提示检查调查可捕系数（`sel_L50`、`sel_L95`）的敏感性；斜向规律可提示检查生长与世代动态。这两种规律都不能唯一确定原因，短滞后相关本身也不能证明缺少年份效应。残差以拟合的随机效应为条件，这些图没有校准的显著性阈值。解释生物学原因前，应比较不同假设。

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
| `eligible` | 两个拟合是否都通过收敛诊断，且软件包能确认它们的假设可比。 |
| `delta_aic` | 第二个拟合的 AIC 减去第一个拟合的 AIC。差为正时，第一个拟合的 AIC 较低。 |
| `preferred` | 两个拟合都符合比较条件且 AIC 相差至少 2 时，给出 AIC 较低的拟合。 |

请确保 `dev_log_R`、`dev_log_F` 和 `dev_log_N0` 的 `map` 设置相同。两次拟合还应使用相同的 M、各体长组的调查可捕系数（`survey_q` 或 `sel_L50` 和 `sel_L95`）及 `survey_q_age`。若要考察 M 或调查可捕系数假设的影响，请做[敏感性分析](#sensitivity)。

若 map 固定了某些偏差，或让多个偏差取相同值，两次拟合还须对该过程使用相同的标准差和实际参与计算的相关系数。否则，即使两次拟合预测的调查指数相同，该过程的概率密度也可能使 AIC 不同。若某个过程的偏差均未受限，Laplace 近似会将这些偏差积分掉，因此可以用 AIC 比较固定和估计该过程标准差或相关系数的拟合。

**若 `preferred` 为空**，请查看 `reason` 和 `issues`。检查未通过、假设不可比或缺少 `recipe` 时，即使列出了 AIC 和 BIC，也不会推荐模型。若两个拟合可比而 AIC 相差不足 2，`issues` 为空。差异小并不能证明两个模型等价。

`comparison$summary` 列出 AIC 差值。`comparison$fit_metrics` 保留七项拟合统计量的完整精度，打印表格显示四位有效数字。`SD_log_resid` 是对数残差围绕其均值的样本标准差。观测误差的标准差是另一个模型参数。

| 表格 | 比较什么 |
|---|---|
| `comparison$length_at_age` | 各年龄的平均体长，按时间步取平均。两次拟合均有调查可捕系数信息时，`Basis` 为 `"survey"`，否则为 `"population"`。 |
| `comparison$growth` | 各模型的 `Linf`、`k`、`t0`、`cv_len`、`cv_grow`（仅 ALSCL）和观测误差标准差。 |
| `comparison$correlation` | 比较两次拟合的产卵生物量（SSB）、补充量、生物量和丰度序列的相关性。`Ratio_Mean` 是第二次拟合的均值除以第一次拟合的均值。 |

比较生长时请看各年龄组的体长。在 ACL 中，`Linf`、`k` 和 `t0` 决定描述各年龄组平均体长的 von Bertalanffy 生长曲线。在 ALSCL 中，这些参数决定各体长组的生长增量和补充个体的平均体长（[模型原理](model-theory.html#difference-increment)）。

渔获尾数和渔获重量对应的 `CN (relative)` 与 `CB (relative)` 两行仅报告相关系数。仅凭相对调查指数无法确定渔获量的绝对水平。

比较时请提供两次拟合共同使用的调查表。`compare_models()` 逐格把每个正的调查指数与两次拟合的观测核对，相对容差为 10⁻¹²；两者不一致时，它在给出优选之前停止。

<h2 id="sensitivity">4. 对固定值的敏感性</h2>

```r
scenarios <- fit_scenarios(x, list(reference = list(), low_M = list(M = 0.15), high_M = list(M = 0.25)),
                           model = "acl", ncores = 2)
scenarios$status
subset(scenarios$estimates, quantity == "SSB" & year == max(year))
# 输入的其他形式：各年龄组不同的 M 和钟形的调查可捕系数曲线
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

`fit_scenarios()` 按各情景给定的输入重新拟合同一批观测。比较估计值前先查看 `status`。未通过收敛诊断的情景仍保留在表中，并带有标记。第一个例子比较三种 `M` 取值下最后一年的 SSB。剖面似然和投影见[评估工作流](assessment-workflows.html)。

**选择 M 的变化范围。** 示例以 0.20 为参考值，另选 0.15 和 0.25 演示敏感性分析。根据最大年龄估计 M 时，[Hamel 和 Cope（2022）](https://doi.org/10.1016/j.fishres.2022.106477)建议为年 M 设定对数正态先验分布，中位数为 5.40 除以最大年龄（年）。他们假设一半残差方差来自原始 M 的估计误差，据此得到 M 的自然对数的先验标准差为 0.31。

按该先验，在自然对数尺度上向下和向上各取一个标准差，相当于将中位数分别乘以 0.73 和 1.36。若中位数为 0.20，对应的值约为 0.147 和 0.273。两个模型都使用各情景给定的 M，不会自动应用这一先验。

**比较调查可捕系数曲线。** 第二个例子在钟形（dome-shaped）曲线情景中用 `survey_q` 代替 logistic 曲线。请将 `sel_L50` 和 `sel_L95` 设为 `NULL`，清除输入列表中保存的这两个值，再与基准模型（使用 logistic 曲线的 `reference` 情景）比较。估计值变化的方向和幅度取决于数据与假设。

在这个 ACL 例子中，各年龄和年份的平均 F 以及平均 SSB 都随可捕系数曲线的假设而变。最后一列将最后一年的 SSB 与同一情景的多年平均值比较。

| 情景 | 平均 F | 平均 SSB | 末年 SSB / 平均 SSB |
|---|---|---|---|
| 基准模型 | 0.32 | 57 | 1.33 |
| 提高最年轻两个年龄组的 M | 0.28 | 57 | 1.34 |
| 钟形调查可捕系数 | 0.12 | 141 | 1.19 |

仅凭调查指数，难以区分 F 和 M 对总死亡系数的贡献，也难以确定可捕系数的整体水平（[模型原理](model-theory.html#survey)）。报告 F 时，请同时说明采用的假设，并列出各情景下的趋势和总死亡系数。

<h2 id="stability">5. 随时间的稳定性</h2>

另外两项检查针对时间维度。回溯性分析依次去掉最后 1、2、3 个时间步后重新拟合，报告末端估计值的变化幅度（Mohn's rho），见[运行回溯性分析](retrospectives.html)。后向预报检验（hindcast cross-validation）用较早的时间步拟合模型，再用留出的观测给之后时间步的预测评分；[模型能重现观测并预测留出时间步吗？](case-model-validation.html)完整演示这项检验。

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 修改检查指出的设置 | [选择拟合设置](fitting-controls.html) |
| 运行回溯性分析 | [运行回溯性分析](retrospectives.html) |
| 做剖面似然或向前投影 | [评估工作流](assessment-workflows.html) |
| 检验对未来时间步的预测 | [模型能重现观测并预测留出时间步吗？](case-model-validation.html) |
| 绘制其他比较图 | [模型比较](model-comparison.html) |
