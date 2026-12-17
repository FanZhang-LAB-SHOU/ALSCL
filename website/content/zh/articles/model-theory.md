# 模型原理

[Zhang 和 Cadigan (2022)](https://doi.org/10.1111/faf.12673) 在正文介绍 ALSCL，在附录 S1B 介绍用于比较的年龄结构模型 ACL。下列方程采用软件包的时间单位和参数化方式。第 1 步用[理解第一次拟合](first-model.html)中的 ALSCL 拟合对象 `b` 检查概率矩阵。第 2 步将年死亡率换算为模型每个时间步的死亡率。

<h2 id="equations">方程</h2>

<h3 id="dynamics">种群动态</h3>

令 $`i=1,\ldots,A`$ 为年龄组索引，$`a_i=a_{rec}+(i-1)\Delta t`$ 为实际年龄，$`t`$ 为时间步。ACL 将补充量计入最小年龄组，将存活个体推进至下一年龄组，并把末组（plus group）的存活个体保留在末组中：

```math
N_{1,t}=R_t,\qquad Z_{i,t}=M+F_{i,t},
```

```math
N_{i+1,t+1}=N_{i,t}\exp(-Z_{i,t}),\qquad i=1,\ldots,A-2,
```

```math
N_{A,t+1}=N_{A-1,t}\exp(-Z_{A-1,t})+N_{A,t}\exp(-Z_{A,t}).
```

M 和 F 是每个时间步的瞬时死亡率；季度模型的 `growth_step=0.25`，M 和 F 也须使用季度率。生长参数 $`k`$ 按年定义。

自然死亡率也可以按年龄组和时间步给出，形式是一个矩阵，每个年龄组一行，每个时间步一列，或者只有一列并用于所有时间步。这时用 $`M_{i,t}`$ 代替 $`M`$：

```math
Z_{i,t}=M_{i,t}+F_{i,t}.
```

存活方程和末组方程的形式不变，所以在末组中，从 $`A-1`$ 年龄组进入的个体和原来就在末组的个体各自按本年龄组的死亡率死亡。ACL 不接受按体长给出的 M。它只跟踪各年龄的尾数，每个时间步都按年龄别体长分布重新分配体长，个体并不保留自己的体长，所以无法对它们施加按体长的死亡率。

<h3 id="fishing">捕捞死亡率</h3>

ACL 按年龄估计 F，ALSCL 按体长估计 F。以 $`s`$ 表示相应的年龄或体长组，两个模型均使用可分离的 AR(1) × AR(1) 对数 F 偏差：

```math
F_{s,t}=\exp(\mu_F+d_{s,t}),\qquad
\mathrm{Cov}(d_{s,t},d_{s-h,t-j})=\sigma_F^2\phi_S^{|h|}\phi_T^{|j|}.
```

这里 $`\sigma_F`$ 是 TMB 可分离 AR(1) 密度经缩放后的边际标准差；相关参数描述组间和时间上的相关性。该式已经包含边际方差，无需再除以 $`1-\phi^2`$ 因子，那是新息方差参数化的写法。模型不估计自然死亡率 M。它作为输入给出，可以是一个数、一个按年龄组和时间步的矩阵，或者（仅 ALSCL）一个按体长组的向量（[准备调查数据](data-preparation.html#bundle)）。

<h3 id="recruitment">补充量</h3>

拟合模型用 AR(1) 对数偏差描述补充量。与边际标准差 $`\sigma_R`$ 一致的平稳形式为：

```math
R_t=\exp(\mu_R+r_t),\qquad
r_1\sim N(0,\sigma_R^2),\qquad
r_{t+1}=\phi_R r_t+\eta_t,\quad
\eta_t\sim N\!\left(0,\sigma_R^2(1-\phi_R^2)\right).
```

$`\exp(\mu_R)`$ 是补充量的中位数；算术均值还包含 $`r_t`$ 的方差。完整的操作模型 `sim_data()` 使用 Beverton-Holt 亲体补充关系及随机偏差，是另一套补充过程。

<h3 id="initial">初始条件</h3>

第一个时间步的最小年龄组由 $`R_1`$ 给定，其余年龄组按初始死亡率与逐组偏差递推：

```math
\log N_{1,1}=\log R_1,\qquad
\log N_{i,1}=\log N_{i-1,1}-Z_{init}+u_{i-1},\quad
u_{i-1}\sim N(0,\sigma_{N0}^2).
```

因此 $`\log N_{i,1}=\log R_1-(i-1)Z_{init}+\sum_{j=1}^{i-1}u_j`$，偏差沿年龄组累积，相邻年龄组的总偏差因而相互相关。ALSCL 再用初始年龄-体长概率分配这些个体。在默认的原始结构中，第一个时间步的末组只含一个世代。`structure` 参数提供平衡状态的末组，对 ALSCL 还提供由生长转移推算的初始年龄别体长分布（[选择拟合设置](fitting-controls.html#structure)）。`structure = list(initial_deviations = "independent")` 时，各年龄组的偏差相互独立，与论文的式 11 相同：对每个年龄组 $`i`$（包括第一个），$`\log N_{i,1}=\log R_1-(i-1)Z_{init}+u_i`$，$`u_i\sim N(0,\sigma_{N0}^2)`$（[软件包与论文的差别](#difference-initial)）。

<h3 id="pla">年龄-体长转换（ACL）</h3>

给定年龄的体长服从均值由 von Bertalanffy 曲线决定的正态分布：

```math
\mu_i=L_\infty\left[1-e^{-k(a_i-t_0)}\right],\qquad
\sigma_i=CV_L\mu_i,
```

```math
p_{l|i}=\Phi\!\left(\frac{UB_l-\mu_i}{\sigma_i}\right)
       -\Phi\!\left(\frac{LB_l-\mu_i}{\sigma_i}\right),\qquad
N_{l,t}=\sum_i p_{l|i}N_{i,t}.
```

`pla` 保存给定年龄时个体落在各体长组的概率，可用 `plot_pla()` 查看。体长组边界必须与调查一致。附录 S1A 的式 A2 在组中点附近用四阶泰勒展开近似计算积分。软件包用正态分布的累积概率之差计算组内概率，在右尾改用上尾概率之差，再将每一列归一化。

<h3 id="growth">生长转移矩阵（ALSCL）</h3>

ALSCL 保留 $`N_{l,i,t}`$ 的体长、年龄、时间三个维度。$`G_{j,l}`$ 表示从源体长组 $`l`$ 转入目的体长组 $`j`$ 的概率。普通年龄组的存活与生长为：

```math
N_{j,i+1,t+1}=\sum_l G_{j,l}N_{l,i,t}\exp[-(M+F_{l,t})].
```

末组同时接收前一年龄组新进入的存活个体和本组继续存活的个体，两者均按生长矩阵在体长组间转移。补充个体按最小年龄的体长分布进入第一年龄组。G 的各列和为 1，不允许缩短，最大体长组吸收右尾概率。

M 按年龄组和时间步或按体长组给出时，用体长组 $`l`$、年龄组 $`i`$、时间步 $`t`$ 的死亡率 $`M_{l,i,t}`$ 代替 $`M`$。按年龄和时间步的矩阵对同一年龄组的所有体长给同一个值，按体长的向量对同一体长组的所有年龄组和时间步给同一个值。普通年龄组和末组的方程变为：

```math
N_{j,i+1,t+1}=\sum_l G_{j,l}N_{l,i,t}\exp[-(M_{l,i,t}+F_{l,t})],\qquad i=1,\ldots,A-2,
```

```math
N_{j,A,t+1}=\sum_l G_{j,l}\left\{N_{l,A-1,t}\exp[-(M_{l,A-1,t}+F_{l,t})]+N_{l,A,t}\exp[-(M_{l,A,t}+F_{l,t})]\right\}.
```

生长增量的均值是下面的平滑递减函数，标准差为 $`CV_G\mu_{\Delta L}`$：

```math
\mu_{\Delta L}(L)=\frac{\Delta t(1-e^{-k})L_\infty}
{1+\exp\!\left(-\log(19)\frac{L-0.5L_\infty}{0.05L_\infty-0.5L_\infty}\right)}.
```

默认设置采用 Zhang 和 Cadigan (2022) 式 6 的 logistic 曲线。软件包设定[两个特征体长](#difference-increment)，[按时间步长换算增量](#difference-step)，并以组中点为起始体长。使用 `structure = "von_bertalanffy"` 时，若起始体长低于 $`L_\infty`$，ALSCL 采用增量 $`(L_\infty-L)(1-e^{-k\Delta t})`$，假定起始体长在组内均匀分布，同时调整两项初始条件（[选择拟合设置](fitting-controls.html#structure)）。

`pla` 给出特定年龄的体长分布。`G` 给出从某个体长组出发，一个时间步后的体长分布。ALSCL 报告体长别捕捞死亡率（`FL`），并根据同一世代的存活比例推算年龄别捕捞死亡率（`FA`）。

报告中的 `FA` 和年龄别总死亡率（`ZA`）不含末组和最后一个时间步。用 `extract_estimates(fit, "FA")` 可取得完整序列。M 为常数时，该函数用体长和年龄别尾数（`NLA`）及体长别总死亡率（`ZL`）补算其余数值。拟合报告中有 `M_LAY` 时，则用 `NLA`、`FL` 和 `M_LAY` 计算。

M 随年龄或体长变化时，年龄别 F 和体长别总死亡率需要另行定义，因为同一年龄的个体体长不同，同一体长的个体年龄也不同。年龄别总死亡率（`ZA`）是该年龄组的尾数在一个时间步内的下降率，年龄别 F（`FA`）等于它减去 M 在各体长上的平均值，以该年龄组的体长别尾数为权重：

```math
Z^{A}_{i,t}=\log\sum_l N_{l,i,t}-\log\sum_l N_{l,i,t}\exp[-(M_{l,i,t}+F_{l,t})],\qquad
F^{A}_{i,t}=Z^{A}_{i,t}-\frac{\sum_l N_{l,i,t}M_{l,i,t}}{\sum_l N_{l,i,t}}.
```

体长别总死亡率（`ZL`）等于体长别 F 加上 M 在各年龄组上的平均值，以该体长组的年龄别尾数为权重：

```math
Z^{L}_{l,t}=F_{l,t}+\frac{\sum_i N_{l,i,t}M_{l,i,t}}{\sum_i N_{l,i,t}}.
```

`ZL` 汇总各年龄组的死亡率。M 随年龄变化时，各年龄组的实际死亡率可能与这个平均值不同。M 为单一数值时，两个定义简化为 `FA = ZA - M` 和 `ZL = FL + M`。按年龄和时间步或按体长给出 M 时，`M_LAY` 按体长组、年龄组和时间步保存所用的 M。

<h3 id="derived">派生量</h3>

输入的平均个体重量 $`w_{l,t}`$ 和成熟比例 $`m_{l,t}`$ 用于计算体长别生物量和产卵生物量（SSB）及其总量：

```math
b_{l,t}=N_{l,t}w_{l,t},\qquad sb_{l,t}=b_{l,t}m_{l,t},\qquad
B_t=\sum_l b_{l,t},\qquad SSB_t=\sum_l sb_{l,t}.
```

`CN`、`CB` 是模型推算的渔业渔获尾数与渔获重量，区别于输入的调查指数。生物量单位由个体重量单位和丰度尺度共同决定。丰度尺度等于调查指数的尺度除以拟合所用的调查可捕性。使用默认的 logistic 曲线时，可捕性的最大值固定为 1（见下一节），丰度尺度就是完全可捕体长处指数的尺度。只有当指数是绝对丰度估计时，丰度、生物量、SSB、补充量、`CN` 和 `CB` 才是绝对量；使用相对指数时，它们是相对值。

渔获量由 Baranov 渔获方程算出，用到估计的 F、估计的丰度和给定的 M。似然中没有渔获数据。ACL 按年龄组计算渔获量，ALSCL 按体长组和年龄组计算：

```math
C_{i,t}=N_{i,t}\frac{F_{i,t}}{Z_{i,t}}\left(1-e^{-Z_{i,t}}\right),\qquad
C_{l,i,t}=N_{l,i,t}\frac{F_{l,t}}{F_{l,t}+M_{l,i,t}}\left(1-e^{-(F_{l,t}+M_{l,i,t})}\right).
```

`CN` 是一个时间步内各组渔获量之和，ALSCL 拟合的 `CB` 是体长别渔获量乘以体长别体重之和。F 和渔获量的水平取决于给定的 M 和调查可捕性（[调查观测](#survey)）。有三个函数返回可与年龄鉴定资料和该种群的其他评估相比较的量。`length_at_age()` 返回每个年龄组和时间步的平均体长及其标准差。`ssb_at_age()` 按年龄别成熟比例计算 SSB。`relative_catch()` 返回渔获量除以其在各时间步上的均值。用法见[评估工作流](assessment-workflows.html#outputs)。

<h3 id="survey">调查观测</h3>

令 $`I_{l,t}`$ 为调查指数，$`N_{l,t}`$ 为种群尾数。调查观测使用对数正态模型：

```math
\log I_{l,t}=\log q_l+\log N_{l,t}+\epsilon_{l,t},\qquad
\epsilon_{l,t}\sim N(0,\sigma_I^2),
```

```math
q_l=\left[1+\exp\!\left(-\log(19)\frac{L_l-L_{50}}{L_{95}-L_{50}}\right)\right]^{-1}.
```

`sel_L50`、`sel_L95` 固定调查可捕性 q，在两个指定体长处分别取 0.5 和 0.95，对大个体 q 趋近于 1；它们描述的是调查，渔业选择性是另一个量。模型不估计可捕性的比例系数；把指数乘以一个常数，丰度、生物量、补充量和渔获量的估计也乘以同一常数，捕捞死亡率不变。`exp(report$Elog_index)` 给出原尺度的中位数，算术均值还需乘以 $`\exp(\sigma_I^2/2)`$。

也可以用 `survey_q` 直接给出体长别调查可捕性。可捕性不随时间变化时用向量，调查网具更换等导致可捕性改变时用按体长组和时间步排列的矩阵。`survey_q_age` 给出年龄别乘数。以 $`N_{l,i,t}`$ 表示各时间步的体长和年龄别尾数（在 ACL 中为 $`p_{l\mid i}N_{i,t}`$），观测模型可写为

```math
\log I_{l,t}=\log q_{l,t}+\log\sum_i q^{A}_i N_{l,i,t}+\epsilon_{l,t}.
```

默认的 $`q_{l,t}=q_l`$ 采用 logistic 曲线，$`q^A_i=1`$。只用调查数据难以同时确定调查可捕性和种群数量的尺度，因此 Zhang 和 Cadigan (2022，第 2.2 节) 固定调查可捕性曲线来确定丰度尺度。软件包按原值使用输入的可捕性。`survey_catchability()` 的 logistic 曲线趋近于 1，穹顶形曲线的峰值为 1。两条曲线在调查体长组中点上的最大值都可能小于 1。

设想只跟踪一个尚未进入末组的世代，忽略观测误差，用 $`I_{i,t}=q_iN_{i,t}`$ 表示其年龄别指数。经过一个时间步，对数指数的下降量为

```math
\log(I_{i,t}/I_{i+1,t+1})=Z_{i,t}-\log(q_{i+1}/q_i).
```

在这个例子中，如果可捕性随年龄下降，误将其视为常数可能会高估死亡率。一个体长组往往包含多个世代。仅凭这个单一世代的关系，无法判断调查可捕性呈穹顶形时，按体长拟合的死亡率会向哪个方向偏移。

[Cook (2013)](https://doi.org/10.1016/j.fishres.2013.01.003) 讨论了仅用调查数据评估时，渔业选择性、自然死亡率与调查可捕性可能相互混淆的问题。在 [Thompson (1994)](https://doi.org/10.1139/f94-265) 研究的特定年龄结构模型中，指数–logistic 选择性曲线的形状参数和 M 无法分别确定。

Zhang 和 Cadigan (2022，第 2.2 和 4.3 节) 估计种群数量和渔获量的变化趋势，并根据假定的 M 从总死亡率中分离出 F。报告 F 的水平时，需说明所用的 M 和调查可捕性，并检查结果对两者的敏感性（[判断拟合是否可用](diagnostics.html#sensitivity)）。

软件包另有一个案例说明 M 的影响。用北海国际底拖网调查第一季度指数拟合挪威长臂鳕时，ALSCL 与国际海洋考察理事会（ICES）评估所得 F 的秩相关系数，在 M 取常数时为 0.24，改用 ICES 评估中按年龄和年份变化的 M 后为 0.64。

<h3 id="estimation">估计与不确定性</h3>

TMB 用自动微分计算目标函数及导数，对随机效应采用 Laplace 近似；R 的 `nlminb()` 优化固定效应。`sdreport()` 使用局部曲率及 delta 方法给出近似标准误。绘图中的 95% 区间是逐点区间，只有被估计的参数对它有贡献。`YTF_example` 固定了生长和部分过程参数，因此生长曲线没有区间（`plot_VB(se = TRUE)` 给出警告，不画区间），其余区间以这些固定值为条件。生长区间描述平均曲线的不确定性，单尾鱼按 $`CV_L`$ 散布在曲线周围。解读任何区间之前，先读 Hessian、边界和梯度检查。

<h2 id="paper-differences">软件包与论文的差别</h2>

以下五项对照依据 [Zhang 和 Cadigan (2022)](https://doi.org/10.1111/faf.12673) 的正文、附录 S1 和软件包的 TMB 模板。其中有些方程采用不同的参数化方式，有些设置由软件包具体指定，例如生长增量曲线中的两个体长。这里比较的是已发表的模型说明，未核对论文作者当时使用的代码。

<h3 id="difference-sd">F 过程和补充量过程的标准差</h3>

软件包中的 $`\sigma_F`$ 和 $`\sigma_R`$ 分别是[对数 F 偏差](#fishing)和[对数补充量偏差](#recruitment)的边际标准差。论文式 7 给出 ALSCL 中对数 F 在体长和时间上的协方差。附录 S1B 给出 ACL 中按年龄和时间计算的对应形式。式 8 后给出补充量偏差的平稳方差。以下用下标 p 表示论文中的新息尺度，两种尺度的换算关系为

```math
\sigma_F^2=\frac{\sigma_{F,p}^2}{(1-\phi_S^2)(1-\phi_T^2)},\qquad
\sigma_R^2=\frac{\sigma_{R,p}^2}{1-\phi_R^2}.
```

$`\phi_S`$ 表示相邻年龄组（ACL）或体长组（ALSCL）之间对数 F 偏差的相关系数。$`\phi_T`$ 和 $`\phi_R`$ 分别表示相邻时间步之间对数 F 偏差和对数补充量偏差的相关系数。设置 `F_structure = "year"` 时，省略含 $`\phi_S`$ 的因子。

按公式换算后，两种参数化给出的协方差相同。如果固定一个尺度上的标准差，同时改变相关系数，另一个尺度上的标准差就会改变。比较拟合时，除初值外还要核对参数边界和固定值。

要把标准差与论文中的数值比较，把软件包的估计值乘以 $`\sqrt{(1-\phi_S^2)(1-\phi_T^2)}`$（F）或 $`\sqrt{1-\phi_R^2}`$（补充量）；论文中的数值要用作初值或固定值时，先除以同一因子。模拟器 `sim_data()` 的输入是新息标准差（`F_sd`、`std_logR`）。它的 F 过程只有时间维度，所以 `F_sd = 0.2`、`F_ar = 0.75` 对应的边际标准差是 0.2 / sqrt(1 - 0.75^2) = 0.302，也就是 `YTF_example` 中固定的值。

<h3 id="difference-sd-fixed">F 过程的标准差默认固定</h3>

论文第 2.1 节式 7 后将 ALSCL 对数 F 过程的方差列为待估参数。附录 S1B 描述了 ACL 的对应过程。其协方差公式使用下标 F，参数清单中的均值和方差则使用下标 Z。

两个模型的默认 `map` 都把边际标准差固定在初值上。参数以对数尺度保存，在 ALSCL 中为 `log_sigma_log_F`，在 ACL 中为 `log_std_log_F`。未指定物种预设时，`create_parameters()` 将标准差设为 ALSCL 的 1 和 ACL 的 0.8。两个模型的 `"flatfish"`、`"tuna"` 和 `"krill"` 预设依次取 0.8、0.5 和 1。`YTF_example` 单独设为 0.302。

这一默认设置保留了以往的拟合结果。[Stock 和 Miller (2021)](https://doi.org/10.1016/j.fishres.2021.105967) 用 WHAM 分析五个种群时发现，数据能在多大程度上支持过程方差的估计，取决于种群和模型。[Punt (2023，第 2.3 节)](https://doi.org/10.1016/j.fishres.2023.106642) 指出，同时估计过多随机过程时，部分方差可能被估计为零。因此应检查结果对固定值的敏感性。

检查这项假定时，复制保存的 `map`，只把相应参数改为具名 `NULL`。ACL 先运行 `cfg <- x$fit_config$acl`，再运行 `cfg$map["log_std_log_F"] <- list(NULL)` 和 `run_acl(x, map = cfg$map)`。ALSCL 对应使用 `x$fit_config$alscl`、`log_sigma_log_F` 和 `run_alscl()`。调用时给出的 `map` 会整体替换已保存的设置，因此只写 `map = list(log_std_log_F = NULL)` 可能会取消其他约束。

比较两次拟合的目标函数值、数值检查和种群估计（[选择拟合设置](fitting-controls.html#f-sd)）。重新拟合未通过检查时，说明具体失败项，并检查初值、参数边界和模型假定。仅凭一次失败无法断定数据不足以估计该标准差。

<h3 id="difference-increment">logistic 生长增量的两个体长</h3>

式 6 用 $`l_{50}`$ 和 $`l_{95}`$ 分别表示平均生长增量达到最大值 50% 和 95% 时的体长，论文没有给出两者的取值。软件包分别取 $`0.5L_\infty`$ 和 $`0.05L_\infty`$（[生长转移矩阵](#growth)）。表 2 中与成熟度和调查可捕性有关的体长参数另有用途。

按公式计算时请留意指数的符号。第 1123 页式 6 后将最大增量印为 $`(1-e^{k})L_\infty`$。代入表 2 中正的 $`k`$ 会得到负值。软件包采用 $`(1-e^{-k})L_\infty`$，与 [Dong 等 (2025)](https://doi.org/10.3354/meps14923) 式 4 后的写法一致。

时间步为一年时，体长达到 $`L_\infty`$ 的 5%、50% 和 95% 时，默认的 logistic 增量与 von Bertalanffy 增量 $`(L_\infty-L)(1-e^{-k})`$ 相等。体长达到 $`L_\infty`$ 的 25% 时，两种增量分别为最大增量的 84% 和 75%。达到 75% 时，两种增量分别为 16% 和 25%。在 $`L_\infty`$ 处，logistic 增量仍为最大值的 3.7%，而 von Bertalanffy 增量为零。采用 logistic 增量时，个体可以长到 $`L_\infty`$ 以上。

论文选用 logistic 形式，是因为体长组高于 $`L_\infty`$ 时 von Bertalanffy 增量为负。软件包把这两个体长作为原始结构的一部分保留。对采用原始结构的 ALSCL 拟合，不要把 $`L_\infty`$ 和 $`k`$ 当作各年龄平均体长的 von Bertalanffy 曲线参数，也不要把它们与用年龄鉴定资料拟合的曲线或 ACL 拟合的参数相比较。应比较 `length_at_age()` 给出的各年龄平均体长（[评估工作流](assessment-workflows.html#outputs)）。`structure = "von_bertalanffy"` 采用 von Bertalanffy 增量（[选择拟合设置](fitting-controls.html#structure)）。

<h3 id="difference-step">增量乘以时间步长</h3>

论文用季度时间步模拟大眼金枪鱼（第 2.3 节和表 2）。论文按年给出 $`k`$，没有规定如何将式 6 换算到更短的时间步。软件包默认将年增量乘以 $`\Delta t`$（`growth_step`），换算因子为 $`\Delta t(1-e^{-k})`$。von Bertalanffy 增量的对应因子为 $`1-e^{-k\Delta t}`$。

当 $`k`$ 为每年 0.38、时间步为一个季度时，两个因子分别为 0.079 和 0.091。若起始体长为 76 cm，$`L_\infty=152`$ cm，两种年增量相等，但默认设置下第一季度的增量小 13%。每季度根据新的体长重新计算增量，四个季度后得到 95.9 cm，而 von Bertalanffy 曲线给出 100.0 cm。这里未考虑生长变异，也未划分体长组。

所以时间步短于一年时，原始结构的 $`k`$ 不是按年的 von Bertalanffy 生长率，不同时间步长的拟合得到的 $`k`$ 也不能相互比较。软件包把这一乘法作为原始结构的一部分保留。`structure = "von_bertalanffy"` 采用精确换算 $`1-e^{-k\Delta t}`$。

<h3 id="difference-initial">初始年龄别尾数的偏差</h3>

式 11 将第一个时间步第 $`a`$ 个年龄组的尾数写为补充量乘以 $`\exp[-Z_{init}(a-1)]`$，再乘以一个对数正态随机因子。正文说明各年龄组的偏差相互独立，首龄组和末组也包括在内。附录 S1B 的 ACL 同样在各年龄组引入乘性偏差。

软件包默认从前一年龄组的对数尾数中减去 `init_Z`，再加一个偏差，得到下一年龄组的对数尾数（[初始条件](#initial)）。每个偏差会影响该年龄组和所有更老年龄组。因此，累积偏差带来的方差随年龄增大。

在 `run_acl()` 或 `run_alscl()` 中设置 `structure = list(initial_deviations = "independent")` 可采用相互独立的初始偏差。`sim_data()` 通过 `pa$structure` 设置（[选择拟合设置](fitting-controls.html#structure)）。搭配默认的 `initial_plus_group = "single_cohort"` 时，末组按式 11 计算。选用 `"equilibrium"` 时，末组的偏差乘在较老世代的尾数之和上。

采用独立偏差时，第一步的补充量（`Rec`）包含首龄组的初始偏差。补充量标准误、`plot_recruitment()`、`plot_SSB_Rec()`、`extract_estimates()` 和 `self_test()` 中的补充量真值均沿用这一定义。计算 `dev_log_R` 的概率密度时不包含这项初始偏差。论文没有说明它与同一时间步的补充量偏差有何关系。

**软件包模拟试验。** 这项单独的试验使用 `initialize_params()` 的 `"flatfish"` 预设，设 15 个年龄组、20 个年度时间步，不设预热期。初始偏差的标准差设为 0.4。两种形式各生成 20 组数据，补充量、F 和调查误差使用相同的随机数。ACL 和 ALSCL 均采用两种形式分别拟合，生长参数固定为真值，初始偏差的标准差参与估计。

改变拟合中的初始偏差形式时，补充量、F 和大多数 SSB 比较中的绝对相对误差中位数变化不超过 0.01。ALSCL 前五年的 SSB 误差在 0.12 至 0.15 之间。操作模型按年龄描述生长，这一点与 ALSCL 不同。

初始偏差标准差估计为零的拟合，累积形式占 40% 至 55%，独立形式占 25% 至 30%。这些拟合未通过数值检查。无论用哪种形式生成数据，都有 75% 至 80% 的数据组在采用独立形式拟合时得到较低的负对数边际似然。在这项试验中，仅凭较低的目标函数值无法可靠判断生成数据时采用了哪种形式。

**北海种群重新拟合。** 初始偏差的标准差固定为 0.05 时，改用独立形式使挪威长臂鳕（*Trisopterus esmarkii*）和欧洲黄盖鲽（*Limanda limanda*）的目标函数值分别变化 0.01 和 0.15。估计该标准差时，累积形式下两个种群均估计为零，独立形式下欧洲黄盖鲽仍为零。挪威长臂鳕采用独立形式时估计为 0.40，拟合通过数值检查。目标函数值降低 0.27，前五年的 SSB 增加 1.6%，补充量减少 2.2%。

对 1983 至 2002 年的牙鳕，累积形式和独立形式估计的标准差分别为 1.22 和 1.05。改用独立形式后，目标函数值从 245.56 降至 240.10。前五年和最后五年的 SSB 和补充量变化都小于 2%。

**拟合时如何检查。** 软件包默认保留累积形式，以便重现以往的拟合。这项模拟仅涵盖一个预设、一个标准差取值和每个操作模型 20 组数据。如果估计的标准差为零，改用独立形式重新拟合，比较数值检查、目标函数值和最初几年的估计值，报告有实际意义的差异。解读 `init_Z` 和标准差时需说明采用了哪种初始条件。

<h2 id="matrices">1. 检查两种概率矩阵</h2>

```r
# b 为 ALSCL 拟合对象
pla <- b$report$pla
G <- b$report$G
range(colSums(pla))
range(colSums(G))
stopifnot(
  all(pla >= 0), max(abs(colSums(pla) - 1)) < 1e-8,
  all(G >= 0), max(abs(colSums(G) - 1)) < 1e-8,
  all(G[upper.tri(G)] == 0)
)
```

|矩阵|含义|检查|
|---|---|---|
| `pla` |给定年龄组（列）时各体长组（行）的概率|非负，每列之和为 1|
| `G` |给定起始体长组（列）时各目标体长组（行）的概率|非负，每列之和为 1，对角线上方均为零（体长不缩短）|

两次计算的最小值和最大值都应在舍入误差内等于 1。所有检查通过时，`stopifnot()` 不输出信息。若运行中止，先检查 `b` 的数值诊断，再解读拟合结果。用 `plot_pla()` 可以查看各年龄组的体长分布。下面的金枪鱼案例中，`G` 的每一列表示留在原体长组或进入更大体长组的概率。

![金枪鱼案例的生长转移矩阵](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/figures/cases/tuna_growth_transition.png?raw=true)

鱼长大了也可能留在同一组内，因为分组是离散的。最大体长组吸收右尾概率。改变体长组边界会改变两个矩阵和状态的含义。

<h2 id="units">2. 把年率换算到模型时间步</h2>

```r
rec.age <- .25; nage <- 20; growth_step <- .25
ages <- rec.age + (seq_len(nage) - 1) * growth_step
range(ages) # 年
M_quarter <- .8 * growth_step
# 四个季度的累计瞬时率
F_quarter <- c(.1, .15, .2, .15)
F_annual <- sum(F_quarter)
```

年龄按设定的步长排列。生长参数 k 按年；M 和 F 是每个时间步的瞬时率，所以年 M = 0.8 对应季度 M = 0.2，一个时间步内的存活概率是 $`\exp[-(M+F)]`$。`range(ages)` 打印 0.25 和 5。`plot_compare_F_ts()` 不会把季度值年化；`method = "apical"` 是每个时间步的组间最大值，`"mean"` 是非加权平均，两个模型的原生 F 维度不同。

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 查看各模型估计哪些参数及其变换 | [估计参数列表](estimation-parameters.html) |
| 固定或释放参数，选择 F 结构 | [选择拟合设置](fitting-controls.html) |
| 拟合季度调查 | [年度与季度时间步](case-studies.html) |
