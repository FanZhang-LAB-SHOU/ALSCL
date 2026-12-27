# 复现结果与排除故障

读完[理解第一次拟合](first-model.html)之后，你已经有了输入列表 `x` 和拟合好的 ACL 模型 `a`。本页教你记录拟合依赖的内容、在以后的会话中重建拟合、并行运行拟合、选择存放编译好的模型的文件夹，以及查找常见错误。

<h2 id="record">1. 记录拟合依赖的内容</h2>

```r
save_assessment(a, "ytf_acl.rds", overwrite = TRUE)
packageVersion("ALSCL")
a$recipe$versions
a$recipe$implementation$source$revision
writeLines(capture.output(sessionInfo()), "sessionInfo.txt")
```

`save_assessment()` 保存拟合结果，不含当前会话的 TMB 对象 `a$obj`，并在 `recipe` 字段中保存重新拟合所需的数据、设置和版本信息。

| 内容 | 在用 `save_assessment()` 保存的拟合中的位置 |
|---|---|
| 数据表、设置、参数初值、边界、`map`、`nstarts` 和调用的其他参数 | `recipe$args` |
| ALSCL、TMB 和 R 的版本 | `recipe$versions` |
| 模型源文件的 MD5 值、已知时的 Git 修订号、平台、BLAS、LAPACK、Matrix 和 RcppEigen | `recipe$implementation` |
| 速度设置 `framework` 和 `sd_cores` | `recipe$settings` |

`sessionInfo()` 补充操作系统、BLAS 和 LAPACK 库以及已加载的软件包；把它的输出和保存的文件放在一起。从拟合模型模拟调查数据时，结果还取决于随机种子，`simulate_fit()` 会把它记录在 `metadata$seed` 中。

当文件已存在（请设置 `overwrite = TRUE`）、文件夹不存在，或缺少重新拟合所需的输入和设置时，`save_assessment()` 会报错。缺少输入记录时，可用 `x` 提供原始输入列表，据此重建记录。传入的不是单个拟合结果（例如 `retro_model()` 或 `hindcast_model()` 的结果）时，它也会报错；这类结果用 `saveRDS()` 保存，用 `readRDS()` 读取。

<h2 id="reproduce">2. 以后复现拟合</h2>

```r
saved <- read_assessment("ytf_acl.rds")
plot_compare_selectivity(a, saved, model1_name = "Original", model2_name = "Saved")
refit <- refit_model(saved)
max(abs(refit$opt$par - saved$opt$par))
all.equal(refit$report$SSB, saved$report$SSB)
```

`read_assessment()` 返回保存的拟合，所有绘图和提取函数都能使用它；它不含当前会话的 TMB 对象，因为 `a$obj` 保存的是指向拟合时所在会话中编译模型的指针。`plot_compare_selectivity()` 从保存的输入恢复固定的调查可捕系数，原结果与保存结果的曲线重合，无须重新拟合。`refit_model()` 使用保存的输入和设置重新拟合，返回带有当前会话 TMB 对象的拟合结果；传入的命名参数会覆盖对应的设置，`map` 这类列表会整体替换保存的列表。

应显式比较重新拟合后的估计值。`all.equal()` 检查数值是否在容差内一致，返回 TRUE 不证明逐位相同。`identical()` 可作包括属性在内的对象精确比较。匹配软件包版本有助于复现，但源码修订、编译器和数值库、拟合设置及数值敏感性也可能影响结果。如果差异影响结论，先比较这些记录、目标函数值、梯度和从其他初值出发的拟合，再解释变化。

`refit_model()` 在拟合之前把模型源文件的 MD5 值、源码的 Git 修订号以及 ALSCL、TMB、Matrix 和 RcppEigen 的版本与保存的记录比较，有差异就给出警告。用 `remotes::install_github()` 安装或从 Git 仓库的工作目录加载软件包时，才有修订号的记录；从源码文件夹加载软件包时（例如用 `pkgload::load_all()`），还比较 R 源文件的 MD5 值。保存的记录或当前安装缺少的项不比较；R 版本、平台以及 BLAS 和 LAPACK 库只记录，不比较。重建原运行环境时，应结合 `saved$recipe$versions`、实现记录和会话信息。`A complete fit recipe is required` 表示拟合结果缺少原始输入和设置；按第 1 步用 `x` 重新保存。

<h2 id="parallel">3. 并行运行拟合</h2>

```r
a4 <- run_acl(x, nstarts = 4, ncores = 2, silent = TRUE)
a4$start_diagnostics
a4$workers
```

`ncores` 决定一个函数启动多少个 socket 进程，即新的 R 进程。每组初值的优化或每次拟合都在一个进程中完整运行，因此结果与顺序运行相同。

| 函数 | 分配给进程的工作 | 每次拟合的初值组数 |
|---|---|---|
| `run_acl()`、`run_alscl()` | 从各组初值出发的优化，每组一次，最多 `min(ncores, nstarts)` 个进程 | `nstarts`，默认等于 `ncores` |
| `retro_model()`、`retro_acl()`、`retro_alscl()` | 回溯性分析的各轮 | 输入列表或调用中明确给出的 `nstarts`，否则为一组，依次运行 |
| `fit_scenarios()`、`hindcast_model()` | 各项任务：每个情景或每个训练折 | 同上 |
| `sim_model()`、`sim_acl()`、`sim_alscl()` | 各个重复 | `nstarts`，默认为一组 |

由于 `nstarts` 默认等于 `ncores`，比较耗时时请同时设置两者。后续各组初值由第一组加上固定的扰动得到，最后保留目标函数值最低的一次优化，因此无论 `ncores` 为多少，结果都相同；`a4$start_diagnostics` 记录每次优化。其他函数不使用输入列表中的 `ncores`，每次拟合只用一个进程。在并行工作进程上运行的拟合用一个核计算标准误；`ncores = 1` 时拟合在主会话中运行，使用会话的 `sd_cores` 设置，结果完全相同。如果用多个进程反而更慢，可能是 BLAS 库在每个进程中都运行多个线程；ALSCL 只把 OpenBLAS 限制为一个线程，不限制其他库（见 [BLAS 库的线程](speed.html#blas-threads)）。每个进程所需的内存与单独运行一次拟合相同，所以用几个进程拟合较长的时间序列时，可能超出计算机的内存；[用 TMBad 拟合所需的内存](speed.html#memory)一节给出实例，并说明怎样限制。

一次拟合内部计算标准误所用的核数是另一项设置，`alscl_speed(sd_cores = ...)`，结果与顺序计算完全相同；[速度设置](speed.html)有说明。

2026 年 12 月 25 日的基准测试（ALSCL 2.6.0，Apple M2 Pro，R 4.6.0，TMB 1.9.25）用 `YTF_example` 的前 10 年拟合两个模型，每次使用相同的四组初值，每种进程数重复三次；不计编译，计入进程启动。

| 模型 | 进程数 | 中位数（秒） | 范围（秒） | 加速比 |
|---|---:|---:|---:|---:|
| ACL | 1 | 3.52 | 3.50-3.53 | 1.00x |
| ACL | 2 | 3.22 | 3.22-3.22 | 1.09x |
| ACL | 4 | 2.51 | 2.50-2.53 | 1.40x |
| ALSCL | 1 | 6.94 | 6.91-7.13 | 1.00x |
| ALSCL | 2 | 6.35 | 6.34-6.48 | 1.09x |
| ALSCL | 4 | 4.84 | 4.61-5.04 | 1.43x |

![一、二、四个进程的拟合耗时实测](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/parallel/260/timing.png?raw=true)

圆点是三次测量，折线是中位数，误差线是范围。测试时电脑与其他分析共用，结果只在该负载和该机器的条件下成立。参见[基准测试报告](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/PARALLEL_BENCHMARK.md)、[原始耗时](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/parallel/260/runs.csv)和[基准测试脚本](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/benchmark_parallel.R)。

<h2 id="compile">4. 编译好的模型</h2>

```r
folder <- tools::R_user_dir("ALSCL", "cache")
a <- run_acl(x, silent = TRUE)
list.files(folder)
```

每个模型第一次拟合时要编译它的 C++ 代码。ALSCL 保留编译好的模型，以后的会话直接使用。文件存放在 R 为软件包缓存文件提供的文件夹 `tools::R_user_dir("ALSCL", "cache")` 中，`alscl_speed_info()` 会打印它的路径。每个编译好的模型在其中占一个文件夹，大小为 ACL 约 13 MB，ALSCL 约 3.5 MB（macOS）。

模型所依赖的内容有变化时，ALSCL 会重新编译。文件夹的名称中有一个键，由模型源文件和头文件、R、TMB 和 RcppEigen 的版本与构建、`framework`、R 的构建平台以及 R 的 C++ 设置（`Makeconf` 文件中的编译器条目，以及站点和用户的 `Makevars` 文件）计算得到。例如更新 TMB 之后，下一次拟合会重新编译一次。多台计算机或多个 R 构建共用一个文件夹时，各自在其中保留一份编译好的模型。socket 进程加载会话编译好的模型。

| 想做什么 | 代码 |
|---|---|
| 把模型保存在另一个文件夹 | 在第一次拟合之前设置 `options(ALSCL.tmb.cache = "D:/alscl-models")`，例如写在 `.Rprofile` 中 |
| 只保留到会话结束 | `options(ALSCL.tmb.cache = tempdir())` |
| 删除全部编译好的模型 | `unlink(tools::R_user_dir("ALSCL", "cache"), recursive = TRUE)` |

ALSCL 向自己的文件夹添加模型时，会删除其中 90 天没有用过的模型；在你指定的文件夹中，没有用过的模型会一直保留。在这两种文件夹中，如果保留的模型无法加载，ALSCL 会重新编译；编译中断留下的文件在一天后删除。自己的文件夹无法写入时，ALSCL 只为本会话编译模型；`silent = FALSE` 的拟合会打印原因。[CRAN 软件包政策](https://cran.r-project.org/web/packages/policies.html)的 “Source packages” 一节允许软件包保留缓存文件，条件是文件不大，并由软件包负责管理，包括删除过时的文件。R 帮助页 [`R_user_dir()`](https://stat.ethz.ch/R-manual/R-devel/library/tools/html/userdir.html) 说明这个文件夹在各系统中的位置，以及怎样用环境变量 `R_USER_CACHE_DIR` 改变位置。

编译需要 C++ 编译器：

| 系统 | 编译器 |
|---|---|
| Windows | 与 R 版本对应的 Rtools |
| macOS | Xcode Command Line Tools（`xcode-select --install`） |
| Linux | C++ 编译器和 `make`，例如 `build-essential` |

[安装 ALSCL 并完成第一次拟合](getting-started.html#compiler)说明安装方法；编译错误中会出现 `TMB::compile`、`make` 或编译器的名字。

<h2 id="troubleshoot">5. 故障排除</h2>

错误信息按软件包打印的原文引用。

| 现象 | 常见原因 | 处理方法 |
|---|---|---|
| `YTF$data.CatL` 是 `NULL` | `YTF` 存放参数，不是数据表 | 使用 `YTF_example` |
| 年份标签读成 `X2000`，或 `must match data.CatL length labels and time columns` | `read.csv()` 给列名加上 `X`，各表不一致 | 用 `check.names = FALSE` 读取全部表 |
| `Length intervals must have positive widths and be contiguous` | 体长组标签重叠或有空隙 | 改正标签，或提供 `len_mid` 和 `len_border` |
| `The time labels in the header row of data.CatL must be increasing numbers`（`read_survey_csv()`、`read_survey_excel()`、`prepare_alscl_data()`、`check_alscl_data()`、`inspect_parameters()`、`run_acl()`、`run_alscl()`、`retro_model()`、`hindcast_model()`、`fit_scenarios()`、`plot_compare_residuals()`、`plot_compare_CatL()` 和 `plot_compare_metrics()` 都给出这条信息） | 某个时间标签不是数字（例如 `2000Q1`），标签不递增，或表没有列名；信息的末尾指出是哪一种。`data.wgt` 或 `data.mat` 是没有列名的数据框时，`prepare_alscl_data()` 在信息中改为指出该表 | 把标签写成递增的数字，例如季度数据写作 2000、2000.25、2000.5 和 2000.75 |
| `Time column spacing must equal growth_step` | 缺少时间步，`growth_step` 不对，或月度标签不到三位小数 | 缺失的时间步保留为 NA 列，设置 `growth_step`，月度标签写到三位或更多小数，例如 2000.083 |
| 调查表中有零 | 零按缺失处理（`zero_action = "missing"`） | 拟合前判断零是否真实 |
| 体重表或成熟比例表有空白单元格 | 两张表必须完整 | 补全并记录来源 |
| 收敛码不是 0、梯度大或 Hessian 不正定 | 优化器提前停止，或某个参数得不到信息 | 见[理解第一次拟合](first-model.html#checks) |
| `numerical_ok` 为 `FALSE`，`issues` 指出某个参数实际上已到极限 | 方差被估计为零，相关系数落在取值范围的端点，或 ALSCL 的 `t0` 等于 `t0_lower` | 按 `diagnostics$advice` 处理；见[判断拟合是否可用](diagnostics.html#limits) |
| `survey_q replaces the logistic survey catchability curve, so it cannot be combined with sel_L50 or sel_L95` | 输入列表或保存的拟合中存有 `sel_L50` 和 `sel_L95` | 在调用中加上 `sel_L50 = NULL, sel_L95 = NULL` |
| `run_acl()` 提示 `M is a numeric vector, which is read as the natural mortality rate by length` | 向量被当作按体长的 M，只有 ALSCL 接受 | 按年龄的 M 请给出只有一列的矩阵：`matrix(M_at_age, ncol = 1)` |
| `project_model()` 提示 `The fitted natural mortality rate varies over time, and no value is carried forward` | 拟合所用的 M 按年龄组给出，且随时间步变化 | 给出未来各时间步的 `M` |
| 季度 F 看起来偏小 | F 在所有输出中都按时间步计 | 按时间步报告 F |
| 对 ACL 拟合调用 `plot_fishing_mortality(a, type = "length")` 给出警告 | ACL 没有按体长的 F；`"length"` 等同 `"age"` | 用 `type = "age"`，或拟合 ALSCL |
| `plot_VB()` 只画出一条线，没有区间 | 生长参数被固定 | 属于预期；用 `map` 释放 |
| 第一次拟合报错，信息中出现 `TMB::compile`、`make`、`g++` 或 `clang`，但没有下一行的提示信息 | 没有编译器，或 Rtools 对应另一个 R 版本 | 安装编译器（第 4 步），重启 R |
| `TMB::compile() stopped: Compilation failed`，信息中有 `could not compile the model templates with RcppEigen`，并给出已安装的 TMB 和 RcppEigen 版本 | 使用 RcppEigen 0.5.0 或更高版本时，TMB 必须是 1.9.25 或更高版本；已安装的 TMB 低于 1.9.25 | 把 TMB 更新到 1.9.25 或更高版本；无法更新时（在 Windows 上使用 R 4.1 至 4.2.2），按[安装软件包](getting-started.html#install)的说明安装 RcppEigen 0.3.4.0.2。然后重启 R，再运行一次拟合。如果仍然编译失败，按上一行处理 |
| `Could not keep the compiled model in ...`，后面给出路径和原因 | 用 `options(ALSCL.tmb.cache = )` 指定的文件夹无法写入 | 换一个文件夹，或设 `options(ALSCL.tmb.cache = NULL)` 恢复默认 |
| `Install RcppEigen to compile model templates` 或 `Model sources are missing` | 缺少 RcppEigen，或安装损坏 | 安装 RcppEigen 或重新安装 ALSCL |
| `The optimization failed from every set of starting values`，信息中有 `NA/NaN`，且之前有警告说 TMB 构建时用的是另一个 Matrix ABI 版本 | TMB 的二进制包与已安装的 Matrix 不匹配 | 运行 `install.packages(c("Matrix", "TMB"))` 并重启 R；如果 TMB 仍给出警告，运行 `install.packages("TMB", type = "source")`。若是这个原因，报错信息会给出两个 ABI 版本 |
| 安装或 `library(ALSCL)` 提示需要 TMB 1.9.17 或更高版本 | CRAN 为 R 4.2 及更早版本保留的 TMB 二进制包低于 1.9.17 | 按[安装软件包](getting-started.html#install)中对应你的 R 版本的说明从源码安装 TMB，再重新安装 ALSCL |
| `Could not initialize ... socket workers` | 工作进程已启动，但未能加载相同的软件包、模型或依赖包 | 先核对括号中的具体原因。单核重试时按提示设 `ncores = 1`，单次拟合保留提示中的 `nstarts`。 |
| `creation of server socket failed` 或 `port ... cannot be opened` | R 无法为工作进程打开本地端口 | 保留初值的组数，改为顺序运行，例如 `run_acl(x, nstarts = 4, ncores = 1)`。批量拟合也设 `ncores = 1`。 |
| `Socket worker loaded a different ALSCL installation` | 进程先找到了另一个库中的副本 | 只保留一个安装，或用 `ncores = 1` |
| Windows 或 RStudio 中 socket 进程失败，或 `Parallel standard errors failed` | 新的 R 进程无法启动 | 用 `ncores = 1` 或 `alscl_speed(sd_cores = 1)` |
| 回溯性分析后 `rho_text$Rho` 是 `NA` | 某次拟合未通过收敛诊断（`diagnostics$numerical_ok` 为 `FALSE`） | 查看 `fit_diagnostics` 和 `rho_by_peel`，修正该拟合 |
| `The current implementation differs from the saved assessment` | 保存之后模型源文件或 R 源文件、源码的 Git 修订号，或 ALSCL、TMB、Matrix、RcppEigen 的版本变了；警告信息列出变化的项 | 预期末位有差异，或安装记录的版本 |
| `A complete fit recipe is required` | 缺少重新拟合所需的输入和设置 | 重新拟合，或带 `x = x` 保存 |
| `fit is the result of a retrospective analysis (...), not one fit` | 需要单个拟合结果的函数（例如 `save_assessment()`）收到了 `retro_model()` 的结果；其他结果（例如 `hindcast_model()` 的结果）在信息中也以同样方式写明 | 传入单个拟合结果；这类结果用 `saveRDS()` 保存，用 `readRDS()` 读取 |

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 检验估计值对固定值的敏感性 | [判断拟合是否可用](diagnostics.html#sensitivity) |
| 选择速度设置并检查本会话的实际情况 | [速度设置](speed.html) |
| 运行回溯性分析并解读 Mohn's rho | [运行回溯性分析](retrospectives.html) |
| 从拟合模型模拟调查数据，或检验对留出时间步的预测 | [模型能重现观测并预测留出时间步吗？](case-model-validation.html) |
| 比较情景、做剖面似然和投影 | [评估工作流](assessment-workflows.html) |
