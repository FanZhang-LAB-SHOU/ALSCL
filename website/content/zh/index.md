<div class="home-intro">
<h1>基于体长数据的<br>渔业资源评估</h1>
<p>用 ALSCL 软件包在 R 中分析渔业独立调查中各体长组的丰度指数，比较年龄结构模型（ACL）和年龄与体长结构模型（ALSCL）的估计结果。</p>
<div class="home-actions"><a href="articles/getting-started.html">开始使用</a><a href="articles/case-fit-survey.html">拟合自己的调查数据</a></div>
</div>

<h2 id="contents">目录</h2>

- [安装](#installation)
- [模型比较](#models)
- [基本使用](#basic-use)
- [拟合诊断](#check-fit)
<!-- ARTICLE_CONTENTS -->
- [获取帮助](#help)
- [引用](#citation)

<h2 id="installation">安装</h2>

以下命令从 GitHub 安装 ALSCL <span class="current-version">{{VERSION}}</span>。有关编译器要求和旧版 R 的安装步骤，请参阅[安装说明](articles/getting-started.html)。

```r
install.packages("remotes")
remotes::install_github("FanZhang-LAB-SHOU/ALSCL")
library(ALSCL)
```

拟合时会编译软件包内的 TMB 模型，因此需要与 R 匹配的 C++ 工具链。各操作系统的说明见[安装与编译](articles/getting-started.html)。

网站对应 ALSCL 2.6.0；各版本变化见[更新日志](news/index.html)。

<h2 id="models">两种模型结构</h2>

这两个模型通过 [TMB](https://github.com/kaskr/adcomp) 拟合。模型方程见 [Zhang 和 Cadigan（2022）](https://doi.org/10.1111/faf.12673)。

| | ACL | ALSCL |
|---|---|---|
| 种群状态 | 每个时间步各年龄组的尾数 | 每个时间步按体长组和年龄组计的尾数 |
| 体长与生长 | 年龄-体长转换矩阵 | 补充个体和各年龄组的初始资源尾数用年龄-体长转换矩阵，存活个体用生长转移矩阵（growth transition matrix） |
| 捕捞死亡系数 | 按年龄估计 | 按体长估计，各年龄组的 F 由模型推导 |
| 拟合函数 | `run_acl()` | `run_alscl()` |

两个模型读取相同的三张表：调查指数表（各体长组的调查尾数）、体重表（各体长组的平均体重）和成熟比例表（各体长组的性成熟比例）。每张表每个体长组一行，每个时间步一列（年，或季度、月等更短的时间步）。自然死亡系数和调查可捕系数作为固定输入给出。这些假设影响估计值的尺度与解释，详见[模型原理](articles/model-theory.html)。[判断 ALSCL 是否适合你的数据](articles/suitable-data.html)列出模型能回答的问题、数据不同时可以考虑的其他模型，以及已发表的应用。

<h2 id="basic-use">基本使用</h2>

内置的 `YTF_example` 包含以 `YTF` 的生物学参数模拟的调查数据，以及模拟设置和相应的种群真值。

```r
data("YTF_example")
x <- YTF_example
a <- run_acl(x, silent = TRUE)    # 年龄结构模型；第一次拟合时编译
b <- run_alscl(x, silent = TRUE)  # 年龄与体长联合结构模型；约需 15 秒
diagnose_model(x$data.CatL, a)    # 先看收敛诊断，应为 Convergence diagnostics: TRUE
diagnose_model(x$data.CatL, b)
plot_compare_ts(a, b, se = TRUE)
```

`run_acl(x)` 和 `run_alscl(x)` 读取同一个输入列表 `x`（三张表加设置），各自选择保存的配置。[理解第一次拟合](articles/first-model.html)逐步解释拟合结果、检查和估计值；[选择拟合设置](articles/fitting-controls.html)说明可以修改什么，[速度设置](articles/speed.html)说明如何使用多核。

![ACL 与 ALSCL 对模拟 YTF 示例估计的产卵生物量、补充量、总生物量、总丰度和渔获尾数](assets/manual/figures/ytf/compare_ts.png)

本示例固定了部分生物与过程参数，区间以这些设置为条件。[完整示例](articles/first-model.html)解释输入、拟合结果与数据来源。

<h2 id="check-fit">检查与解释拟合</h2>

```r
diagnose_model(x$data.CatL, b)
plot_residuals(b, facet_by = "year")
comparison <- compare_models(a, b, x$data.CatL)
comparison$summary
comparison$comparison
```

先读收敛码和收敛诊断（梯度、Hessian、边界、已到极限的参数），再看残差规律，然后看对自然死亡系数、调查可捕系数等固定输入的敏感性。[判断拟合是否可用](articles/diagnostics.html)逐项说明这些检查，[模型比较](articles/model-comparison.html)展示比较图形。

解释 AIC 差值前，先看 `comparison$comparison$eligible`。若为 `FALSE`，可从 `comparison$comparison$issues` 查明哪些检查未通过，或哪些假设不一致。

<h2 id="learn-more">基本功能</h2>

<!-- ARTICLE_GUIDE -->

<h2 id="help">获取帮助</h2>

通过 [GitHub Issues](https://github.com/FanZhang-LAB-SHOU/ALSCL/issues) 报告问题或提出功能需求。建议附上最小可复现示例、软件包版本、输入维度及 `sessionInfo()` 输出。常见数据和编译问题见[故障处理](articles/reproducibility.html)。

<h2 id="citation">引用</h2>

请同时引用模型论文和软件包。`citation("ALSCL")` 会给出这两条文献。报告分析时，也应记录 ALSCL 版本、代码提交号、数据来源与拟合假设。

Zhang, F. and Cadigan, N. G. (2022). An age- and length-structured statistical catch-at-length model for hard-to-age fisheries stocks. *Fish and Fisheries*, 23(5), 1121-1135. [doi:10.1111/faf.12673](https://doi.org/10.1111/faf.12673)

Lin, H., Zhang, F. and Dong, S. (2026). *ALSCL: Age- and Length-Structured Statistical Catch-at-Length Models*. R package version {{VERSION}}. [https://github.com/FanZhang-LAB-SHOU/ALSCL](https://github.com/FanZhang-LAB-SHOU/ALSCL)

<h3 id="krill-paper">相关应用：南极磷虾</h3>

Dong, S., Zhang, F. and Zhu, G. (2025). Length-dependent growth and mortality within each cohort cannot be ignored in stock assessment: a case study of Antarctic krill *Euphausia superba*. *Marine Ecology Progress Series*, 769, 1-22. [doi:10.3354/meps14923](https://doi.org/10.3354/meps14923)

Dong 等（2025）假设南极磷虾的捕捞死亡系数可以忽略，估计的是总死亡系数（Z）。本包由用户给定自然死亡系数（M），由模型估计捕捞死亡系数（F）。解读结果时要区分这两个估计量。
