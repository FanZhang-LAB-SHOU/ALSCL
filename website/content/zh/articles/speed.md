# 速度设置

先用同一份模拟调查数据比较两种似然算法，再查看 R 如何计算标准误。示例会拟合两次。R 和编译器的要求见[安装说明](getting-started.html)。

下表用四组模拟案例和北海牙鳕的调查丰度指数比较各项设置与默认设置，2026 年 12 月用 ALSCL 2.5.9 在 Apple M2 Pro 上测得。表中的倍数都是[加速比](glossary.html#terms-computation)，即较长的耗时除以较短的耗时。以秒为单位的耗时见[实测拟合耗时](#measured)，各项计算的来源见[各项计算的出处](#sources)。提速幅度取决于数据、模型和计算机，请同时用自己的数据计时。

| 设置 | 默认值 | 结果 | 速度 | 何时修改 |
|---|---|---|---|---|
| `run_alscl()` 的 `algorithm` | `"auto"`：条件满足时采用较快的 `"length"` 算法 | 与 `"original"` 只差舍入误差 | ALSCL 拟合比 `"original"` 快：模拟案例 2.7-2.9 倍，牙鳕 2.2 倍 | 需要比较两种算法时设为 `"original"` |
| `sd_cores` | `"auto"`：最多 4 核 | 与顺序计算逐位相同 | 在 macOS 终端中，拟合比单核快 1.1-1.4 倍；采用 RStudio 和 Windows 所用的方式时，最多快 1.1 倍 | 在自己的并行循环中设为 `1`；需要固定核数时设为一个数 |
| `framework` | `"CppAD"`，TMB 的默认库 | 基准 | `"TMBad"` 使 ALSCL 拟合变快：模拟案例 1.7-2.3 倍，牙鳕 1.3 倍；ACL 拟合不会变快 | 需要大量 ALSCL 拟合时设为 `"TMBad"`；结果末位不同（第 3 步） |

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

按年龄和体长的方程来自 [Zhang 和 Cadigan（2022）](https://doi.org/10.1111/faf.12673)。相加后的方程与 [Cronin-Fine 和 Punt（2021）](https://doi.org/10.1016/j.fishres.2021.105927)的式 1 形式相同，后者是只按体长组、不分年龄的模型。用这一合计来缩短拟合时间是我们自己的推导，没有查到介绍这种做法的文献。[软件包的测试](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/tests/testthat/test-alscl-algorithm.R)用没有舍入误差的整数运算核对这一合计，并在随机的参数值处比较两种算法的似然、梯度和 Hessian。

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

`alscl_speed_info()` 打印设置值、计算标准误可用的核数上限和计算方式、`nlminb()` 优化结束后再做的牛顿（Newton）迭代所用 Hessian 的计算方式（`Hessian, additional Newton steps` 一行）、原因、自动微分库、不同软件包版本之间估计值可能不同的说明，以及 TMB 版本。`silent = FALSE` 时拟合会打印一行关于标准误的信息，`fit$sd_info` 保存同样的内容：`method`（`"forked processes"`、`"socket workers (delta method)"` 或 `"sequential"`）、`cores`、`seconds`，以及说明为何顺序计算的 `note`。下面是 macOS 终端使用单线程 BLAS 时的一种输出。

```r
#> Standard errors: forked processes on 4 cores, 3.5 s.
alscl_speed_info()
#> ALSCL speed settings
#>   sd_cores setting:                  auto
#>   cores for standard errors:         4
#>   standard errors computed by:       forked processes on 4 cores: Hessian and delta method
#>   Hessian, additional Newton steps:  up to 4 forked processes, limited by the number of free fixed effects
#>   reason:                            forked processes are safe here (macOS or Linux outside a GUI front-end)
#>   framework:                         CppAD
#>   cross-version numerical identity:  not guaranteed across package versions (the additional Newton steps can change estimates at numerical precision)
#>   TMB version:                       1.9.25 (checked)
```

主要优化过程由 `nlminb()` 在固定效应上搜索，每次计算都对随机效应做一次内层牛顿优化（拉普拉斯近似），在当前实现中使用一个核。下述速度设置用于并行计算后续的标准误；选择进程复制（fork）时，也用于 `nlminb()` 优化结束后可选的牛顿迭代（`polish = TRUE`）所需的 Hessian 计算。从不同初值出发的优化也可通过 `ncores` 并行运行。标准误随后由 `TMB::sdreport()` 计算：固定效应的 Hessian（每个固定效应两次梯度计算）和每个 ADREPORT 量的 delta 方法标准误（各年份、年龄与体长的补充量、丰度、生物量、产卵生物量、渔获量与捕捞死亡系数；20 年 ALSCL 示例共 3,866 个量）。Hessian 各列和不同 ADREPORT 量的 delta 方法计算可分为独立任务。在相同拟合参数处，已测试的并行计算与顺序计算结果一致。采用默认设置时，ALSCL 拟合 `YTF_example` 的 20 年数据，`nlminb()` 约用 18 秒，优化结束后的牛顿迭代约 3 秒，标准误约 4 秒。

在可以安全复制进程的环境（macOS 或 Linux 终端中的 R 或 `Rscript`，以及计算集群），ALSCL 用 `parallel::mclapply()` 把 R 会话复制成几个子进程（fork）。每个子进程已经包含拟合好的模型，因此 Hessian 的各列和 delta 方法几乎零开销地分配出去。20 年 ALSCL 示例的标准误在 4 个核上用 4.1 秒，顺序计算需 10.1 秒。Windows 没有进程复制；R 的文档（`?parallel::mclapply`）也不建议在图形界面（R.app、RGui、RStudio、Positron）中或搭配多线程库（如 Apple 的 Accelerate BLAS）时复制进程。在这些会话中 ALSCL 改用 socket 进程，即新启动的 R 进程，它们通过套接字（socket）接收数据并重建模型。新进程在第一次计算梯度之前必须重建 TMB 求导用的计算记录（tape），20 年 ALSCL 示例中这一步需要数秒。因此使用 socket 进程时，Hessian 在主会话中计算；delta 方法分给 socket 进程，它们只需要计算目标函数梯度的那份记录（约 0.1 秒建好），并从主会话接收随机效应 Hessian；ALSCL 先在主会话中计算几个 ADREPORT 量以测出每个量的耗时，只有当剩余的量预计超过约 3 秒时才启动进程。因此小模型（如大多数 ACL 拟合）在主会话中计算标准误。20 年 ALSCL 示例的标准误在 4 个 socket 进程上用 6.9 秒，单核需 10.1 秒。整个拟合用 31.8 秒，单核需 34.8 秒，因为主要优化过程和 Hessian 仍在一个核上计算。

| 情况 | 处理方式 |
|---|---|
| `sd_cores = 1`，或只有 1 个核可用 | 顺序计算的 `TMB::sdreport()` |
| `retro_model()` 或 `sim_acl()` 中在并行进程里运行的拟合 | 每个拟合用 1 核，进程数保持有限 |
| 已安装的 TMB 版本不在核对过的版本之列（1.9.21、1.9.25 和 1.9.27） | 顺序计算的 `TMB::sdreport()`；`fit$sd_info$note` 会注明 |
| 启动 socket 进程省不下时间（计算量小） | 在主会话中计算 |
| 并行计算失败（例如进程启动失败） | 给出警告，然后顺序计算 `TMB::sdreport()`；结果不受影响 |

选择并行方式前，请检查 R 所用 BLAS 库的线程设置。例如，使用 OpenMP 编译的 OpenBLAS 读取 `OMP_NUM_THREADS`，设置 `MKL_NUM_THREADS = 1` 无法限制 OpenBLAS 的线程数。Intel MKL 则优先使用自己的线程数设置。对于可能使用多个 OpenMP 线程的库，如果相关限制互相冲突或无法确认只使用一个线程，ALSCL 会选择 socket 进程。

默认并行计算对每项任务复现顺序计算的算术过程。Hessian 各列采用 `stats::optimHess()` 的参数扰动方式，每次梯度计算从同一点开始随机效应的内层优化。测试用 `identical()` 将结果与 `TMB::sdreport()` 比较，覆盖 CppAD 和 TMBad 下的 ACL 与 ALSCL。进程复制的测试在 macOS、Linux 上运行；socket 进程的测试也在 Windows 上运行，Windows 跳过进程复制的测试。这些比较检查相同拟合参数和自动微分库下的标准误计算方法。报告结果时，请同时记录 `alscl_speed_info()` 和 `sessionInfo()`。

如果用默认步长 0.001 计算 Hessian 会使估计的 `t0` 达到或超过补充年龄，ALSCL 会缩小该参数的步长。优化结束后的牛顿迭代和标准误计算采用同一规则，ACL 在 `t0` 尺度上调整，ALSCL 在 `log_t0` 尺度上调整。ALSCL 会再将步长减半，复核曲率。若曲率不稳定，就不采用该 Hessian。可在 `fit$sd_info$t0_step` 查看缩小后的步长。接近这一界限时，仅凭 Hessian 正定无法判断 `t0` 的 Wald 置信区间是否可靠。

优化结束后的牛顿迭代需要计算 Hessian 时，在已核对的 TMB 版本且选择进程复制的会话中，共用 `sd_cores` 核数上限，并以自由固定效应数量为限。只有一个自由固定效应或使用 socket 的会话仍顺序计算；进程复制失败时会警告并改为顺序计算。`fit$refinement$hessian_calculations` 记录每个已计算 Hessian 的方法、核数和回退说明。空表表示没有返回 Hessian；请结合 `fit$refinement$status` 区分跳过这些牛顿迭代与求值失败。

<h2 id="cores">2. 选择核数</h2>

```r
alscl_speed(sd_cores = 2)        # 为标准误指定固定的核数
alscl_speed_info()
alscl_speed(sd_cores = "auto")   # 恢复默认
```

- `"auto"`（默认）最多使用 4 个核，并为电脑的其他工作保留 1 个。在 macOS 和 Windows 上按物理核计数，并且不超过 Slurm（`SLURM_CPUS_PER_TASK`）或 `options(mc.cores = )` 分配给作业的核数。测试中超过 4 个核提升很小，因为优化本身只在一个核上运行。
- 指定一个数即使用这么多核。在计算集群上，请使用作业实际分配到的核数；`parallel::detectCores()` 可能报告整个节点的核数。
- 内存：复制出的子进程与 R 会话共享内存，直到内容被修改。每个 socket 进程都保存一份模型和数据；模型很大时，减少进程数可以节省内存。
- 初值：`run_acl()` 与 `run_alscl()` 中的 `ncores` 决定同时运行多少次优化（每组初值一次）；标准误在之后用 `sd_cores` 计算一次。
- 自己的并行循环：如果你自己并行运行许多拟合（例如用 `parallel::mclapply()`、`foreach` 或 `future`），请在工作进程中设置 `alscl_speed(sd_cores = 1)`，让每个拟合只用 1 个核。`ncores` 大于 1 时，`retro_model()`、`sim_acl()` 和 `fit_scenarios()` 会自动为其工作进程这样设置。`ncores = 1` 时它们在主会话中依次拟合，使用会话的 `sd_cores`；结果完全相同。
- RStudio 和 Windows：在[计时比较](#measured)中，多个核最多让拟合快 1.1 倍，因为只有 delta 方法分给多个进程。
- macOS 或 Linux 上的 RStudio：`options(ALSCL.sd_backend = "fork")` 改用进程复制，获得完整的加速。这是 R 文档不建议的做法，只有在你的会话运行拟合没有问题时才使用。

`alscl_speed_info()` 可确认选择。多核时内存不足就减少核数，例如 `alscl_speed(sd_cores = 2)`。

<h2 id="tmbad">3. 选择自动微分库</h2>

```r
args <- x  # YTF_example
alscl_speed(framework = "CppAD"); fit_cppad <- run_alscl(args)
alscl_speed(framework = "TMBad"); fit_tmbad <- run_alscl(args)  # 用 TMBad 编译一次模型
# 估计值和标准误的最大相对差
max(abs(fit_tmbad$opt$par - fit_cppad$opt$par) / abs(fit_cppad$opt$par))
max(abs(fit_tmbad$est_std[, 2] - fit_cppad$est_std[, 2]) / fit_cppad$est_std[, 2],
    na.rm = TRUE)
alscl_speed(framework = "CppAD")   # 本会话之后的拟合重新使用 CppAD
```

TMB 可以用两种自动微分库之一编译模型。CppAD 是 TMB 的默认库，也是 ALSCL 的默认库。TMBad 计算边缘似然的梯度快 2 到 4 倍，计算似然值的提速较小。在 `YTF_example` 的 ALSCL 拟合的优化过程中，计算一次梯度，TMBad 用 0.055 秒，CppAD 用 0.193 秒；计算一次似然值，TMBad 用 0.218 秒，CppAD 用 0.338 秒。每计算一次似然值，内层优化大约要做 6 步，每一步都要计算并分解随机效应的 Hessian，TMBad 在这部分节省的时间比计算梯度时少得多。因此，在下文的案例中，整个 ALSCL 拟合只快 1.3-2.3 倍，ACL 拟合没有变快。TMBad 以不同的顺序计算同样的导数，结果的最后几位不同。在下文五组案例中，与 CppAD 的拟合相比，参数估计值的相对差小于 1 × 10⁻¹¹，标准误的相对差小于 1 × 10⁻⁹。`nlminb()` 优化结束后再做的牛顿迭代使两种库到达同一个最优点。不做这些迭代（`polish = FALSE`）时，在一个估计 10 个固定效应参数的 ACL 拟合中，估计值的相对差最大 2.7 × 10⁻⁸。

TMBad 适合探索性的 ALSCL 拟合、大量 ALSCL 拟合（模拟研究、敏感性分析）等可以接受这种量级差异的场合。ACL 拟合用它不会变快。需要与用 CppAD 得到的结果（例如已发表的评估）完全一致时，请用 CppAD，并注明所用的库。上面的代码在你自己的数据上显示两者的差异；`args` 是你传给 `run_alscl()` 的参数列表。设置 `alscl_speed(framework = "TMBad")` 后第一次拟合较慢，因为模型要用 TMBad 编译一次；同一会话中之后的拟合会重复使用。用 `alscl_speed()` 选定的库在本会话余下的时间里一直有效，所以代码最后一行恢复为 CppAD。

<h2 id="measured">实测拟合耗时</h2>

单次拟合的秒数，包含标准误，不含编译：

| 模型、数据 | `algorithm = "original"` | `sd_cores = 1` | 默认 | socket 进程（RStudio、Windows） | `framework = "TMBad"` |
|---|---:|---:|---:|---:|---:|
| ALSCL，YTF_example，5 个参数 | 72.3 | 34.8 | 26.4 | 31.8 | 15.8 |
| ALSCL，YTF_example，10 个参数 | 147.1 | 66.8 | 50.8 | 63.1 | 27.2 |
| ALSCL，flatfish，5 个参数 | 69.0 | 32.8 | 24.2 | 29.4 | 13.6 |
| ALSCL，tuna（季度），5 个参数 | 126.8 | 55.9 | 43.0 | 50.1 | 19.0 |
| ALSCL，北海牙鳕，13 个参数 | 91.0 | 47.0 | 41.1 | 46.5 | 30.5 |
| ACL，YTF_example，5 个参数 | | 6.6 | 5.5 | 6.7 | 5.7 |
| ACL，YTF_example，10 个参数 | | 12.3 | 9.8 | 12.6 | 9.5 |
| ACL，flatfish，5 个参数 | | 6.5 | 5.2 | 6.4 | 5.4 |
| ACL，tuna（季度），5 个参数 | | 10.2 | 8.3 | 10.4 | 8.8 |

![ACL 与 ALSCL 在各速度设置下的拟合耗时](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/speed/algorithms.png?raw=true)

每一列只改动默认设置中的一项。每个拟合在新的 R 进程中运行两次，第二轮顺序相反，同时运行两个拟合，环境为 macOS 终端（Apple M2 Pro、R 4.6.0、TMB 1.9.25），表中取较快的一次。ACL 只有一种算法，因此没有 `"original"` 一列的数值。牙鳕案例用[北海牙鳕案例](case-north-sea-whiting.html#quick)中的短序列，即 1983-2002 年的调查丰度指数；其余案例都是模拟数据。这一短序列的 ACL 拟合没有列出，因为它没有通过收敛诊断：各年龄组初始资源尾数的偏差的标准差和补充量的自相关系数都估计为零。

ALSCL 在 RStudio 和 Windows 中使用 socket 进程。我们在同一个 macOS 终端中用 `options(ALSCL.sd_backend = "socket")` 选用这种方式，所以这一列反映的是计算方式，没有在 RStudio 或 Windows 电脑上实际计时。

82 次拟合全部通过收敛诊断。`"length"` 与 `"original"` 两种算法的参数估计值相对差小于 1 × 10⁻¹²，标准误相对差小于 1 × 10⁻⁹。单核、4 个复制出的子进程和 4 个 socket 进程的结果完全相同。各案例的差异见[记录表](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/results/speed/algorithms_259.csv)，运行 `scripts/benchmark_algorithms.R` 可以重复这项比较。

估计的固定效应参数越多（Hessian 的列越多）、ADREPORT 量越多（时间序列越长、体长组越多），多核的提升越大。socket 进程只缩短 delta 方法的时间，而且只有当 delta 方法预计超过约 3 秒时 ALSCL 才启动它们。使用 socket 进程时，模拟案例的 ALSCL 拟合比单核快 1.1 倍；牙鳕拟合和 ACL 拟合的 delta 方法耗时太短，没有启动 socket 进程，因此没有变快。与 ALSCL 2.0.0 比较的早期基准测试见[速度改动记录](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/SPEED.md)。

<h2 id="troubleshoot">故障排除</h2>

| 信息或现象 | 含义与处理 |
|---|---|
| `Parallel standard errors failed (...); computing them sequentially.` | 无法启动进程或某个进程出错。标准误已改为顺序计算，结果正确。若经常出现，请设置 `alscl_speed(sd_cores = 1)`。 |
| `Standard errors: sequential (TMB x.y.z was not checked)` | 并行代码只复现核对过的 TMB 版本的 `TMB::sdreport()`。结果正确；要在其他 TMB 版本上并行计算，请用该版本运行软件包的测试（`tests/testthat/test-speed.R`），再把版本号加入 `R/speed.R` 中的清单。 |
| `Standard errors: sequential (too little work to start socket workers)` | 在图形界面或 Windows 中，模型较小，启动进程省不下时间。 |
| RStudio 中几乎没有加速 | 在 RStudio 中，多个核最多让拟合快 1.1 倍（见[实测拟合耗时](#measured)）。查看 `alscl_speed_info()` 和 `fit$sd_info`。只有逐项计算完整标准误时，delta 方法才会用到 socket 进程。小模型启动进程的耗时可能超过计算标准误的时间。 |

<h2 id="options">高级选项</h2>

这些选项用于测试和特殊情况；默认值适合日常使用。要恢复默认值，可运行例如 `options(ALSCL.sd_backend = NULL)`。

| 选项 | 作用 |
|---|---|
| `options(ALSCL.sd_backend = "fork")` | 即使 R 不建议，也使用进程复制（Windows 上总是使用 socket 进程） |
| `options(ALSCL.sd_backend = "socket")` | 即使可以安全复制进程，也使用 socket 进程 |
| `options(ALSCL.sd_socket_min_seconds = 3)` | 预计耗时的阈值（秒），须为单个有限非负数。设为 `0` 可跳过计时。启动 socket 进程仍需使用已核对的 TMB 版本和 `"exact"` 方法计算完整标准误，至少有两个可用核，且至少还需计算两个量 |
| `options(ALSCL.tmb.cache = path)` | 存放已编译模型的文件夹 |
| `options(ALSCL.se_level = "hessian")` | 只计算固定效应参数的协方差并检查 Hessian，派生量的标准误为 `NA`；`"none"` 跳过标准误计算，默认为 `"full"`。未设置该选项时，`retro_model()` 和不保存拟合（`save_fits = FALSE`）的 `hindcast_model()` 对其拟合使用 `"hessian"`，因为它们用不到这些标准误 |
| `options(ALSCL.delta_method = "blocked")` | 分块计算标准误，可节省时间，与 `"exact"` 的结果只差舍入误差。选择 socket 时，分块计算在主进程中完成。TMB 版本未经核对时，ALSCL 使用 `TMB::sdreport()` 顺序计算 |

<h2 id="sources">各项计算的出处</h2>

下表列出本页各项计算的出处，并注明哪些部分是我们自己做的。

| ALSCL 的做法 | 出处 | ALSCL 自己的部分 |
|---|---|---|
| 按体长、年龄和时间步计算尾数 | [Zhang 和 Cadigan（2022）](https://doi.org/10.1111/faf.12673)，2.1 节，式 1 和 2 | 见[与论文的差别](model-theory.html#paper-differences) |
| 先按年龄合计尾数，再计算生长（`algorithm = "length"`） | [Cronin-Fine 和 Punt（2021）](https://doi.org/10.1016/j.fishres.2021.105927)，第 3 页，式 1，给出合计后方程的形式 | 用这一合计来缩短拟合时间是[我们自己的推导](#algorithm) |
| 用拉普拉斯近似计算边缘似然，用自动微分计算其梯度 | [Kristensen 等（2016）](https://arxiv.org/abs/1509.00660)，第 3 页，式 3，以及第 4 页 | 直接使用 TMB，没有改动 |
| 用 delta 方法计算派生量的标准误 | [Kristensen 等（2016）](https://arxiv.org/abs/1509.00660)，第 4 页，式 5；[TMB 文档](https://kaskr.github.io/adcomp/_book/Appendix.html#theory-underlying-sdreport)，16.3 节 | 把各个量分给多个进程的程序是我们自己写的，结果与 `TMB::sdreport()` 完全相同 |
| 由梯度之差计算 Hessian，每个参数一列 | [Braun（2017）](https://doi.org/10.18637/jss.v082.i10)，第 2 页；R 的 [`optimHess()`](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/optim.html) | `t0` 接近补充年龄时缩小步长 |
| 用多个核计算 Hessian 的各列 | [Magnusson 等（2023）](https://meetings.wcpfc.int/node/19352)，第 66 页，用于黄鳍金枪鱼评估 | 在一次拟合之内把各列分给多个进程 |
| 使用进程复制（fork）或 socket 进程 | R 帮助页 [`mclapply()`](https://stat.ethz.ch/R-manual/R-devel/library/parallel/html/mclapply.html) 和 [`makeCluster()`](https://stat.ethz.ch/R-manual/R-devel/library/parallel/html/makeCluster.html) | 选用哪一种的规则（第 1 步） |
| 同时运行多次拟合（`ncores`） | 评估软件包 SAM 的 [`retro()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/retro.Rd)、[`jit()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/jit.Rd) 和 [`simstudy()`](https://github.com/fishfollower/SAM/blob/master/stockassessment/man/simstudy.Rd) 有同名参数 | 在各操作系统上都使用 socket 进程 |
| 用 TMBad 代替 CppAD 编译模型 | [TMB 手册](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#compile)的 `compile()`；TMB 作者对 TMBad 用途的[说明](https://github.com/kaskr/adcomp/issues/374) | 没有查到介绍 TMBad 的期刊论文 |

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 在工作进程上从多组初值做优化，或运行多次拟合 | [复现结果与排除故障](reproducibility.html#parallel) |
| 在会话之间保留编译好的模型 | [复现结果与排除故障](reproducibility.html#compile) |
| 用多个核运行回溯性分析的各轮 | [运行回溯性分析](retrospectives.html) |
| 拟合大量模拟重复 | [模拟调查数据](simulation.html) |
