"""Home page components shared by the English and Simplified Chinese sites."""
import csv
import html
import json
import math

# Outlined icons share the text color. Decorative paths always have text labels.
PATHS = {
    "arrow": "M4 12h16m-6-6 6 6-6 6",
    "chevron": "m6 9 6 6 6-6",
    "left": "m15 6-6 6 6 6",
    "right": "m9 6 6 6-6 6",
    "download": "M12 3v12m-5-5 5 5 5-5M4 15v4a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-4",
    "language": "M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M2 12h20M12 2a16 16 0 0 0 0 20 16 16 0 0 0 0-20",
    "book": "M12 6Q7 3 2 5v14q5-2 10 1 5-3 10-1V5q-5-2-10 1v14",
    "table": "M5 4h14q2 0 2 2v12q0 2-2 2H5q-2 0-2-2V6q0-2 2-2M3 10h18M3 15h18M10 10v10",
    "code": "m7 6-6 6 6 6M17 6l6 6-6 6M14 4l-4 16",
    "bug": "M7 10a5 5 0 0 1 10 0v6a5 5 0 0 1-10 0v-6M7 11h10m-5 0v10M3 9l4 2m-5 4h5m-4 5 4-2m14-9-4 2m5 4h-5m4 5-4-2M7 2l2 4m8-4-2 4",
    "getting-started": "M3 4h18v16H3zM3 9h18M3 14h18M9 9v11",
    "model-fitting": "M3 19h18M3 19V4M5 16c6 0 6-11 15-11M5 13l3-2m5 3 3-2m1-3 3-1",
    "diagnostics": "M20 11.5V12a9 9 0 1 1-5.5-8.3M8 11l4 4 9-10",
    "visualization": "M4 4v16h17M8 16v-4m5 4V6m5 10V9",
    "simulation": "M3 7h3c6 0 6 10 12 10h3m-3-3 3 3-3 3M3 17h3q2 0 4-2m4-6q2-2 4-2h3m-3-3 3 3-3 3",
    "reproducibility": "M3 11a9 9 0 1 1 2 7M3 5v6h6M12 7v6l3 2",
    "waves": "M2 7q3-3 6 0t6 0q3-3 6 0l2 1M2 12q3-3 6 0t6 0q3-3 6 0l2 1M2 17q3-3 6 0t6 0q3-3 6 0l2 1",
}


def icon(name, size=18):
    return (f'<svg aria-hidden="true" width="{size}" height="{size}" viewBox="0 0 24 24" '
            'fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" '
            f'stroke-linejoin="round"><path d="{PATHS[name]}"/></svg>')


def contours():
    """Decorative bathymetry outside the data plot."""
    lines = ''.join(f'<use href="#isobath" x="{i*11}" y="{i*9}"/>' for i in range(19))
    return (f'<svg class="contours" aria-hidden="true" viewBox="0 0 1440 440" '
            'preserveAspectRatio="none" stroke="currentColor" fill="none" stroke-width="1">'
            '<defs><path id="isobath" d="M290 540 Q360 366 514 396 C710 428 670 250 837 270 '
            'S934 98 1160 123 S1250 -116 1540 -78"/></defs>'
            f'{lines}</svg>')


def ytf_data(root):
    """Read the files produced by scripts/ytf_workflow.R, keyed independently of row order."""
    series = {name: {key: {} for key in ('ACL', 'ALSCL', 'truth')} for name in ('SSB', 'B', 'Rec')}
    for source, field in (('estimates', 'Value'), ('truth', 'Truth')):
        with (root / 'docs' / 'results' / (source + '.csv')).open(encoding='utf-8', newline='') as f:
            for row in csv.DictReader(f):
                year, value = int(row['Year']), float(row[field])
                values = series[row['Quantity']][row.get('Model', 'truth')]
                if year in values or not math.isfinite(value) or value < 0:
                    raise ValueError(f'Invalid or duplicate YTF observation in {source}: {row}')
                values[year] = value
    years = sorted(series['SSB']['truth'])
    if len(years) < 2 or any(sorted(values) != years for group in series.values() for values in group.values()):
        raise ValueError('YTF estimates and simulated values must have the same years.')
    return {'years': years, 'series': {q: {m: [d[y] for y in years] for m, d in v.items()}
                                      for q, v in series.items()}}


def explorer(lang, data, fallback, dimensions):
    def t(en, zh):
        return zh if lang == 'zh' else en
    caption = t('Simulated yellowtail flounder', '黄尾鲽模拟数据')
    label = t('Compare model estimates by year', '逐年比较模型估计值')
    download = t('Download all years as CSV', '下载全部年份的 CSV 数据')
    names = [('SSB', t('Spawning stock biomass', '产卵生物量')),
             ('B', t('Total biomass', '总生物量')), ('Rec', t('Recruitment', '补充量'))]
    options = ''.join(f'<option value="{key}">{text}</option>' for key, text in names)
    legend = ''.join(
        f'<button type="button" data-series="{key}" aria-pressed="true" title="{t("Show or hide", "显示或隐藏")} {name}">'
        f'<i aria-hidden="true"></i>{name}<b></b></button>'
        for key, name in [('ACL', 'ACL'), ('ALSCL', 'ALSCL'), ('truth', t('Simulated', '模拟真值'))])
    payload = html.escape(json.dumps(data, separators=(',', ':')), quote=True)
    return f'''<section class="explorer" aria-label="{label}" data-ytf="{payload}" hidden>
<div class="chart-head">
  <div><label class="metric"><span class="sr-only">{t('Quantity', '种群指标')}</span>
    <select id="metric">{options}</select>{icon('chevron', 17)}</label>
    <a class="chart-note" href="articles/model-comparison.html#section-10">{caption} · {t('View example','查看示例')} ↗</a></div>
  <button class="download" type="button" title="{download}" aria-label="{download}">{icon('download')}</button>
</div>
<div class="plot" tabindex="0" role="slider" aria-label="{t('Year', '年份')}" aria-describedby="plot-help"
    aria-valuemin="{data['years'][0]}" aria-valuemax="{data['years'][-1]}">
  <svg aria-hidden="true" width="100%" height="100%"></svg>
</div>
<span class="sr-only" id="plot-help">{t('Use arrow keys to move between years. Select a series below to hide or show it.', '按方向键切换年份。点击下方图例可隐藏或显示各条曲线。')}</span>
<div class="chart-readout">
  <div class="year-pick"><button type="button" aria-label="{t('Previous year','上一年')}">{icon('left',16)}</button>
  <span></span><button type="button" aria-label="{t('Next year','下一年')}">{icon('right',16)}</button></div>
  <div class="series">{legend}</div>
</div>
<div class="chart-hint">{t('Select a year or toggle a line. Values come from the fitted example.', '点选年份或图例。数值来自已拟合的模拟数据。')}</div></section>
<noscript><a class="chart-static" href="articles/model-comparison.html#section-10"><img width="{dimensions[0]}" height="{dimensions[1]}" src="{fallback}" alt="{caption} · {label}"></a></noscript>'''
