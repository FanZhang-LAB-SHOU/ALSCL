# 方法与数据来源

在这里可以按计算步骤查找出处。专有名词的意思和出处见[术语与出处](glossary.html)。[模型方程](model-theory.html)说明软件包如何实现各项假设。报告评估结果时，请另外列出为所研究种群选定的输入值和约束条件。

<h2 id="models">种群模型与生长</h2>

[Zhang 和 Cadigan（2022）](https://doi.org/10.1111/faf.12673)在第 2.1 节介绍 ALSCL，在附录 S1B 介绍 ACL。可对照式 6–8 和式 11 核对生长、过程变异和初始年龄结构（各年龄组的初始资源尾数）的设置。本包默认让各年龄组初始资源尾数的偏差逐龄累积，论文为各年龄分别设置偏差。

[Dong 等（2025）](https://doi.org/10.3354/meps14923)假设捕捞死亡系数可忽略，对南极磷虾的总死亡系数（Z）建模，见式 5 和[补充材料 Text S1](https://www.int-res.com/articles/suppl/m769p001_supp.pdf)。用本包拟合时，需要给定自然死亡系数（M），由模型估计捕捞死亡系数（F）。

[Francis（1988）](https://doi.org/10.1139/f88-115)区分了生长增量和已知年龄个体的体长。对照两个模型与调查中的年龄鉴定资料时，可用 `length_at_age(fit, "survey")` 返回的平均体长。[FAO 生长章节](https://www.fao.org/4/x5685e/x5685e03.htm)将 t₀ 定义为理论上体长为零时的年龄。

<h2 id="mortality">自然死亡系数</h2>

[Lorenzen（2022）](https://doi.org/10.1016/j.fishres.2022.106454)第 4.2 节讨论了 M 与体长近似成反比的适用条件。[Lorenzen 等（2022）](https://doi.org/10.1016/j.fishres.2022.106327)表 2 对合并资料拟合了种群间截距不同的模型，估计的双对数共同斜率为 −0.97。`lorenzen_M()` 的默认指数 −1 是近似值。请检查最小体长组对应的死亡系数。

[Then 等（2015）](https://doi.org/10.1093/icesjms/fsu136)表 3 给出用最大年龄（年）估计年自然死亡系数的经验公式。[Hamel 和 Cope（2022）](https://doi.org/10.1016/j.fishres.2022.106477)式 7 提出对数正态先验，中位数为 5.40 除以最大年龄。文中的 0.31 是在特定估计误差假设下建议采用的 log M 先验标准差。

<h2 id="survey">调查可捕系数与捕捞死亡系数</h2>

[Cook（2013）](https://doi.org/10.1016/j.fishres.2013.01.003)讨论了先验和约束如何影响基于调查丰度指数的推断。[Thompson（1994）](https://doi.org/10.1139/f94-265)说明自然死亡系数与一种特定的、按年龄描述的选择性曲线的形状可能相互混淆。使用体长资料时，可通过敏感性分析比较不同的合理可捕系数曲线。

[Fraser 等（2007）](https://doi.org/10.1093/icesjms/fsm145)图 2 和附录给出北海**第三季度**调查中可捕系数与体长的关系。[第一季度牙鳕案例](case-north-sea-whiting.html)中，曲线上升的部分所用的 10 和 14 cm 两个体长是假设值。

[Williams 和 Shertzer（2015）](https://repository.library.noaa.gov/view/noaa/4847/noaa_4847_DS1.pdf#page=11)式 14a–15 给出各年龄组捕捞死亡系数的最大值（apical F）的定义和 Baranov 渔获方程。绘制 ALSCL 各体长组的 F 时，取的是各体长组捕捞死亡系数的最大值。比较峰值前应核对分组方式。渔获量、上岸量和丢弃量的区别见 [FAO 第 3.1.1 节](https://www.fao.org/4/x8923e/X8923E03.htm)。

<h2 id="validation">拟合与验证</h2>

[Subbey（2018）](https://doi.org/10.1093/icesjms/fsy044)解释了从多组初值出发的优化为何可能到达同一局部极小值。[Punt（2023）](https://doi.org/10.1016/j.fishres.2023.106642)第 2.3 节讨论了过程方差估计不精确的问题。请检查梯度、曲率和参数边界，再改变不确定的固定输入，比较结果。

[Deroba 等（2015）](https://doi.org/10.1093/icesjms/fst237)和 [Stock 与 Miller（2021）](https://doi.org/10.1016/j.fishres.2021.105967)（后者第 2.3 节）介绍了模拟检验。`self_test()` 用同一模型生成和拟合数据，检验在该模型假设成立时能否恢复真值。若要检验生成模型不同的情形，需另做模拟。

[Carvalho 等（2021）](https://doi.org/10.1016/j.fishres.2021.105959)第 2.1–2.4 节讨论了模型诊断与预测。[后向预报（hindcasting）检验案例](case-model-validation.html)中，`hindcast_model()` 在对数尺度上比较模型预测与[朴素预测](https://otexts.com/fppcn/toolbox.html)，后者沿用各体长组在训练期的最后一次正观测。

<h2 id="computation">计算</h2>

[Kristensen 等（2016）](https://arxiv.org/abs/1509.00660)介绍了 TMB，它计算边缘似然的拉普拉斯近似及其导数，以及 delta 方法的标准误。[速度设置](speed.html#sources)逐项列出缩短拟合时间的各项计算的出处，并注明哪些部分是 ALSCL 自己的。

<h2 id="data">案例数据</h2>

[黄尾鲽](https://www.fisheries.noaa.gov/species/yellowtail-flounder)示例使用**模拟观测**。实测调查指数见[北海牙鳕案例](case-north-sea-whiting.html)。[ICES WGNSSK（2026）第 22 章](https://doi.org/10.17895/ices.pub.32676345.v2)表 22.14 和 22.15 分别给出各年龄组的性成熟比例与自然死亡系数。[第 22488 号评估](https://standardgraphs.ices.dk/ViewSourceData.aspx?key=22488)提供用于比较的年度序列。

数据引用、提取日期、年龄分组及处理方法见 [ICES 数据政策（2025）](https://doi.org/10.17895/ices.pub.8883)和[数据来源记录](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/data-raw/whiting_example/SOURCE.txt)。示例拟合由软件包作者完成。
