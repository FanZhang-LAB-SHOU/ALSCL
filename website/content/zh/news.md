## ALSCL 2.6.1

### 拟合

- `run_acl()`、`run_alscl()`、`retro_model()` 和 `sim_model()` 新增参数 `framework`，用来为一次调用中的拟合选择自动微分库，例如 `run_acl(x, framework = "TMBad")` 或 `run_alscl(x, framework = "CppAD")`。以前只能用 `alscl_speed()` 选择，而它会改变会话中以后的全部拟合。`retro_acl()`、`retro_alscl()`、`hindcast_model()`、`fit_scenarios()`、`sim_acl()`、`sim_alscl()` 和 `refit_model()` 也接受这个参数，输入列表也可以保存它。
- 不给出这个参数时沿用会话的设置，所以原有代码使用的库不变：ALSCL 用 TMBad，ACL 用 CppAD。
- `fit$framework` 给出一次拟合所用的库。
- 用 TMBad 时，ALSCL 拟合所需的内存和时间都减少了，因为生长转移矩阵与各体长组尾数的每次相乘现在记录为一步运算。M 或调查可捕系数随年龄变化时要用原算法，这时减少得最多：在 Apple M2 Pro 上用原算法拟合 `YTF_example`，现在用 24 秒和 3.8 GB，以前用 52 秒和 17.1 GB。结果与 2.6.0 只差舍入误差：在 11 组拟合中，估计值的相对差最大 1.5 × 10⁻¹⁰，标准误最大 3.1 × 10⁻⁹。
- 用 TMBad 拟合时，如果随机效应的 Hessian 预计需要超过 8 GB 内存，现在改用 TMB 的压缩形式。这时所需内存不到 1 GB，但耗时是原来的 2-3 倍。`options(ALSCL.hessian_memory = )` 可以改变上限，`alscl_speed_info()` 显示上限，`fit$hessian_info` 记录预计的内存和所用的形式。
- 两个模型的代码都有改动，所以每个模型第一次拟合时会重新编译。按默认设置的 ACL 拟合，结果与 2.6.0 逐位相同。

### 文档

- [速度设置](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/speed.html#tmbad)一文说明怎样为单次拟合选择库，以及怎样用两种库给两个模型计时。在 Apple M2 Pro 上，ACL 拟合用 TMBad 快 1.4-1.6 倍；在多数非 Apple 处理器的计算机上，2.6.0 版的 ACL 拟合用 TMBad 反而更慢。
- [用 TMBad 拟合所需的内存](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/speed.html#memory)一节给出 20 年和 44 年序列的拟合耗时与内存，并说明怎样限制内存。[北海牙鳕案例](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/case-north-sea-whiting.html)注明各次拟合需要多少内存；其中最大的 ALSCL 拟合改用 2 个进程，约需 10 GB，以前最多用 5 个。
- README 和速度设置一文的来源表曾把较快的设置写成 `algorithm = "length"`，而 `run_alscl()` 不接受这个取值。默认的 `algorithm = "auto"` 在条件满足时采用这种算法，此时 `fit$algorithm` 显示 `"length"`。
- 新增一项测试，用 R 按 Zhang 和 Cadigan (2022) 的方程计算 ACL 和 ALSCL 的似然。编译后的模型与之只差舍入误差，ALSCL 的两种算法都是如此。[软件包与论文的差别](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/model-theory.html#paper-differences)一节说明这项核对，并补充：ACL 默认固定对数 F 的两个相关系数，而论文估计它们。

## ALSCL 2.6.0

### 速度

- ALSCL 模型现在默认用 TMBad 编译，它是 TMB 两种自动微分库中较新的一种。能省多少时间取决于数据和处理器。在 Apple M2 Pro 上，基准测试的四个模拟案例比使用 CppAD 快 1.9-2.7 倍，北海牙鳕快 1.7 倍。在另外 7 种处理器上，`YTF_example` 的拟合快 1.1-2.5 倍。牙鳕拟合在多数处理器上快 1.4-1.9 倍，但在装有 Windows 或 Rocky Linux 9 的 AMD EPYC 7763 和装有 Windows 的 EPYC 9V74 上，用 TMBad 的耗时是用 CppAD 的 1.2-1.4 倍。ACL 仍用 CppAD，因为在其中多数处理器上，ACL 改用 TMBad 后反而更慢。在 53 组通过收敛诊断的 ALSCL 配对拟合中，估计值和标准误的相对差都小于 1 × 10⁻⁸。`alscl_speed(framework = "CppAD")` 可以改回 CppAD；旧版本保存的拟合沿用原来的库。
- 编译模型时增加几个选项，缩短用 TMBad 拟合的时间。`-fno-tree-slp-vectorize` 使这类拟合在 Apple M2 Pro 上快 1.2-1.4 倍。在 Linux 上用 GCC 编译时，另外四个选项去掉函数之间的空隙。用 GCC 13、14 和 15 时，它们使 TMBad 拟合在 AMD EPYC 7763 和 9V74 处理器上快 1.1-2.4 倍。加不加这些选项，结果都相同。
- 在 Linux 上，R 通常调用 OpenBLAS 库，它在每个 R 进程中按核数启动线程，每个核一个。现在拟合期间 OpenBLAS 只用一个线程，这也是 OpenBLAS 的文档对自身并行运行的程序的建议。在一台有四个逻辑核的计算机上，用两个工作进程（`ncores = 2`）做四次 ACL 拟合，限制线程时用 13 秒，不限制时用 138 秒。[BLAS 库的线程](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/speed.html#blas-threads)一节给出耗时，并说明怎样更改这一限制。
- 编译好的模型在会话之间保留，存放在 R 为软件包缓存文件提供的文件夹中。在新会话中第一次拟合 `YTF_example`，ACL 用 5 秒，ALSCL 用 12 秒；ALSCL 2.5.10 在每个会话中都要编译模型，分别需要 19 秒和 41 秒。[编译好的模型](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/reproducibility.html#compile)一节说明何时重新编译、怎样改用其他文件夹、怎样删除这些文件。
- 并行计算标准误不再依赖核对过的 TMB 版本清单，TMB 出新版本时不会因此停用。每个会话第一次并行计算之前，ALSCL 用一个小模型与 `TMB::sdreport()` 比较，只有结果逐位相同才并行计算。
- 复制出的子进程崩溃时，R 会删除会话的临时文件夹，之后的编译都会失败。现在 ALSCL 会重新建立这个文件夹。
- 每周自动用最新版本的 TMB 在 Linux、macOS 和 Windows 上拟合两个模型，并比较结果和耗时。
- `alscl_speed_info()` 显示两个模型各用哪个库、存放编译好的模型的文件夹，以及与 `TMB::sdreport()` 比较的结果。“TMB version” 一行不再注明版本是否核对过。

### 文档

- [速度设置](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/speed.html#sources)一文列出以上各项改动的出处，包括 TMB 的手册和更新记录、CRAN 软件包政策、R 帮助页和已发表的论文，并注明哪些部分是我们自己做的。
- 新增[判断 ALSCL 是否适合你的数据](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/suitable-data.html)一页，列出两个模型需要的数据、能回答的问题、数据不同时可以考虑的其他模型，以及已发表的应用，各项都注明出处。
- 网站代码中的函数名可以点击，直接打开该函数的帮助页。

## ALSCL 2.5.10

### 速度设置

- [速度设置](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/speed.html#sources)一文和 `?alscl_speed` 列出缩短拟合时间的各项计算的出处，并注明哪些部分是我们自己做的，其中包括在 `"length"` 算法中使用各年龄组合计尾数的做法。文中说明了两种 ALSCL 算法的结果为什么一致；新增一项测试，用没有舍入误差的整数运算核对这一合计。
- 重新测量了拟合耗时，并加入北海牙鳕的调查丰度指数。牙鳕的 ALSCL 拟合采用 `"length"` 算法快 2.2 倍，采用 TMBad 快 1.3 倍；模拟案例分别为 2.7-2.9 倍和 1.7-2.3 倍。
- 拟合耗时表新增 RStudio 和 Windows 所用的计算方式。采用这种方式时，4 个核最多让拟合比单核快 1.1 倍。计时在 macOS 终端中进行，没有在 RStudio 和 Windows 中实际计时。
- 原来的说明称，TMBad 计算似然及其梯度要快几倍。这一倍数是在参数值不变时测得的，而这时 TMBad 会跳过已经做过的计算。在 ALSCL 拟合的优化过程中，TMBad 计算一次梯度快 3.5 倍，计算一次似然值快 1.6 倍。现在的说明改用这些结果，并给出整个拟合的提速。

### 文档

- [术语与出处](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/glossary.html#terms-computation)新增“计算”一节，列出拉普拉斯近似、进程复制、加速比等名词。中文说明中的“分叉”改为“进程复制（fork）”，“计算带”改为“计算记录（tape）”。
- `alscl_speed()` 和 `inspect_parameters()` 的帮助页曾把一句话的一部分排成编号列表，现已改为正常文字。
- 网站上四列及以上的表格不再把 `sd_cores` 这类名称拆成两行。
- 计算方法不变，估计值和标准误也不变。

## ALSCL 2.5.9

### 名词

- 帮助页、打印内容、图和网站中的专有名词改为文献中已有的说法。新增[术语与出处](https://fanzhang-lab-shou.github.io/ALSCL/zh/articles/glossary.html)一页，逐个列出名词在 ALSCL 中的意思，以及文献中使用它的位置。没有查到现成名称的，文中直接描述意思。
- 中文名词：捕捞、自然和总死亡率改为捕捞、自然和总死亡系数，可捕性改为可捕系数，末组改为附加年龄组，数值检查改为收敛诊断，预测检验改为后向预报检验，参数剖面改为剖面似然，年龄-体长概率矩阵改为年龄-体长转换矩阵。
- 打印内容和提示：“Numerical checks”改为“Convergence diagnostics”，“Refinement”改为“Additional Newton steps”，问题说明“optimizer-scale boundary”改为“working-scale boundary”，`alscl_speed_info()` 的“refinement Hessian”一行改名为“Hessian, additional Newton steps”。`diagnose_model()` 返回的表中，“Numerical checks passed”一行改名为“Convergence diagnostics passed”；按名称取这一行的代码需要改用新名称。读取旧版本保存的拟合时，也显示新的说法。
- 图：`log = FALSE` 的偏差图标为补充量或捕捞死亡系数与其中位数之比，`plot_relative_catch()` 标为渔获量除以均值，`plot_survey_catchability(type = "age")` 标为调查选择性，von Bertalanffy 的 k 标为 growth rate parameter。“Apical fishing mortality rate”只用于各年龄组的最大值；各体长组的最大值直接写明。
- 函数、参数、列表元素和列的名称不变，估计值也不变。

### 网站

- 菜单按主题列出教程和专题案例。每页标明所在位置，并链接到上一篇和下一篇；宽屏时正文旁显示全部页面的目录。较长的打印结果默认折叠。

### 文档

- `hindcast_model()` 的帮助页说明，平均绝对比例误差（MASE）的分母取自训练时间步之间的变化，而 Carvalho 等（2021，式 3）使用评估时段的变化。

## ALSCL 2.5.8

### 速度

- 并行计算标准误所核对的 TMB 版本加入 1.9.27。此前的 ALSCL 版本遇到 TMB 1.9.27 时用单核计算标准误，结果相同，但拟合耗时更长。
- 速度指南给出用本版本实测的拟合耗时，涵盖四组模拟案例上的 ACL 和 ALSCL，并与原算法、单核和 `framework = "TMBad"` 比较。在 Apple M2 Pro 上，ALSCL 默认拟合耗时 24 到 48 秒，比 `algorithm = "original"` 快 2.8 到 2.9 倍。

### 文档

- 网站示例现在附有运行结果。打印内容以 `#>` 开头，紧跟产生它的代码行；图放在绘图代码块之后。这些结果由本版本实际运行页面代码得到。复制按钮不会复制结果。
- 北海牙鳕案例改用本版本的结果和耗时。其中两次敏感性拟合未通过 2.5.5 新增的补充量自相关系数区间检查，正文已相应更正。估计值不变。

## ALSCL 2.5.7

### 拟合与不确定性

- 当 t0 接近年龄上限时，优化收尾和标准误计算会缩小差分步长，并用另一种步长复核曲率。Hessian 矩阵不稳定时仍判为未通过。读取旧评估存档时补查非有限估计值以及缺失或无效的标准误。
- 新增可选设置 `options(ALSCL.profile_method = "auto")`，用于计算平均对数补充量的剖面区间。搜索阶段暂缓计算衍生量的标准误，再对两端及有诊断提示的点计算完整标准误。若带符号平方根、参数边界或数值检查结论改变，则按完整方法重新计算。默认仍为 `"full"`，即每个点都计算完整标准误，因为有诊断提示的点较多时，可选方法耗时更长。解读区间前请查看 `attr(result, "profile_info")` 和 `attr(result, "profile_endpoints")`。
- 剖面分析允许使用与优化边界对应的自然尺度取值。若拟合设置为事后补录或模型实现有变，须先在原估计值处重新拟合并重现原目标函数值。未通过数值检查的存档拟合仍可做剖面分析，以便查找原因。自助法校准可识别等价设置，并保留根据调查数据确定初值的规则。
- 自动选择 fork 进程时核对实际使用的 BLAS 和线程设置。拟合前检查 socket 启动阈值。速度指南区分设置的进程数和实际使用的进程数。

### 回溯分析与绘图

- 回溯分析的完整拟合现在默认截至最后一次调查指数为正的时间步，其后的时间步会被去掉并给出警告。如果数据末端有若干时间步没有正的调查指数，Mohn's rho 可能与 2.5.6 不同。设置 `retro_end = "last_step"` 可复现旧版结果。诊断表列出每轮移除的正观测值个数。
- 偏差图用虚线和虚线误差线标出 F 和补充量的预测值。选择部分月份时保留月份标签。调查可捕性图合并仅有数值舍入差异的曲线。比较 F 时检查非有限值和维度不匹配的问题。
- 中英文手册补充说明如何解读未确认的端点和补充量模拟中各项比例的分母。

## ALSCL 2.5.6

### 补充量区间

- `mean_log_R` 的剖面似然区间在必要时会向外搜索到 10 个标准误以外，并在两个端点重新拟合。用 `attr(p, "profile_endpoints")` 查看带符号的似然比统计量平方根、与临界值的偏差和停止原因。仅凭达到搜索上限无法断定区间无界。
- `attr(p, "profile_n")` 记录从首个时间步到最后一次正调查观测的步数。调查期间的缺测保留原有时间间隔。单独追加预测期不会增加步数。
- 使用 `ncores > 1` 时，同一个区间的各批并行拟合共用工作进程。默认仍用单核，两种方式的搜索规则和数值检查相同。
- 自助法校准除核对调查设计外，还核对实际采用的固定参数值和优化边界。旧校准结果缺少这些记录时，请重新运行 `self_test()`。默认区间仍为 Wald 区间。

### 拟合与预测

- 与拟合函数一致，`project_model()` 和留出验证可以用单个元素的矩阵或数组表示恒定的自然死亡率。
- 可选的分块 delta 法计算失败时，程序发出警告，并改用 `TMB::sdreport()`。实际方法和原因见 `fit$sd_info`。若模型输出、所要求的估计值或标准误出现非有限值，拟合未通过数值检查。可查看 `fit$diagnostics$report_ok`。

### 绘图与文档

- 两种捕捞死亡率比较图均要求时间步长相同。热图用虚线框标出预测的 F。种群时间序列比较图注明渔获量和补充量的时间单位。两个模型的月份经过舍入后仍能对齐，包括序列两端。
- 按年龄别和体长别成熟比例计算的 SSB 用不同颜色表示，预测期也能区分。单独一个估计值用点标出。调查可捕性图的长图例会换行。所有图默认不显示网格线。
- 手册补充了相关系数的数值检查、自助法临界值和年龄鉴定资料的图例说明。计时示例用同一份数据比较两种似然算法。

## ALSCL 2.5.5

### 拟合

- 加速拟合中，若参数到达边界且梯度过大、协方差矩阵无效或标准误无效，ALSCL 会用原算法重新拟合。
- `run_alscl()` 新增 `algorithm`。默认值 `"auto"` 下，如果每个体长组和时间步内各年龄的 M 相同，且未使用 `survey_q_age`，调查似然先在每个体长组内把各年龄的数量相加，再计算生长。拟合仍保留完整的年龄和体长别数量供报告使用，`fit$algorithm` 给出所用的计算方式（`"length"` 或 `"original"`）。`algorithm = "original"` 在每次拟合中都逐个年龄计算。在 748 组配对模拟中，两种计算的估计值相差不超过 3.5 × 10⁻⁷，标准误相差不超过 1.1 × 10⁻⁷，97,782 个区间是否覆盖真值的判定全部相同。该算法仅适用于 ALSCL。
- 较快的拟合出错、未通过数值检查，或估计值、标准误不是有限值时，ALSCL 从相同的初值用原来的计算重新拟合一次，原因保存在 `fit$algorithm_fallback` 中。如果拟合未通过检查只是因为参数到达优化器边界或自然取值范围的极限，或相关系数的区间跨越两个极限，且目标函数没有返回 NaN，则不再重新拟合：两种计算的似然相同，会停在同一极限。在下文补充量区间的模拟中，重新拟合的 274 次 ALSCL 拟合都仍未通过检查。
- 估计的相关系数在 logit 尺度上的 95% Wald 区间同时覆盖 -15 和 15 时，即使估计值在范围以内，拟合也未通过数值检查。`diagnostics$wide_correlation_intervals` 列出这些相关系数，`extract_parameters()` 和 `summary()` 不给出它们的标准误和区间，与到达范围极限的相关系数相同。
- 参数（固定或估计）的初值不是有限值时，`run_acl()` 和 `run_alscl()` 报错停止并指出该参数，与 `check_alscl_data()` 和 `simulate_fit()` 原有的做法一致。默认的正相关范围下不能把相关系数固定为 0，因为 `qlogis(0)` 是 `-Inf`；提示信息建议使用 `structure = list(correlation_range = "symmetric")`，并把 logit 值设为 0。
- 使用 `alscl_speed(framework = "TMBad")` 和 `options(ALSCL.delta_method = "blocked")` 时，固定效应与随机效应之间的二阶导数改按 `TMB::sdreport()` 的方法计算。TMBad 的惰性梯度记录原来在这里给出 0。分块计算失败时，拟合给出警告并改用 `TMB::sdreport()`。默认设置（CppAD 和精确 delta 法）不变。

### 补充量

- 程序检查最接近每个有限端点的剖面点。若该点的 |r| 与临界值相差超过 0.001，程序会给出警告。读取旧拟合时也会检查相关系数的区间是否同时覆盖两个实际界限。
- `extract_parameters()` 新增 `mean_log_R_ci = c("wald", "t", "profile", "bootstrap")`、`calibration` 和 `ncores`。只有 `mean_log_R` 的区间改变；估计值、标准误和其他各行与 Wald 表相同。
  - `"t"` 用于固定补充量相关系数的情况，对 n 个时间步把标准误乘以 `qt((1 + conf_level) / 2, n - 1) * sqrt(n / (n - 1))`。
  - `"profile"` 用于估计相关系数的情况，对 `mean_log_R` 的剖面似然求逆。大约 16 次固定 `mean_log_R` 的重新拟合会重新估计其他参数，包括相关系数和过程标准差。似然比带符号平方根的临界值为 `sqrt(n * log(1 + q^2 / (n - 1)))`，其中 `q = qt((1 + conf_level) / 2, n - 1)`；对 n 个标准差未知的独立正态值，它给出均值的 t 区间。在模拟的 12 年 ALSCL 调查中，真实相关系数为 0.25 或 0.6 时，名义 95% 的 Wald 区间分别在 84% 和 81% 的通过检查的拟合中覆盖真值，剖面区间为 95% 和 94%。
  - `"bootstrap"` 从 `calibration` 提供的 `self_test()` 结果取临界值：在 m 次通过检查的重新拟合中，取排序后第 `ceiling((m + 1) * conf_level)` 个学生化误差绝对值。计算区间时，取各次临界值和 Wald 区间所用标准正态分位数中的最大值。覆盖率取决于所选的模拟相关系数：在模拟的 12 年 ALSCL 调查中，以 0.20 和 0.65 校准时，真实相关系数为 0.25 时区间在全部 39 次通过检查的拟合中覆盖真值，为 0.8 时在 36 次中覆盖 32 次。
- `simulate_fit()` 和 `self_test()` 新增 `recruitment_rho`，即 `process = "resample"` 模拟时使用的补充量相关系数；重新拟合仍估计相关系数。`self_test()` 新增 `mean_log_R_ci = c("wald", "t")`，用于覆盖率汇总。

### 输入

- `read_survey_excel()` 遇到表头行以下设为日期格式或含 TRUE、FALSE 的单元格时停止，并指出单元格（例如 `data.CatL!B2`）。此前日期会被读成 Excel 天数（2024 年 1 月 1 日为 45292），并能通过 `check_alscl_data()`。判断依据是单元格格式，45292 这样的数字照常保留。
- `run_acl()`、`run_alscl()`、`check_alscl_data()` 以及 `project_model()`（M）对照模型的年龄组和体长组，检查 M 和 `survey_q` 矩阵的行名，以及按体长或年龄给出的向量（按体长的 M、`survey_q`、`survey_q_age`）的名称。行名重复、顺序错误或不属于模型时停止，并指出第一个不符的行。此前各行按位置套用，连同标签一起重排的矩阵会在没有提示的情况下改变拟合。没有名称或只有描述性名称的矩阵仍按顺序读取。
- `sim_cal()` 和 `sim_data()` 要求 `cv_L` 以及体长型模型的 `cv_inc` 是一个不小于 0 的有限数，手动修改参数列表后同样检查。此前 `cv_inc = -0.3` 会让首个体长组一半的个体在一个时间步内进入末组，模拟结果照常写出且没有警告。
- `minimum` 为正时，`survey_catchability(shape = "dome")` 在缩放前比较每个局部最大值与右尾极限，曲线不再超过 1。此前 `L50 = 10`、`L95 = 30`、`L50_desc = 20`、`L95_desc = 19`、`minimum = 0.7813` 时，体长 19 处为 1.00009。只有一个峰值的曲线不变。
- 对没有保存诊断记录、但保存的梯度为无穷大或 NaN 的拟合，`project_model()` 和 `simulate_fit()` 视为未通过数值检查。此前这类拟合以 "unknown" 状态被接受。

### 重新拟合

- 若 ACL 根据调查数据确定渐近体长初值，回溯拟合和模拟数据的拟合会沿用这一规则，并保留原拟合的参数范围。
- 重新拟合对每个估计参数沿用源拟合的优化器上下界，包括两种 `start` 的 `self_test()`、两种尺度的 `profile_model()`、`extract_parameters(mean_log_R_ci = "profile")` 的剖面区间、`simulate_fit()` 返回的输入列表和 `retro_model()` 的各轮。给 `refit_model()` 新的初值不会改变上下界。此前从估计值出发的重新拟合会丢失拟合由默认初值、M 或数据导出的上下界：M = 1 时初始总死亡率的上界从 2.6 降为 1，自检的重新拟合停在该上界，最大梯度为 43.5。`parameters.L` 或 `parameters.U` 中给出的上下界照旧使用。

### 绘图

- `plot_CatL()` 和 `plot_residuals()` 按时间步分面时，保留以完整精度输入的月份。`plot_compare_F()` 共用坐标轴时，区分原始标签相同的开口体长组和有上下界的体长组。
- 所有观测都被缺测隔开时，`plot_CatL(facet_by = "year")` 不再报错；孤立的观测在图例中归入 Observed。
- `relative_catch()`、`plot_relative_catch()`、`plot_length_at_age()`、`plot_VB()`、`plot_compare_ts()`、`plot_compare_CatL()`、`plot_compare_growth()` 和 `plot_compare_F_ts()` 按不超过一个时间步百分之一的差值把时间对应到拟合的时间步。此前写成三位小数的月份时间（2000.083）会被略去：`plot_relative_catch()` 只保留 12 个月中的 4 个，并除以它们的均值。
- `plot_compare_growth()` 的热图格子从体长组下界画到上界，宽度不等的体长组之间不再有空隙或重叠。
- 按体长的图用拟合的组界标注两端的开口体长组（`"<17.5"`、`">52.5"`），不再取体长组标签中的数字（`"<17"`、`">53"`）。
- `plot_compare_F()` 按各自顺序排列每个 ALSCL 拟合的体长组。
- 年份由一位数变为两位数时（9.75 到 10.25），`plot_retro()` 正确标注季度终端时间步，指出未通过检查的一轮的副标题同样如此。
- 对没有保存输入和设置的拟合，`plot_survey_catchability()` 和 `plot_compare_selectivity()` 读取按体长和时间步的调查可捕性（`log_q_LY`），并画出大于 1 的值。
- 全为预测值的比较图保留模型图例，`plot_compare_ts()` 只显示一个按参数顺序排列的图例。只有一个时间步时，`plot_length_at_age()` 默认按年龄分面，以不同颜色的实心圆区分模型估计值和年龄鉴定资料。使用 `facet_by = "none"` 时，实心圆表示模型估计值，空心三角表示观测值，图注说明两种符号的含义。`plot_compare_metrics()` 对无定义的指标写出 NA。
- 无论 `basis` 取何值，`plot_compare_F_ts()` 遇到时间步长不同的拟合都会停止，因为 F 是每个时间步的速率。

### 文档

- 首页可逐年比较 ACL 和 ALSCL 的估计值与模拟真值，下载数据，并选择单个模型或双模型的 R 示例。函数索引可按任务和关键词筛选。切换语言时保留这些选择。教程中的图片可放大查看。
- 模型原理页和 `extract_estimates()` 的帮助说明，ALSCL 的年龄别 F（`FA`）是由存活推算的汇总量，M 随体长变化时可以为负；模型实际使用体长别 F（`FL`）。
- `extract_estimates()` 和 `relative_catch()` 的帮助以及模型原理页区分由 AR(1) 过程预测的最后一个时间步的 F 与被 `map` 绑定到较早时间步或固定的 F；末期估计的标准误也包含前一个时间步的不确定性。
- 模型原理页给出 `structure = "von_bertalanffy"` 所用的平滑增量，并说明 `Linf` 是渐近体长，个体可以略微超过它。
- 使用 Box-Muller 正态抽样方法时，帮助页不再承诺带种子的模拟结束后会话的随机数照常延续：R 不在 `.Random.seed` 中保存它的第二个正态随机数。
- 帮助说明种群大小、补充量、渔获量和捕捞死亡率图的纵轴包含零，没有负值时从零开始。

## ALSCL 2.5.4

### 统计量与模型比较

- 两次拟合用相同的 map 固定部分过程偏差或让它们取相同值时，`compare_models()` 还会核对该过程固定的标准差和实际使用的相关系数。即使调查指数预测相同，这些值的差异也可能改变 AIC。此时仍报告 AIC 和 BIC，并说明不给出优选的原因。任一时间序列为常数时，两者的相关系数为 `NA`，不再发出警告。
- 两次拟合的过程偏差 map（`dev_log_R`、`dev_log_F`、`dev_log_N0`）、M、体长别调查可捕性（`survey_q`，或 `sel_L50` 和 `sel_L95`）或 `survey_q_age` 不同，或某次拟合没有保存 recipe 时，`compare_models()` 不给出优选。无论 map 如何，目标函数都保留完整过程偏差数组的密度，而调查指数不提供 M 和调查可捕性的信息，所以 AIC 不能在这样的拟合之间做选择。这时 AIC 和 BIC 照常报告，`eligible` 为 `FALSE`，`issues` 指出不同之处，打印的结论也说明这一点，例如 `Delta AIC = 6.83 (no preference: the fits differ in M, which AIC cannot compare; see comparison$issues)`。用默认设置拟合的 ACL 和 ALSCL 仍照常比较。
- `compare_models()$fit_metrics` 以完整精度保存数值（2.5.3 保留 4 位小数），所以像 8.4 × 10⁻⁶ 这样很小的 MSE 不再显示为 0。只有打印的表保留 4 位有效数字，表下一行说明 `SD_log_resid` 是对数残差相对其均值的样本标准差。
- `log_cv_len` 或 `log_cv_grow` 低于 -9 时，变异系数实际上已到极限，数值检查判拟合不通过。`issues`、`limit_parameters` 和 `advice` 指出该参数，建议用 `map` 把它固定。
- `diagnose_model()` 打印的说明也解释 Explained Variance Score 和 Max Error。
- `diagnostic_metrics()` 和 `diagnose_model()` 先接受调查指数表，再接受拟合结果。拟合结果放在前面，或用输入列表代替调查指数表时，它们报错停止，并给出参数顺序正确的调用，例如 `diagnostic_metrics() takes the survey index table first and the fit second: diagnostic_metrics(x$data.CatL, fit).`；2.5.3 中 `diagnostic_metrics(fit)` 给出的是“data.CatL must contain length labels and time columns.”。
- `compare_models()` 摘要中的“Model Type”行给出每次拟合的模型（ACL 或 ALSCL）；2.5.3 在这一行重复两列的标签，例如两次 ACL 拟合标为“M 0.2”和“M matrix”时显示这两个标签。对保存时没有 `converge` 元素的拟合，“Convergence”行从拟合的 `opt` 元素中取 `nlminb()` 的信息，例如“code 1, iteration limit reached without convergence”，拟合中没有这条信息时只给出代码；2.5.3 在这一行重复代码，例如“code 1, 1”。

### 拟合与工作流函数

- 并行工作进程无法启动或初始化失败时，错误信息保留具体原因，并给出单核重试方法。`run_acl()` 和 `run_alscl()` 还会显示本次拟合的 `nstarts`，避免只修改 `ncores` 时减少初值组数。
- ACL 的 map 固定 `log_Linf` 而未指定其值时，回溯分析各轮都使用完整调查数据确定的值。删去末尾时间步不再改变固定的渐近体长。
- 手动修改 `initialize_params()` 返回的参数后，`sim_cal()` 会检查 `t0` 是否小于 `rec.age`。`sim_data()` 读取 `observation_error` 和 `random_numbers` 时不区分大小写。选项有误时会在抽样和写文件前停止。
- `nlminb()` 在尝试的点上遇到目标函数为 NA 或 NaN 时，每次都给出警告“NA/NaN function evaluation”。`run_acl()` 和 `run_alscl()` 不再显示这些警告；拟合把所有初值合计的次数保存在 `nan_evaluations` 中，未通过数值检查的拟合的提示信息和所有初值都失败时的报错给出这个次数。估计值不变。`retro_model()`、`hindcast_model()`、`fit_scenarios()` 和 `sim_model()` 记录的警告中也不再有这条警告。
- 接受单个拟合的函数，例如 `extract_estimates()`、`refit_model()`、`self_test()`、`profile_model()` 和各绘图函数，收到工作流函数的结果时报错停止，并指出它是什么结果，例如 `fit is the result of a retrospective analysis (retro_model(), retro_acl() or retro_alscl()), not one fit, and cannot be used here.`。`save_assessment()` 还说明这样的结果要用 `saveRDS()` 保存。这些函数按完整名称匹配列表元素：2.5.3 因为 `fit$error` 匹配到回溯分析结果中的 `errors` 元素，把这样的结果当作失败的拟合。
- 某一折留出的时间步没有正的调查观测时，这一折对评分没有贡献；`hindcast_model()` 对此给出警告，并指出这些折的预测起点。这些折仍保留在 `diagnostics` 中。
- `project_model()` 接受与未来时间相差不到一个时间步的百分之一的未来 F、体重和成熟比例矩阵列名，规则与调查表相同，所以写成三位或更多小数的月度列名（例如“2001.083”）可以使用。投影多于一个时间步时，每个未来时间步一列的未来 `M` 矩阵，其列名也按同样的规则检查；2.5.3 不检查这些列名。与未来时间不符或不是数字的列名报错停止，提示信息指出该矩阵、第一个这样的列及其未来时间，例如 `weight column names must match future times: column 1 is named 2017 and the future time is 2020. Name each column by its future time, to within one hundredth of a time step, or remove the column names.`；2.5.3 写作“weight column names must match future times.”。
- `nlminb()` 以非零代码停止、但拟合通过数值检查时（例如 `nlminb()` 在迭代上限处停止，之后收尾优化达到了它的梯度容差），拟合不再有“nonzero raw optimizer code”这条问题。新元素 `diagnostics$notes` 给出 `nlminb()` 的代码和信息，`silent = FALSE` 的拟合会打印它，例如 `Fit note: nlminb() stopped with code 1 (iteration limit reached without convergence). The optimizer refinement then reached its gradient tolerance, with a maximum absolute gradient of 2.97 x 10^-11, and the fit passes the numerical checks, which do not use the optimizer code.`；2.5.3 打印的是 `Fit diagnostics: nonzero raw optimizer code`。对这样的拟合，`summary()` 在“Numerical checks: passed”下不列出问题，并在 `notes` 中保存这条说明，没有保存诊断结果的拟合也是如此。打印的摘要把说明写在数值检查表下方以“Note:”开头的一行中；2.5.3 把关于未列出的固定参数的说明打印在参数表之后。`diagnose_model()` 在拟合的数值检查之后打印这条说明。最大绝对梯度在所有打印的地方都采用这条说明的写法，保留四位有效数字（说明中为三位）：对 `YTF_example` 的 ACL 拟合，`diagnose_model()` 打印 `Maximum absolute gradient: 5.606 x 10^-9`，2.5.3 打印的是 `5.605599e-09`；`diagnose_model()` 打印的表、打印的摘要中的数值检查表，以及 `compare_models()` 的“Max |Gradient|”行和关于数值检查的语句都写作“5.606 x 10^-9”，2.5.3 写作“5.606e-09”。R 写出时不带指数的值（例如 0.01235）保持这种写法。`compare_models()$summary` 的“Max |Gradient|”行保存的是这样的文字；`compare_models()$fit_diagnostics` 和 `diagnose_model()` 返回的表保存数值。这样的拟合在 `fit_scenarios()$status` 和 `retro_model()$fit_diagnostics` 中的 `issues` 为空。未通过数值检查的拟合，第一条问题给出代码和信息，例如“nlminb() stopped with code 1 (false convergence)”，取代“nonzero raw optimizer code”。`project_model()` 和 `simulate_fit()` 判断没有保存诊断结果的拟合时不再使用优化器代码：只有当这样的拟合最大绝对梯度不小于 0.001、Hessian 不正定，或有参数处于优化器边界或自然尺度边界时，这两个函数才拒绝它（`allow_failed_fit = TRUE` 时除外），`project_model()` 的帮助也这样说明；其他情况下接受它，并把源拟合的状态记为“unknown”。2.5.3 还拒绝优化器代码不为 0 的所有这类拟合。源拟合未通过数值检查时，`project_model()` 报错停止：`The source fit failed the numerical checks. Review summary(fit); set allow_failed_fit = TRUE only for an exploratory projection.`；2.5.3 写作“failed the numerical checks (diagnostics$numerical_ok = FALSE)”，对没有诊断结果的拟合也是如此。
- `fit_scenarios()` 以 `ncores = 1` 和 `output = FALSE` 拟合每个情景。情景中与此不同的 `ncores` 或 `output` 设置，以及 `...` 中与此不同的 `output` 设置，都不会使用，现在会给出警告，例如 `fit_scenarios() fits every scenario with ncores = 1 and output = FALSE, so these settings are not used: output in the common overrides; ncores and output in scenario "out". The ncores argument of fit_scenarios() sets the number of workers, each fitting one scenario. To save the tables and plots of one scenario, fit it with run_acl() and output = TRUE.`；2.5.3 不给警告就不用这些设置。
- 拟合使用的按年龄和时间步的 M 矩阵各列相同（即各时间步的死亡率相同）时，`project_model()` 在 `M = NULL` 下沿用拟合的按年龄的自然死亡率；2.5.3 只要该矩阵多于一列，就给出“The fitted natural mortality rate varies over time, and no value is carried forward.”并停止。未来 `F` 的形式不对时，提示信息给出两种可接受的形式，例如 `F must be one finite nonnegative value per future time step (4) or a finite nonnegative matrix with 15 rows (one per age class) and 4 columns.`（ALSCL 为每个体长组一行），2.5.3 写作“F must be a finite nonnegative 15-by-4 matrix.”。长度不对的向量 `M` 给出 `M has 23 values. M must be a single number, one value per future time step (4), or a matrix with 15 rows (one per age class) and 4 columns (one per future time step) or one column.`，2.5.3 对只有一个 M 的拟合写作“M must be finite and nonnegative, with one value or one per future time step.”，对按年龄或按体长给出 M 的拟合以“M must be finite and nonnegative:”开头；用按体长的 M 拟合的 ALSCL 还会加上 `To keep the fitted natural mortality rate by length, use M = NULL.`。未来只有一个时间步时，提示信息写作“a matrix with 15 rows (one per age class) and one column”。
- `check_fit()` 先检查参数 `fit`，所以提示信息给出 `fit`，例如 `fit is a failed fit without estimates and cannot be used here. Fit error: ...` 和 `Observed data are unavailable; retain fit$observations when saving a fit.`；2.5.3 给出的是 `object` 或 `model_result`。`residuals()` 和 `nobs()` 在这些提示信息中给出它们的参数名 `object`，例如 `Observed data are unavailable; retain object$observations when saving a fit.`，2.5.3 给出的是 `model_result`。任一模型是失败的拟合或工作流函数的结果时，`plot_compare_ts()`、`plot_compare_growth()`、`plot_compare_F()`、`plot_compare_F_ts()` 和 `plot_compare_selectivity()` 也像其他接受单个拟合的函数一样报错停止，例如 `Model 2 is a failed fit without estimates and cannot be used here. Fit error: ...` 和 `Model 1 is the result of a retrospective analysis (retro_model(), retro_acl() or retro_alscl()), not one fit, and cannot be used here.`。在 `plot_compare_ts()` 和 `plot_compare_growth()` 中，2.5.3 用图例中的名称（例如“ACL (2) is a failed fit”）或 `model2` 指称失败的拟合，对工作流函数的结果则给出其他提示信息，例如“Model 1 must contain finite, increasing year metadata.”。`fits` 的某个元素是工作流函数的结果或多个拟合的列表时，`summarize_simulations()` 报错停止，例如 `fits[["rep_2"]] is a list of 2 fits (for example from sim_model(), sim_acl() or sim_alscl()), not one fit, and cannot be used here.`；失败记录仍计为拟合错误。
- 读取含 `fit_args` 或 `fit_config` 的输入列表的函数（包括拟合函数），在输入列表顶层的 `parameters` 只含模型参数名（即 `create_parameters()` 列出的名称）时给出警告，因为这些初值不会使用：`x$parameters is not used in fitting; put starting values in x$fit_config$acl$parameters.`（ALSCL 为 `x$fit_config$alscl$parameters`）。2.5.3 不给警告就忽略它们。`YTF_example` 在 `parameters` 中保存模拟设置，不会引起警告。
- 关于输入列表 `fit_args` 中已弃用参数 `len_lower` 和 `len_upper` 的警告给出所调用的函数，如 `check_alscl_data()`、`inspect_parameters()`、`hindcast_model()`、`fit_scenarios()`、`save_assessment()` 或 `retro_model()`（`retro_acl()` 调用的就是它），提示信息例如 `check_alscl_data(): arguments 'len_lower' and 'len_upper' are deprecated and will be removed. ...`；2.5.3 无论调用哪个函数都给出 `run_acl()`。
- 必须是一个数的设置，提示信息改为三种形式：`<name> must be one finite number.`、`<name> must be one finite number at least <lower>.` 和 `<name> must be one finite number above <lower>.`，例如 `M must be one finite number at least 0.` 和 `growth_step must be one finite number above 0.`；2.5.3 写作 `M must be finite and >= 0`。按旧信息文字匹配的脚本需要改用新的写法。
- 诊断、模拟和绘图函数的输入错误现在会指出应修正的参数。无法计算标准误时，拟合会报告原因，数值检查也会标记为未通过。无法保存图时，警告会给出文件名。
- 并行计算标准误或细化优化结果时，如果子进程失败且只返回错误文字，函数也能改用串行计算。
- `VB_func()` 逐个值检查参数：值不是有限数（包括 NA）、`Linf` 或 `k` 不为正，或某个参数的值个数既不是 1 也不等于最长参数的值个数时，报错停止，例如 `Linf has 2 values and age has 4; each argument must have one value or as many values as the longest argument.`。2.5.3 会循环使用较短的参数，对缺失值返回 NA，`age` 为空时返回空向量，后者现在也会报错。因此，调用 `VB_func()` 的 `nls()` 拟合在试探步使 `Linf` 或 `k` 不为正时会停止。
- `q_surv_L95` 不大于 `q_surv_L50` 时，`initialize_params()`、`sim_cal()` 和 `sim_data()` 报错停止：`q_surv_L95 must be greater than q_surv_L50; sim_model() cannot fit replicates with a decreasing survey catchability curve.`；2.5.3 会模拟随体长下降的调查可捕性。`Linf` 或 `vbk` 不是正数、或 `t0` 不是有限数时，`sim_cal()` 和 `sim_data()` 也报错停止，例如 `vbk must be one finite number above 0.`；`initialize_params()` 在 `burn_in must be smaller than nyear.` 中给出它自己的参数名，2.5.3 给出的是 `sim_year`。自然死亡率不是一个数时，`initialize_params()`、`simulate_example_data()`、`sim_data()` 和 `sim_model()` 的提示信息说明 `run_acl()` 和 `run_alscl()` 接受按年龄和时间步给出的死亡率（矩阵），只有 `run_alscl()` 接受按体长给出的死亡率（向量）；2.5.3 说这两种形式两个函数都接受。
- `create_parameters(species = "?")` 打印的预设列表末尾改为 `Use species = NULL for the defaults without a preset; for ACL, bounds = "wide" gives the wider bounds of ALSCL for five parameters.`，2.5.3 把不带预设的默认值称为“generic wide-range defaults”。
- `alscl_speed_info()` 改用帮助页的术语，写作“the optimizer refinement can change estimates at numerical precision”，不再写“the optimizer finishing step”。
- 提示信息、`compare_models()` 的打印输出和帮助页与教程一样，把 ACL 拟合的 `report$pla`（给定年龄时各体长组的概率）称为年龄-体长概率矩阵；2.5.3 称之为 age-length key，这是由年龄鉴定资料得到的年龄-体长换算表的名称。ACL 拟合的报告中缺少该矩阵或年龄别尾数时，`length_at_age()` 报错停止：`The ACL report must contain the age-length probability matrix (pla) and numbers at age (NA).`；无法计算年龄别生物量时，`ssb_at_age()` 报错停止：`Biomass at age of this ACL fit is unavailable: it needs numbers at age, the age-length probability matrix and the weight at length used in the fit (a live TMB object or a stored recipe). Supply weight at age in weight.`。提示信息和帮助页与函数参考一样，把 ALSCL 拟合的 `report$NLA` 称为体长和年龄别尾数。`length_at_age()` 和年龄别平均体长图报错停止时给出 `The ALSCL report must contain numbers at length and age in each time step (NLA).` 或 `The numbers at length and age do not match the ages and time steps of fit, or are not finite.`；2.5.3 的这些信息写作“numbers by length, age and time step”。两次拟合都无法计算年龄别平均体长时，`compare_models()` 打印 `Not available: the fits do not hold numbers at length and age or an age-length probability matrix.`；2.5.3 写作“numbers by length and age or an age-length key”。
- TMB 低于 1.9.25 而 RcppEigen 为 0.5.0 或更高版本时，如果模型模板编译失败，报错信息保留 `TMB::compile()` 报错的第一行，并给出两个版本和解决办法，例如 `TMB 1.9.17 could not compile the model templates with RcppEigen 0.5.0.1-1, which uses Eigen 5. Update TMB to 1.9.25 or later. Where that is not possible (Windows with R 4.1 to 4.2.2), install RcppEigen 0.3.4.0.2 with remotes::install_version("RcppEigen", "0.3.4.0.2"). Then restart R and fit again.`。2026 年 12 月 3 日发布到 CRAN 的 RcppEigen 0.5.0.1-1 改用 Eigen 5。用它编译时，TMB 1.9.21 及更早版本在自身的头文件中出现编译器错误，第一次拟合原来停在这些错误和 `Compilation failed` 上，看不出原因。`TMB::compile()` 的其他错误不变。README 和安装页说明，使用 RcppEigen 0.5.0 或更高版本时，TMB 必须是 1.9.25 或更高版本。在 Windows 上使用 R 4.1 至 4.2.2 时，安装页先安装 RcppEigen 0.3.4.0.2，再安装 TMB 1.9.21；故障排除表新增了这条提示信息的一行。

### 绘图

- 预测时间步（最后一个时间步，以及从最后一个有调查观测的时间步起的每个时间步）的渔获量和捕捞死亡率与估计值画法不同。`plot_catch()`、`plot_fishing_mortality()` 和 `plot_relative_catch()` 把它们画成虚线和空心点，在一个时间步的面板中画成虚线，或画成颜色较浅、轮廓为虚线的柱；`plot_compare_ts()` 和 `plot_compare_F_ts()` 中两个模型已用线型区分，所以画成点线和空心点。图注说明这一点，`return_data = TRUE` 返回的数据在 `extrapolated` 列中标出这些时间步。估计部分和预测部分是不同的图层，所以读取 `p$layers[[1]]` 的代码只得到估计部分。
- 最后一个有调查观测的时间步之后的产卵生物量、生物量、丰度和补充量（`extract_estimates()` 把它们标为外推）也按预测值绘制。`plot_SSB()`、`plot_biomass()`、`plot_abundance()` 和 `plot_recruitment()` 把这些时间步画成虚线和空心点，或画成颜色较浅、轮廓为虚线的柱；`plot_SSB_Rec()` 画成空心点；`plot_compare_ts()` 画成点线和空心点。图注说明这一点，`return_data = TRUE` 返回的数据带有 `extrapolated` 列。最后一个时间步有调查观测的拟合（例如 `YTF_example` 的拟合）画法不变。
- 没有给出 `facet_ncol` 或 `facet_nrow` 时，默认分面布局的行数不会多于列数。例如 21 个面板排成 6 列 4 行（2.5.3 为 3 列 7 行），33 个面板排成 6 列 6 行（原为 3 列 11 行）。
- 全局 `x_breaks`（`acl_theme_set(x_breaks = )`）在时间轴上与以前一样，至少一个刻度落在轴上时使用；在年龄轴和体长轴上，只有落在轴上的刻度至少跨越轴长一半时才使用；从不用于数值轴，例如 `plot_SSB_Rec()` 的产卵生物量轴。因此年份刻度不再标在产卵生物量轴上，1、3、5 这样的年龄刻度也不再标在 5 到 49 的体长轴上。`plot_pla()` 例外：与以前一样，只要全局设置的所有取值都是年龄组的位置，它就使用该设置。
- `plot_residuals(resid_cap = )` 只截断画出的点和线，趋势线按原始残差拟合。`return_data = TRUE` 时 `residual` 为残差（2.5.3 返回截断后的值），新增的 `residual_drawn` 列为画出的值。没有观测的面板采用其他面板的横轴范围。
- 年龄轴与时间轴标出第一年和最后一年一样，标出第一个和最后一个拟合年龄，两者之间按固定间隔标注，其余拟合年龄只画不带标签的刻度。这适用于年龄别 F、`plot_VB()`、`plot_compare_growth()` 的两个面板、按年龄的 M 的 `plot_natural_mortality()` 和 `plot_survey_catchability(type = "age")`。图谱中年龄别 F 的标签为 1、5、10 和 15+，2.5.3 为 3、7、11 和 15+。两次拟合的年龄组不同时，`plot_compare_growth()` 也按这一规则标注，2.5.3 用的是 ggplot2 的默认刻度，例如 4、8 和 12；`ref_data` 或年龄鉴定资料的年龄超出最后一个年龄组时，生长面板的标签一直标到画出的最大年龄，2.5.3 只标到末组（15+）。
- `plot_VB()` 在各种画法下都标出年龄轴上的第一个和最后一个年龄，包括 ACL 拟合的曲线（`YTF_example` 为 1 和 15+）和月度时间步的拟合（第一个年龄为 0.08）。
- 年和季度以外的时间步用小数标注，同一序列的各标签小数位数相同：月度时间步为“2000.00”、“2000.08”……“2000.92”，半年时间步为“2000.0”和“2000.5”（2.5.3 为“2000”和“2000.5”）。按月划分的 24 个年龄组标为“Age 0.08”到“Age 2.00+”，年龄轴标为 0.08、1 和 2+。年份和季度的标签不变，年龄为 0.25 的倍数时标签也不变。
- 时间步短于一年、跨度不到两年的序列按时间步标注，第一个和最后一个时间步都有标签：六个季度标为“2000 Q1”到“2001 Q2”，2.5.3 只在每年开始处标注（“2000”）。分面图中网格的空格上方的面板画出倾斜的这类标签时（例如 `plot_compare_ts()` 画两年的季度序列，五个面板排成三列），该面板所在列与左侧一列之间的间距按需要加宽，使该面板的第一个标签不伸入左下方的面板。
- 时间轴在数据的第一个时间步之前和最后一个时间步之后不画次刻度，无论坐标轴在数据之外扩展多少。对 2000 到 2019 年的数据，2.5.3 在绘图图谱各体长组的调查指数图的 1999 年和 2020 年处、F 偏差图的 1998、1999、2020 和 2021 年处都画了次刻度。
- 画点的图只在有点的一端加宽横轴，使点不被面板边框截断；因此只位于最后几个时间步的点，例如 `plot_retro()` 中标出各轮最后一个估计值的点和预测时间步的空心点，不会在第一个时间步之前加宽横轴。2.5.3 在两端都加宽，从 2.5.3 绘图图谱中的回溯分析图可以看到这一点。
- 体长标签为区间时，`check_fit()` 的热图和 `plot_compare_residuals()` 的箱线图把开口的第一个和最后一个体长组标为 `<20` 和 `>55` 这样的形式，与其他图相同。
- 图例位于下方或上方（默认）时，`plot_compare_F()`、`plot_compare_growth()` 热图和 `plot_pla()` 的色标长 2.5 英寸，最多有五个互不接触的标签。数据只有五个体长组时，`plot_compare_F()` 的标签为 0.2、0.4 和 0.6，不再是 0.2 到 0.7 六个相互接触的标签；`YTF_example` 的标签不变。
- `plot_length_at_age()` 中数值不随时间变化（变化范围小于其大小的 0.1%）的面板，在各面板有各自的纵轴时（例如默认的 `facet_scales = "free"`），纵轴范围为该值上下各 5%，只在该值处标一个标签；共用一个纵轴的面板保持原样。ACL 拟合在种群口径下的每个面板都是这样；调查可捕性不随时间变化时，ACL 拟合在调查口径下的每个面板也是这样。这些面板的标签小数位数相同，使最大值有四位有效数字，例如“47.80”与“47.21”并列。
- 在 `acl_figure_size()` 建议的图宽下放得下时，`plot_pla()` 标出每个年龄组；放不下时，每 k 个年龄组标一个，k 为标签放得下的最小步长（按月划分的 24 个年龄组为 2，36 个为 3，60 个为 4），第一个和最后一个年龄组都有标签。最后一个年龄组的标签超出面板时，右侧的边距会加宽。`YTF_example` 的 15 个年龄组仍全部标注。
- `plot_retro()` 中某个面板的 Mohn's rho 不予给出时，面板只写 `Mohn's rho not available`，图注给出有效的轮数，例如 `Mohn's rho is not available (2 of 3 peels valid); see the fit diagnostics.`。2.5.3 把轮数和查看诊断的提示也写在面板中，面板较窄时文字会被截断。
- `plot_SSB_Rec()` 的产卵生物量轴与补充量轴一样使用千位分隔符（“28,000”）；相邻标签会相互接触时，自动刻度减少：把 `YTF_example` 的 ACL 拟合的产卵生物量乘以 10,000 后，该轴有 400,000 到 800,000 共 5 个标签，2.5.3 为 10 个。`x_breaks` 给出的刻度照原样使用。
- `plot_retro()` 中列出未通过数值检查或没有返回估计值的拟合的副标题，按递增顺序列出这些拟合的末端时间步，例如 `The fits with terminal years 2016 and 2017 failed the numerical checks.`，2.5.3 写作“2017, 2016”。副标题按 `acl_figure_size()` 为该面板布局建议的图宽换行（一列面板为 8 英寸，多列为 10 英寸），不再被截断，“2019 Q4”这样的季度标签不会拆到两行。`rho_digits` 必须是 0 到 10 的整数（`rho_digits must be one whole number from 0 to 10, for example 3.`），`plot = TRUE` 时 `retro_model()` 在第一次拟合之前检查它；2.5.3 接受 2.5 或 11 这样的值，NA 则在 `sprintf()` 内部出错。`colors` 中不是颜色的值会在提示信息中列出，例如 `colors must be color names or codes, not "nope".`。有拟合未通过数值检查时，末端时间步的图例（“Terminal year”或“Terminal period”）排在前面，位于“Numerical checks”图例上方；2.5.3 中“Numerical checks”有时在前，有时在后，取决于数据。
- `acl_save_plot()` 检查文件是否已写入，未写入时报错停止：`The figure was not written to <file>.`。R 会话不使用 UTF-8 且路径含非 ASCII 字符时，提示信息还说明：安装了 ragg 时，`ggplot2::ggsave()` 用于 PNG、JPEG 和 TIFF 文件的 ragg 设备无法打开这样的路径；并说明如何保存：以 UTF-8 区域设置启动 R，保存到只含 ASCII 字符的路径，或传入 grDevices 的设备，例如 `device = grDevices::png`。2.5.3 在没有写出文件时不报错。
- `plot_compare_F(palette = )` 接受调色板名或 viridis 选项的唯一缩写，不区分大小写，例如用 `"lan"` 表示 `"lancet"`；其他值报错停止：`palette must be one of "default", "npg", "aaas", "nejm", "lancet", "jama", "magma", "inferno", "plasma", "viridis", "cividis", "rocket", "mako", "turbo", "A", "B", "C", "D", "E", "F", "G", "H" in any letter case, not "zzz".`。2.5.3 把其他值都交给 viridis，viridis 给出警告并使用默认颜色。
- 在 `style = "classic"` 下设置 `title_color = "quantity"` 时，种群大小、捕捞死亡率、补充量和渔获量图的标题取全局 `line_color`，即其线或柱的默认颜色，因为这一样式没有按量设定的颜色；标题颜色必要时加深，使其与白色的对比度不低于 4.5 比 1，绘图调用中给出的 `line_color` 不改变标题颜色。2.5.3 中这些标题保持黑色。
- `x_angle` 为负时，倾斜的刻度标签以刻度线为起点，图右侧的边距加宽以容纳最后一个标签；2.5.3 按正角度的方式对齐这些标签，即以刻度线为终点。90 度和 -90 度的竖直标签以刻度线为中心；2.5.3 把 90 度的标签放在刻度线右侧。
- 图例在面板左侧或右侧时，`acl_figure_size()` 把图例的宽度加到建议的图宽上，使面板与图例在下方时一样宽；2.5.3 在两种情况下建议相同的图宽，图例在侧面时面板较窄。图例在左侧或右侧时，`plot_compare_residuals()` 和 `plot_compare_metrics()` 与其他图一样把图例键排成一列；2.5.3 把它们排成一行。图例在左侧时，`plot_compare_metrics()` 的面板标题从各自面板的左缘起始，不与图例重叠。
- `plot_compare_residuals()`、`plot_compare_CatL()` 和 `plot_compare_metrics()` 的 `legend_pos` 接受 `acl_theme_set()` 中 `compare_legend_pos` 的六个取值（`"bottom"`、`"top"`、`"left"`、`"right"`、`"none"` 和 `"inside"`），不区分大小写；其他值（例如拼错的名称或数字）报错停止：`legend_pos must be one of "bottom", "top", "left", "right", "none", "inside" in any letter case, not "bottm".`，值为数字时信息在“in any letter case.”处结束；名称拼错时，2.5.3 画出的这些图没有模型的图例。取 `"inside"` 时（无论在调用中给出还是在 `compare_legend_pos` 中设定），各面板共用一个图例的 `plot_compare_residuals()` 和 `plot_compare_metrics()` 按 `"bottom"` 放置这个图例；2.5.3 画出的这两张图没有图例。这三个函数和 `acl_theme_set()` 的帮助列出这些取值。
- 与线一样，`plot_deviance()` 在超过四个面板的分面中把点画得较小：全局 `point_size` 保持默认值 2.5 时，5 到 12 个面板的分面中点的大小为它的三分之二，更多面板时为一半，使点不遮住线。因此不给出 `point_size` 时，ACL 对 `YTF_example` 的拟合（15 个面板）和 ALSCL 拟合（23 个面板）的 F 偏差图中，点的大小为 1.25 而不是 2.5。调用中给出的 `point_size`，或用 `acl_theme_set()` 设为默认值以外的值，照原样使用。
- `plot_natural_mortality()` 对 M 的每种形式都检查 `facet_scales`，例如 `facet_scales must be one of "fixed", "free_x", "free_y", "free" in any letter case, not "bad".`；2.5.3 在 M 没有面板时忽略错误的值。
- 只含一部分的 `plot_self_test()` 图（`what = "series"` 或 `"parameters"`）与含两部分的图一样，标题和副标题从图的左边缘开始，在默认尺寸下副标题不再被截断。
- `plot_compare_metrics()` 的 R 平方面板不标注大于 1 的值，1 是 R 平方的最大可能值：R 平方都不为负时，坐标轴标为 0、0.2、0.4、0.6、0.8 和 1。
- 参数取其他值时，`plot_compare_ts()` 以 `return_data must be TRUE or FALSE.`、`plot_compare_growth()` 以 `show_points must be TRUE or FALSE.` 报错停止；2.5.3 给出的是 R 本身的错误，例如“invalid 'y' type in 'x && y'”。`plot_compare_ts()` 对未知量的提示信息列出它接受的名称：`Available, in any letter case: SSB, R or Rec, B or biomass, N or abundance, CN or catch, and CB.`，帮助页也说明这些名称。
- 拟合的体长标签没有让每个体长组各有自己的标签时，画按体长组的量（`type` 为 `"NL"`、`"BL"`、`"SBL"` 和 `"CNL"`）的 `plot_abundance()`、`plot_biomass()`、`plot_SSB()` 和 `plot_catch()`，为 ALSCL 拟合的每个体长组各画一个面板的 `plot_deviance(type = "F")`，对 ALSCL 拟合取 `type = "year"` 或 `"length"` 的 `plot_fishing_mortality()`，以及取 `facet_by = "length"` 的 `plot_CatL()`，都报错停止，提示信息给出体长组数并说明怎么做，例如对 `YTF_example` 的拟合为 `model_result$len_label must give each of the 23 length bins its own label; use the len_label that run_acl() or run_alscl() stored in the fit.`。`plot_compare_F()` 对这样的 ALSCL 拟合也报错停止，提示信息写出该拟合的名称，例如把对 `YTF_example` 的 ALSCL 拟合与 ACL 拟合比较时为 `The len_label of ALSCL must give each of the 23 length bins its own label; use the len_label that run_acl() or run_alscl() stored in the fit.`。2.5.3 中前五个函数写作“model_result$len_label must identify every length group uniquely.”，`plot_fishing_mortality()` 写作“len_label must identify the rows of report$FL uniquely.”，`plot_CatL()` 写作“Length labels must identify every matrix row uniquely.”，`plot_compare_F()` 写作“ALSCL length labels must match the F matrix rows and be distinct.”。拟合没有 `len_label` 时，`plot_abundance()`、`plot_biomass()`、`plot_SSB()`、`plot_catch()` 和 `plot_CatL()` 以新的提示信息报错停止，`plot_deviance()`、`plot_fishing_mortality()` 和 `plot_compare_F()` 则把各体长组依次命名为 L1、L2 等，与 2.5.3 相同。
- 虚线等非实线的图例键足够宽，能显示线型的样式：每条图例线以一段线开始，至少经过线型的一个完整周期，并在一段线的末端结束，所以虚线的图例显示一段线、一段间隔和一段线，同一图例中的各条线在同一位置结束。中间有点的图例键至少经过两个周期。这适用于 `plot_retro()` 中未通过数值检查的拟合，`plot_compare_ts()`、`plot_compare_residuals()`、`plot_compare_growth()`、`plot_compare_CatL()`、`plot_compare_selectivity()` 和 `plot_compare_F_ts()` 中的模型，`plot_SSB(maturity_at_age = )` 的两条产卵生物量序列，以及 `plot_VB(parameter_curve = TRUE)` 中由生长参数算出的虚线曲线；选用虚线线型时，还适用于有年龄鉴定资料或有这条曲线的 `plot_VB()`、按年龄组分面板且有年龄鉴定资料的 `plot_length_at_age()`、`plot_CatL()` 以及有报告渔获量的 `plot_relative_catch()` 中的线。2.5.3 按 ggplot2 的默认宽度画这些图例键，`plot_SSB()` 的图例键宽 1.2 cm。这一宽度设在图的主题中（`legend.key.width`），所以图中每个图例的键都取这一宽度；之后加到图上的 `theme(legend.key.width = )` 会改变它，之后加到图上的完整主题（例如 `theme_bw()`）会把它换成该主题的宽度，之后加到图上的 `guides()` 则保留它。
- `plot_compare_growth()` 中，模型和参考曲线的图例排在年龄鉴定资料的图例键之前。有参考曲线（`ref_data`）且图例在面板下方或上方时，图例键排成一列，因为参考曲线的名称较长，排成一行时比 `acl_figure_size()` 给出的图宽下的左侧面板还宽；对这种布局，`acl_figure_size()` 现在建议更高的图。
- `plot_compare_growth()` 现在用精确导数对年龄和体长观测值拟合 von Bertalanffy 参考曲线，避免因 `t0` 的估计值接近零而出现数值导数奇异的问题。当观测值恰好位于曲线上时，也可以拟合参考曲线。如果默认初值导致拟合失败，函数会根据观测年龄和体长重新选择初值，再拟合一次参考曲线。`nls_start` 可保留默认值，也可给出分别名为 `Linf`、`k` 和 `t0` 的三个有限数，顺序不限。参考曲线无法拟合或绘制时，警告会说明原因。
- 有年龄鉴定资料时，`plot_length_at_age(facet_by = "none")` 的图注把点的默认名称写成小写，即 `Lines show the model and points show age readings.`，2.5.3 写作“points show Age readings.”；`observed_name` 中给出的名称照原样使用。除非主题键 `legend_position` 另有设定，这张图的年龄组图例在 `style = "classic"` 下也放在面板下方，2.5.3 把它放在右侧；图例在左侧或右侧时，图例键排成每列最多 20 个的列，2.5.3 仍排成每行最多十个的行。
- `plot_VB()` 不画置信区间时给出的警告改写为“no interval is drawn”，2.5.3 写作“drawing the estimate only”，例如 `A growth confidence interval needs at least one estimated growth parameter (Linf, k or t0) and a finite full parameter covariance matrix; no interval is drawn.` 和 `The model reports no standard error for mean length at age from the fitted numbers; no interval is drawn. For the interval that plot_VB(se = TRUE) drew before version 2.4.4, add parameter_curve = TRUE: it draws the curve computed from Linf, k and t0 with its interval.`。`plot_VB()` 的帮助页也这样说明。

### 读取数据

- `read_survey_excel()` 现在能识别 XML 属性跨行或使用单引号的 Excel 错误单元格。公式未保存计算结果时，程序会指出工作表和单元格，避免把这些观测误作缺失值。已保存的零值仍保留为零。无法检查 `.xlsx` 或 `.xlsm` 工作簿时会发出警告。
- `read_survey_csv()` 会指出缺少字段的行和含数值却没有列名的列，避免观测落入错误的时间步。表格末尾的空行和空列无论有多少都会删除，重复的表头仍会报错。
- 按时间步给出的 `M` 或 `survey_q` 矩阵只要有一列以数字标明时间，所有列就都必须与调查时间步对应。没有列名或仅有描述性列名的矩阵仍按列序读取。
- 与规则网格相差不到一个时间步的百分之一的时间标签会被接受，并按网格读取，所以写成三位或更多小数的月度标签（例如 2000.083）给出精确的月度时间步；2.5.3 对这样的标签给出时间列间隔的提示并停止。离网格更远的标签（例如只有两位小数的月度标签）仍给出这条提示，提示现在说明这一规则，并以四位有效数字给出时间步：`Time column spacing must equal growth_step (0.08333 years) to within one hundredth of a time step; write monthly labels with three or more decimals, for example 2000.083. Include every model time step; ...`；2.5.3 把时间步写作“0.0833333333333333 years”或“1 years”。只有月度时间步的提示才给出关于月度标签的建议；年度时间步的提示为 `Time column spacing must equal growth_step (1 year) to within one hundredth of a time step. Include every model time step; ...`。`growth_step` 的帮助说明这一规则。按时间步给出的 `M` 或 `survey_q` 矩阵，其列名也按同样的规则与时间步比较，所以写成时间标签（2000.083）和写成拟合保存在 `year` 中的时间步（2000.08333333333）的列名都可以使用，`M` 和 `survey_q` 的帮助也这样说明；2.5.3 只接受等于时间标签的列名。其他为数字的列名报错停止：`The column names of M do not match the time steps of data.CatL: column 1 is named 2000.083 and the time step is 2000. Order the columns of M as the time columns of data.CatL and name each column by its time step, to within one hundredth of a time step, or remove its column names.`，`survey_q` 的列名不符时给出同样的信息（其中的名称为 `survey_q`）；2.5.3 的信息以“Order the columns of M as the time columns of data.CatL, or remove its column names.”结尾。与 2.5.3 相同，只要有一个列名不是数字，各列名就都不作检查。月度拟合的 `print()` 和 `summary()` 写出“Time steps 2000.00 to 2000.92 (monthly), 12 time steps”。
- 工作表的标题行含日期时，`read_survey_excel()` 报错停止，并指出工作表；Excel 把日期存为天数，2.5.3 会返回“36526”这样的时间标签。
- `read_survey_csv()` 去掉表格下方的空行和右侧的空列（表格旁的单元格带有格式时，电子表格程序会写出这样的行和列），所以这样的文件与工作簿读法相同。表格内部的空行仍是错误。
- 文件以分号或制表符分隔时（某些语言区域设置下电子表格程序会这样保存），`read_survey_csv()` 和 `prepare_alscl_data(format = "csv")` 报错停止，指出这些文件，并要求另存为以逗号分隔、以点作小数点的 CSV 文件。
- `read_survey_csv()`、`read_survey_excel()` 和 `prepare_alscl_data()` 的提示信息指出表、体长组或行，涉及单元格时还给出时间步和值，例如 `data.CatL must hold numbers (NA marks a missing value). Not a number in length bin 14, time step 2002: "1,234.5".`。`run_acl()`、`run_alscl()` 和 `check_alscl_data()` 共用的体重和成熟比例提示最多列出三个这样的单元格。空白或重复的列名、缺失或重复的体长标签都会指出所在的列或行。按旧信息文字匹配的脚本需要改用新的写法。
- 调查指数表的时间标签不是递增的数时，`read_survey_csv()`、`read_survey_excel()`、以表格调用的 `prepare_alscl_data()`、拟合函数、`check_alscl_data()`、`inspect_parameters()`、`retro_model()`、`fit_scenarios()` 以及读取 `data.CatL` 的比较图给出同一条提示信息：`The time labels in the header row of data.CatL must be increasing numbers, for example 2000, 2001 for years or 2000, 2000.25, 2000.5, 2000.75 for quarters; "2000Q1" is not a number.`；标签都是数但不递增时，信息以“; they do not increase.”结尾，表格没有列名时以“; data.CatL has no column names.”结尾；体重表或成熟比例表没有列名时，`prepare_alscl_data()` 给出同样的信息，其中写的是该表的名称。2.5.3 在 `read_survey_csv()`、`read_survey_excel()` 和 `prepare_alscl_data()` 中写作“Time columns must have increasing numeric labels.”，在拟合函数、`check_alscl_data()` 和 `inspect_parameters()` 中写作“Time columns must have increasing numeric labels (decimal years are supported).”，在 `retro_model()` 中写作“Time columns must have increasing numeric labels before retrospective fitting.”，在 `plot_compare_CatL()`、`plot_compare_residuals()` 和 `plot_compare_metrics()` 中写作“data.CatL must have finite, increasing numeric time columns.”。`fit_scenarios()` 在拟合任何情景之前给出这条信息；2.5.3 不报错，并在结果的 `status` 中把拟合函数的这条信息记为每个情景的错误。
- 写成区间的体长组标签可以用 U+2013（en dash）或 U+2212（减号）代替连字符，前后可以有空格，得到的组中点和边界与用连字符（如“7-9”）时相同；2.5.3 对这样的标签给出“Cannot parse length bin”并停止。U+2014（em dash）仍给出这条提示。
- `file` 不是已有的文件夹时，`prepare_alscl_data(format = "csv")` 给出自己的参数名：`With format = "csv", file must name an existing directory with data.CatL.csv, data.wgt.csv and data.mat.csv.`；2.5.3 给出的是 `read_survey_csv()` 的信息“folder must name an existing directory.”。
- 在不使用 UTF-8 的 R 会话中，readxl 无法打开路径含非 ASCII 字符的工作簿。`read_survey_excel()`（`prepare_alscl_data(format = "excel")` 也用它）现在说明这一点：`readxl cannot open a workbook whose path has non-ASCII characters in an R session that does not use UTF-8. Start R with a UTF-8 locale, for example LC_ALL=en_US.UTF-8, or copy the workbook to a path of ASCII characters.`。2.5.3 直接给出 readxl 的信息，只说 zip 文件无法打开。

### 帮助页与文档

- 修订了部分表述，让说明更加精确。

- 网站搜索保留完整的 R 表达式，排除复制按钮文字。用中文输入法确认候选词时，页面不再误跳到第一条结果。浏览器禁止写入剪贴板时，复制按钮会选中代码，方便手动复制。
- 网站函数示例只运行所需的拟合。构建时会检查中英文示例的准备代码是否漏掉或多算对象。访问多层目录下不存在的页面时，错误页的链接、搜索和样式也能正常使用。
- `residuals()` 和 `check_fit()` 的帮助不再给出没有脚本能重现的范围 0.91 到 0.96。从 ACL 和 ALSCL 对 `YTF_example` 的拟合模拟数据并重新拟合 48 次，其中 47 次通过数值检查，这 47 次的标准化条件残差的标准差都小于 1（0.94 到 0.98）。`scripts/residual_sd_refits.R` 按软件包示例的设置拟合模型并运行这些重新拟合，`docs/results/residual-sd-refits.csv` 记录每一次的结果，帮助页给出这两个文件。
- `diagnostic_metrics()` 和 `diagnose_model()` 的帮助列出返回的每一行，给出 AIC 和 BIC 的公式，并说明这些统计量在原尺度上计算，拟合值为中位数 `exp(Elog_index)`，所以最大的观测权重最大。`diagnostic_metrics()` 的帮助列出 AIC 和 BIC 不能比较的拟合差别，即 `compare_models()` 不给出优选的那些差别，并说明对于未限制过程偏差的过程，可以比较仅在标准差和相关系数的固定方式或固定值上不同的拟合，因为过程偏差是随机效应，已用 Laplace 近似从目标函数中积分掉。函数参考不再把 `SD_log_resid` 列为这两个函数的行，因为只有 `compare_models()$fit_metrics` 含有它。
- `run_acl()`、`diagnose_model()` 和 `summary()` 的帮助说明，数值检查的结论（`diagnostics$numerical_ok`，即“Numerical checks passed”）不使用单独报告的优化器代码；`run_acl()` 和 `diagnose_model()` 的帮助还列出它的要求：最大绝对梯度小于 0.001，Hessian 和协方差矩阵正定，没有参数处于优化器边界或自然尺度边界，也没有实际上已到极限的参数。`diagnose_model()` 的帮助说明它返回的表记录优化器代码是否为 0（“Optimizer converged”），代码本身只打印，不保存在表中。`summarize_simulations()` 的帮助定义 `bias`、`relative_bias`、`rmse` 和 `coverage` 列；`self_test()` 的帮助说明它的偏差（相对误差中位数）不是 `summarize_simulations()` 的 `bias` 列。
- `run_acl()`、`run_alscl()` 和 `create_parameters()` 的帮助说明拟合从数据中取哪些默认初值（`mean_log_R` 和 `log_init_Z` 的初值，某些情况下还有 `Linf` 的初值和界限），并说明把 `create_parameters()` 的完整列表传给拟合会替换这些值，所以只应给出要改的项。`control` 的帮助给出本包改动的两个 `nlminb()` 默认值 `iter.max = 2000` 和 `eval.max = 10000`；`run_acl()`、`run_alscl()`、`retro_model()`、`hindcast_model()` 和 `self_test()` 中 `silent` 的帮助说明，在某个缓存文件夹中第一次编译模型模板时出现的 C++ 编译器输出不会被屏蔽。
- `YTF` 的帮助给出各维度（有调查数据的 20 个年度时间步、23 个体长组、15 个年龄组，以及体长组的全部 24 个边界，首尾为 -Inf 和 Inf），不再说 `cv_L` 只用于第一年。`hindcast_model()` 的返回值说明列出 `model`、`horizon`、`time_step`、`workers` 和 `elapsed`；`simulate_example_data()` 的返回值说明指出列表以不可见方式返回；`run_alscl()` 的返回值说明解释 `t0_lower`，`run_acl()` 的拟合中它的值为 0。
- `run_acl()`、`run_alscl()` 及传递这一参数的函数中 `polish` 的帮助说明：因某一步无法接受或前五步已用完而最大绝对梯度仍不小于 0.001 时，再做最多五步 Newton 步，并列出保留一步的条件：Hessian 正定，参数保持在边界之内，最大绝对梯度下降，目标函数的上升不超过 1 × 10⁻⁸（在后续五步中不超过其工作精度）；2.5.3 只给出第一和第三个条件。`run_acl()` 的 Details 还说明：不满足后三个条件之一的 Newton 步会减半，最多减半 15 次；遇到无法接受的一步、Hessian 不正定、某个参数与边界相差不到 1 × 10⁻⁷，或最大绝对梯度降到收尾优化的梯度容差 1 × 10⁻⁶ 以下时，这些步停止。`run_acl()` 和 `run_alscl()` 的帮助说明怎样释放输入列表中保存的 map 所固定的参数：调用中给出的 map 整体替换保存的 map，所以要在它的副本中释放该参数，例如 `cfg <- x$fit_config$acl; cfg$map["log_std_log_F"] <- list(NULL); run_acl(x, map = cfg$map)`。
- `fit_scenarios()` 的帮助说明每个情景都以 `ncores = 1` 和 `output = FALSE` 拟合；`prepare_alscl_data()` 的帮助说明输入列表顶层的 `parameters` 不用于拟合；`VB_func()` 的帮助说明每个参数应含什么；`initialize_params()` 的帮助说明 `q_surv_L95` 必须大于 `q_surv_L50`。`project_model()` 的帮助说明，对用按体长的 M 拟合的 ALSCL，给出一个数、每个未来时间步一个值或矩阵时，改用按年龄的死亡率；`profile_model()` 的帮助给出 `correlation_range = "symmetric"` 时 `logit_*` 参数的自然尺度（2 * plogis - 1），以及 ALSCL 中 `log_t0` 的自然尺度（t0 = t0_lower + exp(log_t0)）；`sim_model()` 的帮助说明哪些结果记录 `simulation_M`；`retro_model()` 的帮助说明 `mean_log_R` 的初值取自按体长组求和的调查指数在总和为正的时间步上的均值。
- 绘图函数的帮助更正了以下说法：`plot_deviance()` 的 `point_color` 是点的填充色，点的轮廓为黑色；`plot_length_at_age()` 的 `observed_name` 在 `facet_by = "age"` 时用于图例，在 `facet_by = "none"` 时用于图注；作为 `model_result` 传给 `plot_recruitment()` 的列表还需要在 `year` 中给出时间步；`plot_residuals()` 的 `f` 大于 0 且不大于 1，平滑的跨度至少包含五个观测；`plot_self_test()` 的相对误差为 (estimate - truth) / |truth|，所以无论真值的符号如何，正值都表示高估。`acl_theme_set()`、`theme_acl()`、`acl_figure_size()` 和 `plot_deviance()` 的帮助说明上面关于标题颜色、倾斜和竖直标签、侧面图例和点大小的变化。`theme_acl()` 的示例与软件包的图一样，标出第一年和最后一年，纵轴从零开始；`acl_theme()` 和 `plot_compare_ts()` 的示例把图例键排成一行，放在图的上方。
- `palette` 的帮助说明各函数接受什么值。`acl_palette()`、`acl_theme_set()` 和 `plot_retro()` 接受调色板名的唯一缩写，例如用 `"lan"` 表示 `"lancet"`，其他值报错停止；`plot_compare_F()` 接受调色板名或 viridis 选项的唯一缩写，`"A"` 到 `"H"` 的单个字母表示 viridis 选项，所以 `"d"` 是 `"D"`，不是 `"default"`；`plot_ridges()` 只接受完整名称，其他单个值（例如 `"lan"` 或一种颜色）给出提示信息并使用 viridis 调色板。除“绘图”中所述的 `plot_compare_F()` 外，这些函数与 2.5.3 一样匹配调色板名。
- 教程和绘图图谱更正了与软件包或其记录不符的说法：`F_structure = "year"` 的 ALSCL 拟合报告各行相同的 `report$FL`，没有 `report$F`；体长组宽 1 cm 时，世代示例的平均体长为 149.5 cm，不是 149.6 cm；并行基准中用一个工作进程的 ALSCL 拟合耗时 71.3 到 72.3 秒，不是最多 72.4 秒；回溯分析案例约需四到五分钟，不是六到十分钟；引用的 `save_assessment()` 对回溯分析结果的提示改为现在的文字；`Linf`、`k` 和 `t0` 都固定时，`plot_VB(se = TRUE)` 给出警告且不画区间；`plot_compare_growth()` 的参考曲线是点划线，不是点线；`compare_models()$length_at_age` 采用调查口径，与 `plot_compare_growth(basis = "survey")` 相同。拟合设置教程说明拟合从数据中取哪些初值，以及怎样只改一个初值。
- 逐句对照英文重读中文教程、网站上的函数说明、绘图图谱和更新日志，更正了内容上的差异、不符合术语表的用词以及中文正文中的直引号和破折号。绘图图谱的代码块现在就是绘制各图的调用：不再传入绘图脚本没有传入的 `line_size` 和 `text_size`，也不再用一个替换年龄轴的辅助函数包装 `plot_compare_growth()`。绘图图谱开头的说明列出绘图脚本指定了高度的图（按默认尺寸保存时，这些图的高度可能与图谱所示不同），以及用默认主题、而不是图谱共用主题绘制的图。评估工作流教程和敏感性与投影案例的代码现在按页面所示画出情景、剖面和投影的图（`scenario-SSB.png`、`profile-F.png` 和 `projection-SSB.png`），并用 `acl_save_plot()` 保存；2.5.3 的代码画出的图没有标题，与页面所示不同，也不保存这些图。评估工作流教程的引言现在说明，第 4、6、7 步每步都要多次拟合模型，第 5 步直接用第 1 步的拟合做投影，不重新拟合；2.5.3 说第 4 到 7 步每步都要多次重新拟合模型。绘图图谱对 ALSCL 回溯分析的说明改为：随着时间步增加，估计值向下修正。
- README 改为若干短节，新增假设与模型选择、读懂第一次拟合、示例数据以及开发与测试几节，`README.zh-CN.md` 也随之修改。两者都像 `citation("ALSCL")` 一样，在模型论文之外给出软件包的文献，网站首页的引用也是这样。快速开始把拟合保存到本次 R 会话的临时文件夹（`file.path(tempdir(), "ytf_acl.rds")`），不再保存到工作目录，并用 `compare_models(a, b, x$data.CatL)` 比较两次拟合。第一条安装命令的注释原来把 `main` 分支上的版本称为开发版，现在说明它是最新版本；安装指定版本的命令改为注释，作为另一种选择放在其下（`# 或安装指定版本：`）。两个 README 还给出读取三个 CSV 文件、组成输入列表并检查它的代码。
- 教程、函数参考和绘图图谱按这些变化更新。渔获尾数图和捕捞死亡率随时间变化图的说明指出，每条线的最后一个时间步画成空心点，这些面板较窄，通向该点的虚线段太短，看不出是虚线。图谱中渔获量和相对渔获量、捕捞死亡率、年龄别平均体长和年龄-体长概率矩阵、回溯分析、各体长组的调查指数以及 F 偏差的图已重新绘制，时间序列、F、调查可捕性、调查指数、残差、年龄别平均体长和拟合指标的比较图也是如此。配色教程中比较各调色板的图，以及两个模拟案例中比较种群估计值与模拟值的图，也已重新绘制。函数参考和模型验证案例中的预测检验图重新绘制，图例键显示线型；北海牙鳕案例中调查可捕性和自然死亡率的图改为给出 ICES 表中各龄自然死亡率 1983 至 2022 年的均值，即正文给出的均值，2.5.3 取的是 1983 至 2026 年的均值。速度设置一文和 `docs/SPEED.md` 中，估计值与标准误图的图注及其上方的正文说明，该图在对数尺度上只画正值，即 4,365 个估计值中的 4,212 个和全部 4,365 个标准误；拟合耗时图的各个标签与符号的距离相同，较短的标签不再几乎碰到符号。
- 手册 `docs/CASE_STUDIES.md`、`docs/ADVANCED_WORKFLOWS.md` 和 `docs/PLOT_STYLE.md` 以及 Wiki 第 05、11、12 和 15 章采用其所依据教程的标题，例如 `docs/CASE_STUDIES.md` 和 Wiki 第 12 章的标题为“年度与季度时间步”，2.5.3 为“年度与季度案例”。
- 安装页中 R 4.1 安装 S7 0.2.2 的步骤紧接在安装 ALSCL 的两行代码之后，并说明要在这两行之间运行；2.5.3 把它放在这一节的末尾，在需要它的代码之后。

### 仓库

- `data-raw/YTF_example.R` 被 `source()` 读入时不写任何文件。作为脚本运行时，它保留用 ALSCL 2.0.0 模拟的表、`truth` 和 `parameters`，并打印用当前安装版本重建的结果与它们有何不同；`compare_ytf_example()` 列出这些差异，表的差异在浮点舍入误差以内。`YTF_example` 不变，它的帮助也这样说明该脚本。
- 新增的 `data-raw/README.md` 说明 `data/` 中每个数据集的来源：`YTF`、`YTF_example`、`whiting_example` 和 `example_data`。
- 软件包标志 `ALSCLlogo.png` 改为 420 × 420 像素、45.6 kB（原为 1254 × 1254 像素、1.6 MB），在显示的各尺寸下看起来相同。
- 删除 `docs/results/convergence-2.2.2.csv`；生成它的 `scripts/check_convergence_222.R` 已在 2.5.2 删除。
- 两个模拟案例的生长、成熟比例和调查可捕性图在生长面板中标出第一个和最后一个年龄（鲽鱼为 1、5、10 和 15，金枪鱼为 0.25、1、2、3、4 和 5）。
- `scripts/case_studies.R` 绘制两个模拟案例中比较种群估计值与模拟值的图（`docs/figures/cases/flatfish_truth.png` 和 `tuna_truth.png`）时，纵轴使用 ggplot2 的默认刻度（`scales::breaks_extended(n = 5)`），与案例页面 `case-simulate-survey.md` 的代码相同：鲽鱼总生物量的纵轴标为 0、50 和 100，2.5.3 为 0、30、60、90 和 120。该页面的 `p_data` 和 `p_truth` 现在只用本软件包的导出函数（`acl_save_plot()`、`theme_acl()`、`acl_theme()` 和 `acl_palette()`）画出仓库中鲽鱼案例的图（`flatfish_data.png` 和 `flatfish_truth.png`）；2.5.3 中它们画的图没有标题，并用 `ggsave()` 按其他尺寸保存。
- `scripts/simulation_workflow.R` 用本版本重新写出 `docs/data/cases/flatfish/truth.rds` 和 `docs/data/cases/tuna/truth.rds`，模拟值不变。`parameters$years` 包括预热期，并止于最后一个有观测的时间步，与 2.4.4 起 `initialize_params()` 给出的相同（鲽鱼为 1920 到 2019，金枪鱼为 1905 到 2004.75；旧文件为 2000 到 2099 和 2000 到 2099.75）。`truth$provenance` 记录种子、随机数发生器设置、ALSCL 版本和 `random_numbers`；2.4.4 起，`sim_data()` 的每个重复都记录这些信息。
- 函数参考、绘图图谱和模型验证案例中 `plot_self_test()` 的示例图（`docs/figures/workflows/self-test.png`）用本版本重新绘制，因此下方面板中 `log_std_index` 的名称为 2.5.3 起使用的“Standard deviation of the observation error (log scale)”，不再是“Standard deviation of the log survey index”。
- `YTF` 和 `YTF_example` 的帮助以及 `data-raw/README.md` 按 README 的格式给出模型论文（Zhang, F. and Cadigan, N. G. (2022). An age- and length-structured statistical catch-at-length model for hard-to-age fisheries stocks. *Fish and Fisheries*, 23(5), 1121-1135）。Wiki 首页新增“引用”一节，给出取自 `README.md` 的模型论文和软件包两条文献；网站侧栏在 Zhang 和 Cadigan (2022) 之外也引用软件包（Lin et al.）。`README.md` 或 `README.zh-CN.md` 的引用中“R package version”或安装命令中的版本与 `DESCRIPTION` 不一致时，`website/check.py` 现在报错；它读取安装命令中的完整标签，包括“-rc1”这样的后缀，并识别 `ALSCL@v2.5.4` 和 `ref = "v2.5.4"` 两种写法。网站的案例列表中，敏感性与投影案例的标题与其页面标题相同。入门页面在各处使用同一个标题“安装 ALSCL 并完成第一次拟合”；2.5.3 的网站和 Wiki 分别称其为“安装并完成第一次拟合”和“安装与第一次拟合”。
- `DESCRIPTION` 新增 `Date` 字段，给出发布日期，`citation("ALSCL")` 从中取软件包文献的年份。2.5.3 没有这个字段，取软件包构建的年份，没有构建记录时取当前年份。
- `scripts/benchmark_speed.R` 让原始代码和当前代码拟合相同的设置：每次拟合都使用本仓库的 `YTF_example`，当前代码以 `polish = FALSE` 运行。已发表的耗时不变。没有给出其他文件夹时，该脚本写入 `docs/` 之外的 `output/speed-repeat`；2.5.3 写入 `docs/results/speed`，因而会替换已发表的记录。`docs/SPEED.md` 给出重复运行的命令。`scripts/assessment_workflow.R` 和 `scripts/model_validation.R` 向 `docs/` 写文件时，若已加载的 ALSCL 与本仓库的代码不同就停止，`scripts/simulation_workflow.R`、`scripts/case_studies.R` 和 `scripts/whiting_case_report.R` 原来就是这样。这五个脚本现在也能识别以绝对路径给出的 `docs/` 中的输出文件夹（`scripts/checkout_guard.R` 中的 `writes_to_docs()`）；没有加载 ALSCL 时，这一检查给出 `ALSCL is not loaded. Load this checkout with pkgload::load_all(), or source scripts/checkout_guard.R and call use_checkout_alscl().`，2.5.3 给出的是“ALSCL is not loaded; call use_checkout_alscl() first.”。`hindcast_model()` 的两个拟合 `YTF_example` 的测试在 CRAN 上跳过。
- `docs/data/cases/README.md` 列出每个案例的六个文件及写出它们的脚本：三张输入表和 `truth.rds` 来自 `scripts/simulation_workflow.R`，`truth_timeseries.csv` 和 `estimated_timeseries.csv` 来自 `scripts/case_studies.R`。2.5.3 只列出三张表和 `truth.rds`。该文件还说明 `parameters$years` 也包括预热期，并把金枪鱼案例的生成路径写作“体长型（按体长和年龄）”，2.5.3 写作“年龄与长度联合”。
- CI 中用 R 4.1.0 和依赖包最低版本运行的作业安装 RcppEigen 0.3.4.0.2，即最后一个使用 Eigen 3 的版本，因为 `DESCRIPTION` 允许的最早 TMB 版本 1.9.17 无法用 RcppEigen 0.5.0 或更高版本编译模型模板。`DESCRIPTION` 没有规定 RcppEigen 的版本，所以该作业原先安装了 RcppEigen 0.5.0.1-1，每次编译模型模板都失败。

## ALSCL 2.5.3

### 全面检查代码后修复的问题

- `prepare_alscl_data()` 生成的输入列表可以在 `fit_args` 中保留只有一个模型使用的设置，例如 ALSCL 的 `t0_lower` 或 ACL 的 `bounds`。检查或拟合另一个模型时略去该设置，并给出指出它的提示；2.5.2 会因“unknown arguments”报错停止。
- `run_acl()` 和 `run_alscl()` 把文本单元格“NA”和“”（前后可有空格）读作缺失值，与 `prepare_alscl_data()` 和 `read_survey_csv()` 相同。
- 写成彼此不相接区间的体长标签（如“10-14”、“15-19”）在同时给出 `len_mid` 和 `len_border` 时可以使用。输入有误时，信息会指出重复的体长标签、没有标签的体长组、少于两个的体长组，以及只差 `read.csv()` 所加前缀“X”的时间列。
- `check_alscl_data()` 把无效的 `start_spread` 报告为错误，并返回 `valid = FALSE`。
- `summary()` 把 F 结构不使用的参数（例如 `F_structure = "year"` 时年龄之间的相关）列在固定参数中，并注明“not used with this F structure”。在 `summary()` 和 `plot_self_test()` 中，`log_std_log_N0` 的名称为“Standard deviation of the deviations of initial log numbers at age”，`log_std_index` 的名称为“Standard deviation of the observation error (log scale)”。
- 请求的量不在模型的报告中时（例如 ACL 拟合的 CB），`extract_estimates()` 和 `summarize_simulations()` 报错停止，并在信息中指出模型。`summarize_simulations()` 以前返回空的汇总。
- 完整拟合和每一轮都报错的回溯分析现在报错停止，并给出这些报错信息，例如 `map` 固定了补充量偏差而其标准差仍被估计时。只要有一次拟合返回结果，回溯分析照常返回，并记录失败。
- `retro_acl()` 和 `retro_alscl()` 忽略指向本函数模型的 `model` 或 `model_type`，指向另一个模型时报错停止。
- `acl_figure_size(width = )` 保留给出的宽度，并按该宽度计算高度；2.5.2 把给出的宽度限制在 3 到 14 英寸之间。`acl_save_plot()` 使用这一高度。
- `acl_theme_set()` 重新接受 `font_family = ""`（图形设备的默认字体）、`compare_legend_pos = "inside"` 和 `se_color = NA`，与 2.5.1 相同。
- 拟合的提示信息把很小的数写成 `6.14 x 10^-6` 的形式，不再用 E 记数法。打印的表和返回对象中的数值仍用 R 的格式。
- `options(ALSCL.sd_backend = )` 不区分大小写。
- Hessian 不正定时，`TMB::sdreport()` 的警告“NaNs produced”不再显示；数值检查照常报告 Hessian 的状态。
- `sim_model()`、`sim_acl()` 和 `sim_alscl()` 在错误记录中指出缺少的重复文件。
- 提示和警告信息改用打印输出和文档中的名称“数值检查”（numerical checks），不再写“numerical screen”；`sim_data()` 打印“Simulated replicates”，不再写 iterations。按这些信息文字匹配的脚本需要改用新的写法。

### 帮助页和函数参考的更正

- 对照代码检查了 81 个帮助页。更正的内容包括 `extract_estimates()` 中每个模型报告的量，`initialize_params()` 的默认值（即 flatfish 预设的值），回溯分析对 map 的限制，`plot_fishing_mortality(se = TRUE)` 在什么情况下略去末组和最后一个时间步，估计值为零时的区间，`plot_ridges()` 和 `plot_deviance()` 使用的输入，`return_data = TRUE` 返回的内容，`compare_models()` 和 `diagnose_model()` 打印的内容，以及会删去时间轴全部刻度的 `x_breaks` 示例。
- 函数参考的索引按任务分组，与网站相同。每个条目的摘要行在最前，中英文说明的内容一致，从其他函数复制来的文字已删去。`acl_theme()` 的作图代码能画出其示例图，`acl_theme_set()` 和 `acl_palette()` 的作图代码画出各调色板，`acl_save_plot()` 的示例写入临时文件。

### 文档表述

- 函数参考、网站上的函数说明和各篇教程对每个对象只用一个名称（数值检查、时间步、保存的拟合结果、体长组、输入列表），直接说明函数做什么，版本变化只写在更新日志中，数字写成小数或 3 × 10⁻⁹ 的形式。
- 每个帮助页都有说明函数用途的描述；`run_alscl()`、`run_acl()`、`retro_acl()` 和 `retro_alscl()` 更短，较长的规则链接到相应教程；帮助页不再写版本历史；帮助页与文档使用相同的名称。
- 安装页说明：在 R 4.1 上需要先安装 S7 0.2.2 再安装 ALSCL，因为 ggplot2 需要 S7，而 S7 1.0.0 需要 R 4.2。CI 的 R 4.1 作业安装这个版本。

## ALSCL 2.5.2

### 时间轴和大小写

- 时间轴在每个面板中都标出序列的第一年和最后一年。会与它们重叠的常规标签不画；多面板图中标签可以倾斜，以便保留标签。季度等短于一年的时间轴仍在年初处标注，并标出序列内的第一个和最后一个年初。调用中或用 `acl_theme_set()` 给出的 `x_breaks` 按原样使用。
- 选项参数和量的名称不区分大小写：`plot_SSB(fit, type = "sbl")`、`plot_compare_ts(a, b, quantities = c("ssb", "rec"))` 和 `acl_theme_set(style = "Classic")` 与通常的写法结果相同，函数返回和保存的仍是通常的写法。未知的值会报错，并列出可接受的值，例如 `type must be one of "SSB", "SBL", "SBA" in any letter case, not "xyz".`

### 兼容性与安装

- 帮助页测试在加载源码时读取源码中的帮助文件，在加载已安装的软件包时读取相应的帮助数据库。两种方式都补充了回归测试，CI 也会从源码运行受影响的测试。
- 两项 R 4.1 检查现在安装 readxl 1.4.5，并实际运行 Excel 读取测试。安装页和数据准备页说明了兼容版本。显式声明 RcppEigen 的命名空间导入，消除旧版 R 对未使用依赖包的 NOTE。
- DESCRIPTION 现在写明代码所需的最低版本：ggplot2 4.0.0、patchwork 1.3.2、scales 1.4.0、dplyr 1.1.4、tidyr 1.3.0、ggsci 2.7 和 ggridges 0.5.5，测试需要 testthat 3.1.8。TMB 的最低版本由 1.9.21 改为 1.9.17，因为包用到的功能都不需要更高的版本，而 1.9.17 是 CRAN 为 Windows 和 macOS 上的 R 4.3 保留的 TMB 二进制包。R 的最低版本仍为 4.1。R-CMD-check 工作流现在还用依赖包的当前版本检查 R 4.1，并用依赖包的最低版本检查 R 4.1.0。
- 安装页按 R 版本说明 R 会安装什么、R 询问是否从源码安装软件包时是否回答 yes，以及在 Windows 上用 R 4.1 至 4.2.2 时如何安装（这些版本无法构建 TMB 1.9.22 及更高版本）。
- 一次拟合的所有初值都失败、且 TMB 构建时用的 Matrix ABI 版本与已安装的 Matrix 不同时，报错信息现在建议先用 `install.packages(c("Matrix", "TMB"))` 更新这两个包；只有 TMB 加载时仍给出警告，才从源码重新安装 TMB。

### 打印输出

- `print(fit)` 给出简短概览：模型、时间步、F 结构、数值检查的结论及未通过的检查、目标函数值和被估计参数的个数。`summary(fit)` 给出详细内容：各项检查的表，然后用两张表分别列出被估计的和被固定的参数，参数名用文字写出（例如“Median recruitment”），旁边是代码中的名称。`summary()` 和打印方法返回的对象不变。
- `diagnose_model()` 打印的表中，检查结果显示为 TRUE 或 FALSE，数值保留 4 位有效数字，表下简要说明各拟合统计量；梯度在打印行和表中用同一个名称。返回的表中有几行改了名：“Boundary Hit”改为“Parameter boundary hit”，“Model Converged”改为“Optimizer converged”，“Final Outer mgc”改为“Maximum absolute gradient”，“Positive Definite Hessian”改为“Positive-definite Hessian”，“Numerical Screen Passed”改为“Numerical checks passed”，“Natural Scale Boundary”改为“Natural-scale boundary”，“Covariance Condition”改为“Covariance condition number”，“Highly Correlated Pairs”改为“Highly correlated parameter pairs”，“Parameters At Limit In Practice”改为“Parameters at their limit in practice”，“Plausibility Notes”改为“Plausibility notes”。按旧行名读取的脚本需要更新；`run_acl()` 和 `run_alscl()` 在 `output = TRUE` 时写出的 `output/tables/diagnostics.csv` 也同样改变。Value 列仍为数值。
- `compare_models()` 把优化器代码和信息打印在同一格中，例如“code 0, relative convergence”，各表不超出控制台的宽度，最后一节“Numerical checks”给出每次拟合的检查结论。
- `check_alscl_data()` 指出最先出现的非数字单元格，例如 `Not a number in length bin 10, time step 2002: "abc"`。提示和打印文字中原来写“period”的地方改写为“time step”，例如“No positive observations in time steps: 2004”。
- `?ALSCL` 是一个简短的入门页：软件包的用途、入门函数、`YTF_example` 的示例和教程的链接。

### 修复

- `acl_theme_set()` 在保存任何值之前检查所有的值，拒绝无效的值（例如负的文字大小或 `compare_legend_pos = "middle"`），并在信息中指出是哪一项设置。
- `extract_estimates()` 把最后一个有调查观测的时间步之后的所有量都标为外推，而不只是 F 和渔获量。
- Linf、k 和 t0 都被固定时，`plot_VB(se = TRUE)` 给出警告，不画区间带。
- 主题设置 `legend_position`（以及用 `"none"` 隐藏图例）作用于所有带图例的图，包括 `plot_CatL()`、`plot_VB()`、`plot_retro()` 和 `plot_survey_catchability()`。
- `plot_survey_catchability()` 按拟合的时间步给出每条曲线适用的连续时间步。
- 全局 `line_color` 不再改变 SSB、F、补充量和渔获量图中区间带的颜色；全局 `se_color` 与调色板的区间颜色不同时才改变它。
- `compare_facet_ncol` 和 `compare_facet_scales` 作用于所有带分面的比较图。`plot_compare_growth()` 的热图现在采用 `compare_facet_scales`（默认“free_y”），2.5.1 中为固定尺度；`plot_compare_CatL(facet_scales = )` 的默认值改为 NULL，即采用该设置。
- `plot_compare_growth(age_range = )` 同时限定热图和左图的年龄。
- 给出 `x_breaks` 时 `x_angle` 同样生效；全局 `x_breaks` 也作用于 `plot_compare_CatL()` 和 `plot_compare_selectivity()` 的体长轴。
- `plot_residuals(resid_cap = )` 报告实际的截断阈值和被截断的体长组。
- `plot_CatL(facet_by = "year")` 图例中的线宽与面板中变细的线一致。
- `years`、`metrics` 等选择中的未知项会在警告中列出并被忽略；没有剩下有效项时报错。
- `acl_save_plot()` 新增参数 `units`（“in”、“cm”、“mm”或“px”），例如 `acl_save_plot(p, "SSB.png", width = 16, units = "cm")`。
- `run_acl()` 和 `run_alscl()` 在 `output = TRUE, silent = TRUE` 时保存图和表，不再打印数值检查。
- `simulate_example_data(save_csv = TRUE)` 在 `output_dir` 中写出 `data.CatL.csv`、`data.wgt.csv` 和 `data.mat.csv`，即 `read_survey_csv(output_dir)` 读取的文件，数字以小数形式写出。
- 对数等变换尺度在软件包整理坐标轴时保留该变换的刻度和标签。
- 坐标轴刻度标签为普通小数，并带千位分隔符；轴上有小于 0.0001 或不小于 1,000,000,000 的值时，整条轴用 10 的幂标注，例如 1 × 10⁻⁹。标签中不再出现 E 记数法。
- `exp(mean_log_R)` 和 `exp(mean_log_F)` 在 `summary()` 和 `plot_self_test()` 中称为“Median recruitment”和“Median fishing mortality rate”，因为对数过程均值的指数是该过程的中位数。
- 关于初始总死亡率低于 M 的合理性提示，原来说第一个时间步之前补充量在增加，现在改为在下降：各龄数量随年龄下降得比只有 M 时还慢，说明较老的世代相对较多。
- `self_test()` 的帮助现在说，AR(1) 过程的均值参数接近（而不是等于）拟合过程的加权平均。

### 文档与仓库

- 准备调查数据一页用可滚动的表格展示三张示例表，数值从 CSV 文件读取、以小数显示，取代原来的电子表格截图。示例 CSV 文件中不再有 E 记数法的数字，示例工作簿以小数显示数值；数值本身不变。
- 人要读的数字都写成小数或 3 × 10⁻⁹ 的形式，网站、手册和函数参考中不再用 E 记数法。
- 应用案例已对照代码和文献复核。主要更正包括：`exp(mean_log_F)` 和完整模拟器的 `F_mean` 是 F 过程的中位数，不是均值；只拟合调查数据时，固定的 M 决定 F 的水平，而不是生物量的尺度；牙鳕案例取自 Fraser et al. (2007) 的体长别可捕性针对第三季度。
- 删除了没有页面使用的图（`man/figures`）、与软件包 GPL-3 许可冲突的一个多余的 MIT 许可文件（`inst/COPYRIGHTS`），以及 2.2.2 和 2.4.3 的排查记录和工具。

## ALSCL 2.5.1

- 默认绘图样式及其调色板现在名为“default”：`acl_theme_set(style = "default")` 和 `acl_theme_set(palette = "default")`。ALSCL 2.5.0 中它们名为“standard”，这个名称仍可使用，每个会话给出一次警告。图和其他所有设置都不变。

## ALSCL 2.5.0

### 图的默认外观

- 默认绘图样式已改变，所以用默认设置画出的图与 2.4.5 不同。估计值、标准误和保存的拟合结果不变。产卵生物量、总生物量和丰度是带阴影 95% 区间带的青绿色线，捕捞死亡率是带区间带的橙色线，总补充量画成浅蓝色柱，总渔获量画成深蓝色柱，`se = TRUE` 时两者都带浅色描边的细深灰色误差线；按年龄或按体长分面板的图是该量颜色的线。线条变细：`line_size` 默认为 1，`compare_line_size` 默认为 0.9，原来分别为 1.5 和 1.2。这些图以及 `plot_compare_ts()` 和 `plot_compare_F_ts()` 的纵轴从零开始。标题为黑色粗体、左对齐，分面标签是不带框的粗体文字，图例在图的下方；与以前一样，不画网格线。其他图用深蓝色画估计值、橙色画观测值，比较图中两次拟合分别为深蓝色和橙色，热图从白色过渡到深蓝色，`plot_retro()` 中完整拟合为橙色，较早的拟合为灰色。
- `acl_theme_set(style = "classic")` 一次调用即恢复 2.4.5 的外观：npg 调色板、每个序列都画成线、线宽 1.5 和 1.2、居中的普通字体标题、灰框分面标签、纵轴随数据变化，以及各图原来的图例位置。它不恢复图中原来的文字、原来的分面列数和原来的刻度标签，因为下面关于文字、时间轴和版面的规则在两种样式下都适用。`acl_theme_set(style = "standard")` 或 `acl_theme_reset()` 回到新的默认样式。
- 样式的每一项特征也是一个单独的设置，所以可以只改一项、保留其余：`acl_theme_set(bars = FALSE)` 把总补充量和总渔获量画成线，`acl_theme_set(y_zero = FALSE)` 让纵轴随数据变化，`acl_theme_set(palette = "npg")` 恢复线、观测值、比较图和热图的 npg 颜色，`acl_theme_set(title_color = "quantity")` 让种群大小、捕捞死亡率、补充量和渔获量图的标题取该量的颜色，`acl_theme_set(grid = "y")` 加上水平网格线。新的设置有 `style`、`grid`、`title_face`、`title_color`、`show_title`、`stock_color`、`F_color`、`recruitment_color`、`catch_color`、`bars`、`y_zero`、`strip`、`legend_position`、`axis_color` 和 `x_angle`。`palette` 在五种 ggsci 调色板之外还接受默认样式的调色板 `"standard"`；样式还设定 `title_hjust`、`line_size`、`compare_line_size`、`se_alpha` 和 `compare_se_alpha`。函数参考列出了两种样式下每项设置的取值。

### 标题、文字和时间轴

- 每个绘图函数都有参数 `title`：`NULL` 画默认标题，`FALSE`（以及 `NA` 或 `""`）不画标题，字符串按原样画出。`plot_compare_ts()`、`plot_compare_F()`、`plot_compare_F_ts()`、`plot_compare_CatL()`、`plot_compare_growth()`、`plot_compare_selectivity()`、`plot_compare_residuals()` 和 `plot_compare_metrics()` 这八个比较图现在也有这个参数。`acl_theme_set(show_title = FALSE)` 去掉所有图的默认标题，保留调用中给出的标题，也保留多面板图中为各面板命名的标题。`check_fit()` 三个面板的标题现在是 `titles` 的键（`check_residuals`、`check_lag` 和 `check_qq`），可以修改或去掉。
- 图中的默认文字已改变：标题、坐标轴标题、分面标签、图例和面板文字使用各量的全称，不用代码名，也不用图中未定义的缩写。例如“Estimated spawning stock biomass (SSB) with 95% CI”改为“Spawning stock biomass with 95% confidence intervals”，纵轴“Catch numbers”改为“Catch in numbers”，`plot_compare_ts()` 的标题“{m1} vs {m2}”改为“Time series of {m1} and {m2}”。`plot_retro()` 的面板名为“Total biomass”、“Recruitment”、“Spawning stock biomass (SSB)”和“Total abundance”，纵轴为“Estimate”，面板文字为“Mohn's rho = ...”；`plot_self_test()` 用文字给出参数名，例如 `log_Linf` 写作“Asymptotic length (Linf)”；`plot_CatL()` 增加了观测序列和拟合序列的图例。用 `acl_theme_set(titles = , xlab = , ylab = )` 或绘图参数设定的文字原样使用。
- 所有图的时间轴遵循同一规则。单面板图在 12 年以内每年标注，30 年以内每 2 年标注，60 年以内每 5 年标注，更长时每 10 年标注，其余年份或时间步画不带标签的次刻度。多面板图的标注间隔随面板宽度确定，会相互接触的标签倾斜 45 度显示，而不是被删去。新设置 `x_angle`（也是 `theme_acl()` 的参数）设定角度：`NULL` 自动选择，`0` 保持标签水平并减少标签数，其他数值固定该角度。调用或设置中的 `x_breaks` 仍然优先。

### 版面与保存的图

- 默认分面列数由面板数决定，例如 4 个面板排成 2 x 2，15 个排成 5 x 3，20 个排成 5 x 4，23 个排成 6 x 4；调用中的 `facet_ncol` 和 `facet_nrow` 优先。设置 `compare_facet_ncol` 和 `plot_compare_CatL(facet_ncol = )` 的默认值分别由 2 和 4 改为 `NULL`，按同样的方式选择列数；要保持原来的版面，请显式设定。
- `plot_compare_ts()` 画五个量时以及 `plot_compare_metrics()` 把图例放在网格的空格中。`plot_SSB_Rec()` 和 `check_fit()` 的分位数-分位数面板为正方形。零值和一值处的参考线以及 1:1 线画得较细，并画在数据之下。未给出 `line_size` 时，面板多的图线条较细：4 个面板以内为原宽度，5 到 12 个面板为三分之二，更多时为一半。刻度标签按面板行数减少，去掉末尾的零，互不重叠；图中文字不小于 8 pt，给出更小的 `plot_VB()` 的 `text_size` 或 `plot_compare_metrics()` 的 `label_size` 时也是如此；较长的图例会换行。`plot_compare_metrics()` 画横向的柱，把每根柱的数值写在柱旁，不再旋转，并为这些数值留出空间；`plot_retro()` 在每个面板中为 Mohn's rho 文字留出空间。画点的图在横轴上、以及较矮的分面面板在纵轴上，都在点与面板边框之间留出约一个点半径的距离，点不再被边框截断；设定了 `x_expand` 或图本身设定了扩展范围时除外。点或线上误差线的端帽宽度为横轴取值间隔的四分之一，只有一个时间步时保持较短；柱上误差线的端帽为柱宽的三分之一。因此 `plot_deviance()` 的 `se_width` 和 `plot_compare_residuals()` 的 `errorbar_width` 的默认值由 0.5 和 0.3 改为 `NULL`，即自动选择这一宽度；调用中给出的值照旧使用。`plot_VB()` 生长参数标注的默认大小 `text_size` 由 5 改为 3.5。
- 新函数 `acl_figure_size()` 和 `acl_save_plot()`。`acl_figure_size(plot)` 根据图的版面返回保存该图时建议的宽和高（英寸）：单条时间序列约 8 x 4.5 英寸，带分面的图宽 10 英寸；给出 `width =` 时固定宽度并返回相应的高度。`acl_save_plot(plot, filename)` 按这个尺寸保存图，背景为白色，默认分辨率为 300 dpi。`output = TRUE` 写出的图用它保存，每张图取各自的建议尺寸，不再是 12 x 7 英寸；文档中的代码都以 300 dpi 保存图。

### 主题辅助函数和新参数

- 新函数 `theme_acl()` 和 `acl_palette()`，ALSCL 现在导出 81 个函数。`theme_acl()` 返回软件包绘图函数在当前设置下所用的主题图层（基础主题、文字大小、网格线、标题、分面标签和图例位置），所以 `ggplot(...) + theme_acl()` 可以让你自己画的图与软件包的图外观相同。`acl_palette()` 返回当前调色板或指定调色板的颜色，给出 `n` 时返回 `n` 种颜色；给出 `role` 时返回绘图中种群大小、F、补充量、渔获量、线、观测值、平滑曲线和参考线所用的颜色。
- `plot_recruitment()` 和 `plot_catch()` 新增参数 `geom`：取 `"bar"` 或 `"line"` 只作用于本次调用，默认 `NULL` 跟随设置 `bars`。按年龄和按体长的渔获量仍画成线。`plot_recruitment()` 中 `se_type` 的默认值改为 `NULL`，柱上画误差线，线的周围画区间带；2.4.5 画的是区间带。`plot_ridges()` 中 `palette` 的默认值改为 `NULL`：在 standard 调色板下为由浅蓝到深蓝的渐变，在其他调色板下与以前一样为 viridis；`palette = "viridis"` 在两种样式下都给出原来的渐变。

### 区间和提示

- `extract_estimates()` 和 `summarize_simulations()` 新增参数 `interval`，默认是对数正态区间 `exp(log(estimate) -/+ z * SE / estimate)`，也就是绘图和 `self_test()` 原本使用的区间。因此表格、覆盖率和图给出的是同一个区间，正值量的区间不会低于零。默认情况下，`extract_estimates()` 的 `conf_low` 和 `conf_high` 列以及 `summarize_simulations()` 的覆盖率与 2.4.5 不同；`interval = "wald"` 给出原来的区间 `estimate -/+ z * SE`。估计值为零时保留 Wald 区间，但下限截在零；估计值为负时保留 Wald 区间。估计值和标准误不变。`self_test()` 现在用同一段代码计算区间；估计值为正时它的结果不变。
- ALSCL 拟合中说明给出的 `log_t0` 对应哪个 t0（`t0 = t0_lower + exp(log_t0)`）的提示，现在只在 `t0_lower` 和 `log_t0` 来自不同地方时给出：一个来自调用的参数，另一个来自输入列表或保存的拟合结果中的 `recipe`。`run_alscl(YTF_example, t0_lower = -1)` 仍然给出这条提示，因为输入列表中保存的 `log_t0 = log(1/60)` 是按 `t0_lower = 0` 选定的，此时对应的 t0 为 -0.983 年。同时保存两者的输入列表（如 `whiting_example`）和同时给出两者的调用不再给出这条提示。正的 `t0_lower` 不低于默认 t0 时的提示不变。

## ALSCL 2.4.5

- 条件模式下，`self_test()` 仍以源拟合的估计值作为 mean_log_F 和 mean_log_R 的真值（与 2.4.4 相同），帮助和模型验证文章现在说明了原因。在估计值处，AR(1) 过程的均值参数等于拟合过程的加权平均，其中第一个和最后一个时间步的权重较大，而不是算术平均；重新拟合若找回了这个过程，也就找回了这个加权平均。2.4.4 之后的一个开发版曾以源估计值加上拟合偏差的算术平均作为真值；这个真值比较的不是同一个量，并把偏差的符号弄反了。在 20 套数据的自检中（YTF_example，ALSCL），mean_log_F 的相对误差中位数对那个真值为 -4.2%，对源估计值为 +12.7%，比较拟合与重新拟合的对数 F 算术平均时为 +7.1%。F 和补充量的水平由时间序列衡量。
- 取 `structure = list(initial_deviations = "independent")` 时，第一个时间步报告的补充量（`Rec` 及其标准误，因而还有 `plot_recruitment()`、`plot_SSB_Rec()`、`extract_estimates()` 和 `self_test()` 的真值）是该时间步第一个年龄组的尾数，包含它的初始偏差；原来不含这个偏差。估计值和默认形式的拟合不变。
- `survey_q_age` 使 mean_log_R 的默认初值改变 `-log(survey_q_age[1])` 时，`run_acl()` 和 `run_alscl()` 给出一条提示，并说明如何自行给出初值。每次调用只提示一次，`silent = TRUE` 时不提示。
- 自 2.4.4 起，`compare_models()$growth` 是含 Model、Parameter、Estimate 和 Meaning 四列的表。为原来的表编写的代码（如 `cmp$growth$ALSCL`）现在会报错并给出 `subset(cmp$growth, Model == "ALSCL")`，而不是返回 NULL。打印和 `write.csv()` 不变。
- 对 ALSCL 拟合，`plot_VB(fit, se = TRUE)` 仍不画区间。警告现在说明如何画出 2.4.4 之前图中的区间：依赖该区间的脚本必须加上 `parameter_curve = TRUE`，它画出由 Linf、k 和 t0 计算的曲线及其区间。
- 文献：`self_test()` 的帮助列出 Deroba et al. (2015) 的全部作者。`survey_catchability()` 的帮助只在随年龄增大而下降的选择性与自然死亡率相互混淆这一点上引用 Thompson (1994)，只用调查指数的情形引用 Cook (2013)。`whiting_example` 的帮助说明 `ices$M` 和 `ices$maturity` 与 WGNSSK 2026 报告的表 22.15 和表 22.14 逐格相同。
- `run_alscl()` 设了 `t0_lower` 而没有给出 `log_t0` 的初值时，默认初值会换算，使 t0 保持默认值 1/60 年，与对称范围下默认相关系数初值保持原值的做法相同。原来这个初值被读作 `t0_lower + 1/60`，所以 `t0_lower = -1` 时拟合把 t0 固定在 -0.98 年，且没有提示。给出 `log_t0` 的拟合和默认 `t0_lower = 0` 的拟合不变。
- `self_test()` 用真值的绝对值去除误差，所以相对误差为正总表示高估，真值为负（如负的 t0 或相关系数）时也是如此。真值为正时相对误差不变。
- `hindcast_model()` 接受负的补充量和 F 相关系数拟合值，`structure = list(correlation_range = "symmetric")` 允许出现这种值；原来这些折被记为预测失败。`profile_model()` 与 `refit_model()`、`summary()` 一样，去掉 2.4.3 存档中释放模型并不具有的参数的 map 条目；原来这类存档的每个网格拟合都会失败。
- 没有存档诊断信息的旧拟合，若某个存档字段显示失败（收敛码非零、梯度不小于 0.001、Hessian 非正定或参数到达边界），`project_model()` 和 `simulate_fit()` 现在会拒绝它；原来这类拟合以“unknown”状态照常使用。`allow_failed_fit = TRUE` 仍可使用它们。
- 季度拟合中取整数的时间步标为第一季度（“2004 Q1”），而不是“Year 2004”：见 `plot_retro()` 的图例（例如数据止于第一季度、`peel_step = 4` 时），以及 `plot_relative_catch()`、`plot_VB()` 和 `plot_length_at_age()` 的副标题。
- `plot_self_test()`：`what = "both"` 时，总标题遵循 `font_family`、`title_size` 和 `title_hjust`；新参数 `facet_scales`（默认 `"free_y"`）设定时间序列分面的坐标尺度。
- 批量拟合的失败记录（类 `alscl_fit_error`）新增 `logLik()`、`nobs()` 和 `fitted()` 方法：`AIC()` 和 `BIC()` 返回 NA，对批量结果循环时不再停在失败的拟合上。各绘图函数、`extract_estimates()`、`extract_parameters()`、`refit_model()`、`project_model()` 和 `simulate_fit()` 遇到失败记录时给出其错误信息并停止，不再给出缺少元数据之类的提示。
- 取 `structure = list(correlation_range = "symmetric")` 时，若给出的相关系数初值按对称尺度解读，`run_acl()`、`run_alscl()`、`retro_model()` 和批量函数会给出提示。例如 `YTF_example` 的 `logit_log_R` 初值在默认范围下是相关系数 0.1，在对称范围下变成固定的 -0.8；提示给出这个值并说明如何保持原值。`silent = TRUE` 时不提示。
- 设定 `t0_lower` 不为 0 的 ALSCL 拟合读取给出的 `log_t0` 时会给出提示，说明该值对应的 t0。例如 `YTF_example` 固定 `log_t0 = log(1/60)`，取 `t0_lower = -1` 时它对应的 t0 是 -0.983 年。`t0_lower` 为正且不小于默认 t0（1/60 年）时也会给出提示。调用中的 `parameters` 列表漏掉保存的参数值时，`run_acl()`、`run_alscl()`、`refit_model()`、`retro_model()`、`hindcast_model()` 和 `fit_scenarios()` 会给出提示：该列表替换保存的列表，提示列出不再使用的值以及 map 仍把哪些参数固定在默认值上。例如 `run_alscl(YTF_example, parameters = list(logit_log_R = qlogis(0.2)))` 把 Linf 固定在默认值 55，而不是保存的 60。对称范围下相关系数初值的提示现在说明应在拟合使用的 parameters 列表中设定该值。`silent = TRUE` 时不提示。
- `sim_model()` 和 `sim_alscl()` 新增 `t0_lower`，用负 t0 生成的模拟重复可以用真实的生长参数拟合。`simulate_example_data(seed = )` 使用与 `sim_data()` 相同的随机数发生器，同一种子在任何会话中给出相同数据；使用默认发生器时数据不变。会话使用 `RNGversion("3.5.0")` 时，`sim_data()`、`simulate_fit()` 或 `self_test()` 恢复会话设置时不再重复 R 关于“Rounding”抽样器的警告。
- 一次拟合的所有初值都失败时，报错信息会说明 TMB 构建时用的 Matrix ABI 版本是否与已安装的 Matrix 不同，并给出解决办法 `install.packages("TMB", type = "source")`。这样的 TMB 二进制包可能使所有初值都失败。这适用于 `run_acl()`、`run_alscl()` 及调用它们的函数。ALSCL 现在要求 TMB 1.9.21 或更高版本，即检查中用过的最早版本；原来也允许更早的版本，但检查不覆盖它们。安装页和故障排查表说明了 TMB 加载时给出的警告。R-CMD-check 工作流还在 Windows 上用上一个 R 发行版检查软件包，安装页说明了可用的 TMB 低于 1.9.21 时的处理办法。
- 协方差矩阵非正定的拟合在计算标准误时不再给出 R 警告“NaNs produced”。标准误不变，方差为负处仍为 NaN。未通过的数值检查仍与以前一样指出 Hessian 的问题。例如诊断一文中释放 F 年龄间相关系数的拟合：`cfg$map["logit_log_F_a"] <- list(NULL)` 之后调用 `run_acl(x, map = cfg$map)`。
- 文档：`run_acl()` 和 `run_alscl()` 的帮助页按源码重新生成；原来仍描述上面那项改动之前第一个时间步的补充量。更正了 `polish`（第二轮精修）、`t0_lower`、`inspect_parameters()` 和 `extract_parameters()`（对称范围和 `t0_lower` 的变换）以及 `simulation_to_tables()`（体长组宽度不等时传入 `len_border = sm$len_border`）的帮助。帮助页与 roxygen 注释不一致时，R-CMD-check 工作流会报错。`citation("ALSCL")` 给出模型论文和软件包两条文献（新增 `inst/CITATION`），包描述引用了模型论文。README 中应用案例数改为七个。英文文本中的范围和复合词使用连字符，`website/check.py` 拒绝英文页面中的 en dash 和 em dash，并核对 README 中引用的绘图函数数、应用案例数和章节数。

## ALSCL 2.4.4

- 完整代码审查后的修复。默认拟合的估计值不变；会改变结果的改动列在前面。结果有变的地方：（1）`sim_model()`、`sim_acl()` 和 `sim_alscl()` 用每个重复文件中记录的自然死亡率拟合（原默认 `M = 0.2`）；给定的 `M` 与记录不同时报错，除非 `allow_M_mismatch = TRUE`。（2）`retro_model()` 中，通过 `map` 固定但未给值的 `mean_log_R` 在每一轮中都使用由完整数据得到的值。（3）区间图默认绘制对数正态区间（见下）。（4）`plot_SSB_Rec()` 按最小拟合年龄配对 SSB 与补充量，`rec.age = 0.25` 的季度拟合滞后一个季度，而不是四个；补充年龄不为 1 的年度拟合按该年龄滞后。（5）ACL 的 Linf 默认值不适合体长组时，`run_acl()` 使用按数据推导的初值和边界；M 大于 0.7 时，init_Z 的默认初值不再被移到上界。
- `run_acl()`、`run_alscl()` 和 `retro_model()` 新增 `structure` 参数，用于选择可选的模型结构；默认为原始结构，即本包最初发布时的结构。`initial_plus_group = "equilibrium"` 使第一个时间步的末组等于在 init_Z 下所有更老世代之和。ALSCL 另有三项：`initial_length = "growth"` 由生长转移推算第一个时间步各年龄的体长分布，`growth_increment = "von_bertalanffy"` 采用一个时间步长内的 von Bertalanffy 增量，`growth_transition = "bin"` 在原体长组内对转移概率积分。同时使用 `initial_length = "growth"` 和 `initial_plus_group = "equilibrium"` 时，补充量恒定且无捕捞的种群保持不变；原始结构做不到这一点。`sim_cal()` 和 `sim_data()` 通过 `params$structure` 接受同一列表。
- map 把 dev_log_R、dev_log_F 或 dev_log_N0 的元素设为共享值或固定值时，如果对应的标准差或相关系数仍在估计，现在会报错，因为这些估计有偏（标准差可能落到边界）。这些参数固定时仍然接受，拟合结果在 `restricted_random` 中列出涉及的数组。每个时间步长只用一个 F 偏差时，请用 `F_structure = "year"`。
- ACL 的 Linf 默认值（初值 60，边界 10 到 100）不适合数据的体长组时（例如以 cm 计的金枪鱼体长），改用按数据推导的值：初值为累计调查指数 99% 处体长的 1.1 倍，上界为最大体长组中点的 2 倍，下界不高于原默认值。被移入边界的初值会报告（用户给定的初值给出警告，默认初值给出提示），并列在 `clamped_starts` 中。M 较大时，init_Z 的默认初值不再落在上界。
- 新增 `start_spread` 参数，控制第二个及之后初值的离散程度。拟合结果记录 `start_summary`；收敛的各初值之间目标函数相差超过 2 时，写入 `diagnostics$issues`。帮助页说明单个初值可能停在通过全部数值检查的局部最优。顺序多初值拟合共用一个 TMB 对象，结果完全相同。
- 拟合时报告被当作缺失的零观测个数。数值型体长标签间距不等且未提供 `len_border` 时给出警告。拒绝逻辑型的调查、体重或成熟度列。`create_parameters()` 的报错指出未知参数名及其在另一模型中的名称。`read_survey_excel()` 遇到 Excel 错误单元格（#DIV/0!、#N/A）时停止，并指出工作表和单元格。`len_lower` 和 `len_upper` 在 `prepare_alscl_data()`、`retro_model()` 和用 ACL 拟合的数据包中已弃用（它们不会改变拟合结果）；`run_alscl()` 仍接受它们且不给出警告。
- `sim_data()` 和 `simulate_example_data(seed = )` 不再改变调用者的随机数流。每个重复记录种子、随机数发生器设置和软件包版本，相同的重复编号在任何会话设置下给出相同数据。全部重复通过检查后才写文件，文件名为整数形式（`sim_rep100000`）。AR(1) 系数为零时不再出现警告，`initialize_params()$years` 结束于最后一个有观测的时间步，穹顶形选择性不连续时给出警告。`simulate_example_data()` 改用 `message()` 报告。
- `sim_model()`、`sim_acl()` 和 `sim_alscl()` 的结果不再保存 TMB 对象（每个 ALSCL 重复约 0.9 GiB）；需要时用 `refit_model()`。新增 `simulation_to_tables()`，把一个 `sim_data()` 重复转换为拟合用的表。`summarize_simulations()` 另外返回 `summary_converged` 和 `failures`。批量拟合的失败记录属于 `alscl_fit_error` 类，有 print、summary、coef 和 vcov 方法。
- 对 2.4.3 保存的评估结果，`print()`、`summary()`、`extract_parameters()` 和 `refit_model()` 恢复可用。各处汇总对同一拟合只给出一个数值检查结论。`save_assessment(x = )` 保留旧拟合的观测数据和时间信息；存档使用 RDS 第 3 版。协方差非有限或非正定时，`vcov()` 返回 NULL。新增 `fitted()`、`logLik()`（因此可用 `AIC()` 和 `BIC()`）和 `nobs()` 方法。`extract_estimates()` 新增最后一列 `extrapolated`，标出没有观测支持的最后一个时间步的 F 和渔获量。
- `retro_model()`：新增 `peel_step`（例如季度模型按年回溯时设为 4）；各拟合的警告记录在 `fit_diagnostics$warnings`；接受 `retro_acl(x, 3)`；完整拟合与各轮在同一批中运行；跳过回溯用不到的 delta 方法标准误（`hindcast_model()` 不保存拟合时同样跳过）。`plot_retro()` 用虚线绘制未通过数值检查的拟合，图例保留没有估计值的拟合，各轮颜色固定，季度拟合的各轮标为“2001 Q4”。
- `compare_models()` 记录 `delta_aic`、`aic_threshold` 和 `reason`，并如实报告失败的拟合。`fit_config` 只含一个模型设置的数据包可以用另一个模型拟合；放错位置的顶层拟合参数给出警告。`check_fit()` 正确说明 QQ 图的参照：模型正确时，标准化条件残差的标准差小于 1。
- 绘图：丰度、生物量、SSB、补充量、渔获量和捕捞死亡率的区间默认为对数正态区间 `exp(log(estimate) +/- 1.96 * SE / estimate)`，不会低于零；用 `interval = "wald"` 或 `acl_theme_set(interval = "wald")` 恢复原区间。年龄分面和坐标轴显示拟合年龄，并标出末组（“Age 15+”）。`plot_compare_F_ts()` 新增 `basis = "age"`，在共同的年龄基础上比较。全局 `x_breaks` 只作用于包含这些值的坐标轴。分面调查图的年份标签不再重叠。误差线默认不透明。`plot_ridges()` 只有一个总标题，并使用季度标签。共享 F 只画一个分面。标签注明 F 的时间基准，SSB 写出全称。`acl_theme_set()` 拒绝不支持的设置。
- 速度与基础设施：编译缓存的键包含平台和 C++ 设置，编译结果以原子方式安装（已有的持久缓存会重建一次）。`sd_cores = "auto"` 遵守 `SLURM_CPUS_PER_TASK` 和 `options(mc.cores)`，使用多线程 BLAS 时不分叉进程。顺序批量拟合使用会话的 `sd_cores`。速度选项写错时，拟合停止并指出该选项。诊断报告未完成的收尾和接近零的标准差。socket 进程加载的 TMB 版本与主进程不同时停止。提供内部选项 `ALSCL.se_level` 和 `ALSCL.delta_method`。
- 开发版本号为 2.4.3.9000。不再依赖 `reshape2` 和 `cowplot`。构建的包不再包含未使用的图片。文档说明：除非指数是绝对丰度，输出都在调查指数的尺度上；更正了 `growth_step` 默认值和过程偏差 map 的说明；维护脚本会检查已加载的包与当前代码一致。
- 测试用独立的 R 实现核对联合似然、生长转移矩阵、种群动态和 Mohn's rho，检查操作模型与模板一致，并拟合 `YTF_example` 检查能否恢复模拟真值。
- `structure` 新增第五项设置 `correlation_range`，ACL 和 ALSCL 都可使用。`"positive"`（默认）使补充量和 F 的 AR(1) 相关系数在 0 和 1 之间，是 `logit_*` 参数的 logistic 变换。`"symmetric"` 使相关系数在 -1 和 1 之间（2 * logistic - 1），因此相关系数为零在数值检查中不再是边界，也可以估计负相关。`"symmetric"` 下相关系数 rho 在优化器尺度上为 `qlogis((rho + 1) / 2)`；默认初值保持原来的自然尺度取值，`inspect_parameters()`、`extract_parameters()`、`profile_model()` 和 `simulate_fit()` 使用同一变换。补充量没有自相关或呈负自相关时请使用它：默认范围下这样的拟合会落到下界，无法通过数值检查。
- `structure` 可以取一组设置的名称：`"original"` 或 `"von_bertalanffy"`。`"original"` 是默认结构，即本包最初发布时的结构，它实现了 Zhang 和 Cadigan (2022) 的模型。它的生长增量有两处细节只在代码里，论文没有给出：logistic 增量等于最大值 50% 和 95% 时的体长（0.5 Linf 和 0.05 Linf），以及增量乘以时间步长。`"von_bertalanffy"` 同时选用 `growth_increment = "von_bertalanffy"`、`growth_transition = "bin"`、`initial_length = "growth"` 和 `initial_plus_group = "equilibrium"`（ACL 只有末组这一项）。列表可以先指定一组设置再追加，例如 `list(set = "von_bertalanffy", correlation_range = "symmetric")`。`"published"` 和 `"consistent"` 是 `"original"` 和 `"von_bertalanffy"` 以前的名称，仍然可以使用。四项设置要一起使用：在季度时间步、组宽 5 cm 的模拟检验中，只用其中一部分的拟合不能通过数值检查或有很大偏差。`"von_bertalanffy"` 也是单项设置 `growth_increment` 的一个取值：`structure = list(growth_increment = "von_bertalanffy")` 只改一项，`structure = "von_bertalanffy"` 四项都改。ALSCL 拟合的 `structure` 列表只改了四项中的一项、两项或三项时，拟合给出一条提示，列出仍为原始取值的设置（`silent = TRUE` 时不显示；`fit_scenarios()`、`hindcast_model()` 和 `retro_model()` 每次调用只提示一次）。先指定这组设置再替换其中一项的列表，例如 `list(set = "von_bertalanffy", growth_transition = "midpoint")`，不给提示。`growth_transition = "midpoint"` 下，如果生长在 Linf 估计值的 90% 以下停止（个体每个时间步留在某个体长组的概率不低于 0.99），`run_alscl()` 给出提示，`summary()` 也会显示，拟合结果中保存 `growth_check`。不能通过梯度检查的拟合（最大梯度分量不低于 0.001）会再做一轮精修。这一轮在目标函数的上升不超过其计算精度时接受能降低梯度的步长；似然在某个参数方向上非常陡时需要这样做，例如 von Bertalanffy 增量下的 Linf。第一轮之后已通过梯度检查的拟合不变。
- `run_alscl()` 和 `retro_model()` 新增参数 `t0_lower`（默认 0）。ALSCL 使用 t0 = t0_lower + exp(log_t0)，因此可以固定或估计负的 t0，例如设 `t0_lower = -1` 和 `parameters = list(log_t0 = log(t0 + 1))`。报告的 t0 在自然尺度上。在数据包中请把它存在 `fit_config$alscl` 之下。
- ALSCL 的年龄别 F 现在覆盖每个年龄（包括末组）和每个时间步：`extract_estimates(fit, "FA")`、不带区间的 `plot_fishing_mortality(type = "age")` 以及 `plot_compare_F_ts(basis = "age")` 都如此。拟合报告（`fit$report$FA`）没有变化，包含末组之前的年龄和最后一个时间步之前的时间步，并带有标准误；其余单元格按同一公式由报告的体长和年龄别尾数算出，没有标准误，因此带区间的图只显示报告中的单元格。`extract_estimates()` 把 FA 中最后一个时间步的各行标为 `extrapolated`。最后几个时间步没有正的调查观测时，从最后一个有观测的时间步起的 F 和渔获量也会被标记。
- `extract_estimates()` 接受 `N_at_age` 作为 `NA`（年龄别尾数）的别名，因为标签为“NA”的表写入 CSV 文件后，用 `read.csv()` 的默认设置读回时会丢失标签。
- `initialize_params()` 新增参数 `random_numbers`。取 `"by_process"` 时，`sim_data()` 从各自独立、抽取次数固定的随机数流中抽取补充量、F、初始尾数和调查误差，因此只在一个过程上不同的情景在其他过程上使用相同的随机数。`"sequential"`（默认）与以前相同。两种设置对同一重复编号给出不同的数据，每个重复把所用设置记录在 `provenance$random_numbers` 中。
- 结果有变：`YTF_example$fit_config` 把两个模型对数 F 的标准差固定在生成数据的 AR(1) 过程的边际标准差 F_sd / sqrt(1 - F_ar^2) = 0.302；原来是新息标准差 0.2。数据表没有变化。用保存的配置拟合 `YTF_example` 的结果因此改变：ACL 和 ALSCL 的目标函数值为 -335.14 和 -28.59（原为 -335.69 和 22.29），AIC 之差为 613.09（原为 715.96）。文档中的表格和图已重新生成，文章引用的是新值。
- `peel_step` 大于 1 时，`plot_retro()` 也把季度拟合的最后一个时间步标为“2004 Q4”这样的形式。估计值非负时，对数正态区间的下限不会低于零。两次拟合的时间步长不同时，`plot_compare_F_ts(basis = "age")` 停止。结果没有年龄元数据时，`plot_pla()` 的坐标轴标签为“Age group”。`sim_model()`、`sim_acl()` 和 `sim_alscl()` 能读取以早期名称（`sim_rep1e+05`）写出的重复文件。对旧拟合，`profile_model()` 给出的数值检查结论与 `summary()` 一致。导出函数的帮助页带有在包检查中实际运行的示例。
- `run_acl()`、`run_alscl()`、`retro_model()`、`hindcast_model()`、`fit_scenarios()`、`refit_model()` 和输入列表中的自然死亡率和调查可捕性可以取更多形式。不使用这些形式的拟合结果不变。`M` 可以是一个数，一个每个年龄组一行、每个时间步一列的矩阵（或只有一列并用于所有时间步），或者（仅 ALSCL）每个体长组一个值的数值向量。后两种形式由 `dim` 属性区分：不随时间变化的年龄别 M 写作 `matrix(M_at_age, ncol = 1)`。ALSCL 中 M 按年龄或按体长给出时，年龄别 F 等于年龄别总死亡率减去 M 按体长别尾数加权的平均值，`ZL` 等于体长别 F 加上 M 按年龄别尾数加权的平均值，报告以 `M_LAY` 保存所用的死亡率。新增 `lorenzen_M()`，按 `M_ref * (length / L_ref)^exponent` 返回按体长的 M，默认指数为 -1（Lorenzen 2022；Lorenzen 等 2022）。新增参数 `survey_q`，直接给出调查可捕性：按体长的向量，或按体长和时间步的矩阵（例如用于调查网具更换之后），用来代替 `sel_L50` 和 `sel_L95`（这两个参数现在默认为 `NULL`）；两者同时给出会报错。新增 `survey_catchability()`，为 `survey_q` 计算 logistic 和穹顶形曲线。新增参数 `survey_q_age`，是年龄别调查可捕性乘数；给出它时，`mean_log_R` 的默认初值提高 `-log(survey_q_age[1])`。`project_model()` 接受按年龄的未来 M；拟合的 M 随时间变化时必须给出。`summary()` 和 `print()` 指出非默认的输入形式。`plot_compare_selectivity()` 绘制给定的可捕性。模拟函数仍只使用单一的 M，并在报错中说明。M、`survey_q` 和 `survey_q_age` 都是假定：调查指数不能把总死亡率分成捕捞死亡率和自然死亡率，也不能确定调查可捕性的水平和下降段。
- 拟合诊断。参数实际上已到极限但没有碰到优化器边界时，数值检查现在判拟合不通过：`log_t0` 低于 -10（ALSCL；t0 等于 `t0_lower`）、标准差的对数低于 -9（方差为零），或 logit 相关系数的绝对值大于 15。这样的拟合以前是通过检查的，所以结论有变；早期版本保存的拟合保留其原有的检查结论。`diagnostics$limit_parameters` 列出这些参数及其自然尺度上的值，`diagnostics$advice` 给出处理建议（用 `map` 把该参数固定在选定的值上并重新拟合；相关系数为零时，用 `structure = list(correlation_range = "symmetric")`）。`diagnostics$plausibility` 列出不改变检查结论的合理性提示：补充个体的平均体长比第二个体长组的下界低两个体长组宽度以上；对数尺度上观测误差标准差的估计值大于 0.9；cv_len 或 cv_grow 的估计值大于 0.3；估计的初始总死亡率低于最小的自然死亡率。阈值保存在 `diagnostics$check_thresholds` 中。拟合的提示信息、`summary()` 和 `print()` 显示这些建议和提示。`diagnose_model()` 报告它们的个数，`summarize_simulations()` 增加失败原因“parameter at its limit in practice”。
- 只用一个初值（`nstarts = 1`，默认）的拟合会给出提示（`silent = TRUE` 时不显示）：单个初值可能停在局部最优，用于报告的结果建议至少使用三个初值和更大的 `start_spread`。一次运行多个拟合的函数每次调用只提示一次。默认的初值个数不变。
- `run_acl()`、`create_parameters()` 和 `retro_model()` 新增参数 `bounds = c("default", "wide")`。`"wide"` 让 ACL 的下列参数采用 ALSCL 的边界：初始总死亡率（上界由 1 改为 10）、平均捕捞死亡率（由 1 改为 2）、初始年龄别尾数和补充量的标准差（由 1 改为 10），以及 von Bertalanffy 生长率 k（由每年 0.1 到 1 改为 0.05 到 2）。默认边界不变。ACL 拟合停在某个默认上界时，提示中会指出这个参数；t0 停在上界时，提示中会说明这个上界的含义。
- 新增用于把拟合与年龄鉴定资料和外部评估相比较的输出，都由拟合结果或保存的结果算出。`length_at_age()` 返回每个年龄组和时间步的平均体长及标准差，分种群口径和调查口径（体长别尾数乘以体长别调查可捕性）。比较生长时请用它：在 ALSCL 中，Linf、k 和 t0 决定体长别生长增量和补充个体的体长，不是各年龄平均体长的 von Bertalanffy 曲线参数。`ssb_at_age()` 按年龄别成熟比例（向量，或按年龄和时间步的矩阵）和年龄别生物量返回产卵生物量，并同时给出模型按体长别成熟比例算出的 SSB；可以给出各年龄的平均体重。`relative_catch()` 返回渔获尾数和渔获重量除以其在各时间步上的均值；只拟合调查数据时，渔获量和 F 的绝对水平无法确定，它们取决于所假定的自然死亡率和调查可捕性，所以只应把趋势与上报渔获量比较。`compare_models()` 的输出有变：`growth` 把参数按模型各列成一组行并注明含义（列为 Model、Parameter、Estimate、Meaning），不再是每个模型一列；新增元素 `length_at_age`，给出两次拟合各年龄的平均体长；`correlation` 中渔获量的两行标为“CN (relative)”和“CB (relative)”，没有 `Ratio_Mean`；现在包含 ACL 拟合的渔获重量。
- 文档：模型原理一文新增“软件包与论文的差别”一节，说明 F 过程和补充量过程的边际标准差（Zhang 和 Cadigan 2022 的式 7 用的是新息方差）、默认固定的 F 过程标准差、logistic 生长增量的两个体长、增量乘以时间步长，以及初始年龄别尾数的偏差沿年龄累积。各篇文章、函数参考和手册说明了以上五项中的输入、检查和输出，并指出只拟合调查数据时 F 的水平取决于所假定的自然死亡率和调查可捕性。
- 新增数据集 `whiting_example`：北海牙鳕的调查体长指数，取自北海国际底拖网调查（NS-IBTS）第一季度的网次，1983 至 2026 年（18 个 2 cm 体长组，44 年），附各体长的体重和成熟度、ACL 和 ALSCL 的拟合设置，以及三张不进入拟合、只用于核对的表：由年龄鉴定得到的各龄平均体长和各龄指数，ICES 评估采用的各龄自然死亡率和成熟度，以及该评估的结果。数据由 ICES 拖网调查数据库（DATRAS）、ICES 资源评估数据库和 ICES（2026）整理得到，按 CC BY 4.0 许可使用；引用格式见 `?whiting_example`。新增案例“真实调查数据的拟合结果，哪些可以用？”：用多个初值对这组数据拟合两个模型，按数值检查给出的建议处理，把拟合结果与年龄鉴定资料和评估结果比较，并分别改用按年龄和年份的自然死亡率、随体长下降的调查可捕性重新拟合。
- 年龄别平均体长、相对渔获量和拟合所用固定输入的绘图。估计值不变。默认图有变：对 ALSCL 拟合，`plot_VB()` 现在画由拟合的体长和年龄别尾数算出的各年龄平均体长（`length_at_age()`，种群口径，各时间步的均值），不再标注 Linf 和 k。原来画的是由 Linf、k 和 t0 计算的曲线，而在 ALSCL 中这些参数决定体长别生长增量和补充个体的平均体长，不是各年龄平均体长的 von Bertalanffy 曲线的参数。`parameter_curve = TRUE` 把这条曲线加画为虚线参考线，在图例中标名并在图注中说明，同时画出标注；再设 `se = TRUE` 时画它的区间。不画这条曲线而设 `se = TRUE` 时，函数给出警告并只画估计值，因为模型不报告由拟合尾数算出的平均体长的标准误；依赖原图区间的脚本必须加上 `parameter_curve = TRUE`。ACL 拟合的图（von Bertalanffy 曲线）不变。`plot_compare_growth()` 的左图现在按同一口径比较两次拟合的各年龄平均体长（ACL 来自年龄-体长概率矩阵，ALSCL 来自拟合尾数），副标题给出口径和时间步，不再列出两个模型的 Linf 和 k。原来是按每个模型的生长参数各画一条曲线。右图对 ALSCL 拟合显示拟合尾数中各年龄组在各体长组的比例。两个函数中，`age_range` 对这些数值改为选取年龄组，起点可以早于 t0；结果缺少年龄、时间步、体长组中点或（ALSCL 的）体长和年龄别尾数时报错。两个函数新增参数 `observed`（年龄鉴定得到的各年龄平均体长，画成点，可带标准差或区间）、`basis`（`"population"`，或与调查中采集的年龄鉴定资料比较时用的 `"survey"`）和 `years`。新增函数：`plot_length_at_age()` 画各时间步的年龄别平均体长，可加画各时间步的年龄鉴定均值；`plot_relative_catch()` 画模型渔获尾数或渔获重量除以其均值后的序列，可加画除以同样时间步均值后的上报渔获量；`plot_natural_mortality()` 和 `plot_survey_catchability()` 画拟合所用的自然死亡率和调查可捕性。`plot_SSB()` 新增参数 `maturity_at_age` 和 `weight_at_age`，加画按年龄别成熟比例算出的 SSB（`ssb_at_age()`）；不给这两个参数时图形不变。主题新增这些图的标题和标签键，`plot_compare_growth()` 的默认标题改为“Mean length at age”。
- `run_acl()` 和 `run_alscl()` 的 `structure` 参数新增设置 `initial_deviations`，ACL 和 ALSCL 都可用。`"cumulative"`（默认）与以前相同，初始年龄别尾数的偏差沿年龄组累加。`"independent"` 让每个年龄组（包括第一个）各有一个偏差，与 Zhang 和 Cadigan (2022) 的式 11 相同；这时 `dev_log_N0` 有 `nage` 个元素，拟合结果的 `structure` 中记录这项设置。它不属于 `"von_bertalanffy"` 这组设置，可以与 `initial_plus_group` 和 `initial_length` 组合。`pa$structure` 设置它时，`sim_data()` 按相应形式生成数据；`simulate_fit()` 按拟合的形式抽取新的偏差；`sim_model()` 和 `sim_acl()` 新增参数 `structure`。默认拟合和模拟数据不变。在一项模拟检验中（`"flatfish"` 预设、不设预热期、初始偏差标准差 0.4、每种形式 20 组数据），估计模型的形式对 SSB、补充量和 F 的误差影响很小；初始偏差的标准差被估计为零的拟合，累积形式占 40% 到 55%，独立形式占 25% 到 30%；目标函数不能识别生成数据的形式。模型原理一文“软件包与论文的差别”一节给出这些结果，以及挪威长臂鳕、欧洲黄盖鲽和牙鳕重新拟合的结果。
- 新增函数 `self_test()`，检查拟合模型能否从与观测数据类似的数据估计其参数。它用 `simulate_fit()` 从拟合结果模拟数据：或保留拟合的种群（`process = "conditional"`），或按估计的分布重新抽取补充量、F 和初始偏差（`"resample"`）；再用拟合的设置在多个工作进程上对每套数据重新拟合同一模型，从拟合的初值（默认）或从其估计值（`start = "estimates"`）出发；然后把估计值与模拟所用的值比较。结果给出每次重新拟合的数值检查以及 SSB、补充量、F 和估计参数的相对误差，并给出各次重新拟合的相对误差中位数、绝对相对误差中位数、通过数值检查的比例和近似 95% 区间的覆盖率。`print()` 和 `summary()` 显示这些汇总，`plot_self_test()` 画出各年份的相对误差及其百分位数带。自检不检验所假定的自然死亡率、调查可捕性或生长形式。模型验证一文新增一节及示例。拟合和估计值不变。
- 单个估计值显示为点，请求区间时显示误差棒。边界观测缺失时，山脊图保留完整体长范围，平均残差比较图保留完整时间范围。校验山脊高度缩放参数，补充实际渲染回归测试和无网格线的双语示例。
- 平均残差比较线和观测山脊图在缺测处断开，保留孤立观测，并统一山脊图两栏的坐标与时间配色。Brewer 配色支持只有两个时间步的结果；补充绘图回归测试，重新生成受影响配图并保持无网格线。
- 选择分叉进程的会话中，优化收尾使用已验证的并行 Hessian，失败时退回顺序计算，并逐次记录计算方法。拟合过程模拟省去未使用的导数构建；拟合接口和模型方程保持不变。
- 修订了一些表述，让说明更加精确。
- 报告拟合指标或按 AIC 选择模型前，逐格核对调查正观测。多个进程向同一路径存档时会检查写入冲突。
- 校验全部映射参数名，包括具名 NULL 释放项，并在拟合前清除未使用的因子水平。预检和拟合采用相同的优化器控制项校验。
- 保留模拟的年龄-体长概率矩阵和生长转移中的微小正概率。年龄型模拟按每个年龄的体长分布对穹顶形渔业选择性加权。
- 调查图和残差图显示孤立观测，遇到缺测会断开观测线和趋势线。保留科学计数法的体长标签，ACL 捕捞死亡率热图按拟合年龄标注。
- 数值上等价的重启报告 false convergence 时，保留实际收敛的轮次；保留全部原始记录，目标函数有实质改善时仍按较低值选择。
- 回溯诊断保留优化器消息、所选轮次及收尾证据；旧结果缺少的信息继续保留为缺失值。
- 调查、体重和成熟度表混合数值、文本与因子列时保留原有数值精度；诊断采用相同转换，并拒绝复数单元格。
- 模拟汇总要求时间坐标和各量为一维实数数值向量；提前拒绝矩阵和数组，避免回收或拆列产生误导统计。
- 回溯开始拟合前校验 plot/silent；没有有限时间与估计值配对时拒绝绘图，部分有效序列仍保留缺失间隔。

## ALSCL 2.4.3

- 在抽样或写文件前核对模拟生物学数组与参数的一致性；拟合前拒绝已保存调查可捕性与元数据不一致的模拟。内容匹配的旧模拟对象仍可使用。
- 模拟案例的 F 标准差改为由操作模型的新息标准差和时间相关系数换算的边际标准差。重新生成数据、拟合结果和配图，并说明生成过程与拟合过程仍有哪些不同假设。
- 生长比较函数的参考示例直接定义所需参考数据，可独立运行；在独立环境中执行中英文网站示例。
- 正式数据示例去掉当前会话的 TMB 对象后仍保留 `alscl_fit` 类，使保存后读取的结果继续通过 `summary()` 输出诊断。
- F 热图和生长概率面板统一采用全局比较图例位置，lag 和 QQ 诊断统一采用全局散点大小。重新生成受影响的配图，保持无网格线。
- 说明过程重抽样会从新种群状态重新计算调查预测，共用 F 指各组共用一条时间序列。补充回归检查并实际执行完整拟合及验证示例。


## ALSCL 2.4.2

- `plot_compare_selectivity()` 可直接使用保存后读取的评估结果，从保留的输入配方恢复固定调查可捕性，无须重新拟合。
- 应用保存的 `acl_theme()` 设置时，可恢复自动坐标刻度和调查标签等可为空的设置。回溯图 rho 和比较图数值标注继承所选字体。
- 生长比较图默认采用拟合年龄，显式范围不得早于任一模型的 `t0`，避免负体长外推；原有有效的显式范围仍可使用。
- 模拟生成和拟合统一接受编号 0，重复编号须为互不重复的非负整数。
- 绘图教程检查执行当前的多个代码块，并按 `facet_by` 检查示例，将无网格线验证纳入自动检查流程。
- 合并中英文代码示例时，即使注释或空行数不同，也保留全部可执行代码，并新增生成器回归检查。


## ALSCL 2.4.1

- README 提供英文入口页和独立的简体中文版，包含安装、示例及任务教程链接。
- `simulate_fit()` 返回的输入列表保存实际固定的标量参数值，包括未显式提供、由数据计算后固定的 `mean_log_R`。模拟数据重新拟合时保持相同固定假设，自由参数仍使用原来的初值策略。
- 新 ALSCL 报告保存 `dev_log_N0`，使条件模拟保留三组过程偏差，保存和读取评估后也可使用。缺少该偏差的旧报告仍能读取。
- 补齐比较图的 `point_size`。未设置时继承全局值（2.5）；显式设置的旧参数 `obs_size` 和 `compare_point_size` 仍有效，调用中的 `point_size` 优先。重新生成受影响的配图，继续保持无网格线。
- 将新增字体参数放在原参数之后，保留 `plot_fishing_mortality()` 按位置传入 `base_theme` 的旧写法。
- 正式数据示例在拟合前检查 ALSCL 至少为 2.4.0；软件包声明和安装说明统一要求 R 4.1 或更高版本。
- 说明过程偏差默认参与估计，也可通过 `map` 固定或共享，并列出过程重抽样和预测检验对此的限制。
- 模型验证教程拆开数据加载与源模型拟合，仅做预测检验时只需 `x`，不再要求完整拟合通过。新增教程路径和提前版本检查的回归测试。


## ALSCL 2.4.0

- 绘图函数统一参数名：分面布局用 `facet_ncol`、`facet_nrow` 和 `facet_scales`，线宽用 `line_size`（主题键 `compare_linewidth` 改为 `compare_line_size`），`point_size = NULL` 继承新的主题键 `point_size`（2.5），所有图默认 `se = FALSE`，包括 `plot_deviance()`。`plot_CatL()` 和 `plot_residuals()` 用 `facet_by`（“length”或“year”）选择布局，不再用 `type`。旧参数名仍可用，每个会话警告一次。
- 种群图 `plot_SSB()`、`plot_biomass()`、`plot_abundance()`、`plot_catch()` 和 `plot_deviance()` 与其他单模型图一样接受 `title`、`xlab`、`ylab` 和字体参数，`plot_fishing_mortality()` 补上缺少的五个字体参数。调用中给出的值替换主题设置。
- `plot_compare_annual_F()` 更名为 `plot_compare_F_ts()`：它按模型时间步汇总 F，从未把季度值年化。
- 图标题改为句首大写。标题键 `CatL_by_length`、`CatL_by_year` 取代 `CatL_year`、`CatL_year_dist`；`compare_F_ts` 取代 `compare_annualF`；`plot_retro()` 使用 `retro` 键；`plot_pla()` 使用新增的 `ylab$length`。时间步面板在所有图中标为“Year 2000”，季度拟合标为“2000 Q2”；年龄面板统一标为“Age bin”。
- 教程改写为任务页：每页先说明目的，再按编号步骤给出要运行的代码、原因、应看到的结果和出错时的处理，最后列出下一步。版本历史只保留在本页。
- 示例图：每个绘图函数的参考页，以及 `check_fit()`、`fit_scenarios()`、`profile_model()`、`project_model()`、`hindcast_model()`、`simulate_fit()`、`sim_data()` 和回溯函数的参考条目，都展示示例代码生成的图。`acl_theme_set()` 展示五种调色板及各颜色的用途（`docs/figures/palettes/`，由 `scripts/palette_swatches.R` 生成），配色页展示同一张图在每种调色板下的效果。
- 绘图标签对同一个量使用同一名称：“Spawning biomass (SSB)”、“Catch numbers (CN)”、“Abundance”；`plot_recruitment()` 的坐标轴标为“Recruitment”。图谱按新标签重新生成，每张图的说明都写明图中内容、何时使用和图形规律的含义。
- 双语手册、书稿和 Wiki 由 `scripts/build_manual.py` 从中英文章对生成，每篇教程每种语言只写一次。

## ALSCL 2.3.0

- 正式发布 2.2.9 之后新增的 19 个评估工作流函数（数据准备与检查、结果提取与存档、敏感性情景、剖面、投影、拟合模型模拟与留出预测检验），共 64 个导出函数。
- `run_alscl()` 和 `retro_alscl()` 与 `run_acl()` 一样推断 `growth_step`：NULL 时 rec.age 小于 1 取 rec.age，否则取 1。年度 ALSCL 数据若 rec.age 小于 1，请显式传入 `growth_step = 1`。
- `fit_scenarios()` 默认 `model = "acl"`；每个情景只用一个初值，除非 x 或调用设置了 `nstarts`，与 `hindcast_model()`、`retro_model()` 规则相同。`retro_model()` 同时接受 `model` 和 `model_type`。
- `simulate_fit()` 生成的输入列表不再携带源拟合的 `output`、`ncores` 和 `silent` 设置。
- 所有工作进程数都遵守 `R CMD check` 的两进程限制。
- 示例脚本改用导出的 `read_survey_csv()`、`prepare_alscl_data()` 和 `check_alscl_data()`；旧辅助脚本的读取函数改为调用包函数。图谱改为 44 张；修正速度文档的过时表述、指南数值、函数参考及四个网页。

- 新增 `simulate_fit()`：给定拟合状态或重新抽取平稳过程后生成调查数据；新增 `hindcast_model()`：用扩展时间窗口进行调查预测检验，并提供配对持平基准。保留真值、失败诊断、评分分母及无网格案例图。
- 投影默认拒绝已知失败拟合；模拟批次新增 `nstarts`；评估配方记录可取得的源码提交、核心／R 摘要和运行环境，重新拟合时提示变化。

- 统一模型名称，分别说明种群数量、调查观测、存活和生长过程；明确调查可捕性、模拟 F 基准与新息标准差、自然参数尺度和名义置信水平，保留现有参数名与计算方式。
- 修正残差图分面说明，介绍统一的 ACL／ALSCL 模拟入口，补齐中文返回字段解释，清理段落转义符，并按当前操作重组教程。概率矩阵及调查可捕性图标题与说明书保持一致。

- 新增公开 CSV／Excel 导入、无须编译的数据与参数检查，和核心拟合共用实际初值、上下界及 map；保留原始数值精度，并统一检查逻辑控制参数。
- 新增拟合结果汇总与提取、可移植评估文件和基于记录的重新拟合，保留旧列表访问及拟合语法。
- 新增条件标准化残差表及无网格热图、实际时间滞后图和 QQ 图，不宣称为校准过的统计检验。
- 新增具名敏感性批次和自由标量参数剖面，逐项保留数值状态、警告与错误；只并行独立拟合，避免嵌套进程。
- 新增确定性 ACL／ALSCL 投影，显式提供未来 F、补充与生物学输入，正确处理最后一个时间步死亡率的时序，不隐含不确定性、MSY 或 TAC 计算。
- 新增统一 ACL／ALSCL 模拟拟合与偏差、RMSE、覆盖率汇总，按真值对齐并报告失败率及各项分母；中英文文档、网站及 Wiki 第 16 章完整说明六类工作流，配六张新无网格图。

- 生长图默认采用拟合年龄，拒绝显式指定 t0 之前的范围，避免负长度外推和倒置区间；带或不带区间时的参数标注、字体及生长轴标签保持一致。
- 捕捞死亡率图继承全局标题、轴标签、刻度及留白；支持主题名称和原有主题对象，并保持无网格。
- 调查比较图使用独立的调查指数标签；新的 survey 标签优先，同时兼容旧的自定义 abundance 标签，不再误用渔获量标签。
- 回溯教程明确说明，含观测和报告的保存结果无需活跃 TMB 对象即可绘制山脊图。
- 生长参照曲线名称必须非空且不与任一模型标签重复，避免不同曲线被错误连接。
- 残差分面独立选择平滑方法与 span，稀疏组不再取消或改变其他组的趋势。
- SSB、生物量、丰度和渔获量图的所有模式及区间版本继承全局标题、坐标标签、刻度和留白。
- 过程偏差图区分对数偏差与乘数；调查指数及体长组成图使用准确的标题。
- 中英文示例先生成回溯结果，再用于绘图；年份剖面图使用实际生效的线宽参数。说明书配图重新生成并保持无网格。

## ALSCL 2.2.9

- 2.2.9 中，省略的通用 `line_size` 与 `se_alpha` 继承 `acl_theme_set()`（默认 1.5 与 0.2），函数显式参数优先。比较曲线遵守 `linetypes` 与 `compare_linetypes`，残差／指标组合图标题及 F 分面文字继承全局字体设置。默认仍无网格。ACL F 偏差图按年龄数字排序；`plot_pla(x_breaks = c(1, 5, 10, 15))` 选择年龄组刻度，不删除热图单元。
- 默认 `plot_CatL(exp_transform = FALSE)` 绘制自然对数调查指数，并在纵轴标明尺度；`exp_transform = TRUE` 绘制原尺度调查指数，预测曲线为中位数。显式 `ylab` 覆盖自动标签。山脊图在对数尺度稳定归一化，极大或极小的有限对数预测仍可绘制；非有限预测会报错。
- `sim_acl()` 将每次重复的结果（包括失败状态）保存到 `result_rep_<iter>`。复用输出目录时，本轮失败记录会替换旧成功结果；汇总前检查 `converge` 和 `error`。写入失败会明确报告，不能视为已经保存。`simulation_to_tables(sm, pa)` 使用模拟结果的长度坐标，并拒绝与参数不一致的坐标，不再给观测重新贴错标签；没有坐标的旧模拟可使用匹配的参数元数据。
- `create_parameters(species = "krill", model_type = "acl")` 提供 Linf 初值 90 和边界，不会自动固定 Linf，也不更改 M、nage 或时间步长。需要固定时，显式传入 `map = list(log_Linf = factor(NA))` 和选定初值；生物设置仍需在拟合参数中提供。
- 两个编译模型在极小总死亡率下稳定计算 Baranov 渔获比例，与模拟器一致，避免相减抵消为零；普通量级结果仅可能在浮点精度上变化。

- 标准误计算结束后，返回的可执行 TMB 对象会恢复到最终拟合参数。在拟合所在的 R 会话中，`fit$obj$report()` 与 `fit$report` 因此描述同一个拟合状态，包括顺序计算及并行失败后的回退。已保存的估计值和标准误不因此改变。序列化保存的结果仍需重新拟合后才能使用可执行 TMB 对象。
- `plot_compare_residuals()` 和 `plot_compare_CatL()` 除时间及体长元数据外，也核对已知观测值及正观测掩码。请传原始拟合表；修改数值或将缺失单元改为观测会报错。没有保存观测的旧结果仍可使用，但无法完整核验观测匹配。比较图的观测点排除零值和 NA，与拟合约定一致；这些位置仍可显示预测曲线。
- 完整模拟保留真实零值和极小正调查观测，不再把小于 10⁻⁶ 的值替换为 10⁻⁶。调查生物量等于调查尾数乘以重量，零资源情形也保持一致。只有原先触发下限的新模拟数据会变化，旧保存数据不改写。拟合规则不变：`zero_action = "missing"` 将零视为缺失，`"error"` 拒绝零值；全零调查没有正观测，不能使用当前对数正态模型拟合。
- 模拟体长中点必须落在对应组内，检查规则与拟合一致；首尾组仍吸收分布尾部。参数准备阶段会拒绝无效分组，生物量计算和模拟前还会再次检查，包括用户手动修改的输入；错误发生在随机抽样和写文件前。
- 已验证的 TMB 版本为 1.9.21 和 1.9.25。现有 Windows、macOS、Linux 检查已在 1.9.25 上通过两模型、两种 AD 框架的严格并行一致性测试，不允许用单核回退代替通过；Windows 使用 socket 进程，并跳过 Unix 分叉进程的测试。其他 TMB 版本继续使用顺序计算保护。这扩大了可启用加速的版本范围，不保证小模型也会提速；实际方法请看 `fit$sd_info`。

## ALSCL 2.2.8

- 调查拟合图不受矩阵行列名影响；残差截断必须为正，完整模拟过程参数在随机抽样及写文件前验证。
- 快速模拟的尾部概率与核心一致；保存前检查生物输入、生成结果及完整模拟器概率和。
- 拟合、诊断与比较统一解析 tibble 和因子观测；回溯同步截短按时间步设置的 map。
- F 和比较图检查完整不确定性，统一年龄顺序及矩阵位置坐标，残差图遵守标签和标题位置。
- F 时间序列比较明确转用最大值／均值汇总函数，不再静默丢弃；保留默认无网格并刷新相关配图。
- 开发模式的 socket 进程加载同一源码目录；CI 检查源码及安装模式。

## ALSCL 2.2.7

- 显式有限外体长边界会明确报错；模型继续以首尾组吸收分布尾部，原有区间标签及默认输入保持兼容。
- 丰度图按矩阵位置与拟合年份、体长标签对齐，行列名称不会造成坐标丢失或组别错配。
- 丰度、补充量和偏差区间检查标准误的完整性、有限性及非负性；偏差图在 se = FALSE 时可直接使用报告估计，不依赖标准误表。
- 生长曲线在所有模式遵守 ylab；没有可用协方差时，保留字号、刻度、主题和标注设置。同步中英文文档、网站、Wiki 与帮助页，保留默认无网格样式。

## ALSCL 2.2.6

- 2.2.6 进一步保证 SSB、丰度、生物量、渔获量、偏差和捕捞死亡率图在主题加载失败后的回退路径也不显示网格。显式指定的主题仍优先。说明书的 ggplot 导出统一检查各子图的主、次网格；发现网格时停止导出并保留原文件。正式 2.2.6 下载包包含更新后的帮助图片。

## ALSCL 2.2.5

- 补齐所有说明书配图，包括旧帮助图、案例、正式数据示例和基准图。图片链接按内容添加版本标记，避免旧图片缓存。

- 软件包所有绘图函数画的图默认都没有主、次网格线，仍可用 ggplot2 主题显式添加。
- 统一 socket 进程安装库，诊断核对拟合数据，共用稳健比较指标，修正陡峭 logistic 与零死亡率模拟，绘制可用生物量区间并明确不支持的绘图；同步双语指南及可运行帮助例子，网站安装版本由 DESCRIPTION 生成。

## ALSCL 2.2.4

- 在 socket 批次拟合前求值路径及参数变量；全部回溯拟合失败时仍返回诊断，包括请求绘图的情况。
- 同模型不同配置使用独立图例，轨迹保留各自年份，与观测配对的图核对元数据。
- 山脊图、残差图及保存结果保留缺测和零值掩码；补充年龄按年换算成正确时间步滞后。
- 快速模拟器的 mean_F 等于实际轨迹平均值，并支持零 F；新生成示例会改变，原内附数据保留原始真值。
- 核对预热与模拟时长是否对齐时间步，只有一个时间步的输出保持矩阵形式，并在模拟、转表及批次拟合中保留 first.year。
- 同步中英文文档、函数参考、书稿与 Wiki。

## ALSCL 2.2.3

- 两个核心拟合函数按 `growth_step` 检查规则时间表头；整个时间步缺测时保留调查的 `NA` 列，并提供完整重量及成熟输入。
- 模型比较前核对观测与元数据，返回数值检查结果及比较资格；数值筛查失败或旧对象缺少可核对数据时，不自动给出优选模型。
- 支持 `retro_acl(x)`、`retro_alscl(x)` 及显式覆盖设置，返回完整拟合与各次截短的诊断、错误和筛查前后 rho；必要拟合失败时不报告通过筛查的 rho。
- 指标图共用缺失值计算规则；ALSCL 体长别 F 图按数值体长中心及正确对应的区间绘制，ACL 旧体长别名保留并警告。
- 更新中英文工作流，保留逐项传参写法、可选 F 结构及加速设置。

## ALSCL 2.2.2

- 默认新增受保护的 Newton 收尾（`polish = TRUE`），保留每轮原始优化结果；同一点后续误报失败不再覆盖先前成功结果，原始收敛代码仍可核查。
- 两个拟合函数、回溯分析及模拟拟合新增 `F_structure = "year"`：每时间步共用一个 F，使用正确归一化的一维 AR(1) 似然。默认保留原来的组别 × 时间结构，旧调用写法和加速设置继续支持。
- 新增自然尺度边界、协方差条件数、高参数相关和独立数值筛查。共用 F 偏差图显示单一序列，详见[完整调查案例](../articles/case-fit-survey.html)。
- 同步中英文文档、网站及 Wiki。收尾可能改变数值精度层面的估计；旧加速基准不构成跨版本逐位一致的承诺。

## ALSCL 2.2.1

- 补全必需输入、可估计参数和 map 规则；正式数据脚本使用模型默认 map（ACL 10 个 / ALSCL 13 个自由标量参数），重新运行诊断和配图，另列只固定 t0 的可选配置。
- 新增完整可执行的 CSV/Excel → 输入列表流程，直接运行 `run_acl(x)` 和 `run_alscl(x)`，检查诊断、导出 PNG 图、保存可复用输入及可移植结果。
- 扩充中英文[正式数据案例](../articles/case-fit-survey.html)，提供完整脚本、三表格式、分模型配置、单位换算、固定参数说明和示例实际生成的配图。
- 同步 README、Wiki 和书稿；模型似然、拟合接口及加速默认设置保持不变。

## ALSCL 2.2.0

- `run_acl(x)` 和 `run_alscl(x)` 都支持输入数据包及扁平命名参数列表。显式传参优先，使用 `YTF_example` 时自动选择对应模型的拟合配置。
- 保留原来的按位置传参、命名传参和 `do.call()`。新写法共用原有优化与标准误加速，默认仍为 CppAD。
- 拟合前检查列表名称、必需输入与模型配置；保留显式 `NULL` 覆盖，并区分模拟参数和拟合参数。
- 同步更新英文与简体中文示例、R 帮助、函数参考和工作流脚本。参见[输入列表与参数覆盖](../articles/first-model.html)。

- delta 方法只剩一项待算量时使用单核直接计算，避免启动不必要的 socket 进程及单组分割错误。

## ALSCL 2.1.0

### 各系统上的速度设置

标准误现在在 Windows 以及 RStudio、R.app、Positron 中也能使用多个核：当 delta 方法预计超过约 3 秒时，由 socket 进程计算，结果逐位相同。每次拟合在 `fit$sd_info` 中记录标准误的计算方式，`alscl_speed_info()` 显示设置在本机上的实际效果。新增的[速度设置](../articles/speed.html)一文详细说明每项设置。

### 速度设置

新增 `alscl_speed()`，用于设置拟合时标准误的计算方式。默认在单次拟合内用多个核计算标准误，结果与 ALSCL 2.0.0 逐位相同；基准测试中拟合快 1.13-1.24 倍。`alscl_speed(framework = "TMBad")` 改用 TMB 的 TMBad 库编译模型，拟合快 1.25-1.68 倍，但估计值与默认设置略有差异。参见 [`alscl_speed()` 函数参考](../reference/alscl_speed.html)。

### 并行拟合更新

`run_acl()` 与 `run_alscl()` 新增 `nstarts`，可以将总初值数与 `ncores` 工作进程数分开设置，保留原有默认行为。返回诊断包含实际 PID 与 CPU 时间。参见[并行性能实测](../articles/reproducibility.html)中的相同工作量计时和可复现证据。

## ALSCL 2.0.0

- ACL 与 ALSCL 两种调查体长模型，支持年度或季度时间步。
- 内置 YTF 教学数据、完整模拟流程、Excel 模板及实测数据导入说明。
- 拟合诊断、模型比较与回溯分析。
- 可调整的 ggsci 调色板，时间顺序山脊图默认使用 viridis 渐变。

## 文档网站

文档提供英文与简体中文版本，通过导航栏语言链接切换当前页面。网站包含按任务组织的教程、已有示例图，以及每个公开函数的独立参考页。

函数签名和默认值在每次构建时从 R 源代码提取；功能、参数、返回值和使用说明与包文档一同维护。
