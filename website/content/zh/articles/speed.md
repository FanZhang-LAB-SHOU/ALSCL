# 速度设置

先用同一份模拟调查数据比较两种似然算法，再查看 R 如何计算标准误。示例会拟合两次。R 和编译器的要求见[安装说明](getting-started.html)。

默认设置适合大多数分析。下表用四组模拟案例和北海牙鳕的调查丰度指数比较各项设置与默认设置，2026 年 12 月用 ALSCL 2.6.1 在 Apple M2 Pro 上测得。表中的倍数都是[加速比](glossary.html#terms-computation)，即较长的耗时除以较短的耗时。以秒为单位的耗时见[实测拟合耗时](#measured)，其他处理器上的耗时见[其他计算机上的拟合耗时](#other-computers)，各项方法的来源见[各项方法的出处](#sources)。提速幅度取决于数据、模型和计算机，请同时用自己的数据计时。

| 设置 | 默认值 | 结果 | 速度 | 何时修改 |
|---|---|---|---|---|
| `run_alscl()` 的 `algorithm` | `"auto"`：条件满足时采用较快的 `"length"` 算法 | 与 `"original"` 只差舍入误差 | ALSCL 拟合比 `"original"` 快：模拟案例 2.1-2.6 倍，牙鳕 1.9 倍 | 需要比较两种算法时设为 `"original"` |
| `framework`：`run_acl()` 和 `run_alscl()` 的参数用于单次拟合，`alscl_speed()` 的参数用于整个会话 | `"auto"`：ALSCL 用 TMBad，ACL 用 CppAD | 两个库之间只有末几位不同（第 3 步） | ALSCL 拟合比 `"CppAD"` 快：模拟案例 2.3-3.1 倍，牙鳕 1.9 倍；在部分 AMD 处理器上提速很小，或反而更慢（第 3 步）。ACL 拟合用 `"TMBad"` 比默认快 1.4-1.6 倍 | 需要重复用 CppAD 得到的结果时，或在你的计算机上 CppAD 更快时，设为 `"CppAD"`。在 Mac 上拟合 ACL 时可以试用 `"TMBad"`（第 3 步） |
| `sd_cores` | `"auto"`：最多 4 核 | 与顺序计算逐位相同 | 在 macOS 终端中，拟合比单核快 1.2-1.3 倍；采用 RStudio 和 Windows 所用的方式时，最多快 1.1 倍 | 在自己的并行循环中设为 `1`；需要固定核数时设为一个数 |
| 选项 `ALSCL.hessian_memory` | 每次用 TMBad 的拟合 8 GB | 只差舍入误差 | 预计超出上限的拟合改用压缩形式，耗时是原来的 2-3 倍 | 同时运行几个拟合或计算机内存较少时调低；内存充足时可以调高（见[用 TMBad 拟合所需的内存](#memory)） |
| 选项 `ALSCL.tmb.cache` | R 为软件包缓存文件提供的文件夹 | 使用同一个编译好的模型 | 以后的会话不再重新编译；编译 ACL 需 13 秒，ALSCL 需 24 秒 | 想改用自己的文件夹时设为它的路径；设为 `tempdir()` 则不保留（见[编译好的模型](reproducibility.html#compile)） |

<h2 id="algorithm">比较两种 ALSCL 算法</h2>

查看 `fit$algorithm` 可以确认最终使用的算法。默认采用 `algorithm = "auto"`。同一体长组和时间步内各年龄的自然死亡系数 M 相同，且未指定 `survey_q_age` 时，ALSCL 使用 `"length"`，在计算调查丰度指数的似然时先按体长汇总各年龄的尾数，再计算生长转移。两种算法均保留完整的年龄和体长结构，用于计算估计值和标准误。求和顺序不同可能带来舍入差异。加速拟合出错或未通过收敛诊断（梯度、Hessian 与协方差矩阵、边界以及达到极限的参数）时，ALSCL 用相同的初值和原算法重新拟合一次，原因记录在 `fit$algorithm_fallback` 中。若只是参数落在优化边界或取值范围的端点，或相关系数的区间跨越两端，且目标函数没有返回 NaN，则不重新拟合，因为两种算法的似然相同，会停在同一端点。使用区间前请检查 `fit$diagnostics$numerical_ok`。如需直接使用原算法，可运行 `run_alscl(x, algorithm = "original")`。

```r
library(ALSCL)
x <- YTF_example
auto_time <- system.time(fit <- run_alscl(x, algorithm = "auto", silent = TRUE))
original_time <- system.time(original <- run_alscl(x, algorithm = "original", silent = TRUE))
data.frame(requested = c("auto", "original"),
           used = c(fit$algorithm, original$algorithm),
           seconds = c(auto_time[["elapsed"]], original_time[["elapsed"]]),
           passed = c(fit$diagnostics$numerical_ok, original$diagnostics$numerical_ok))
fit$algorithm_fallback
```

两次拟合均通过检查且 `used` 显示不同算法时，才适合比较耗时。首次运行可能包含编译时间。编译完成后，保持相同的速度设置再运行一次。

上述似然计算不依赖核数或自动微分库。以下设置也适用于按年龄估计 F 的 `run_acl()`。

### 两种算法的结果为什么一致？

ALSCL 按体长组 $`l`$、年龄组 $`i`$ 和时间步 $`t`$ 计算尾数 $`N_{l,i,t}`$（[模型方程](model-theory.html#growth)）。调查数据的似然只用到各年龄组的合计 $`N_{l,t}`$。如果同一体长组内各年龄组的总死亡系数 $`Z_{l,t}`$ 相同，就可以先把各年龄组（包括附加年龄组）的方程相加，再计算生长：

```math
N_{l,t}=\sum_i N_{l,i,t},\qquad
N_{j,t+1}=r_{j,t+1}+\sum_l G_{j,l}N_{l,t}\exp(-Z_{l,t}),
```

其中 $`r_{j,t+1}`$ 是体长组 $`j`$ 的补充尾数，$`G_{j,l}`$ 是从体长组 $`l`$ 生长到体长组 $`j`$ 的概率。这样，计算似然时每个时间步只做一次生长转移，不必对第一个年龄组之后的每个年龄组各做一次。如果 M 随年龄变化，合计的尾数就没有统一的存活率。如果调查可捕系数随年龄变化，丰度指数的期望值就需要各年龄组的尾数。因此 ALSCL 先检查 M 和 `survey_q_age`，再决定能否使用这一合计。

按年龄和体长的方程来自 [Zhang 和 Cadigan（2022）](https://doi.org/10.1111/faf.12673)。相加后的方程与 [Cronin-Fine 和 Punt（2021）](https://doi.org/10.1016/j.fishres.2021.105927)的式 1 形式相同，后者是只按体长组、不分年龄的模型。用这一合计来缩短拟合时间是我们自己的推导，没有查到介绍这种做法的文献。[软件包的测试](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/tests/testthat/test-alscl-algorithm.R)用没有舍入误差的整数运算核对这一合计，并在随机的参数值处比较两种算法的似然、梯度和 Hessian。[另一项测试](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/tests/testthat/test-paper-equations.R)用 R 按论文的方程逐个年龄组计算似然，两种算法的结果与之只差舍入误差。

### 剖面似然（profile likelihood）区间的搜索能否更快？

使用 `extract_parameters(fit, mean_log_R_ci = "profile")` 时，ALSCL 默认在每个搜索点都计算完整标准误。设置 `options(ALSCL.profile_method = "auto")` 可试用另一种搜索方法，把其中一部分计算推后。它先在各搜索点计算似然和固定效应协方差，再对两侧端点或搜索界限以及收敛诊断提示异常的点计算完整标准误。中心点取自原拟合（即 `fit`）的估计值。若 ALSCL 采用按体长求和的算法，两侧首个达到或超过临界值的网格点也会完整复查。

如果原拟合已退回原算法、仅计算了 Hessian 矩阵，或模型输出值的平方会溢出，`"auto"` 也会全程计算完整标准误。如果带符号平方根、参数边界或收敛诊断结论改变，程序会重新搜索，并对所有点计算完整标准误。

在返回表 `p` 上查看 `attr(p, "profile_info")`。其中记录实际采用的方法、计算完整标准误的重拟合点（`full_values`）以及重新搜索的原因（`fallback`，如有）。设置 `options(ALSCL.profile_method = "full")` 可恢复默认方法。此选项不改变 `profile_model()`、似然比临界值或原拟合。

在 19 组模拟调查数据上做了 27 次配对比较，第二轮交换两种方法的运行顺序。每轮共涉及 571 个剖面点。计算结果、端点判定和警告完全一致。下表为两轮的合计耗时，计时期间同一台 Mac 还在运行其他任务。

| 端点检查 | 比较次数 | `"full"`（默认） | `"auto"` |
|---|---:|---:|---:|
| 两端均通过 | 19 | 508.6 秒 | 438.7 秒 |
| 至少一端未确认 | 8 | 277.6 秒 | 410.0 秒 |
| 合计 | 27 | 786.2 秒 | 848.7 秒 |

27 次比较中有 16 次 `"auto"` 较快。由于困难案例需要复查更多点，整批的总耗时反而较长。若很多点都有诊断提示，请保留默认设置。这批数据包含特意选出的困难案例，不能据此推算实际评估中端点未通过检查的比例。

### 剖面似然区间用几个核？

建议先一次拟合一个点。在[同时估计补充量相关系数的例子](diagnostics.html#recruitment-ar1)中，给 `extract_parameters()` 加上 `ncores = 2`，就能并行运行相互独立的重新拟合。同一区间的并行批次共用工作进程。只有一个点时在主进程计算。`sd_cores` 控制单次拟合内标准误计算的核数，两项设置相互独立。

2.5.6 的计时在每个点都计算完整标准误。两组 8 年模拟调查分别用 CppAD 和 TMBad 计算。共用两个工作进程时，每个区间耗时 7.85 至 15.15 秒。每批重新启动两个进程时，耗时 18.03 至 28.05 秒。同一框架下，剖面点和端点与单核结果逐位相同。各设置只在一台同时运行其他任务的 Mac 上计时一次。建议先用 `system.time()` 在自己的数据上计时，再决定核数。

<h2 id="check">1. 确认本会话的实际情况</h2>

```r
alscl_speed_info()
fit$sd_info
```

如果可选的分块 delta 法计算失败，ALSCL 会发出警告并改用 `TMB::sdreport()` 重新计算标准误。请查看 `fit$sd_info` 中的实际计算方法和原因。

`alscl_speed_info()` 打印各项设置在本机上的实际含义：计算标准误可用的核数上限和计算方式、`nlminb()` 优化结束后再做的牛顿（Newton）迭代所用 Hessian 的计算方式（`Hessian, additional Newton steps` 一行）、原因、两个模型各用哪个自动微分库、用 TMBad 拟合时的[内存上限](#memory)、与 `TMB::sdreport()` 的比较结果（见下文）、存放编译好的模型的文件夹、不同软件包版本之间估计值可能不同的说明，以及 TMB 版本。`silent = FALSE` 时拟合会打印一行关于标准误的信息，`fit$sd_info` 保存同样的内容：`method`（`"forked processes"`、`"socket workers (delta method)"` 或 `"sequential"`）、`cores`、`seconds`，以及说明为何顺序计算的 `note`。下面是 macOS 终端使用单线程 BLAS 时的一种输出。

```r
#> Standard errors: forked processes on 4 cores, 2.2 s.
alscl_speed_info()
#> ALSCL speed settings
#>   sd_cores setting:                  auto
#>   cores for standard errors:         4
#>   standard errors computed by:       forked processes on 4 cores: Hessian and delta method
#>   Hessian, additional Newton steps:  up to 4 forked processes, limited by the number of free fixed effects
#>   reason:                            forked processes are safe here (macOS or Linux outside a GUI front-end)
#>   comparison with TMB::sdreport():   identical for ALSCL (forked processes)
#>   framework:                         auto: CppAD for ACL, TMBad for ALSCL
#>   memory limit for the Hessian:      8 GB for each fit with TMBad
#>   folder for compiled models:        ~/Library/Caches/org.R-project.R/R/ALSCL
#>   cross-version numerical identity:  not guaranteed across package versions (the additional Newton steps can change estimates at numerical precision)
#>   TMB version:                       1.9.25
```

主要优化过程由 `nlminb()` 在固定效应上搜索，每次计算都对随机效应做一次内层牛顿优化（拉普拉斯近似），在当前实现中使用一个核。下述速度设置用于并行计算后续的标准误；选择进程复制（fork）时，也用于 `nlminb()` 优化结束后可选的牛顿迭代（`polish = TRUE`）所需的 Hessian 计算。从不同初值出发的优化也可通过 `ncores` 并行运行。标准误随后由 `TMB::sdreport()` 计算：固定效应的 Hessian（每个固定效应两次梯度计算）和每个 ADREPORT 量的 delta 方法标准误（各年份、年龄与体长的补充量、丰度、生物量、产卵生物量、渔获量与捕捞死亡系数；20 年 ALSCL 示例共 3,866 个量）。Hessian 各列和不同 ADREPORT 量的 delta 方法计算可分为独立任务。在相同拟合参数处，已测试的并行计算与顺序计算结果一致。采用默认设置且没有其他拟合同时运行时，ALSCL 拟合 `YTF_example` 的 20 年数据约用 10 秒：`nlminb()` 7.3 秒，优化结束后的牛顿迭代 1.0 秒，标准误 1.7 秒。

在可以安全复制进程的环境（macOS 或 Linux 终端中的 R 或 `Rscript`，以及计算集群），ALSCL 用 `parallel::mclapply()` 把 R 会话复制成几个子进程（fork）。每个子进程已经包含拟合好的模型，因此 Hessian 的各列和 delta 方法几乎零开销地分配出去。在[计时比较](#measured)中，20 年 ALSCL 示例的标准误在 4 个核上用 1.9 秒，单核需 4.5 秒。Windows 没有进程复制；R 的文档（`?parallel::mclapply`）也不建议在图形界面（R.app、RGui、RStudio、Positron）中或搭配多线程库（如 Apple 的 Accelerate BLAS）时复制进程。在这些会话中 ALSCL 改用 socket 进程，即新启动的 R 进程，它们通过套接字（socket）接收数据并重建模型。新进程在第一次计算梯度之前必须重建 TMB 求导用的计算记录（tape），20 年 ALSCL 示例中这一步需要约 2 秒。因此使用 socket 进程时，Hessian 在主会话中计算；delta 方法分给 socket 进程，它们只需要计算目标函数梯度的那份记录（约 0.1 秒建好），并从主会话接收随机效应 Hessian；ALSCL 先在主会话中计算几个 ADREPORT 量以测出每个量的耗时，只有当剩余的量预计超过约 3 秒时才启动进程。因此小模型（如大多数 ACL 拟合）在主会话中计算标准误。在这项比较中，使用 4 个 socket 进程时，20 年 ALSCL 示例的标准误用 4.0 秒，单核需 4.5 秒；整个拟合用 13.6 秒，单核需 14.1 秒，因为主要优化过程和 Hessian 仍在一个核上计算。这个示例接近 3 秒的界限：没有其他拟合同时运行时，ALSCL 在主会话中计算它的标准误。

| 情况 | 处理方式 |
|---|---|
| `sd_cores = 1`，或只有 1 个核可用 | 顺序计算的 `TMB::sdreport()` |
| `retro_model()` 或 `sim_acl()` 中在并行进程里运行的拟合 | 每个拟合用 1 核，进程数保持有限 |
| 用小模型与 `TMB::sdreport()` 比较时，结果不同或比较失败 | 顺序计算的 `TMB::sdreport()`；`fit$sd_info$note` 会注明 |
| 启动 socket 进程省不下时间（计算量小） | 在主会话中计算 |
| 并行计算失败（例如进程启动失败） | 给出警告，然后顺序计算 `TMB::sdreport()`；结果不受影响 |

<h3 id="section-6">ALSCL 怎样核对并行计算</h3>

并行计算沿用 `TMB::sdreport()` 的步骤，并调用 TMB 的内部函数，而新版本的 TMB 可能改动这些函数。因此 ALSCL 会在你的电脑上核对：每个会话第一次并行计算之前，用两种方式计算一个小模型的标准误，每个模型和每种计算方式各比较一次，只有结果逐位相同才并行计算。如果结果不同或比较失败，该模型的标准误在本会话余下的时间里都改为顺序计算。采用进程复制时比较约需 0.1 秒，采用 socket 进程时约需 0.6 秒。因此，TMB 出新版本时，只要结果不变，就仍会并行计算。

此外，每周一会自动运行一次[每周检查](https://github.com/FanZhang-LAB-SHOU/ALSCL/actions/workflows/weekly-check.yaml)，在 Linux 和 Windows 上用最新版本的 TMB 拟合两个模型，并比较结果和耗时。如果 TMB 的改动使拟合变慢，也能及时发现。

默认并行计算对每项任务复现顺序计算的算术过程。Hessian 各列采用 `stats::optimHess()` 的参数扰动方式，每次梯度计算从同一点开始随机效应的内层优化。软件包的测试用 `identical()` 将结果与 `TMB::sdreport()` 比较，覆盖 CppAD 和 TMBad 下的 ACL 与 ALSCL；进程复制在 macOS 和 Linux 上测试，socket 进程还在 Windows 上测试。这些测试和每个会话中的比较，检查的都是相同拟合参数和自动微分库下的标准误计算方法。报告结果时，请同时记录 `alscl_speed_info()` 和 `sessionInfo()`。

如果用默认步长 0.001 计算 Hessian 会使估计的 `t0` 达到或超过补充年龄，ALSCL 会缩小该参数的步长。优化结束后的牛顿迭代和标准误计算采用同一规则，ACL 在 `t0` 尺度上调整，ALSCL 在 `log_t0` 尺度上调整。ALSCL 会再将步长减半，复核曲率。若曲率不稳定，就不采用该 Hessian。可在 `fit$sd_info$t0_step` 查看缩小后的步长。接近这一界限时，仅凭 Hessian 正定无法判断 `t0` 的 Wald 置信区间是否可靠。

优化结束后的牛顿迭代需要计算 Hessian 时，在选择进程复制的会话中，共用 `sd_cores` 核数上限，并以自由固定效应数量为限。只有一个自由固定效应或使用 socket 的会话仍顺序计算；进程复制失败时会警告并改为顺序计算。`fit$refinement$hessian_calculations` 记录每个已计算 Hessian 的方法、核数和回退说明。空表表示没有返回 Hessian；请结合 `fit$refinement$status` 区分跳过这些牛顿迭代与求值失败。

<h2 id="cores">2. 选择核数</h2>

```r
alscl_speed(sd_cores = 2)        # 为标准误指定固定的核数
alscl_speed_info()
alscl_speed(sd_cores = "auto")   # 恢复默认
```

- `"auto"`（默认）最多使用 4 个核，并为电脑的其他工作保留 1 个。在 macOS 和 Windows 上按物理核计数，并且不超过 Slurm（`SLURM_CPUS_PER_TASK`）或 `options(mc.cores = )` 分配给作业的核数。测试中超过 4 个核提升很小，因为优化本身只在一个核上运行。
- 指定一个数即使用这么多核。在计算集群上，请使用作业实际分配到的核数；`parallel::detectCores()` 可能报告整个节点的核数。
- 内存：复制出的子进程与 R 会话共享内存，直到内容被修改。每个 socket 进程都保存一份模型和数据；模型很大时，减少进程数可以节省内存。整个拟合需要多少内存、怎样限制，见[用 TMBad 拟合所需的内存](#memory)。
- 初值：`run_acl()` 与 `run_alscl()` 中的 `ncores` 决定同时运行多少次优化（每组初值一次）；标准误在之后用 `sd_cores` 计算一次。
- 自己的并行循环：如果你自己并行运行许多拟合（例如用 `parallel::mclapply()`、`foreach` 或 `future`），请在工作进程中设置 `alscl_speed(sd_cores = 1)`，让每个拟合只用 1 个核。`ncores` 大于 1 时，`retro_model()`、`sim_acl()` 和 `fit_scenarios()` 会自动为其工作进程这样设置。`ncores = 1` 时它们在主会话中依次拟合，使用会话的 `sd_cores`；结果完全相同。
- RStudio 和 Windows：在[计时比较](#measured)中，多个核最多让拟合快 1.1 倍，因为只有 delta 方法分给多个进程。
- macOS 或 Linux 上的 RStudio：`options(ALSCL.sd_backend = "fork")` 改用进程复制，获得完整的加速。这是 R 文档不建议的做法，只有在你的会话运行拟合没有问题时才使用。

`alscl_speed_info()` 可确认选择。多核时内存不足就减少核数，例如 `alscl_speed(sd_cores = 2)`。

<h3 id="blas-threads">BLAS 库的线程</h3>

R 调用 BLAS 库做矩阵运算（[R 安装手册](https://cran.r-project.org/doc/manuals/r-release/R-admin.html#Linear-algebra)），`extSoftVersion()["BLAS"]` 显示所用的是哪一个库。在 Linux 上通常是 OpenBLAS，它在每个 R 进程中都为每个核启动一个线程。一次拟合所用的矩阵很小，这些线程几乎省不下时间；同时运行多个 R 进程时，所有线程还会争用同一批核。[OpenBLAS 文档](https://www.openmathlib.org/OpenBLAS/docs/faq/#multi-threaded)建议，本身已经并行的程序应让 OpenBLAS 只用一个线程。因此，在拟合期间和 ALSCL 启动的 R 进程中，ALSCL 把 OpenBLAS 限制为一个线程，拟合结束后恢复原来的线程数。在一台装有 Ubuntu、有 4 个逻辑核的计算机（AMD EPYC 9V74）上拟合 `YTF_example` 的秒数：

| 拟合 | 一个线程（ALSCL 的做法） | 四个线程 |
|---|---:|---:|
| 一次 ACL 拟合 | 5.1 | 6.8 |
| 依次做四次 ACL 拟合 | 22.5 | 28.0 |
| 用 `ncores = 2` 做四次 ACL 拟合 | 13.2 | 137.7 |
| 一次 ALSCL 拟合 | 16.8 | 22.3 |
| 依次做两次 ALSCL 拟合 | 40.1 | 42.4 |
| 用 `ncores = 2` 做两次 ALSCL 拟合 | 22.5 | 105.5 |

用一个线程和用多个线程的结果只差舍入误差（见[记录表](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/threads_260.csv)）。如果想让 OpenBLAS 在拟合期间使用多个线程，请在启动 R 之前把环境变量 `OPENBLAS_NUM_THREADS` 设为所需的线程数。

ALSCL 不改变其他 BLAS 库的线程数。例如使用 Intel MKL 并同时运行多个拟合时，请在启动 R 之前设置 `MKL_NUM_THREADS=1`。如果复制出的子进程调用一个使用多个 OpenMP 线程的库，它可能一直等待下去，所以使用这类库时 ALSCL 改用 socket 进程。

<h2 id="tmbad">3. 选择自动微分库</h2>

`run_acl()` 和 `run_alscl()` 的参数 `framework` 为单次拟合选择库。它不改变会话的设置，所以下一次拟合仍用默认的库。

```r
acl_tmbad <- run_acl(x, framework = "TMBad")  # ACL 默认用 CppAD
fit_cppad <- run_alscl(x, framework = "CppAD", silent = TRUE)
fit_tmbad <- run_alscl(x, silent = TRUE)      # ALSCL 默认用 TMBad
c(acl_tmbad$framework, fit_cppad$framework, fit_tmbad$framework)
# 两次 ALSCL 拟合的最大相对差：先是估计值，再是标准误
max(abs(fit_tmbad$opt$par - fit_cppad$opt$par) / abs(fit_cppad$opt$par))
max(abs(fit_tmbad$est_std[, 2] - fit_cppad$est_std[, 2]) / fit_cppad$est_std[, 2],
    na.rm = TRUE)
```

第一次用某个库拟合时，要先用它编译模型；以后的拟合和会话直接使用编译好的模型。`retro_model()`、`hindcast_model()`、`fit_scenarios()` 和 `sim_model()` 也接受这个参数，其中的全部拟合都用所选的库。想把选择和数据保存在一起，可以写入输入列表，例如 `x$fit_config$acl$framework <- "TMBad"`；调用中给出的参数优先。

TMB 可以用两种自动微分库之一编译模型：默认的 CppAD，或 TMBad（见 [TMB 手册](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#compile)中 “Selecting the AD framework” 一节）。ALSCL 默认用 TMBad 编译 ALSCL 模型，用 CppAD 编译 ACL 模型。评估软件包 [WHAM](https://timjmiller.github.io/wham/news/index.html)（2.1.0 版）和 [FIMS](https://noaa-fims.github.io/FIMS/news/index.html)（0.5.0 版）也已从 CppAD 改用 TMBad。TMB 低于 1.9.18 时，ALSCL 的两个模型都用 CppAD，因为 [TMB 的更新记录](https://cran.r-project.org/web/packages/TMB/NEWS)说明，1.9.18 版才解决 `sdreport()` 非常慢的问题。

哪种库更快，取决于模型、数据和处理器。在 Apple M2 Pro 上，按[下面的表](#measured)，TMBad 使 ALSCL 拟合快 1.9-3.1 倍；自然死亡系数或调查可捕系数随年龄变化时，快 2.4-2.9 倍；44 年的北海牙鳕序列快 1.5 倍。在[其他计算机](#other-computers)上（用 2.6.0 计时），`YTF_example` 的拟合用 TMBad 快 1.1-2.5 倍。牙鳕拟合在多数计算机上快 1.4-1.9 倍，但在装有 Windows 或 Rocky Linux 9 的 AMD EPYC 7763 和装有 Windows 的 EPYC 9V74 上，用 TMBad 的耗时是用 CppAD 的 1.2-1.4 倍。

在 M2 Pro 上，ACL 拟合用 TMBad 快 1.4-1.6 倍。用 2.6.0 计时时，在 Apple M1 上也更快，但在[其他计算机](#other-computers)的表中，Ubuntu 和 Windows 的 9 行里有 8 行反而更慢，所以 ACL 仍以 CppAD 为默认库。

如果你在 Mac 上使用 ACL，或者你的计算机使用 AMD 处理器，请用自己的数据比较两种库。两个模型都用两种库编译过之后，下面的代码给出各次拟合的秒数：

```r
seconds <- function(fit_model, framework)
  system.time(fit_model(x, framework = framework, silent = TRUE))[["elapsed"]]
data.frame(framework = c("CppAD", "TMBad"),
           ACL = c(seconds(run_acl, "CppAD"), seconds(run_acl, "TMBad")),
           ALSCL = c(seconds(run_alscl, "CppAD"), seconds(run_alscl, "TMBad")))
```

想让一个会话的全部拟合都用同一种库，请在会话开始时运行 `alscl_speed(framework = "CppAD")` 或 `alscl_speed(framework = "TMBad")`；`alscl_speed(framework = "auto")` 恢复默认。想让每个会话都这样，可以在 [`.Rprofile`](https://stat.ethz.ch/R-manual/R-devel/library/base/html/Startup.html) 中加入一行，例如 `options(ALSCL.framework = "CppAD")`。调用中给出的参数优先于这些设置。

在同一台 Mac 上，TMBad 缩短了优化过程中反复进行的两种计算。在 `YTF_example` 的 ALSCL 拟合中，计算一次边缘似然值，TMBad 用 0.120 秒，CppAD 用 0.324 秒；计算一次梯度，TMBad 用 0.072 秒，CppAD 用 0.183 秒。每计算一次似然值，内层优化大约要做 6 步，每一步都要计算并分解随机效应的 Hessian。

TMBad 以不同的顺序计算同样的导数，结果的最后几位不同。我们用两种库对 62 组数据和模型设置分别做了 ALSCL 拟合，其中包括模拟的调查数据、缩短的时间序列和北海牙鳕调查的四个时段。在通过收敛诊断的 53 组中，估计值的相对差最大 6.2 × 10⁻⁹，标准误最大 1.2 × 10⁻⁸。另外 9 组用两种库都没有通过诊断，其中 8 组是因为补充量的自相关系数无法估计（落在取值边界，或区间跨越两端）。这些拟合的差异可能更大。各组的差异见[记录表](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/frameworks_261.csv)，运行 `scripts/benchmark_frameworks.R` 可以重复这项比较。`nlminb()` 优化结束后再做的牛顿迭代使两种库到达同一个最优点。拟合 `YTF_example` 时，不做这些迭代（`polish = FALSE`），估计值的相对差最大 1.1 × 10⁻⁸；做了之后最大 1.6 × 10⁻¹⁴。

需要与用 CppAD 得到的结果完全一致时，例如用 ALSCL 2.5.10 或更早版本完成的评估，请用 CppAD，并注明所用的库；`fit$framework` 给出它的名称。保存的拟合会沿用原来的库：`refit_model()`、`profile_model()` 和 `self_test()` 都使用原拟合的库，`refit_model(fit, framework = "CppAD")` 可以改换。想查看自己的数据上两者的差异，把 `x` 换成你的输入列表，运行本步的第一段代码即可。

<h3 id="memory">用 TMBad 拟合所需的内存</h3>

内层优化的每一步都需要随机效应的 Hessian，所以 TMB 把它的计算过程记录一次。使用 TMBad 时，这份记录占一次拟合所需内存的大部分。它大约随年数的平方增长，因为时间序列越长，随机效应越多，每个随机效应的计算也越长。体长组越多，这份记录也越大；M 或调查可捕系数随年龄变化时要用 `"original"` 算法，记录同样更大。

TMB 可以用压缩形式保存这份记录（见 [TMB 的更新记录](https://cran.r-project.org/web/packages/TMB/NEWS)，1.9.18 版）。这时一次拟合所需内存不到 1 GB，但耗时是原来的 2-3 倍。下表是在 Apple M2 Pro 上单次拟合的秒数和最大内存（GB）：

| ALSCL 拟合 | 普通形式：耗时 | 普通形式：内存 | 压缩形式：耗时 | 压缩形式：内存 |
|---|---:|---:|---:|---:|
| `YTF_example`，20 年 | 11 | 2.1 | | |
| `YTF_example`，原算法 | 24 | 3.8 | 50 | 0.4 |
| 北海牙鳕，20 年 | 20 | 1.3 | | |
| 北海牙鳕，20 年，M 随年龄变化 | 38 | 2.4 | 107 | 0.4 |
| 北海牙鳕，44 年 | 161 | 4.8 | | |
| 北海牙鳕，44 年，M 随年龄变化 | 228 | 10.9 | 582 | 0.6 |

只有当普通形式预计超过 8 GB 时，ALSCL 才使用压缩形式；表中只有最后一行属于这种情况。拟合时会打印一条信息，`fit$hessian_info` 给出预计的内存（GB）、上限和所用的形式。TMB 仍把这种形式称为试验性功能；在我们的拟合中，两种形式的估计值和标准误只差舍入误差。

用 `options(ALSCL.hessian_memory = )` 可以改变上限，例如改为 1 GB：

```r
options(ALSCL.hessian_memory = 1)     # 每次拟合的上限（GB）
small <- run_alscl(x)
options(ALSCL.hessian_memory = NULL)  # 恢复默认的 8 GB
rbind(fit = unlist(fit$hessian_info), small = unlist(small$hessian_info))
max(abs(small$opt$par - fit$opt$par) / abs(fit$opt$par))
```

同时运行的几个拟合各自需要这么多内存。例如，用 `ncores = 5` 从五组初值拟合 44 年的牙鳕数据，共需约 24 GB。如果计算机没有这么多内存，请减少进程数或调低上限。`options(ALSCL.hessian_memory = 0)` 总是使用压缩形式，设为 `Inf` 时从不使用。这个上限不影响用 CppAD 的拟合：`YTF_example` 用 CppAD 时需要 2.1 GB，用原算法时需要 7.4 GB。

<h2 id="measured">实测拟合耗时</h2>

单次拟合的秒数，包含标准误，不含编译：

| ALSCL 拟合 | 2.0.0 的设置 | 原算法 | CppAD | 单核 | socket 进程 | 默认 |
|---|---:|---:|---:|---:|---:|---:|
| YTF_example，5 个参数 | 83.2 | 23.5 | 25.1 | 14.1 | 13.6 | 11.0 |
| YTF_example，10 个参数 | 171.7 | 41.4 | 46.3 | 24.0 | 23.4 | 18.4 |
| flatfish，5 个参数 | 78.0 | 21.3 | 23.1 | 13.2 | 12.7 | 10.0 |
| tuna（季度），5 个参数 | 136.5 | 33.9 | 39.6 | 16.9 | 16.0 | 13.0 |
| 北海牙鳕，13 个参数 | 98.0 | 37.2 | 37.2 | 22.6 | 22.8 | 19.5 |

| ACL 拟合 | TMBad | 单核 | socket 进程 | 默认 |
|---|---:|---:|---:|---:|
| YTF_example，5 个参数 | 3.7 | 6.3 | 6.4 | 5.3 |
| YTF_example，10 个参数 | 5.8 | 12.0 | 11.9 | 9.4 |
| flatfish，5 个参数 | 3.5 | 5.9 | 6.0 | 5.0 |
| tuna（季度），5 个参数 | 5.6 | 9.7 | 9.7 | 8.0 |

![ACL 与 ALSCL 在各速度设置下的拟合耗时](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/speed/algorithms.png?raw=true)

ALSCL 表的第一列是 ALSCL 2.0.0 的速度设置（原算法、CppAD、单核）；与它相比，默认设置在模拟案例中快 7.6-10.5 倍，在牙鳕案例中快 5.0 倍。最后一列之前的其余各列，每列只改动默认设置中的一项：`algorithm = "original"`、`framework = "CppAD"`（ACL 表中为 `"TMBad"`）、`sd_cores = 1`，或者改用 socket 进程。每个拟合在新的 R 进程中运行两次，第二轮顺序相反，同时运行两个拟合，环境为 macOS 终端（Apple M2 Pro、R 4.6.0、TMB 1.9.25），表中取较快的一次。牙鳕案例用[北海牙鳕案例](case-north-sea-whiting.html#quick)中的短序列，即 1983-2002 年的调查丰度指数；其余案例都是模拟数据。这一短序列的 ACL 拟合没有列出，因为它没有通过收敛诊断：各年龄组初始资源尾数的偏差的标准差和补充量的自相关系数都估计为零。

ALSCL 在 RStudio 和 Windows 中使用 socket 进程。我们在同一个 macOS 终端中用 `options(ALSCL.sd_backend = "socket")` 选用这种方式，所以这一列反映的是计算方式，没有在 RStudio 中实际计时。下一节包括 Windows 计算机。

92 次拟合全部通过收敛诊断。单核、4 个复制出的子进程和 4 个 socket 进程的结果完全相同。两种算法之间和两种库之间，参数估计值的相对差小于 1 × 10⁻¹¹，标准误的相对差小于 1 × 10⁻⁹。各案例的差异见[记录表](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/algorithms_261.csv)，运行 `scripts/benchmark_algorithms.R` 可以重复这项比较。

估计的固定效应参数越多（Hessian 的列越多）、ADREPORT 量越多（时间序列越长、体长组越多），多核的提升越大。socket 进程只缩短 delta 方法的时间，而且只有当 delta 方法预计超过约 3 秒时 ALSCL 才启动它们。使用 socket 进程时，模拟案例的 ALSCL 拟合最多比单核快 1.1 倍；牙鳕拟合和 ACL 拟合的 delta 方法耗时太短，没有启动 socket 进程，因此没有变快。与 ALSCL 2.0.0 比较的早期基准测试见[速度改动记录](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md)。

<h3 id="platforms">Windows、WSL2 中的 Ubuntu 和 Mac mini</h3>

一次拟合需要多长时间？下表列出默认设置下两轮实测耗时的范围，单位为秒。每次拟合使用新的 R 进程，最多同时运行两项拟合，第二轮倒序执行。计时包含标准误计算，扣除编译时间。北海牙鳕采用 1983-2002 年的调查序列。

| 数据与模型 | Windows 11 | Ubuntu 24.04 (WSL2) | Mac mini (M2 Pro) |
|---|---:|---:|---:|
| YTF · ACL | 5.410-5.430 | 3.537-3.599 | 5.345-5.407 |
| YTF · ALSCL | 15.590-17.020 | 10.356-10.484 | 10.978-11.034 |
| 北海牙鳕 · ALSCL | 23.890-24.210 | 19.070-19.422 | 19.482-19.504 |

2026 年 12 月 27 日，在同一台 Intel Core Ultra 7 265K 电脑上用 R 4.6.2 和 TMB 1.9.27 运行 ALSCL 2.6.1（[a267cac](https://github.com/FanZhang-LAB-SHOU/ALSCL/commit/a267cac08e24160cd70f1673b3f3098d95bf622d)）。Windows 使用 R 自带的 BLAS，Ubuntu 使用 OpenBLAS 0.3.26。[Mac mini 历史记录](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/algorithms_261.csv)使用同一版 ALSCL、R 4.6.0 和 TMB 1.9.25，未记录 BLAS 库。

表中三组拟合在 Ubuntu 上用时都较短。默认设置下，Ubuntu 和 Mac 终端用 fork 进程计算标准误。Windows 采用串行计算，仅有一轮 YTF 的 ALSCL 拟合用 socket 进程计算 delta 方法。本次只测了两轮，数学库、并行方式和运行负载都有差异，无法单独判断操作系统的影响。

**同时核对结果。** [七组设置](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/platforms_261.csv)还包括单核拟合和改用 TMBad 的 ACL 拟合。Windows 与 Ubuntu 的 14 对拟合全部通过收敛诊断，都没有切换算法。逐对比较舍入前的数值，目标函数最大绝对差为 8.53 × 10⁻¹²，固定效应估计值和标准误的最大相对差分别为 1.48 × 10⁻¹² 和 5.37 × 10⁻¹⁰。数值核对仅涉及这台 Intel 电脑的两个环境。

**单独测量批量任务。** 安装软件包后，在仓库根目录运行 `Rscript scripts/check_speed.R`。[单独测速](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/platform_checks_261.csv)在 Windows 上通过 13 组设置，在 Ubuntu 上通过 17 组，包括额外的 4 组 fork 设置。该脚本单独运行 YTF 的默认 ALSCL 拟合，Windows 用时 14.000 秒，Ubuntu 用时 9.073 秒。四次独立 ACL 拟合改用两个进程后，Windows 总用时从 18.730 秒降至 11.840 秒，Ubuntu 从 13.559 秒降至 11.872 秒。可先用自己的数据在 `fit_scenarios()` 中试用 `ncores = 2`，再决定是否增加进程。

**测试覆盖范围。** 两套系统的源码测试都运行了相同的 164 个文件、1,072 个用例，均无失败、错误或警告。Windows 跳过 14 个用例，其中 12 个明确跳过 Windows，1 个需要可选包 RhpcBLASctl，1 个需要多线程 OpenBLAS。Ubuntu 源码测试通过其中 13 个。剩下的用例检查在非 UTF-8 会话中向含非 ASCII 字符的路径保存图片，要求加载已安装的包，在 Ubuntu 单独补测通过。详见[测试统计与比较方法](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md)。

<h3 id="other-computers">其他计算机上的拟合耗时</h3>

[每周检查](#section-6)在 GitHub Actions 的计算机上为拟合计时。这些耗时是用 2.6.0 测得的，此后 TMBad 拟合用时更短（见[用 TMBad 拟合所需的内存](#memory)）。下表是单核上每次拟合的秒数：两个模型拟合 `YTF_example`，ALSCL 另外拟合北海牙鳕的短序列（1983-2002 年）。

| 处理器 | 系统 | ACL，CppAD | ACL，TMBad | ALSCL，CppAD | ALSCL，TMBad | ALSCL 牙鳕，CppAD | ALSCL 牙鳕，TMBad |
|---|---|---:|---:|---:|---:|---:|---:|
| AMD EPYC 7763 | Ubuntu | 7.3 | 7.9 | 43.7 | 23.4 | 49.1 | 31.2 |
| AMD EPYC 9V45 | Ubuntu | 3.9 | 4.2 | 23.5 | 12.3 | 28.3 | 17.5 |
| AMD EPYC 9V74 | Ubuntu | 6.4 | 7.6 | 38.8 | 22.2 | 44.9 | 31.7 |
| Intel Xeon 6975P-C | Ubuntu | 4.4 | 5.2 | 31.8 | 18.1 | 34.9 | 24.2 |
| AMD EPYC 7763 | Windows | 8.7 | 15.4 | 52.6 | 42.7 | 63.7 | 77.2 |
| AMD EPYC 9V45 | Windows | 4.5 | 5.0 | 28.0 | 14.3 | 34.1 | 22.0 |
| AMD EPYC 9V74 | Windows | 7.1 | 13.7 | 41.4 | 35.5 | 49.9 | 67.0 |
| Intel Xeon Platinum 8370C | Windows | 8.7 | 8.6 | 49.7 | 27.7 | 65.2 | 40.0 |
| Intel Xeon Platinum 8573C | Windows | 7.7 | 8.2 | 45.8 | 25.4 | 59.4 | 38.7 |
| Apple M1 | macOS | 12.0 | 10.4 | 51.9 | 21.8 | 61.3 | 34.4 |

这些计算机有 3 个（macOS）或 4 个逻辑核；同一种处理器计时多次时，表中取中位数。Windows 上 EPYC 9V74 的两个牙鳕耗时来自[编译选项的比较](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md#compiler-options-for-tmbad)，Rocky Linux 9 上的耗时也在那里。表中 10 行里有 8 行的 ACL 拟合用 TMBad 更慢，所以 ACL 默认用 CppAD。[记录表](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/computers_260.csv)中还有用原算法和用默认核数时的耗时。与 2.0.0 的设置相比，默认设置下的 ALSCL 拟合快 3.1-8.1 倍。

<h3 id="section-10">会话中的第一次拟合</h3>

每个模型在一台计算机上第一次拟合时需要编译。ALSCL 保留编译好的模型，以后各会话的第一次拟合可以直接开始。在新的 R 会话中第一次拟合 `YTF_example` 的秒数：

| 新会话中的第一次拟合 | ACL | ALSCL |
|---|---:|---:|
| 需要编译模型 | 18.7 | 35.1 |
| 使用以前会话保留的模型 | 5.2 | 10.5 |

<h2 id="troubleshoot">故障排除</h2>

| 信息或现象 | 含义与处理 |
|---|---|
| `Parallel standard errors failed (...); computing them sequentially.` | 无法启动进程或某个进程出错。标准误已改为顺序计算，结果正确。若经常出现，请设置 `alscl_speed(sd_cores = 1)`。 |
| `The comparison with TMB::sdreport() on a small model failed (...); computing standard errors sequentially in this session.` | 比较时无法启动进程，或某个进程出错，原因见括号。标准误已改为顺序计算，结果正确。下一个 R 会话会重新比较。 |
| `Standard errors: sequential (the parallel calculation was not identical to TMB::sdreport() in the comparison on this computer)` | 在这台计算机上，并行计算的结果与 `TMB::sdreport()` 不同，例如 TMB 更新之后。标准误仍然正确，只是拟合用时更长。请附上 `alscl_speed_info()` 和 `sessionInfo()` 的输出[告诉我们](https://github.com/FanZhang-LAB-SHOU/ALSCL/issues)。 |
| `The compiled model could not be kept in ... It is available in this session only.` | ALSCL 无法写入自己的文件夹，或系统不允许从该文件夹运行程序；信息中给出原因。拟合不受影响，但下一个会话会重新编译模型。可以用 `options(ALSCL.tmb.cache = path)` 指定另一个文件夹。 |
| `Standard errors: sequential (too little work to start socket workers)` | 在图形界面或 Windows 中，模型较小，启动进程省不下时间。 |
| `The fit would need about ... GB of memory for the Hessian of the random effects, more than the limit of 8 GB. It uses the compressed form of TMB ...` | 拟合所需内存少得多，但用时更长，结果与普通形式只差舍入误差。如果计算机的内存足够同时运行的所有拟合使用，可以调高上限，例如 `options(ALSCL.hessian_memory = 16)`（见[用 TMBad 拟合所需的内存](#memory)）。 |
| 拟合时计算机变得很慢，或 R 意外退出 | 拟合所需的内存可能超出计算机的内存。请减少进程数（`ncores`）或调低上限（见[用 TMBad 拟合所需的内存](#memory)）。 |
| 同时运行几个拟合，比依次拟合用时更长 | BLAS 库的线程可能在争用同一批核。ALSCL 只限制 OpenBLAS；使用其他库时，请在启动 R 之前把它的线程数设为 1（见 [BLAS 库的线程](#blas-threads)）。 |
| RStudio 中几乎没有加速 | 在 RStudio 中，多个核最多让拟合快 1.1 倍（见[实测拟合耗时](#measured)）。查看 `alscl_speed_info()` 和 `fit$sd_info`。只有逐项计算完整标准误时，delta 方法才会用到 socket 进程。小模型启动进程的耗时可能超过计算标准误的时间。 |

<h2 id="options">高级选项</h2>

这些选项用于测试和特殊情况；默认值适合日常使用。要恢复默认值，可运行例如 `options(ALSCL.sd_backend = NULL)`。

| 选项 | 作用 |
|---|---|
| `options(ALSCL.sd_backend = "fork")` | 即使 R 不建议，也使用进程复制（Windows 上总是使用 socket 进程） |
| `options(ALSCL.sd_backend = "socket")` | 即使可以安全复制进程，也使用 socket 进程 |
| `options(ALSCL.sd_socket_min_seconds = 3)` | 预计耗时的阈值（秒），须为单个有限非负数。设为 `0` 可跳过计时。启动 socket 进程仍需用 `"exact"` 方法计算完整标准误，与 `TMB::sdreport()` 的比较结果相同，至少有两个可用核，且至少还需计算两个量 |
| `options(ALSCL.hessian_memory = 8)` | 一次用 TMBad 的拟合中，随机效应 Hessian 的计算记录所用内存的上限（GB）。预计超出时改用 TMB 的压缩形式。设为 `0` 时总是使用压缩形式，设为 `Inf` 时从不使用（见[用 TMBad 拟合所需的内存](#memory)） |
| `options(ALSCL.tmb.cache = path)` | 把编译好的模型保存在文件夹 `path` 中（见[编译好的模型](reproducibility.html#compile)）；设为 `tempdir()` 时只在本会话中保留 |
| `options(ALSCL.se_level = "hessian")` | 只计算固定效应参数的协方差并检查 Hessian，派生量的标准误为 `NA`；`"none"` 跳过标准误计算，默认为 `"full"`。未设置该选项时，`retro_model()` 和不保存拟合（`save_fits = FALSE`）的 `hindcast_model()` 对其拟合使用 `"hessian"`，因为它们用不到这些标准误 |
| `options(ALSCL.delta_method = "blocked")` | 分块计算标准误，可节省时间，与 `"exact"` 的结果只差舍入误差。选择 socket 时，分块计算在主进程中完成。使用前先用小模型与 `TMB::sdreport()` 比较，容许的相对差为 1 × 10⁻⁸ |

<h2 id="sources">各项方法的出处</h2>

下表列出本页各项方法的出处，并注明哪些部分是我们自己做的。

| ALSCL 的做法 | 出处 | ALSCL 自己的部分 |
|---|---|---|
| 按体长、年龄和时间步计算尾数 | [Zhang 和 Cadigan（2022）](https://doi.org/10.1111/faf.12673)，2.1 节，式 1 和 2 | 见[与论文的差别](model-theory.html#paper-differences) |
| 先按年龄合计尾数，再计算生长（`"length"` 算法） | [Cronin-Fine 和 Punt（2021）](https://doi.org/10.1016/j.fishres.2021.105927)，第 3 页，式 1，给出合计后方程的形式 | 用这一合计来缩短拟合时间是[我们自己的推导](#algorithm) |
| 用拉普拉斯近似计算边缘似然，用自动微分计算其梯度 | [Kristensen 等（2016）](https://arxiv.org/abs/1509.00660)，第 3 页，式 3，以及第 4 页 | 直接使用 TMB，没有改动 |
| 用 delta 方法计算派生量的标准误 | [Kristensen 等（2016）](https://arxiv.org/abs/1509.00660)，第 4 页，式 5；[TMB 文档](https://kaskr.github.io/adcomp/_book/Appendix.html#theory-underlying-sdreport)，16.3 节 | 把各个量分给多个进程的程序是我们自己写的，结果与 `TMB::sdreport()` 完全相同 |
| 由梯度之差计算 Hessian，每个参数一列 | [Braun（2017）](https://doi.org/10.18637/jss.v082.i10)，第 2 页；R 的 [`optimHess()`](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/optim.html) | `t0` 接近补充年龄时缩小步长 |
| 用多个核计算 Hessian 的各列 | [Magnusson 等（2023）](https://meetings.wcpfc.int/node/19352)，第 66 页，用于黄鳍金枪鱼评估 | 在一次拟合之内把各列分给多个进程 |
| 使用进程复制（fork）或 socket 进程 | R 帮助页 [`mclapply()`](https://stat.ethz.ch/R-manual/R-devel/library/parallel/html/mclapply.html) 和 [`makeCluster()`](https://stat.ethz.ch/R-manual/R-devel/library/parallel/html/makeCluster.html) | 选用哪一种的规则（第 1 步） |
| 同时运行多次拟合（`ncores`） | 评估软件包 SAM 的 [`retro()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/retro.Rd)、[`jit()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/jit.Rd) 和 [`simstudy()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/simstudy.Rd) 有同名参数 | 在各操作系统上都使用 socket 进程 |
| 默认用 TMBad 编译 ALSCL，用 CppAD 编译 ACL | [TMB 手册](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#compile)的 `compile()`，“Selecting the AD framework” 一节；TMB 作者对 TMBad 用途的[说明](https://github.com/kaskr/adcomp/issues/374)。[WHAM](https://timjmiller.github.io/wham/news/index.html) 2.1.0 和 [FIMS](https://noaa-fims.github.io/FIMS/news/index.html) 0.5.0 已改用 TMBad | 根据我们自己的[实测耗时](#measured)为两个模型分别选择。没有查到介绍 TMBad 的期刊论文 |
| TMB 低于 1.9.18 时两个模型都用 CppAD | [TMB 的更新记录](https://cran.r-project.org/web/packages/TMB/NEWS)，1.9.18 版：解决了 `sdreport()` 非常慢的问题 | |
| 编译模型时加上能缩短 TMBad 拟合时间的选项：在所有计算机上加 `-fno-tree-slp-vectorize`；在 Linux（x86-64）上用 GCC 时，再加 `-fno-align-functions`、`-fno-align-loops`、`-fno-align-jumps` 和 `-fno-align-labels` | [GCC 手册](https://gcc.gnu.org/onlinedocs/gcc/Optimize-Options.html#index-ftree-slp-vectorize)和 [LLVM 文档](https://llvm.org/docs/Vectorizers.html#the-slp-vectorizer)对第一个选项所关闭的步骤的说明；GCC 手册中的选项 [`-falign-functions`](https://gcc.gnu.org/onlinedocs/gcc/Optimize-Options.html#index-falign-functions)，说明编译器在函数之间留出的空隙，其余几个选项去掉这些空隙 | 根据我们自己的[实测耗时](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md#compiler-options-for-tmbad)选用。没有查到介绍它们对 TMBad 影响的文献 |
| 使用 TMBad 时，把生长转移矩阵与各体长组尾数的乘积记录为一步运算 | [TMB 文档](https://kaskr.github.io/adcomp/group__matrix__functions.html#ga481538cdd18f419396ee65eaec62c0ba)中的 `atomic::matmul()`，用于较大的稠密矩阵相乘；[TMB 手册](https://kaskr.github.io/adcomp/_book/AtomicFunctions.html)第 15 节，说明这类函数能节省内存 | 根据我们自己的[耗时和内存测量](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md#memory-of-a-fit-with-tmbad)，只在使用 TMBad 时采用；使用 CppAD 时拟合反而更慢 |
| 普通形式需要很多内存时，随机效应的 Hessian 改用压缩形式 | [TMB 的更新记录](https://cran.r-project.org/web/packages/TMB/NEWS)，1.9.18 版：设置 `tmbad.sparse_hessian_compress` | 预计内存的算法和 8 GB 的上限（见[用 TMBad 拟合所需的内存](#memory)） |
| 拟合期间把 OpenBLAS 限制为一个线程 | [OpenBLAS 文档](https://www.openmathlib.org/OpenBLAS/docs/faq/#multi-threaded)建议本身已经并行的程序只用一个线程；[R 软件包 parallel 的说明文档](https://stat.ethz.ch/R-manual/R-devel/library/parallel/doc/parallel.pdf)第 3 页提到，多个 R 进程可能各自使用多线程的 BLAS | 限制只在每次拟合期间生效（见 [BLAS 库的线程](#blas-threads)） |
| 在会话之间保留编译好的模型 | [CRAN 软件包政策](https://cran.r-project.org/web/packages/policies.html) “Source packages” 一节对缓存文件的规定；R 帮助页 [`R_user_dir()`](https://stat.ethz.ch/R-manual/R-devel/library/tools/html/userdir.html)。rstan 的 [`auto_write`](https://mc-stan.org/rstan/reference/rstan_options.html) 选项也保存编译好的模型 | 何时重新编译、何时删除旧模型的规则（见[编译好的模型](reproducibility.html#compile)） |
| 在每个会话中把并行计算的标准误与 `TMB::sdreport()` 比较 | [Punt 等（2020）](https://doi.org/10.1016/j.fishres.2020.105617)，8.5 节，第 9 页，建议用自动测试检查软件改动是否改变结果 | 在用户的电脑上用小模型做比较 |
| 每周用最新的 TMB 检查结果和耗时 | [GitHub 文档](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule)中关于定时工作流的说明；FIMS 每周一运行它的[耗时测试](https://github.com/NOAA-FIMS/FIMS/blob/main/.github/workflows/run-slow-tests.yml) | [`check_speed.R`](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/scripts/check_speed.R) 中的案例和界限 |

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 在工作进程上从多组初值做优化，或运行多次拟合 | [复现结果与排除故障](reproducibility.html#parallel) |
| 选择存放编译好的模型的文件夹，或删除这些模型 | [复现结果与排除故障](reproducibility.html#compile) |
| 用多个核运行回溯性分析的各轮 | [运行回溯性分析](retrospectives.html) |
| 拟合大量模拟重复 | [模拟调查数据](simulation.html) |
