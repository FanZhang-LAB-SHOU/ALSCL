#!/usr/bin/env python3
"""Draw the images of README.md and README.zh-CN.md into docs/readme.

GitHub shows a README without its own styles or scripts, so the links that look like
buttons and the figure of the pinned news item are SVG files. Each file holds the colors
for the light and the dark theme and has a ground of its own, so that it can be read on
both. The figure reads its fit times from docs/results/speed/algorithms_261.csv.

Usage: python3 scripts/build_readme_images.py [--check]
With --check the files are compared with a new drawing and nothing is written.
"""
import csv
import html
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'docs/readme'
TIMES = ROOT / 'docs/results/speed/algorithms_261.csv'
FONT = ('-apple-system,BlinkMacSystemFont,"Segoe UI","Noto Sans",Helvetica,Arial,"PingFang SC",'
        '"Hiragino Sans GB","Microsoft YaHei","Noto Sans CJK SC",sans-serif')
# Signs of the buttons, on a grid of 24 by 24, as in website/home.py.
SIGNS = {
    'start': 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18M10 8.5v7l5.5-3.5z',
    'website': 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18M3 12h18M12 3c-5 5-5 13 0 18 5-5 5-13 0-18',
    'functions': 'm7 6-6 6 6 6M17 6l6 6-6 6M14 4l-4 16',
    'plots': 'M4 3v17h17M8 16v-5M13 16V7M18 16v-7',
    'wiki': 'M12 6Q7 3 2 5v14q5-2 10 1 5-3 10-1V5q-5-2-10 1v14',
}
# Label and width of its text in px at a font size of 14.5 px. The text is fitted to
# this width, because the fonts differ from system to system.
BUTTONS = {
    'en': {'start': ('Get started', 79), 'website': ('Website', 56), 'functions': ('Function reference', 131),
           'plots': ('Plot gallery', 79), 'wiki': ('Wiki', 30)},
    'zh': {'start': ('开始使用', 56), 'website': ('中文网站', 56), 'functions': ('函数参考', 56),
           'plots': ('图谱', 28), 'wiki': ('Wiki', 30)},
}
# The settings in the figure of the pinned news item, from top to bottom.
SHOWN = ('reference', 'cppad', 'default')
FIGURE = {
    'en': {'title': 'One ALSCL fit to the bundled example', 'note': 'Apple M2 Pro, time without compilation', 'unit': ' s',
           'reference': 'Settings of 2.0.0', 'cppad': 'With CppAD', 'default': 'With TMBad'},
    'zh': {'title': '内置示例的一次 ALSCL 拟合', 'note': 'Apple M2 Pro，不含编译时间', 'unit': ' 秒',
           'reference': '2.0.0 的设置', 'cppad': '用 CppAD', 'default': '用 TMBad'},
}


def button(name, label, width):
    """One button: the first one is solid, as on the website."""
    total = width + 54
    solid = name == 'start'
    ground, ink = ('#1d1d1f', '#fff') if solid else ('#ededf1', '#1d1d1f')
    night_ground, night_ink = ('#f5f5f7', '#1d1d1f') if solid else ('#262b33', '#f5f5f7')
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{total}" height="36" viewBox="0 0 {total} 36" role="img" aria-label="{html.escape(label)}">
<style>
.ground {{ fill:{ground} }}
.sign {{ fill:none; stroke:{ink}; stroke-width:1.8; stroke-linecap:round; stroke-linejoin:round }}
text {{ fill:{ink}; font:600 14.5px {FONT} }}
@media(prefers-color-scheme:dark) {{ .ground {{ fill:{night_ground} }} .sign {{ stroke:{night_ink} }} text {{ fill:{night_ink} }} }}
</style>
<rect class="ground" width="{total}" height="36" rx="18"/>
<path class="sign" transform="translate(15 9.5) scale(.7083)" d="{SIGNS[name]}"/>
<text x="38" y="23.2" textLength="{width}" lengthAdjust="spacingAndGlyphs">{html.escape(label)}</text>
</svg>
'''


def fit_times():
    with TIMES.open(encoding='utf-8', newline='') as handle:
        times = {row['setting']: float(row['seconds_min']) for row in csv.DictReader(handle)
                 if row['case'] == 'YTF' and row['model'] == 'ALSCL'}
    return {name: times[name] for name in SHOWN}


def figure(text, times):
    """The fit times as bars. A bar takes 1/50 of the fit time to grow."""
    left, longest, top, step = 146, 224, 76, 33
    rows, moves = [], []
    for i, name in enumerate(SHOWN):
        length = longest * times[name] / max(times.values())
        y, seconds = top + i * step, times[name] / 50
        new = ' new' if name == 'default' else ''
        rows.append(f'<text class="name{new}" x="{left - 14}" y="{y + 14.5:g}" text-anchor="end">{html.escape(text[name])}</text>\n'
                    f'<path class="bar{new} b{i}" d="M{left} {y}h{length - 4:.1f}a4 4 0 0 1 4 4v12a4 4 0 0 1-4 4h-{length - 4:.1f}z"/>\n'
                    f'<text class="value v{i}" x="{left + length + 9:.1f}" y="{y + 15}">{times[name]:.0f}{text["unit"]}</text>')
        moves.append(f'.b{i} {{ animation:grow {seconds:.2f}s .4s linear backwards }} .v{i} {{ animation:show .2s {seconds + .4:.2f}s backwards }}')
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="440" height="184" viewBox="0 0 440 184" role="img" aria-label="{html.escape(text['title'])}">
<style>
text {{ font:14px {FONT}; fill:#38383d }}
.card {{ fill:#f5f5f7 }}
.title {{ font-size:15.5px; font-weight:650; fill:#1d1d1f }}
.note {{ font-size:13px; fill:#66666c }}
.value {{ font-weight:650; fill:#1d1d1f }}
.name.new {{ font-weight:650; fill:#1d1d1f }}
.bar {{ fill:#b7b7c0; transform-origin:{left}px 0 }}
.bar.new {{ fill:#257de0 }}
@media(prefers-color-scheme:dark) {{
  text {{ fill:#d3d3d8 }} .card {{ fill:#1b1f26 }} .note {{ fill:#a0a0a8 }} .title, .value, .name.new {{ fill:#f5f5f7 }}
  .bar {{ fill:#5a5a63 }} .bar.new {{ fill:#338ced }}
}}
@media(prefers-reduced-motion:no-preference) {{
  {(chr(10) + '  ').join(moves)}
}}
@keyframes grow {{ from {{ transform:scaleX(0) }} }}
@keyframes show {{ from {{ opacity:0 }} }}
</style>
<rect class="card" width="440" height="184" rx="14"/>
<text class="title" x="24" y="34">{html.escape(text['title'])}</text>
<text class="note" x="24" y="54">{html.escape(text['note'])}</text>
{chr(10).join(rows)}
</svg>
'''


def main():
    times = fit_times()
    files = {f'{language}-{name}.svg': button(name, *label)
             for language, buttons in BUTTONS.items() for name, label in buttons.items()}
    files |= {f'{language}-speed.svg': figure(text, times) for language, text in FIGURE.items()}
    if '--check' in sys.argv[1:]:
        old = {path.name: path.read_text(encoding='utf-8') for path in OUT.glob('*')}
        wrong = sorted(name for name in files.keys() | old.keys() if files.get(name) != old.get(name))
        if wrong:
            sys.exit('docs/readme: run scripts/build_readme_images.py for ' + ', '.join(wrong))
        return
    OUT.mkdir(exist_ok=True)
    for name, text in files.items():
        (OUT / name).write_text(text, encoding='utf-8')
    print(f'Wrote {len(files)} images to docs/readme.')


if __name__ == '__main__':
    main()
