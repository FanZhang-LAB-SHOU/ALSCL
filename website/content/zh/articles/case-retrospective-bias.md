# 移除近期数据后，估计结果会怎样变化？

本页带你对模拟 YTF 示例运行 ACL 和 ALSCL 的回溯性分析。每个模型在去掉最后 1、2、3 个时间步后重新拟合，每次较短的拟合称为一轮（peel）。把每一轮与使用全部数据的拟合（full model，即用全部时间步做的那次拟合，下文简称“全部数据的拟合”）比较，再用 Mohn's rho 汇总修订幅度。你需要已安装的软件包（[安装 ALSCL](getting-started.html)）；每次分析运行四次拟合，[运行回溯性分析](retrospectives.html)解释了函数及其返回表。结束时你会有两个结果、它们的图和一个保存文件夹。

<h2 id="run">1. 运行 ALSCL 回溯性分析</h2>

```r
library(ALSCL)
data("YTF_example")
x <- YTF_example
rb <- retro_alscl(x, nyear = 3, train_times = 2, silent = TRUE)
rb$fit_diagnostics
rb$rho_text
plot_retro(rb, rho_digits = 3)
```

`YTF_example` 最后一次调查丰度指数为正的年份是 2019 年，因此全部数据的拟合默认截至 2019 年，三轮回溯分别截至 2018、2017 和 2016 年。`nyear` 指定回溯轮数，每轮默认再去掉一个时间步。季度数据可设 `peel_step = 4`，每轮去掉一年。每次拟合至少保留两个时间步。如需并行拟合，请在回溯函数中设置 `ncores`（[运行回溯性分析](retrospectives.html#run)）。

先读 `rb$fit_diagnostics`。[运行记录](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/retro_diagnostics_ALSCL.csv)显示，全部数据的拟合（`Peel = 0`）和三轮回溯都通过了收敛诊断（梯度、Hessian 矩阵和协方差矩阵，以及参数是否触及边界或极限）。每轮比前一次拟合多删去 23 个调查指数正值，每个体长组一个。`positive_removed_total` 给出累计删去的正值个数，依次为 23、46 和 69。

使用自己的数据时，先检查 `positive_removed`。如果某轮没有再删去调查指数正值，默认设置会发出警告，Mohn's rho 记为 `NA`。收敛诊断未通过、末期比较值缺失，或全部数据的拟合给出的估计值为零，也可能导致 `rb$rho_text$Rho` 缺失。请查看 `rb$errors` 和收敛诊断结果。`rb$raw_rho_text` 仅供诊断。

![仓库提供的 ALSCL 回溯性分析示例](../assets/manual/figures/ytf/retro_ALSCL.png)

每条线是一次拟合，按其最后一个时间步着色（在默认样式下，全部数据的拟合为橙色，各轮为灰色）；空心点标出末端估计，rho 把它与全部数据的拟合在同一时间步的值比较。像这里一样，各轮的线在大部分年份与全部数据的拟合重合、只在最后几年分开，说明图中较明显的修订集中在近期。在记录运行中，生物量的 rho 为 0.022，产卵生物量 0.010，丰度 0.016，补充量 −0.0051（[rho_ALSCL.csv](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/rho_ALSCL.csv)）；正值表示各轮的末端估计平均高于全部数据的拟合在同一时间步的估计，负值表示平均低于后者。符号相反的项在均值中会抵消，所以也要读 `rb$rho_by_peel`。若没有任何拟合给出估计，`plot_retro()` 会停止并提示你读 `fit_diagnostics` 和 `errors`。

<h2 id="acl">2. 运行 ACL 分析并比较两个模型</h2>

```r
ra <- retro_acl(x, nyear = 3, train_times = 2, silent = TRUE)
ra$fit_diagnostics
ra$rho_text
plot_retro(ra, rho_digits = 3)
```

![模拟 YTF：ACL 回溯性分析各轮的估计序列](../assets/manual/figures/ytf/retro_ACL.png)

两个模型使用相同的观测，各做三轮回溯。对于生物量、产卵生物量和总丰度，ACL 的 Mohn's rho 绝对值较小，其 rho 依次为 0.0054、0.0070 和 −0.0018。补充量的 rho 在 ACL 中为 −0.0105，在 ALSCL 中为 −0.0051，两个模型中各轮的末端补充量估计平均都偏低，ACL 的绝对值较大。可在 `rho_by_peel` 中查看每一轮末端比较的方向和幅度。[ACL 结果](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/rho_ACL.csv) · [ALSCL 结果](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/rho_ALSCL.csv)。

<h2 id="save">3. 保存记录</h2>

```r
dir.create("my_retrospective", showWarnings = FALSE)
write.csv(rb$results, "my_retrospective/alscl_trajectories.csv", row.names = FALSE)
write.csv(rb$rho_text, "my_retrospective/alscl_rho.csv", row.names = FALSE)
write.csv(rb$fit_diagnostics, "my_retrospective/fit_diagnostics.csv", row.names = FALSE)
write.csv(rb$rho_by_peel, "my_retrospective/rho_by_peel.csv", row.names = FALSE)
write.csv(ra$rho_text, "my_retrospective/acl_rho.csv", row.names = FALSE)
p_retro <- plot_retro(rb, rho_digits = 3)
acl_save_plot(p_retro, "my_retrospective/alscl.png")
saveRDS(list(ACL = ra, ALSCL = rb, fit_args = x$fit_args,
             fit_config = x$fit_config), "my_retrospective/results.rds")
writeLines(capture.output(sessionInfo()), "my_retrospective/session.txt")
list.files("my_retrospective")
```

结果只包含表，没有只在当前会话有效的 TMB 对象，所以 `saveRDS()` 能完整保存，`plot_retro()` 在新会话中可以重画。`acl_save_plot()` 以 300 dpi 保存软件包的图，尺寸取 `acl_figure_size()` 按图形布局给出的推荐值。文件夹记录每次拟合的序列、每个量和每一轮的 rho、收敛诊断、图、`x` 的设置和会话信息。对自己的评估，用你报告的那次拟合的设置运行分析，使各轮与全部数据的拟合只差去掉的观测；季度数据用 `nyear = 4` 时，四轮依次去掉一到四个季度。

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 读每张返回表和 rho 的公式 | [运行回溯性分析](retrospectives.html) |
| 修复未通过收敛诊断的一轮 | [判断拟合是否可用](diagnostics.html) |
| 给留出时间步的预测打分 | [模型能重现观测并预测留出时间步吗？](case-model-validation.html) |
| 用更多的核运行各轮 | [速度设置](speed.html) |
