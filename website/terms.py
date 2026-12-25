"""Terms that the documentation no longer uses, with the wording to use instead.

Every technical term must be used by a published source; the terms in use and
their sources are listed in content/{en,zh}/articles/glossary.md. check.py
reports a page of the site (except the changelog, which keeps the wording of
each release, and the glossary) in which one of the former terms comes back.
"""
import re

FORMER = {
    'en': [
        (r'numerical checks?', 'convergence diagnostics'),
        (r'input bundles?', 'input list'),
        (r'scalar parameters?', 'fixed-effect parameters'),
        (r'process[- ]deviations?', 'random effects, or the name of the deviation'),
        (r'optimi[sz]er[- ]scale', 'working scale'),
        (r'hindcast validation', 'hindcast cross-validation'),
        (r'fitted-model simulations?', 'simulation from the fitted model'),
        (r'full[- ]fits?', 'full model'),
        (r'(?:source|main) fits?', 'original fit, or base model'),
        (r'age-length probability matri(?:x|ces)', 'age-length transition matrix'),
        (r'size-transition matri(?:x|ces)', 'growth transition matrix'),
        (r'catchability multipliers?', 'survey selectivity at age'),
        (r'fishing selectivity', 'fishery selectivity'),
        (r'(?:rising|declining) limb', 'ascending or descending limb'),
        (r'(?:generating|simulation) truth', 'true value'),
        (r'teaching (?:data|datasets?|fits?|example)', 'simulated data, or example'),
        (r'(?:recruitment|fishing mortality) multipliers?', 'recruitment (or F) relative to its median'),
        (r'(?:bootstrap|recruitment) calibration', 'bootstrap t interval'),
        (r'optimi[sz]er refinement', 'additional Newton steps'),
        (r'relative catch', 'catch divided by its mean'),
    ],
    'zh': [
        (r'(?:捕捞|自然|总)死亡率', '捕捞（自然、总）死亡系数'),
        (r'可捕性', '可捕系数'),
        (r'(?:年龄|体长)别', '各年龄组的、各体长组的'),
        (r'末组', '附加年龄组，或最后一个体长组'),
        (r'数值检查', '收敛诊断'),
        (r'标量参数', '固定效应参数'),
        (r'过程偏差', '随机效应，或该项偏差的名称'),
        (r'优化器尺度', '优化时使用的变换尺度'),
        (r'(?<!后向预报)预测检验', '后向预报检验'),
        (r'完整拟合', '使用全部数据的拟合'),
        (r'源拟合|来源拟合|主拟合|参考拟合', '原拟合，或基准模型'),
        (r'概率矩阵', '年龄-体长转换矩阵，或生长转移矩阵'),
        (r'边际似然', '边缘似然'),
        (r'似然剖面|参数剖面', '剖面似然'),
        (r'(?<!性)回溯分析', '回溯性分析'),
        (r'穹顶', '钟形'),
        (r'生成真值|模拟真值', '真值'),
        (r'教学(?:数据|拟合|示例)', '用于演示的模拟数据，或示例'),
        (r'收尾优化', '优化结束后再做的牛顿迭代'),
        (r'(?:年龄|体长)型', '年龄（体长）结构操作模型'),
        (r'相对渔获量', '渔获量除以各时间步的均值'),
        (r'分叉', '进程复制（fork）'),
        (r'计算带', '求导用的计算记录（tape）'),
    ],
}
PATTERNS = {language: [(re.compile(r'\b(?:' + p + r')\b' if language == 'en' else p, re.I), use) for p, use in rows]
            for language, rows in FORMER.items()}


def former_terms(text, language):
    """The former terms found in a text, each with the wording to use."""
    found = []
    for pattern, use in PATTERNS[language]:
        found += [(m[0], use) for m in pattern.finditer(text)]
    return found
