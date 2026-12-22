# 准备调查数据

本页将调查数据整理成 `run_acl(x)` 和 `run_alscl(x)` 使用的输入列表 `x`，并在拟合前检查数据。请先[安装 ALSCL](getting-started.html)，准备各体长组在每个时间步的调查指数、平均体重和成熟比例。第 4 步列出还需提供的种群生物学参数。

| 步骤 | 完成后得到什么 |
|---|---|
| 1. 排好三张表 | 行列完全一致的工作簿或三个 CSV 文件 |
| 2. 确定时间步 | 没有隐藏缺口的时间网格，以及零值的处理决定 |
| 3. 读入文件 | R 中已检查对齐的三张表列表 |
| 4. 加入生物学设置 | 带有本种群设置的输入列表 `x` |
| 5. 检查输入列表 | 确认 `x` 可以拟合，并得到将被估计的参数清单 |

<h2 id="table-layout">1. 排好三张匹配的表</h2>

下载[示例工作簿](https://github.com/FanZhang-LAB-SHOU/ALSCL/blob/main/docs/data/ALSCL_Data_Entry_Example.xlsx)，在副本中把数值替换为你的数据。每行是一个体长组，每列是一个时间步，三张表的排列顺序必须一致。

| 表名 | 每个单元格填什么 |
|---|---|
| `data.CatL` | 体长别调查尾数或标准化指数，如每网次尾数 |
| `data.wgt` | 单尾平均体重 |
| `data.mat` | 成熟个体比例，取值为 0 到 1 |

无论使用 Excel 工作簿还是三个 CSV 文件，都按以下格式填写。

| 位置 | 规则 |
|---|---|
| 工作表名 | 必须是 `data.CatL`、`data.wgt` 和 `data.mat`（或三个同名的 CSV 文件） |
| A1 单元格 | `LengthBin`；表头上方不要有标题行 |
| A 列 | 每行一个体长组；示例用中点 6、8、...、50 cm |
| 第 1 行 | 递增的数值时间标签：年度为 2000、2001、...；季度为 2000、2000.25、2000.5、...。存为数字或文本，不要存为日期 |
| 其他单元格 | 每个体长组和时间步一个数字；表格内不放其他内容 |
| 三张表 | 体长组、时间标签和顺序完全相同 |

下面三个小节完整列出示例中的三张表，示例工作簿与 `docs/data` 中的 CSV 文件保存的是相同的数值。在表内滑动即可查看全部时间步，表头行和 `LengthBin` 列始终可见。每张表下方的说明给出单位和 CSV 文件的下载链接。

<h3 id="survey-table">调查指数表 data.CatL</h3>

整段调查序列应采用一致的标准化方法，数值可以有小数。若调查确实在某体长组没有捕到鱼，填 0。若该组没有观测，单元格留空或填 `NA`，不要用短横线、`<1` 或 0 代替缺失值。

**标注图轴前，先确认指数的尺度。** 若使用每网次尾数等相对指数，丰度、生物量、产卵生物量（SSB）、补充量和渔获量都应按相对值报告。默认 logistic 曲线在大体长处趋近于 1，两个模型都不估计可捕性的整体比例系数。

要报告绝对值，调查指数和可捕性必须经过校准，能够反映种群的绝对丰度。例如，按扫海面积将调查结果扩展到种群分布区时，还要考虑调查网具的可捕性。把所有指数值乘以同一个常数会改变丰度的尺度，捕捞死亡率仍按原时间单位表示。

<!-- data-table: docs/data/data.CatL.csv digits=3 -->

<h3 id="weight-table">体重表 data.wgt</h3>

填入每个体长组、每个时间步一尾鱼的平均体重，全表使用同一单位（示例为 kg）。每个单元格都要有值，因为模型用尾数乘体重得到生物量。如果只有体长-体重关系而没有逐年测量值，就用关系式的结果填满所有时间步，并在报告评估时说明。

<!-- data-table: docs/data/data.wgt.csv digits=5 -->

<h3 id="maturity-table">成熟比例表 data.mat</h3>

填入 0 到 1 之间的成熟比例（60% 写 0.6）。每个单元格都要有值，0 和 1 都可以。产卵生物量等于尾数乘体重乘成熟比例，这张表决定哪些体长组算作亲体。

<!-- data-table: docs/data/data.mat.csv digits=4 -->

<h2 id="time-and-bins">2. 确定时间步并处理缺口</h2>

模型逐个时间步推进种群，`growth_step` 是一个时间步的长度（年），年度调查为 1，季度调查为 0.25。时间标签必须落在从第一个标签开始、间距为 `growth_step` 的等间距网格上，模型才知道两列之间过了多长时间。与网格值相差不超过一个时间步百分之一的标签也被接受，并按网格值读取，因此月度标签（`growth_step = 1/12`）需要写到三位或更多小数，例如 2000.083；拟合结果的 `year` 元素保存的是网格值。没有调查的时间步仍要保留为一列，调查单元格留空，体重和成熟比例照常填写；模型会把这一步当作未观测。

| 情况 | 如何填写 |
|---|---|
| 年度调查，2002 年没有调查 | 保留 2002 列；调查单元格留空；填写体重和成熟比例 |
| 季度调查 | 标签 2000、2000.25、2000.5、2000.75、...；第 4 步设 `growth_step = 0.25` |
| 某个体长组在某个时间步没有观测 | 该调查单元格留空 |
| 记录到的零值 | 保留 0；在第 4 步决定零值按缺失处理（默认 `zero_action = "missing"`）还是终止拟合（`"error"`） |

每个体长组提供一个中点（`len_mid`），每两个相邻体长组之间提供一个内部分界值（`len_border`）。等距中点之间的分界值取两者的平均值。其他情况请提供调查设计采用的分界值。如果各组的数值标签间距不等，又未提供 `len_border`，模型会取相邻标签的平均值并给出警告。

也可以用 `7-9` 这样的区间作标签，连接符可用连字符、短破折号或减号。首尾两组可用 `<7` 和 `>49` 这样的开口组。模型根据区间标签补齐缺少的 `len_mid` 或 `len_border`。除非两者都已提供，否则相邻区间必须连续。

<h2 id="import">3. 把文件读入 R</h2>

两个读取函数任选其一。两者都返回包含三张表的列表，把数字文本转换为数值，并在表格不一致时停止并给出提示。

```r
library(ALSCL)
# 只需安装一次；仅读取 Excel 文件时需要。
if (getRversion() < "4.2.0") {
  install.packages("remotes")
  remotes::install_version("readxl", version = "1.4.5", upgrade = "never")
} else {
  install.packages("readxl")
}
tables <- read_survey_excel("my_survey.xlsx")
str(tables)
```

在 R 4.1 上，使用支持该 R 版本的 [readxl 1.4.5](https://github.com/tidyverse/readxl/blob/v1.4.5/DESCRIPTION)。上面的代码会自动选择这个版本。读取 CSV 文件不需要 readxl。

```r
# 同一文件夹中的三个文件 data.CatL.csv、data.wgt.csv 和 data.mat.csv
tables <- read_survey_csv("my_data")
str(tables)
```

`str(tables)` 应显示三张行列数相同的数据框，每张表第一列是体长标签。表格无法读取时，提示信息会指出表、体长组或行，涉及单元格时还会给出时间步和单元格的值。例如 `Not a number in length bin 14, time step 2002: "1,234.5"` 说明表格里有文本；“must match data.CatL length labels and time columns”说明某张表的行或列与其他表不同。单元格含 `#DIV/0!` 或 `#N/A` 这样的 Excel 错误值时，`read_survey_excel()` 也会停止，并指出工作表和单元格；只有空单元格和 `NA` 表示缺失。工作表的表头行含日期时它同样会停止，因为 Excel 把日期存为天数（2000 年 1 月 1 日为 36526）。请把时间标签输入为数字，例如 2000 或 2000.25，并把这些单元格的格式设为数字或文本。表头行以下的单元格设为日期格式，或含 TRUE 或 FALSE 时，读取同样会停止，提示信息会指出该单元格，例如 `data.CatL!B2`。判断依据是单元格的格式而不是数值，所以设为数字格式的 45292 会照常保留。`read_survey_csv()` 会去掉表格下方的空行和右侧的空列（表格旁的单元格带有格式时，电子表格程序会写出这样的行和列），但表格内部的空行仍是错误。它读取以逗号分隔、以句点作小数点的文件；文件以分号或制表符分隔时（有些语言区域的电子表格程序会这样保存），它会停止，提示信息会指出这个文件。修改文件后重新读取。

调查指数缺失时也要保留该时间步的字段。若表头为 `LengthBin,2001,2002,2003`，体长组 10 在 2002 年缺测，应写成 `10,1,,3` 或 `10,1,NA,3`。只写 `10,1,3` 无法判断缺哪一年，程序会停止并指出文件和行号。若末年缺测，保留行末逗号或填 `NA`。

读取 `.xlsx` 或 `.xlsm` 文件时，若公式没有保存计算结果，程序也会停止。请在 Excel 中重新计算并保存工作簿，再导入。公式结果为 0 时会保留这个零值。若收到无法检查工作簿的警告，拟合前请逐一核对原表中的缺失单元格。

<h3 id="import-details">单元格数值和首末体长组的细节</h3>

其他时间列含数字文本或因子时，原有数值列仍保留精度。直接向 `run_acl()` 或 `run_alscl()` 传入表格也遵循此规则，诊断使用相同数值。单元格不能包含复数。

计算年龄-体长概率时，首组和末组分别吸收正态分布的下尾和上尾，数学边界为负无穷和正无穷。该分布不在零处截断；这是分配概率的约定，不表示观测到负体长。

<h2 id="bundle">4. 加入生物学设置，组成输入列表</h2>

`prepare_alscl_data()` 把三张表和两个模型共用的设置 `fit_args` 组合成输入列表 `x`。这些设置描述你的种群和调查，模型把它们当作已知值。

| 设置 | 含义 | 数值来源 |
|---|---|---|
| `rec.age` | 模型中最小年龄组的年龄（年） | 鱼首次出现在调查中的年龄 |
| `nage` | 年龄组数，最后一组包括达到或超过该组起始年龄的个体 | 在年龄网格上选定末组起始年龄 A（年），取 `nage = 1 + (A - rec.age) / growth_step` |
| `M` | 每个时间步的自然死亡率，可采用下文列出的形式 | 优先采用该种群评估中的值。若最大年龄可靠，可用 5.40 除以最大年龄（年）估算年 M（[Hamel 和 Cope 2022](https://doi.org/10.1016/j.fishres.2022.106477)，式 7）。季度时间步将年率除以 4 |
| `sel_L50`、`sel_L95` | 调查可捕性达到其最大值的 50% 和 95% 时的体长；最大值固定为 1。给出 `survey_q` 时两者都不要给 | 调查网具的校准资料或对比捕捞试验。借用外部曲线时，说明假设并检验结果对该曲线的敏感性。 |
| `survey_q`、`survey_q_age` | 可选。直接给出的体长别调查可捕性，以及年龄别调查可捕性乘数 | 见下一小节 |
| `growth_step` | 每个时间步的年数 | 第 2 步 |
| `len_mid`、`len_border` | 体长组中点和内部边界 | 第 2 步 |
| `zero_action` | 调查表中 0 的处理方式 | `"missing"`（默认）或 `"error"` |

```r
x <- prepare_alscl_data(tables, fit_args = list(
  rec.age = 1, nage = 15, M = 0.2, sel_L50 = 15, sel_L95 = 20,
  growth_step = 1, len_mid = seq(6, 50, 2), len_border = seq(7, 49, 2)))
saveRDS(x, "my_bundle.rds")
names(x)
```

上面的数值是模拟示例的设置，请换成你的种群的值。`x` 是普通列表，用 `saveRDS()` 保存后可在以后的会话中用 `readRDS()` 读回。各模型的初值和 `map` 可以之后以 `fit_config` 的形式加入；没有时模型使用默认初值，并固定[选择拟合设置](fitting-controls.html)中列出的参数。

<h3 id="mortality-catchability">自然死亡率和调查可捕性的其他形式</h3>

```r
mid <- seq(6, 50, 2)
# 按年龄组的 M，各时间步相同：只有一列的矩阵
M_age <- matrix(c(0.4, 0.3, rep(0.2, 13)), ncol = 1)
# 按体长组的 M（仅 ALSCL）：与体长成反比，40 cm 处为 0.2
M_length <- lorenzen_M(mid, M_ref = 0.2, L_ref = 40)
round(M_length, 2)
# 用穹顶形调查可捕性代替 sel_L50 和 sel_L95
q_dome <- survey_catchability(mid, "dome", L50 = 15, L95 = 20,
                              L50_desc = 42, L95_desc = 34, minimum = 0.2)
round(q_dome, 2)
x_dome <- prepare_alscl_data(tables, fit_args = list(
  rec.age = 1, nage = 15, M = M_age, survey_q = q_dome,
  growth_step = 1, len_mid = mid, len_border = seq(7, 49, 2)))
check_alscl_data(x_dome, "acl")$valid
```

示例中的 `x_dome` 使用 `M_age` 和 `q_dome`。请确认 `check_alscl_data(x_dome, "acl")$valid` 返回 `TRUE`。向量 `M_length` 演示另一种仅适用于 ALSCL 的输入。所有 M 都是每个时间步的死亡率。

| M 如何变化 | 提供什么 | 适用模型 |
|---|---|---|
| 恒定 | 一个数 | ACL 和 ALSCL |
| 按年龄变化，各时间步相同 | 单列矩阵 `matrix(M_at_age, ncol = 1)` | ACL 和 ALSCL |
| 按年龄和时间步变化 | 矩阵，每行一个年龄组，每列一个时间步 | ACL 和 ALSCL |
| 按体长变化 | 不带维度的数值向量，每个体长组一个值 | 仅 ALSCL |

**先检查小体长组的 M。** `lorenzen_M()` 按 `M_ref * (length / L_ref)^exponent` 计算。默认指数为 -1。若 40 cm 处的 M 为 0.2，则 6 cm 处为 1.33，50 cm 处为 0.16。如果 `M_ref` 代表成鱼，请用独立的成鱼体长资料确定 `L_ref`。若用本次拟合估计的 `Linf`，预先给定的 M 就会依赖本次拟合。

默认指数近似反映了 [Lorenzen 等（2022）表 2](https://doi.org/10.1016/j.fishres.2022.106327) 所报告的种群内关系。体长不足渐近体长约 20% 的早期幼鱼可能偏离这一关系（[Lorenzen 2022，图 8](https://doi.org/10.1016/j.fishres.2022.106454)）。

**选择调查可捕性的输入方式。** 使用 `sel_L50` 和 `sel_L95`，或单独提供 `survey_q`。两种方式混用会报错。`survey_q` 为每个体长组提供一个正值。若调查网具曾更换，可用矩阵，每行一个体长组，每列一个时间步。可选的 `survey_q_age` 给出各年龄组的可捕性乘数，每个年龄组一个正值。

`survey_catchability()` 可计算 logistic 或穹顶形曲线。对穹顶形曲线，下降的 logistic 曲线在 `L95_desc` 处取 0.95，在 `L50_desc` 处取 0.5。本例设 `minimum = 0.2`，调整后的下降因子在 34 cm 处为 0.96，在 42 cm 处为 0.60。函数将该因子与上升曲线相乘，再把乘积的峰值缩放到 1。因此，这两个体长处返回的可捕性可以与 0.96 和 0.60 不同。

若 `M` 或 `survey_q` 矩阵每个时间步一列，请对照 `names(x$data.CatL)[-1]` 检查 `colnames(M)` 或 `colnames(survey_q)`。只要有一列用数字标明时间，所有列名就都要和对应的时间步匹配。没有时间标签时，软件包按列序读取，请自行核对顺序。行也按顺序读取。行名若是年龄、体长标签或体长组中点，就必须与模型的年龄组或体长组顺序一致；否则拟合和 `check_alscl_data()` 都会停止，并指出第一个位置不对的行。没有行名时，请自行核对行序。

仅凭相对调查指数，很难区分捕捞死亡率与自然死亡率。调查中大鱼少，可能是存活率低、可捕性低，或两者共同作用的结果（[模型原理](model-theory.html#survey)）。

请采用独立资料，例如用多鱼种评估确定各年龄组在各时间步的 M，用网具研究确定调查可捕性。记录每项输入的来源，并在报告估计结果前[比较不同合理假设的影响](diagnostics.html#sensitivity)。

<h2 id="check">5. 拟合前检查输入列表</h2>

```r
check <- check_alscl_data(x, "acl")
check$valid
check$errors
check$warnings
check$summary
plan <- inspect_parameters(x, "acl")
plan[, c("parameter", "status", "natural_start", "n_free")]
```

`check_alscl_data()` 按拟合时的方式准备数据，但不编译任何东西，然后报告输入列表能否拟合。`check$summary` 统计体长组数、时间步数、正观测数、零值数、空白数、没有任何观测的时间步和体长组，以及将被估计的标量参数（`free_fixed`）和随机效应（`free_random`）数量。`inspect_parameters()` 列出每个参数在自然尺度上的初值及其状态：`free`（估计）、`fixed`（固定）或 `tied`（共享）。打算拟合 ALSCL 时，用 `"alscl"` 再运行一遍这两个函数。

若 `check$valid` 为 `FALSE`，`check$errors` 中的信息会指出要修改的表、列或设置；警告提示值得查看的情况，例如零值很多或某个时间步没有观测。检查通过后，用 `run_acl(x)` 或 `run_alscl(x)` 拟合，并按[理解第一次拟合](first-model.html)继续。

<h2 id="legacy">仓库脚本和兼容数据</h2>

调用仓库中 `scripts/real_data_workflow.R` 的 `validate_survey_tables()` 或 `fit_survey_tables()` 的脚本仍可使用，该脚本的读取函数直接调用上面的软件包函数。软件包还附带 `example_data`，是三张 ALSCL 数据表（9 个体长组，2001-2021），物种、单位和体长组边界都没有记录；只用它试运行函数。

<h2 id="next">下一步</h2>

| 想做什么 | 阅读 |
|---|---|
| 拟合输入列表并判断结果 | [理解第一次拟合](first-model.html) |
| 决定哪些参数固定、哪些估计，选择 F 结构 | [选择拟合设置](fitting-controls.html) |
| 跟着完整的自有数据示例从 CSV 做到保存结果 | [如何拟合自己的调查数据？](case-fit-survey.html) |
| 检查季度调查的时间网格 | [年度与季度时间步](case-studies.html) |
