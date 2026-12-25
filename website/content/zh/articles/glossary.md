# 术语与出处

本页列出网站、帮助页和图中使用的专有名词。最后一列是采用该名词的文献及其位置。没有查到现成名称的，文中直接描述意思，不另取名。`代码字体`的词是软件包的参数、结果元素或列名。

<h2 id="terms-population">种群与死亡</h2>

| 名词 | 在 ALSCL 中的意思 | 中文出处 |
|---|---|---|
| 年龄结构模型（ACL） | 按年龄组推算种群数量的模型，体长由年龄-体长转换矩阵换算 | [朱江峰（2024）](https://xuebao.dlou.edu.cn/article/2024/2095-1388/202401001.html)，1.1 节 |
| 年龄与体长结构模型（ALSCL） | 同时按年龄组和体长组推算种群数量，个体在体长组之间生长 | [朱江峰（2024）](https://xuebao.dlou.edu.cn/article/2024/2095-1388/202401001.html)，1.1 节（年龄结构、体长结构） |
| 时间步（time step） | 一年，或更短的时段，如一个季度或一个月 | 没有查到中文文献的现成说法，这里直接描述 |
| 附加年龄组（plus group） | 最高年龄组，包括达到和超过该年龄的全部个体 | [林乾晗等（2022）](https://doi.org/10.12024/jsou.20210603481)，1.1.2 节 |
| 补充量（`Rec`） | 每个时间步进入第一个年龄组的个体数 | [《水产名词》（2002）](https://www.termonline.cn/search?searchText=补充量) |
| 补充量偏差 | 对数补充量与其均值之差 | 黄雨辰等（2023），大连海洋大学学报，图 8 |
| 初始年龄结构 | 第一个时间步各年龄组的资源尾数 | [朱江峰（2017）](https://doi.org/10.11758/yykxjz.20160210001)，1.3.1.1 节 |
| 产卵生物量（`SSB`） | 种群中性成熟部分的生物量 | [江俊涛等（2022）](https://www.shhydxxb.com/html/shhy/2022/3/20220303756.htm)，1.2.2 节 |
| 捕捞死亡系数（`F`） | 捕捞引起的瞬时死亡率。《水产名词》中的“捕捞死亡率”是捕捞减少的数量占初期数量的比例，与 F 不同 | [《水产名词》（2002）](https://www.termonline.cn/search?searchText=捕捞死亡系数) |
| 自然死亡系数（`M`） | 捕捞以外原因引起的瞬时死亡率，是模型的输入 | [《水产名词》（2002）](https://www.termonline.cn/search?searchText=自然死亡系数) |
| 总死亡系数（`Z`） | F 与 M 之和 | [《水产名词》（2002）](https://www.termonline.cn/search?searchText=总死亡系数) |
| 各年龄组 F 的最大值（apical F） | 同一时间步各年龄组捕捞死亡系数中的最大值；按体长组取最大值时直接写明 | 没有查到中文文献的现成说法，这里直接描述 |
| 参考点（reference point） | 用来判断种群状况的捕捞死亡系数或生物量的数值；ACL 和 ALSCL 不计算参考点 | [《水产名词》（2002）](https://www.termonline.cn/search?searchText=参考点) |
| 剩余产量模型（surplus production model） | 只推算总生物量的种群模型，用渔获量和丰度指数拟合，不需要年龄和体长数据 | [《水产名词》（2002）](https://www.termonline.cn/search?searchText=剩余产量模型)，列为“平衡渔获量模型”的又称 |
| 亲体-补充量关系 | 产卵群体与其后补充量之间的关系；ACL 和 ALSCL 不估计它 | [朱江峰（2017）](https://doi.org/10.11758/yykxjz.20160210001)，1.3.1.1 节 |

<h2 id="terms-growth">生长、体长与年龄</h2>

| 名词 | 在 ALSCL 中的意思 | 中文出处 |
|---|---|---|
| 体长组 | 输入表的一行，即一个体长区间 | [朱江峰（2017）](https://doi.org/10.11758/yykxjz.20160210001)，1.3.1.2 节 |
| 生长转移矩阵（growth transition matrix，`G`） | ALSCL 中，个体在一个时间步内从一个体长组生长到各体长组的概率 | 没有查到中文文献的现成说法，这里直接描述 |
| 年龄-体长转换矩阵（`pla`） | ACL 中各年龄组落在每个体长组的概率，用来把各年龄组的尾数换算为各体长组的尾数 | [邹欣泰等（2026）](https://doi.org/10.11964/jfc.20251215276)，1.3 节 |
| 年龄体长换算表 | 每个体长组中已鉴定年龄的个体的年龄组成；只用于北海牙鳕数据，与 `pla` 不同 | [《水产名词》（2002）](https://www.termonline.cn/search?searchText=年龄体长换算表) |
| 渐近体长（`Linf`） | 生长曲线在高龄时趋近的平均体长 | [《水产名词》（2002）](https://www.termonline.cn/search?searchText=渐近体长) |
| 生长系数 k（`vbk`） | 决定平均体长趋近 `Linf` 快慢的参数 | [蔡锴等（2024）](https://doi.org/10.12264/JFSC2023-0344)，参数表 |
| 体长为零时的理论年龄（t0） | 生长曲线上体长为零对应的年龄 | [蔡锴等（2024）](https://doi.org/10.12264/JFSC2023-0344)，参数表 |
| 补充个体的平均体长 | 进入第一个年龄组的个体的平均体长 | 没有查到中文文献的现成说法，这里直接描述 |
| 年龄鉴定资料 | 由耳石等硬组织鉴定的年龄 | [《水产名词》（2002）](https://www.termonline.cn/search?searchText=年龄鉴定) |
| 性成熟比例（`data.mat`） | 各体长组中性成熟个体的比例 | [徐海龙等（2022）](https://html.rhhz.net/shhydxxb/20220303748.htm)，1.2.1 节 |

<h2 id="terms-survey">调查与选择性</h2>

| 名词 | 在 ALSCL 中的意思 | 中文出处 |
|---|---|---|
| 调查丰度指数（`data.CatL`） | 调查得到的各体长组、各时间步的相对丰度 | [田志盼等（2022）](https://doi.org/10.16378/j.cnki.1003-1111.21043)，1.2 节 |
| 可捕系数（`q`） | 调查丰度指数与种群丰度之间的比例系数 | [田志盼等（2022）](https://doi.org/10.16378/j.cnki.1003-1111.21043)，1.2 节，式 4 |
| 各年龄组的调查选择性（`survey_q_age`） | 各年龄组的正数值，与各体长组的可捕系数相乘；软件包不把最大值调整为 1 | [朱江峰（2017）](https://doi.org/10.11758/yykxjz.20160210001)，1.3.1.1 节 |
| 渔业选择性 | 各体长组或各年龄组的相对捕捞死亡系数 | [冯佶等（2023）](https://doi.org/10.12131/20220037)，1.1 节 |
| 钟形（dome-shaped） | 随体长或年龄先升后降的曲线 | [朱江峰（2017）](https://doi.org/10.11758/yykxjz.20160210001)，1.3.1.1 节，表 2 |
| 曲线上升的部分、下降的部分 | 钟形曲线随体长增大而上升和下降的两部分 | 没有查到中文文献的现成说法，这里直接描述 |

<h2 id="terms-estimation">参数估计</h2>

| 名词 | 在 ALSCL 中的意思 | 中文出处 |
|---|---|---|
| 输入列表（`x`） | 传给 `run_acl(x)` 的列表，包含三张数据表和各项设置 | 没有查到中文文献的现成说法，这里直接描述 |
| 固定效应参数 | 通过最大化边缘似然估计的参数（`fit$opt$par`）；用 `map` 固定在某个值上的参数称为“被固定的参数” | [《畜牧学名词》（2020）](https://www.termonline.cn/search?searchText=固定效应) |
| 随机效应 | 补充量、F 和初始年龄结构的偏差，在似然中被积分掉 | [《畜牧学名词》（2020）](https://www.termonline.cn/search?searchText=随机效应) |
| 过程误差 | 补充量和 F 围绕均值的随机变化 | [江俊涛等（2022）](https://www.shhydxxb.com/html/shhy/2022/3/20220303756.htm)，1.2.1 节 |
| 边缘似然 | 对随机效应积分后的数据似然 | [《数学名词》（1993）](https://www.termonline.cn/search?searchText=边缘似然函数) |
| 边缘标准差 | AR(1) 过程的偏差在全部时间步上的标准差，等于每一步新增随机部分的标准差除以 sqrt(1 - rho^2)，rho 为相邻时间步的相关系数 | [《数学名词》（1993），边缘分布](https://www.termonline.cn/search?searchText=边缘分布) |
| `map` | 用因子列表固定参数，或让多个参数取同一个值 | 没有查到中文文献的现成说法，这里直接描述 |
| 初值 | 一次优化开始时的参数值；`nstarts` 是初值的组数 | [《化工名词（十）》](https://www.termonline.cn/search?searchText=初值) |
| 用多组不同的初值重复拟合（jitter analysis） | 查看是否存在更低的目标函数值 | 没有查到中文文献的现成说法，这里直接描述 |
| 优化时使用的变换尺度、自然尺度 | 前者为优化器调整参数时使用的对数或 logit 尺度；后者为参数原本的取值和单位 | 没有查到中文文献的现成说法，这里直接描述 |
| 优化结束后再做的牛顿迭代 | 在 `nlminb()` 之后最多再做五步牛顿迭代，使梯度更小（`polish = TRUE`） | 没有查到中文文献的现成说法，这里直接描述 |
| delta 方法 | 由估计值计算的量的近似标准误 | 没有查到中文文献的现成说法，这里直接描述 |
| 剖面似然（profile likelihood） | 把一个参数依次固定在不同值上，对其余参数重新优化得到的目标函数 | [GB/T 3358.1-2009](https://www.termonline.cn/search?searchText=剖面似然函数) |
| 用参数自助法确定临界值的置信区间（bootstrap t interval） | 临界值取自对模拟数据的重新拟合 | [《数学名词》（1993），自助法](https://www.termonline.cn/search?searchText=自助法) |

<h2 id="terms-diagnostics">诊断与预测</h2>

| 名词 | 在 ALSCL 中的意思 | 中文出处 |
|---|---|---|
| 收敛诊断（`numerical_ok`） | 检查梯度、Hessian 矩阵和协方差矩阵、参数边界，以及实际上已到极限的参数 | 官文江等（2020），中国海洋大学学报 50(2)：52-59，1.2.4 节 |
| 以估计的随机效应为条件的残差 | 在估计的随机效应下，观测值减去拟合值 | 没有查到中文文献的现成说法，这里直接描述 |
| 使用全部数据的拟合（full model） | 回溯性分析中使用全部时间步的那次拟合 | 没有查到中文文献的现成说法，这里直接描述 |
| 回溯性分析 | 逐个去掉最后的时间步并重新拟合 | [田志盼等（2021）](https://doi.org/10.12284/hyxb2021002)，2.3 节 |
| 回溯性分析中的一次重新拟合（peel） | 去掉最后若干时间步后的一次拟合 | 没有查到中文文献的现成说法，这里直接描述 |
| Mohn's rho | 各次重新拟合的末期估计值相对于全部数据拟合的平均相对差异 | [江俊涛等（2022）](https://www.shhydxxb.com/html/shhy/2022/3/20220303756.htm)，1.4 节 |
| 后向预报检验（hindcasting） | 只用较早的时间步拟合，再预测其后的调查观测 | 官文江等（2020），中国海洋大学学报 50(2)：52-59，标题和摘要 |
| 朴素预测（naive forecast） | 以最后一个观测值作为预测值 | [《预测：方法与实践》中文版](https://otexts.com/fppcn/accuracy.html)，简单预测方法 |
| 平均绝对比例误差（MASE） | 预测的平均绝对误差除以朴素预测的平均绝对误差；软件包用训练时间步计算分母 | [《预测：方法与实践》中文版](https://otexts.com/fppcn/accuracy.html)，比例误差 |
| 投影（projection） | 在给定的 F 和补充量下推算未来的种群 | 官文江等（2020），中国海洋大学学报 50(2)：52-59，正文 |
| 基准模型 | 敏感性分析中用来对照的那次拟合 | [崔明远等（2023）](https://doi.org/10.12284/hyxb2023044)，2.3 节 |

<h2 id="terms-simulation">模拟</h2>

| 名词 | 在 ALSCL 中的意思 | 中文出处 |
|---|---|---|
| 操作模型 | 生成模拟种群和调查数据的模型 | [朱江峰（2024）](https://xuebao.dlou.edu.cn/article/2024/2095-1388/202401001.html)，2.1 节 |
| 年龄结构操作模型、体长结构操作模型 | 种群动态按年龄推算，或按体长和年龄推算的操作模型 | [朱江峰（2024）](https://xuebao.dlou.edu.cn/article/2024/2095-1388/202401001.html)，2.1 节 |
| 真值（`truth`） | 生成模拟数据时使用的值 | [《化学名词》（2016）](https://www.termonline.cn/search?searchText=真值) |
| 用拟合模型模拟数据再重新拟合（self-test） | 检查模型能否估计出模拟时使用的值 | 没有查到中文文献的现成说法，这里直接描述 |
| 原拟合 | 用来模拟数据并作为重新拟合起点的那次拟合 | 没有查到中文文献的现成说法，这里直接描述 |
| 从拟合模型模拟调查数据 | 由一次拟合生成新的调查数据 | 没有查到中文文献的现成说法，这里直接描述 |
| 参数自助法（parametric bootstrap） | 对拟合模型模拟出的多组数据逐一重新拟合 | [《数学名词》（1993），自助法](https://www.termonline.cn/search?searchText=自助法) |
| 相对误差、相对误差的平均值 | （估计值 - 真值）/ 真值，以及各次模拟的平均 | [林乾晗等（2022）](https://doi.org/10.12024/jsou.20210603481)，1.5 节，式 6 |
| 置信区间包含真值的比例（coverage） | 各次模拟中置信区间包含真值的比例 | 没有查到中文文献的现成说法，这里直接描述 |
| 均方根误差（RMSE） | 差值平方的平均值再开方 | [杨诗玉等（2024）](https://doi.org/10.12131/20240110)，图 4 |

<h2 id="terms-computation">计算</h2>

这些名词说明 TMB 和 R 如何完成一次拟合，[速度设置](speed.html)一文会用到。

| 名词 | 在 ALSCL 中的意思 | 中文出处 |
|---|---|---|
| 拉普拉斯近似（Laplace approximation） | 对随机效应的积分做的近似，TMB 用它计算边缘似然 | [黄湘云（2019），《空间广义线性混合效应模型及其应用》](https://bookdown.org/xiangyun/Thesis-Template-Bookdown/algorithms.html)，4.3 节 |
| 内层优化（inner optimization） | 在给定的固定效应参数下，求最可能的随机效应；每次计算边缘似然都要做一次 | 没有查到中文文献的现成说法，这里直接描述 |
| 自动微分（automatic differentiation，AD） | 由计算似然的程序直接求出似然的导数 | [《化工名词（十）》（2024）](https://www.termonline.cn/search?searchText=自动微分) |
| 自动微分库（AD library，`framework`） | TMB 求导所用的程序库，有 CppAD 和 TMBad 两种 | [TMB 手册的 `compile()`](https://cran.r-project.org/web/packages/TMB/refman/TMB.html#compile)，“Selecting the AD framework” 一节 |
| 求导用的计算记录（tape） | 对似然各步运算的记录，自动微分库据此求导 | 没有查到中文文献的现成说法，这里直接描述 |
| Hessian 矩阵（黑塞矩阵） | 目标函数的二阶导数组成的矩阵；在估计值处求逆，得到固定效应参数的协方差矩阵 | [《数学名词》（1993）](https://www.termonline.cn/search?searchText=黑塞矩阵) |
| ADREPORT 量 | 模型用 `ADREPORT()` 报告的量，TMB 用 delta 方法计算其标准误 | 没有查到中文文献的现成说法，这里直接描述 |
| 并行计算、顺序计算 | 前者由多个核同时计算，后者在一个核上逐项计算 | 《计算机科学技术名词》（2018），[并行计算](https://www.termonline.cn/search?searchText=并行计算)、[顺序计算](https://www.termonline.cn/search?searchText=顺序计算) |
| 进程复制（fork） | 操作系统把正在运行的 R 会话复制成子进程；Windows 没有这一功能 | [《计算机科学技术名词》（2018）](https://www.termonline.cn/search?searchText=进程复制) |
| 套接字（socket）进程 | 新启动的 R 进程，与主会话并行运行，并通过套接字交换数据 | [《计算机科学技术名词》（2018），套接字](https://www.termonline.cn/search?searchText=套接字) |
| BLAS 库（BLAS library） | R 做矩阵运算时调用的程序库（Basic Linear Algebra Subprograms），例如 OpenBLAS | [R 安装手册（R Installation and Administration）](https://cran.r-project.org/doc/manuals/r-release/R-admin.html#Linear-algebra)，A.3 节 |
| 线程（thread） | 进程中可以同时运行的部分，共用该进程的内存；BLAS 库可以把一次矩阵运算分给多个线程 | [《计算机科学技术名词》（2018）](https://www.termonline.cn/search?searchText=线程) |
| 加速比 | 一种设置的耗时除以另一种设置的耗时；加速比为 2 即速度是原来的 2 倍 | [《计算机科学技术名词》（2018）](https://www.termonline.cn/search?searchText=加速比) |

<h2 id="terms-described">直接描述的量</h2>

下面的量没有查到现成的名称，或者查到的名称另有含义，所以文中直接写明是什么：

- 第一个体长组没有下限，最后一个体长组没有上限；
- 渔获量除以各时间步的均值（在一些数据有限的方法中，relative catch 指渔获量乘以可捕系数）；
- 补充量与其中位数之比、F 与其中位数之比，均为相应偏差的指数；
- 各体长组捕捞死亡系数的最大值；
- 用 `save_assessment()` 保存的拟合。

<h2 id="terms-chinese">中文名词的来源</h2>

中文名词主要依据全国科学技术名词审定委员会公布的名词（[术语在线](https://www.termonline.cn/)）和中文渔业期刊论文。每个名词对应的英文出处见英文页。GB/T 8588-2024《渔业资源基本术语》的现行全文未能查阅。
