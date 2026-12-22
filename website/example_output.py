#!/usr/bin/env python3
"""Results of the R examples: which code each page shows, and what it printed.

scripts/record_manual_outputs.R runs the code of every article, of the home page
and of every reference example and writes website/outputs/<page>.json. build.py
shows the printed results under the lines that produced them, as `#>` lines, and
the plots below the code block. A record keeps the code it was made from, so
check.py finds a page whose code changed after its results were recorded.

    python3 website/example_output.py            # the code of all pages, as JSON
"""
from pathlib import Path
import html
import json
import re
import sys
import textwrap

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'scripts'))
from build_manual import code_lines

OUTPUTS = ROOT / 'website/outputs'
FIGURES = 'docs/figures/manual'
REPO = 'https://github.com/FanZhang-LAB-SHOU/ALSCL'
BLOCK = re.compile(r'^```r[ \t]*\n(.*?)^```[ \t]*$', re.S | re.M)
PLAN = json.loads((OUTPUTS / 'plan.json').read_text(encoding='utf-8'))


def executable(code):
    """The lines that R runs, without comments: the same in both languages."""
    return [part.rstrip() for part, _, runs in code_lines(code.rstrip('\n').split('\n')) if runs]


def article_blocks(text):
    """The R blocks of an article and the number of images shown before the next one."""
    found = list(BLOCK.finditer(text))
    ends = [m.start() for m in found[1:]] + [len(text)]
    return [dict(id=str(i + 1), code=m[1], images=len(re.findall(r'^!\[', text[m.end():end], re.M)))
            for i, (m, end) in enumerate(zip(found, ends))]


def pages():
    """All pages with R code: the blocks in the order in which a reader runs them."""
    from extract_reference_examples import reference_examples
    from fit_example import SINGLE_MODEL
    result = {}
    content = ROOT / 'website/content/en'
    for path in sorted((content / 'articles').glob('*.md')):
        blocks = article_blocks(path.read_text(encoding='utf-8'))
        if blocks:
            result['articles/' + path.stem] = blocks
    result['index'] = article_blocks((content / 'index.md').read_text(encoding='utf-8'))
    # The home page also offers each model on its own.
    for key, blocks in SINGLE_MODEL.items():
        result['index-' + key] = [dict(id=str(i + 1), code=code, images=0) for i, code in enumerate(blocks)]
    notes = json.loads((ROOT / 'website/reference-notes.json').read_text(encoding='utf-8'))
    for entry in reference_examples(list(notes)):
        if entry['language'] == 'en':
            result['reference/' + entry['name']] = [
                dict(id='setup', code=entry['setup'], images=0),
                dict(id='example', code=entry['example'], images=int(bool(notes[entry['name']].get('figure'))))]
    for page, blocks in result.items():
        plan = PLAN['pages'].get(page, {})
        for block in blocks:
            block['lines'] = executable(block.pop('code'))
            block['skip'] = plan.get('skip', {}).get(block['id'])
            block['max_lines'] = plan.get('max_lines', {}).get(block['id'], PLAN['max_lines'])
            # A block followed by an image in the article already shows its plots.
            block['plots'] = plan.get('plots', {}).get(block['id'], [] if block.pop('images') else 'all')
    return result


def wrapped(line, width=80, limit=88):
    """A long message or character string on several lines. Tables keep their columns."""
    columns = re.findall(r'(?<=\S) {2,}(?=\S)', line)
    if len(line) <= limit or len(columns) > 1:
        return [line]
    # Continuation lines start below the text: after `[1] "`, or below the value
    # of a `name:     value` line.
    value = re.match(r'.*\S {2,}(?=\S)|\s*\[\d+\] +"?', line)
    indent = len(value[0]) if value else len(line) - len(line.lstrip()) + 2
    return textwrap.wrap(line, width, subsequent_indent=' ' * indent, drop_whitespace=True,
                         break_long_words=False, break_on_hyphens=False) if indent < width - 20 else [line]


def load(page):
    path = OUTPUTS / (page + '.json')
    return json.loads(path.read_text(encoding='utf-8')) if path.exists() else None


class Results:
    """Insert the results of one page into its code blocks."""

    def __init__(self, page, lang):
        self.record, self.lang, self.shown, self.page = load(page), lang, [], page
        self.noted = False

    def block(self, block_id):
        if self.record is None:
            return None
        return next((b for b in self.record['blocks'] if b['id'] == block_id), None)

    def code(self, code, block_id):
        """The displayed code with one marker line for each printed result."""
        block = self.block(block_id)
        if block is None:
            return code
        if block['lines'] != executable(code):
            raise SystemExit(f'{self.page}, block {block_id}: the code changed after its results were recorded. '
                             f'Run Rscript scripts/record_manual_outputs.R {self.page}')
        printed = {}
        for result in block['results']:
            if 'text' in result:
                printed.setdefault(result['after'], []).append(result)
        lines, count = [], 0
        source = code.rstrip('\n').split('\n')
        for line, (_, _, runs) in zip(source, code_lines(source)):
            lines.append(line)
            count += runs
            for result in printed.pop(count, []) if runs else []:
                self.shown.append(result)
                lines.append(f'#>ALSCLRESULT{len(self.shown) - 1}END')
        return '\n'.join(lines)

    def plots(self, block_id):
        """The recorded plots of a block, as figures with the code that draws them."""
        block = self.block(block_id)
        return ''.join(self.figure(r) for r in block['results'] if 'figure' in r) if block else ''

    def figure(self, result):
        code = html.escape(result['code'])
        alt = ('Plot drawn by ' if self.lang == 'en' else '绘图结果：') + result['code']
        return (f'<figure class="example-figure"><img src="{REPO}/blob/main/{FIGURES}/{result["figure"]}?raw=true" '
                f'alt="{html.escape(alt, quote=True)}"><figcaption><code>{code}</code></figcaption></figure>')

    def note(self):
        """Say once per page where the results come from."""
        if self.record is None or self.noted or not any(b['results'] for b in self.record['blocks']):
            return ''
        self.noted = True
        e = self.record['environment']
        if self.lang == 'en':
            text = (f'Lines that start with <code>#&gt;</code> are results printed by ALSCL {e["ALSCL"]} '
                    f'(R {e["R"]}, TMB {e["TMB"]}, {e["system"]}, <code>options(scipen = 100)</code>). '
                    'Run times and the last digits can differ on your computer.')
        else:
            text = (f'以 <code>#&gt;</code> 开头的行是 ALSCL {e["ALSCL"]} 打印的结果'
                    f'（R {e["R"]}，TMB {e["TMB"]}，{e["system"]}，<code>options(scipen = 100)</code>）。'
                    '在你的计算机上，耗时和最后几位数字可能不同。')
        return f'<p class="results-note">{text}</p>'

    def fill(self, page_html):
        """Replace the marker lines, which the highlighter renders as comments, by the results."""
        def text(match):
            result = self.shown[int(match[1])]
            lines = ['#> ' + line if line else '#>' for long in result['text'] for line in wrapped(long)]
            if result.get('more'):
                lines.append(f'#> ... ({result["more"]} more lines)' if self.lang == 'en'
                             else f'#> ……（省略 {result["more"]} 行）')
            return '<span class="r-output">' + html.escape('\n'.join(lines), quote=False) + '\n</span>'
        filled = re.sub(r'<span class="c1">#&gt;ALSCLRESULT(\d+)END</span>\n?', text, page_html)
        if 'ALSCLRESULT' in filled:
            raise SystemExit(f'{self.page}: a recorded result was not placed')
        return filled


def with_results(text, page, lang, render):
    """Markdown of an article or of the home page to HTML, with the recorded results."""
    results = Results(page, lang)
    figures = []
    number = 0

    def block(match):
        nonlocal number
        number += 1
        block_id = str(number)
        recorded = results.block(block_id)
        before = after = ''
        if recorded and recorded['results']:
            figures.append(results.note())
            before = f'ALSCLHTML{len(figures) - 1}END\n\n' if figures[-1] else ''
            figures.append(results.plots(block_id))
            after = f'\n\nALSCLHTML{len(figures) - 1}END' if figures[-1] else ''
        return before + '```r\n' + results.code(match[1], block_id) + '\n```' + after

    page_html = render(BLOCK.sub(block, text))
    for i, node in enumerate(figures):
        page_html = page_html.replace(f'<p>ALSCLHTML{i}END</p>', node)
    return results.fill(page_html)


def without_results(code):
    """Displayed code without its results, for the search index."""
    return re.sub(r'(?m)^#>.*\n?', '', code)


if __name__ == '__main__':
    print(json.dumps(pages(), ensure_ascii=True))
