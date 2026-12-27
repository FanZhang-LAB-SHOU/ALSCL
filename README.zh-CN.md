<p align="right"><a href="README.md">English</a> | <strong>简体中文</strong></p>

# ALSCL <img src="ALSCLlogo.png" align="right" height="140" alt="ALSCL 标志" />

> 利用调查体长数据做资源评估的年龄结构及年龄与体长联合结构统计 catch-at-length 模型

<!-- badges: start -->
[![R-CMD-check](https://github.com/FanZhang-LAB-SHOU/ALSCL/actions/workflows/R-CMD-check.yaml/badge.svg?branch=main)](https://github.com/FanZhang-LAB-SHOU/ALSCL/actions/workflows/R-CMD-check.yaml)
[![Documentation](https://github.com/FanZhang-LAB-SHOU/ALSCL/actions/workflows/documentation.yaml/badge.svg?branch=main)](https://fanzhang-lab-shou.github.io/ALSCL/zh/)
[![Latest release](https://img.shields.io/github/v/release/FanZhang-LAB-SHOU/ALSCL?label=release&color=1f6feb)](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/latest)
[![License: GPL-3](https://img.shields.io/badge/license-GPL--3-blue.svg)](LICENSE.md)
[![Model paper](https://img.shields.io/badge/paper-Fish%20and%20Fisheries%202022-6f42c1.svg)](https://doi.org/10.1111/faf.12673)
<!-- badges: end -->

ALSCL 是一个 R 软件包，利用渔业独立调查的体长数据做资源评估。它拟合两个用 [TMB](https://github.com/kaskr/adcomp) 编写的种群模型：年龄结构 catch-at-length 模型 **ACL**，以及 [Zhang 和 Cadigan (2022)](https://doi.org/10.1111/faf.12673) 提出的年龄与体长联合结构统计 catch-at-length 模型 **ALSCL**。两个模型都可以在没有个体年龄记录的情况下拟合体长数据。如果用年龄资料设定生物学参数，请记录哪些值固定、哪些值用作初值。

<p>
  <a href="https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/getting-started.html"><img src="docs/readme/zh-start.svg" height="36" alt="开始使用"></a>
  <a href="https://fanzhang-lab-shou.github.io/ALSCL/zh/"><img src="docs/readme/zh-website.svg" height="36" alt="中文网站"></a>
  <a href="https://fanzhang-lab-shou.github.io/ALSCL/zh/reference/index.html"><img src="docs/readme/zh-functions.svg" height="36" alt="函数参考"></a>
  <a href="docs/PLOT_GALLERY.md"><img src="docs/readme/zh-plots.svg" height="36" alt="图谱"></a>
  <a href="https://github.com/FanZhang-LAB-SHOU/ALSCL/wiki"><img src="docs/readme/zh-wiki.svg" height="36" alt="Wiki"></a>
</p>

**软件包版本 2.6.1** · [新闻](#新闻) · [全部更新记录](NEWS.md)

## 新闻

### 📌 ALSCL 已支持 TMBad 加速

从 2.6.0 起，ALSCL 模型用 [TMBad](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#compile) 编译，它是 TMB 两种自动微分库中较新的一种。这是默认设置，代码不用改。在 Apple M2 Pro 上，按默认设置，内置示例的一次 ALSCL 拟合用 11 秒；只把库改回 CppAD 时用 25 秒，按 2.0.0 的设置则用 83 秒。

<p>
  <img src="docs/readme/zh-speed.svg" width="440" alt="内置示例的一次 ALSCL 拟合耗时：按 2.0.0 的设置用 83 秒，用 CppAD 时 25 秒，用 TMBad 时 11 秒">
</p>

- **TMBad**：与 CppAD 相比，四个模拟案例的 ALSCL 拟合快 2.3-3.1 倍，北海牙鳕快 1.9 倍。
- **先把各年龄的尾数相加**（`"length"` 算法，2.5.5 起）：同样的拟合分别快 2.1-2.6 倍和 1.9 倍。
- **保留编译好的模型**：新开 R 会话时不用再编译。

在 53 组通过收敛诊断的配对拟合中，两种库给出的估计值和标准误的相对差最大为 1.2 × 10⁻⁸。能快多少取决于数据和处理器；在部分 AMD EPYC 处理器上，2.6.0 版的牙鳕拟合用 TMBad 反而更慢。ACL 默认仍用 CppAD。参数 `framework` 为单次拟合选择库，例如 `run_acl(x, framework = "TMBad")` 或 `run_alscl(x, framework = "CppAD")`；`alscl_speed()` 则改变整个会话的设置。[速度设置](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/speed.html)一文给出其他计算机上的耗时和每项加速的出处。

### 版本更新

- **2026-12-27** · [2.6.1](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.6.1) · 可以为单次拟合选择自动微分库，ACL 也可以：`run_acl(x, framework = "TMBad")`。ALSCL 拟合所需的内存和时间都更少。
- **2026-12-25** · [2.6.0](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.6.0) · ALSCL 改用 TMBad，编译好的模型在 R 会话之间保留。新增[判断 ALSCL 是否适合你的数据](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/suitable-data.html)一页。
- **2026-12-24** · [2.5.10](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.10) · 速度设置一文列出每项加速的出处。重新测量拟合耗时，并加入北海牙鳕。
- **2026-12-24** · [2.5.9](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.9) · 专有名词改用已发表文献中的说法，见[术语与出处](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/glossary.html)。
- **2026-12-22** · [2.5.8](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.8) · 用 TMB 1.9.27 时可以并行计算标准误。网站展示示例代码的运行结果。
- **2026-12-22** · [2.5.7](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.7) · 回溯性分析的完整拟合止于最后一个有正调查指数的时间步。
- **2026-12-21** · [2.5.6](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.6) · 平均对数补充量的剖面似然区间通过重新拟合检查两个端点。
- **2026-12-21** · [2.5.5](https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v2.5.5) · `run_alscl()` 新增更快的 `"length"` 算法。

[NEWS.md](NEWS.md) 列出每个版本的全部改动。

## 能做什么

- 用 `read_survey_excel()` 或 `read_survey_csv()` 读入调查表，用 `prepare_alscl_data()` 组成输入列表，用 `check_alscl_data()` 检查它，并用 `inspect_parameters()` 列出将被估计的参数。
- 用 `run_acl()` 拟合 ACL，用 `run_alscl()` 拟合 ALSCL，需要时可以从多组初值出发，在多个工作进程上并行拟合（`nstarts`、`ncores`）。
- 用 `diagnose_model()`、`check_fit()` 和 `compare_models()` 判断并比较拟合。
- 用带 Mohn's rho 的回溯性分析（`retro_model()`）、敏感性情景（`fit_scenarios()`）、剖面似然（profile likelihood，`profile_model()`）、投影（`project_model()`）、从拟合模型模拟调查数据（`simulate_fit()`）、用拟合模型模拟数据再重新拟合（`self_test()`）和后向预报（hindcasting）检验（`hindcast_model()`）检验评估结果。
- 把拟合连同设置一起保存，日后读回并重新拟合（`save_assessment()`、`read_assessment()`、`refit_model()`），并提取带标准误的估计值（`extract_estimates()`）。
- 用 27 个绘图函数画出结果，它们共用参数名和一个主题（`acl_theme_set()`）。[图谱](docs/PLOT_GALLERY.md)展示全部 48 张示例图及其代码。

## 两种模型，同一种输入

| | ACL | ALSCL |
|---|---|---|
| 种群状态 | 每个时间步各年龄组的尾数 | 每个时间步按体长和年龄划分的尾数 |
| 体长与生长 | 年龄-体长转换矩阵 | 补充和初始状态用年龄-体长转换矩阵，存活个体按生长转移矩阵（growth transition matrix）推进 |
| 捕捞死亡系数 | 按年龄估计 | 按体长估计，各年龄组的 F 由模型推导 |
| 拟合函数 | `run_acl()` | `run_alscl()` |

两个模型读取格式相同的三张表：调查指数表 `data.CatL`（各体长组的调查尾数，或由它算出的指数，例如每网次尾数）、体重表 `data.wgt`（各体长组的平均体重）和成熟比例表 `data.mat`（各体长组的性成熟比例）。行是体长组，每个时间步一列（时间步可以是年，也可以是季度或月等更短的时间步），如内置示例调查指数表的前几行（`YTF_example$data.CatL[1:3, 1:4]`）：

```text
  LengthBin       2000       2001       2002
1         6 0.05136105 0.05195001 0.05024584
2         8 0.62793494 0.54556356 0.71844051
3        10 4.35942573 3.44653552 4.68790196
```

`prepare_alscl_data()` 把以列表 `fit_args` 给出的种群和调查设置加到三张表上，返回两个拟合函数都读取的输入列表。需要在 `fit_args` 中给出的设置是最小年龄组的年龄 `rec.age`、年龄组数 `nage`、自然死亡系数 `M`、各体长组的调查可捕系数（`sel_L50` 和 `sel_L95`，即可捕系数达到最大值 50% 和 95% 时的体长；或在 `survey_q` 中按体长组给出的值），以及时间步不是一年时以年为单位的步长 `growth_step`。[Excel 填表示例](docs/data/ALSCL_Data_Entry_Example.xlsx)展示了表格格式。

下面的代码从文件夹 `my_survey` 读入三个 CSV 文件，组成输入列表并检查它。`fit_args` 中的值取自 `YTF_example`，请换成你的种群的值。每个时间步都要保留一个字段。例如体长组 10 的三次调查丰度指数依次为 1、缺失、3 时，请写成 `10,1,NA,3`。

```r
library(ALSCL)
tables <- read_survey_csv("my_survey")   # 含 data.CatL.csv、data.wgt.csv 和 data.mat.csv 的文件夹
x <- prepare_alscl_data(tables, fit_args = list(rec.age = 1, nage = 15, M = 0.2,
                                               sel_L50 = 15, sel_L95 = 20))
check_alscl_data(x)            # 按 run_acl() 检查输入列表
check_alscl_data(x, "alscl")   # 按 run_alscl() 检查
```

## 假设与模型选择

两个模型只用调查指数，既不需要年龄鉴定资料，也不需要渔获数据。自然死亡系数和调查可捕系数是固定输入。默认的 logistic 可捕系数曲线最大值为 1，因此丰度、生物量和补充量的尺度就是调查指数的尺度，只有当指数是绝对丰度估计时，它们才是绝对量。捕捞死亡系数的水平只在给定的自然死亡系数和调查可捕系数下成立。

ACL 让同一年龄的所有个体死亡系数相同。ALSCL 让同一年龄内的死亡系数随体长变化，并用生长转移矩阵把存活个体在体长组之间推进。两个模型都拟合，再用 `compare_models()` 比较（见下文的快速开始）。仅在 `cmp$comparison$eligible` 为 `TRUE` 时解释 AIC 差值。模型结构是否适合该种群，还要结合生物学知识判断（[ACL 与 ALSCL 的评估结果有什么不同？](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/case-compare-assessments.html)）。

[判断 ALSCL 是否适合你的数据](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/suitable-data.html)列出模型能回答的问题、数据不同时可以考虑的其他模型，以及已发表的应用，各项都注明出处。

## 安装

```r
install.packages("remotes")
remotes::install_github("FanZhang-LAB-SHOU/ALSCL")  # main 分支
# 如果需要固定使用本版，可改用下一行命令
# remotes::install_github("FanZhang-LAB-SHOU/ALSCL@v2.6.1")
```

如果已安装依赖包并持有源码包，可运行 `install.packages(file.choose(), repos = NULL, type = "source")`，选择 `.tar.gz` 文件。重启 R 后用 `packageVersion("ALSCL")` 核对版本。

ALSCL 通过 GitHub 发布。它需要 R 4.1 或更高版本、TMB 1.9.17 或更高版本，以及与 R 匹配的 C++ 编译器：Windows 装 Rtools，macOS 装 Xcode Command Line Tools，Linux 装 C++ 编译器和 make。使用 RcppEigen 0.5.0 或更高版本时，TMB 必须是 1.9.25 或更高版本。[安装 ALSCL 并完成第一次拟合](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/getting-started.html)逐步说明安装过程，包括在 R 4.3 及更早版本上 R 提示从源码安装软件包时如何回答，以及 R 4.1 和 4.2 上需要的额外步骤。软件包检查在 Linux、macOS 和 Windows 上用当前的 R 版本运行，在 Windows 上也用上一个 R 版本运行，在 Linux 上还用 R 4.1 分别配合依赖包的当前版本和允许的最早版本运行。

Windows 可以直接运行 ALSCL。若同时使用 WSL2 中的 Ubuntu，请在其中单独安装 Linux 编译工具和软件包。拟合耗时和数值一致性核对见[与 Mac mini 的两轮对照](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/speed.html#platforms)。

## 快速开始

```r
library(ALSCL)
data("YTF_example")                # 模拟示例：三张表加设置
x <- YTF_example                   # 输入列表
a <- run_acl(x, silent = TRUE)     # 年龄结构模型 ACL
b <- run_alscl(x, silent = TRUE)   # 年龄与体长联合结构模型 ALSCL
diagnose_model(x$data.CatL, a)     # 应打印 Convergence diagnostics: TRUE
cmp <- compare_models(a, b, x$data.CatL)  # 两次拟合的 AIC、拟合统计量和一致程度
cmp$comparison
head(extract_estimates(a))         # 前几行估计值及其标准误
plot_compare_ts(a, b, se = TRUE)   # 两个模型的估计值
save_assessment(a, file.path(tempdir(), "ytf_acl.rds"), overwrite = TRUE)
```

在一台计算机上第一次调用 `run_acl()` 和 `run_alscl()` 时会编译模型，并打印编译器命令。ALSCL 保留编译好的模型，以后的会话直接使用（[存放位置](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/reproducibility.html#compile)）。在 Apple M2 Pro 和 R 4.6.0 上，编译 ACL 约需 13 秒，ALSCL 约需 24 秒；示例的 ACL 拟合约需 5 秒，ALSCL 拟合约需 11 秒。最后一行把 ACL 拟合连同设置保存到本次 R 会话的临时文件夹。要保留这个文件，请改用自己的文件夹。

![ACL 与 ALSCL 估计的产卵生物量、补充量、总生物量、总丰度和渔获尾数](docs/figures/ytf/compare_ts.png)

## 读懂第一次拟合

按 AIC 选择模型前，先看 `cmp$comparison$eligible`。如果为 `FALSE`，请查看 `cmp$comparison$issues`。例如，用 map 把补充量偏差固定为零后，即使预测的调查指数不变，改变这些偏差的标准差也能改变 AIC。

`diagnose_model()` 首先打印收敛诊断：

```text
Optimizer convergence code: 0
Maximum absolute gradient: 5.606 x 10^-9
Positive-definite Hessian: TRUE
Parameter boundary hit: FALSE
Convergence diagnostics: TRUE
Natural-scale boundary: FALSE
Additional Newton steps: gradient_tolerance
Parameters at their limit in practice: 0
Plausibility notes: 0
```

`Convergence diagnostics: TRUE` 表示梯度、Hessian、协方差和边界准则通过，并且没有实际上已到极限的参数。先读这一行，再看估计值。随后的表格给出观测与拟合调查指数之间的误差以及 AIC 和 BIC，用于比较同一数据的不同拟合；两个拟合不能这样比较时，`compare_models()` 会指出。`extract_estimates()` 默认返回每个时间步的产卵生物量 `SSB`、补充量 `Rec`、总生物量 `B`、丰度 `N` 和渔获尾数 `CN`，以及每个时间步、每个年龄组（ACL）或体长组（ALSCL）的捕捞死亡系数 `F`，每个估计值都带标准误和 95% 区间。`head(extract_estimates(a))` 的第一行给出 2000 年的产卵生物量 62.4，标准误 2.15，区间为 58.3 到 66.7。这些区间以示例固定的值为条件，其中包括生长参数。[理解第一次拟合](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/first-model.html)逐行解释输出，并说明检查未通过时怎么办。

<p align="center">
  <a href="docs/PLOT_GALLERY.md"><img src="docs/figures/ytf/CatL_length_TRUE.png" width="32%" alt="调查指数的观测值与拟合值随时间的变化，每个体长组一个面板"></a>
  <a href="docs/PLOT_GALLERY.md"><img src="docs/figures/ytf/residuals_year.png" width="32%" alt="调查指数的对数残差，每个时间步一个面板"></a>
  <a href="docs/PLOT_GALLERY.md"><img src="docs/figures/ytf/ridges.png" width="32%" alt="观测与拟合的调查体长组成随时间的变化"></a>
</p>

[图谱](docs/PLOT_GALLERY.md)中的这三张图分别给出各体长组调查指数的观测值与拟合值、各时间步的对数残差，以及观测与拟合的体长组成。

## 示例数据

软件包带有四个数据集，各有帮助页面。上面用到的 `YTF_example` 是模拟的黄尾鲽调查数据，带有模拟所用的真值，用于演示，不是论文中的实测数据。`whiting_example` 是北海牙鳕 1983 至 2026 年各体长组的实测调查指数，来自北海国际底拖网调查（NS-IBTS）第一季度。案例[真实调查数据的拟合结果，哪些可以用？](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/case-north-sea-whiting.html)用它拟合两个模型。`YTF` 保存用于模拟的黄尾鲽参数值，`example_data` 保存三张匿名调查表，用于练习检查数据。

## 文档

先读[安装 ALSCL 并完成第一次拟合](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/getting-started.html)、[理解第一次拟合](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/first-model.html)和[准备调查数据](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/data-preparation.html)。[模型原理](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/model-theory.html)给出两个模型的方程。在 R 中，`?run_acl` 打开函数的帮助页面，`help(package = "ALSCL")` 列出全部帮助页面。

| 入口 | 内容 |
|---|---|
| **[中文网站](https://fanzhang-lab-shou.github.io/ALSCL/zh/)** · **[English website](https://fanzhang-lab-shou.github.io/ALSCL/)** | 安装、第一次拟合、数据准备、拟合设置、诊断、绘图、模拟、复现，七个应用案例，以及 81 个函数的参考 |
| [Wiki](https://github.com/FanZhang-LAB-SHOU/ALSCL/wiki) · [单页书稿](docs/BOOK.md) | 同一内容的中英对照版本，18 章 |
| [使用指南](docs/USER_GUIDE.md) | 从安装到回溯性分析的双语手册 |
| [评估工作流](docs/ASSESSMENT_WORKFLOWS.md) · [模型验证](docs/MODEL_VALIDATION.md) · [应用案例](docs/CASES.md) | 结果提取与存档、敏感性、剖面似然、投影、模拟、后向预报检验 |
| [函数参考](docs/FUNCTION_REFERENCE.md) · [图谱](docs/PLOT_GALLERY.md) | 全部参数与默认值；48 张示例图及其代码 |
| [加速指南](docs/SPEED_GUIDE.md) | 比较 `run_alscl()` 的默认算法和原算法，选择核数和 TMB 自动微分库 |
| [术语与出处](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/glossary.html) | 专有名词在 ALSCL 中的意思，以及使用它的文献和位置 |

## 获取帮助

通过 [GitHub Issues](https://github.com/FanZhang-LAB-SHOU/ALSCL/issues) 报告问题，请附最小可复现示例、软件包版本、输入维度和 `sessionInfo()` 输出。常见问题见[复现结果与排除故障](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/reproducibility.html)。

## 开发与测试

ALSCL 在本仓库开发。每个版本在以它命名的分支上准备，例如 `release/2.5.4`，再通过拉取请求合并到 `main`，因此 `main` 就是最新版本。[tests/README.md](tests/README.md) 说明哪些测试文件覆盖软件包的哪一部分。工作目录是仓库的克隆时，`testthat::test_local()` 运行全部测试。

## 引用

请同时引用模型论文和软件包。`citation("ALSCL")` 会给出这两条文献。

Zhang, F. and Cadigan, N. G. (2022). An age- and length-structured statistical catch-at-length model for hard-to-age fisheries stocks. *Fish and Fisheries*, 23(5), 1121-1135. [doi:10.1111/faf.12673](https://doi.org/10.1111/faf.12673)

Lin, H., Zhang, F. and Dong, S. (2026). *ALSCL: Age- and Length-Structured Statistical Catch-at-Length Models*. R package version 2.6.1. [https://github.com/FanZhang-LAB-SHOU/ALSCL](https://github.com/FanZhang-LAB-SHOU/ALSCL)

Dong 等（2025）假设南极磷虾的捕捞死亡系数可以忽略，估计的是总死亡系数（Z）。本包由用户给定自然死亡系数（M），由模型估计捕捞死亡系数（F）。解读结果时要区分这两个估计量。 [方法与数据来源](docs/ADVANCED_WORKFLOWS.md#sources)。

Dong, S., Zhang, F. and Zhu, G. (2025). Length-dependent growth and mortality within each cohort cannot be ignored in stock assessment: a case study of Antarctic krill *Euphausia superba*. *Marine Ecology Progress Series*, 769, 1-22. [doi:10.3354/meps14923](https://doi.org/10.3354/meps14923)

<details>
<summary>BibTeX</summary>

```bibtex
@Article{zhang2022age,
  title={An age- and length-structured statistical catch-at-length model for hard-to-age fisheries stocks},
  author={Zhang, Fan and Cadigan, Noel G},
  journal={Fish and Fisheries}, volume={23}, number={5},
  pages={1121--1135}, year={2022}, doi={10.1111/faf.12673}
}

@Manual{lin2026alscl,
  title={{ALSCL}: Age- and Length-Structured Statistical Catch-at-Length Models},
  author={Lin, Hongyu and Zhang, Fan and Dong, Sisong},
  note={R package version 2.6.1}, year={2026},
  url={https://github.com/FanZhang-LAB-SHOU/ALSCL}
}

@Article{dong2025length,
  title={Length-dependent growth and mortality within each cohort cannot be ignored in stock assessment: a case study of Antarctic krill Euphausia superba},
  author={Dong, Sisong and Zhang, Fan and Zhu, Guoping},
  journal={Marine Ecology Progress Series}, volume={769},
  pages={1--22}, year={2025}, doi={10.3354/meps14923}
}
```

</details>

## 作者

ALSCL 由上海海洋大学[海洋渔业生态系统实验室](https://github.com/FanZhang-LAB-SHOU)开发，作者为 Hongyu Lin（[ORCID 0000-0001-6226-179X](https://orcid.org/0000-0001-6226-179X)，维护者）、Fan Zhang（[ORCID 0000-0003-0214-1790](https://orcid.org/0000-0003-0214-1790)）和 Sisong Dong。每次分析都请记录软件包版本（`packageVersion("ALSCL")`）和 Git 提交号。

## 许可

ALSCL 按 GPL-3 分发。[LICENSE.md](LICENSE.md) 指向许可证全文，并保留此前发布代码的 MIT 版权及许可声明。
