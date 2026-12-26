#!/usr/bin/env python3
"""Build the bilingual ALSCL manual. Run from any directory; no model fitting."""
from pathlib import Path
import argparse
import copy
import html
import hashlib
import json
import posixpath
import re
import shutil
import struct
import subprocess
import sys
import unicodedata
import urllib.parse

import markdown
from bs4 import BeautifulSoup, NavigableString, Tag
from vendor import prepare_katex
from home import icon
from fit_example import add_fit_example
from example_output import Results, with_results, without_results

ROOT = Path(__file__).resolve().parents[1]
# The manual builder owns the splitter that keeps hashes inside R strings as code,
# and the reader of data tables, so that the site and the manuals show the same values.
sys.path.insert(0, str(ROOT / 'scripts'))
from build_manual import code_lines, data_table, data_table_caption, data_table_lines, replace_data_tables
from figures import make_copies, small_logo
WEB = ROOT / 'website'
REPO = 'https://github.com/FanZhang-LAB-SHOU/ALSCL'
BASE = 'https://fanzhang-lab-shou.github.io/ALSCL/'
# For each figure, the smaller copies that the pages show; filled by build().
FIGURE_COPIES = {}
VERSION = re.search(r'^Version: (.+)$', (ROOT / 'DESCRIPTION').read_text(encoding='utf-8'), re.M)[1]
ARTICLES = json.loads((WEB / 'articles.json').read_text(encoding='utf-8'))
ARTICLE_GROUPS = json.loads((WEB / 'article-groups.json').read_text(encoding='utf-8'))
ARTICLES_BY_SLUG = {article['slug']: article for article in ARTICLES}
CASES = json.loads((WEB / 'cases.json').read_text(encoding='utf-8'))
UI = {
    'en': dict(reference='Reference', guides='Guides', articles='Case studies', start='Get started', news='Changelog',
               search='Search documentation', contents='On this page', source='View source',
               usage='Usage', arguments='Arguments', returns='Value', details='Details', examples='Examples',
               related='See also', argument='Argument', default='Default', description='Description',
               required='required', home='Home', copy='Copy', copied='Copied', previous='Previous', next='Next',
               skip='Skip to contents', menu='Menu', noresults='No results. Try a function name or topic.',
               close='Close', functions='Function reference', setup='Example setup',
               night='Night mode', path='Breadcrumb', site='Site navigation'),
    'zh': dict(reference='函数参考', guides='教程', articles='专题案例', start='开始使用', news='更新日志',
               search='搜索文档', contents='本页目录', source='查看源代码',
               usage='用法', arguments='参数', returns='返回值', details='使用说明', examples='示例',
               related='相关内容', argument='参数', default='默认值', description='说明',
               required='必填', home='首页', copy='复制', copied='已复制', previous='上一篇', next='下一篇',
               skip='跳转到正文', menu='菜单', noresults='没有找到结果，请尝试函数名或其他关键词。',
               close='关闭', functions='函数参考', setup='示例准备',
               night='夜间模式', path='当前位置', site='网站导航')}

# Runs before the first paint, so that a page does not flash in the wrong colors.
# Night mode follows the system until the reader chooses with the button (site.js).
THEME = ('(()=>{let t;try{t=localStorage.getItem("alscl-theme")}catch{}'
         'if(t!=="dark"&&t!=="light")t=matchMedia("(prefers-color-scheme: dark)").matches?"dark":"light";'
         'document.documentElement.dataset.theme=t})()')
# Keeps the place of the menu when the reader opens another page (stored by site.js).
MENU_PLACE = ('<script>try{document.querySelector(".site-nav").scrollTop='
              'sessionStorage.getItem("alscl-menu")}catch{}</script>')
# The first picture of a page waits for the menu and the toolbar, which stay still when the page changes (site.css).
FRAME = '<link rel="expect" href="#toolbar" blocking="render">'
# On a web server, Chrome and Edge fetch a page of this site when the pointer rests on its link.
AHEAD = '<script type="speculationrules">{"prefetch":[{"where":{"href_matches":"/*.html"},"eagerness":"moderate"}]}</script>'
GITHUB_MARK = ('M12 .8a11.2 11.2 0 0 0-3.54 21.83c.56.1.77-.24.77-.54v-2.1c-3.12.68-3.78-1.33-3.78-1.33-.51-1.29-1.24-1.64-1.24-1.64'
               '-1.02-.7.08-.69.08-.69 1.13.08 1.72 1.16 1.72 1.16 1 1.72 2.63 1.22 3.27.93.1-.72.39-1.22.71-1.5-2.49-.28-5.11-1.25'
               '-5.11-5.54 0-1.23.44-2.23 1.16-3.02-.12-.28-.5-1.43.11-2.98 0 0 .95-.3 3.08 1.15a10.72 10.72 0 0 1 5.6 0c2.14-1.45'
               ' 3.08-1.15 3.08-1.15.61 1.55.23 2.7.12 2.98.72.79 1.15 1.79 1.15 3.02 0 4.3-2.62 5.25-5.12 5.53.4.35.76 1.03.76 2.08'
               'v3.1c0 .3.2.65.77.54A11.2 11.2 0 0 0 12 .8Z')

GROUPS = [
    ('workflow', 'Prepare data and inspect parameters', '准备数据与检查参数', ['read_survey_csv', 'read_survey_excel', 'prepare_alscl_data', 'check_alscl_data', 'inspect_parameters']),
    ('fit', 'Fit models', '模型拟合', ['run_acl', 'run_alscl', 'alscl_speed', 'alscl_speed_info', 'create_parameters', 'create_parameters_alscl', 'generate_map', 'lorenzen_M', 'survey_catchability']),
    ('results', 'Extract, save and reload results', '提取、保存与读取结果', ['extract_parameters', 'extract_estimates', 'length_at_age', 'ssb_at_age', 'relative_catch', 'save_assessment', 'read_assessment', 'refit_model']),
    ('diagnostics', 'Diagnostics and retrospectives', '诊断与回溯性分析', ['check_fit', 'diagnose_model', 'diagnostic_metrics', 'compare_models', 'retro_model', 'retro_acl', 'retro_alscl', 'plot_retro']),
    ('assumptions', 'Sensitivity, profiles and projections', '敏感性、剖面似然与情景投影', ['fit_scenarios', 'profile_model', 'project_model']),
    ('validation', 'Simulation and prediction checks', '模拟与后向预报检验', ['simulate_fit', 'self_test', 'plot_self_test', 'hindcast_model', 'sim_model', 'sim_acl', 'sim_alscl', 'summarize_simulations']),
    ('biology', 'Biology and operating-model simulations', '生物参数与操作模型模拟', ['VB_func', 'mat_func', 'initialize_params', 'sim_cal', 'sim_data', 'simulation_to_tables', 'simulate_example_data']),
    ('population', 'Survey and population plots', '调查与种群绘图', ['plot_CatL', 'plot_abundance', 'plot_biomass', 'plot_SSB', 'plot_catch', 'plot_relative_catch', 'plot_recruitment', 'plot_SSB_Rec']),
    ('process', 'Growth, mortality and residuals', '生长、死亡与残差', ['plot_VB', 'plot_length_at_age', 'plot_pla', 'plot_fishing_mortality', 'plot_natural_mortality', 'plot_survey_catchability', 'plot_residuals', 'plot_deviance', 'plot_ridges']),
    ('comparison', 'Compare models visually', '模型比较绘图', ['plot_compare_ts', 'plot_compare_CatL', 'plot_compare_F', 'plot_compare_F_ts', 'plot_compare_growth', 'plot_compare_selectivity', 'plot_compare_residuals', 'plot_compare_metrics', 'plot_compare_annual_F']),
    ('theme', 'Plot appearance', '绘图样式', ['acl_theme', 'acl_theme_set', 'acl_theme_reset', 'theme_acl', 'acl_palette', 'acl_figure_size', 'acl_save_plot'])]

def md(text):
    # Preserve TeX before Markdown consumes backslashes, underscores and braces.
    equations = []
    def equation(match, display):
        token = f'ALSCLMATHTOKEN{len(equations)}END'
        equations.append((token, '<div class="math-display">' if display else '<span class="math-inline">', match[1], display))
        return '\n\n' + token + '\n\n' if display else token
    text = re.sub(r'```math\s*\n(.*?)\n```', lambda m: equation(m, True), text, flags=re.S)
    text = re.sub(r'\$`(.*?)`\$', lambda m: equation(m, False), text)
    result = markdown.markdown(text, extensions=['tables', 'fenced_code', 'codehilite', 'sane_lists'],
                               extension_configs={'codehilite': {'guess_lang': False, 'css_class': 'highlight'}})
    for token, opening, formula, display in equations:
        node = opening + html.escape(formula.strip()) + ('</div>' if display else '</span>')
        result = result.replace('<p>' + token + '</p>', node).replace(token, node)
    return result

def data_table_html(line, lang):
    """A data-table line as a table read from its CSV file, in a box that scrolls both ways."""
    table = data_table(line)
    caption = md(data_table_caption(table, lang)).strip().removeprefix('<p>').removesuffix('</p>')
    label = table['name'] + (', scrollable table' if lang == 'en' else '，可滑动的表格')
    head = ''.join(f'<th scope="col">{html.escape(cell)}</th>' for cell in table['header'])
    rows = ''.join('<tr><th scope="row">' + html.escape(cells[0]) + '</th>'
                   + ''.join(f'<td>{html.escape(cell)}</td>' for cell in cells[1:]) + '</tr>'
                   for cells in table['rows'])
    return (f'<figure class="data-table" data-source="{html.escape(table["path"], quote=True)}">'
            f'<div class="data-table-scroll" tabindex="0" role="region" aria-label="{html.escape(label, quote=True)}">'
            f'<table><thead><tr>{head}</tr></thead><tbody>{rows}</tbody></table></div>'
            f'<figcaption>{caption.replace("<a href=", "<a download href=")}</figcaption></figure>')

def article_html(text, lang):
    """Markdown of an article, with each data-table line replaced by its table."""
    tables = []
    def token(line):
        tables.append(data_table_html(line, lang))
        return f'\n\nALSCLDATATABLE{len(tables) - 1}END\n\n'
    result = md(replace_data_tables(text, token))
    for i, node in enumerate(tables):
        marker = f'<p>ALSCLDATATABLE{i}END</p>'
        if marker not in result:
            raise SystemExit('A data-table line must be a paragraph of its own: ' + data_table_lines(text)[i])
        result = result.replace(marker, node)
    return result

def choose(label, lang):
    for sep in (' / ', ' · '):
        if sep in label:
            left, right = label.split(sep, 1)
            if re.search('[\u3400-\u9fff]', left) and not re.search('[\u3400-\u9fff]', right):
                return left if lang == 'zh' else right
    return label

def code_language(code, lang):
    """Keep one language of each bilingual comment; a hash inside an R string is code."""
    lines = []
    for code_part, comment, _ in code_lines(code.splitlines()):
        if comment is None:
            lines.append(code_part)
        else:
            comment = choose(comment, lang).strip()
            lines.append(code_part + ('# ' + comment if comment else '#'))
    return '\n'.join(lines)

def rel(route, target):
    return posixpath.relpath(target, posixpath.dirname(route) or '.')

def lang_route(lang, route):
    return ('zh/' if lang == 'zh' else '') + route

def link(route, target, text, **attrs):
    extra = ''.join(f' {k.replace("_", "-")}="{html.escape(v, quote=True)}"' for k, v in attrs.items())
    return f'<a href="{html.escape(rel(route, target), quote=True)}"{extra}>{text}</a>'

def orcid_link(route, name, identifier):
    label = html.escape(f'{name} ORCID: {identifier}', quote=True)
    icon = html.escape(rel(route, 'assets/orcid.svg'), quote=True)
    return (f'<a class="orcid-link" href="https://orcid.org/{identifier}" '
            f'aria-label="{label}" title="{label}">'
            f'<img src="{icon}" width="16" height="16" alt="ORCID iD" aria-hidden="true"></a>')

def guide_list(pages, lang, folder='', prefix=''):
    """Links to guides or case studies with their descriptions."""
    return '<ul class="guide-list">' + ''.join(
        '<li' + (f' id="{prefix}{page["slug"]}"' if prefix else '')
        + f'><a href="{folder}{page["slug"]}.html">{html.escape(page["title"][lang])}</a>'
        + f'<span>{html.escape(page["description"][lang])}</span></li>' for page in pages) + '</ul>'

def article_sections(lang):
    """All guides with their descriptions, one list for each group, at the end of the home page."""
    sections = []
    for group in ARTICLE_GROUPS:
        items = guide_list([ARTICLES_BY_SLUG[slug] for slug in group['articles']], lang, 'articles/', 'basic-')
        sections.append(f'<section class="article-group"><h3 id="guide-{group["id"]}">{html.escape(group["title"][lang])}</h3>'
                        f'<p>{html.escape(group["description"][lang])}</p>{items}</section>')
    return '\n'.join(sections)

def case_groups():
    return list(dict.fromkeys(case['group'] for case in CASES))

def png_size(contents):
    if not contents.startswith(b'\x89PNG\r\n\x1a\n'):
        raise ValueError('Invalid plot PNG header')
    return struct.unpack_from('>II', contents, 16)


def rewrite_links(soup, route, lang):
    by_wiki = {}
    for article in ARTICLES:
        by_wiki.setdefault(Path(article['source']).stem, article['slug'])
    known_docs = {'USER_GUIDE.md': 'articles/first-model.html', 'PLOT_GALLERY.md': 'articles/population-plots.html',
                  'FUNCTION_REFERENCE.md': 'reference/index.html', 'CASE_STUDIES.md': 'articles/case-studies.html',
                  'PLOT_STYLE.md': 'articles/plot-customization.html', 'ADVANCED_WORKFLOWS.md': 'articles/reproducibility.html',
                  'ASSESSMENT_WORKFLOWS.md': 'articles/assessment-workflows.html', 'MODEL_VALIDATION.md': 'articles/case-model-validation.html',
                  'CASES.md': 'articles/index.html', 'SPEED_GUIDE.md': 'articles/speed.html'}
    section_routes = {'theory':'model-theory','builtin':'first-model','simulation':'simulation','excel':'data-preparation',
                      'observations':'data-preparation','fitting':'fitting-controls','diagnostics':'diagnostics',
                      'plotting':'population-plots','retrospective':'retrospectives'}
    for tag in soup.select('[href], [src]'):
        attr = 'src' if tag.name == 'img' else 'href'
        if not tag.has_attr(attr): continue
        url = tag[attr]
        parsed = urllib.parse.urlsplit(url)
        path = parsed.path
        target = None
        # Repository assets are bundled once and reused by both languages.
        match = re.search(r'(?:^|/)(docs/)?(figures/[^?#]+|data/[^?#]+\.(?:xlsx|csv|rds))$', path)
        if match and (not parsed.netloc or parsed.netloc in ('github.com', 'raw.githubusercontent.com')):
            target = 'assets/manual/' + match[2]
        elif '/wiki/' in path and path.rsplit('/',1)[-1] in by_wiki:
            target = lang_route(lang, 'articles/' + by_wiki[path.rsplit('/',1)[-1]] + '.html')
        elif url == REPO + '/wiki': target = lang_route(lang, 'articles/index.html')
        elif path.endswith('FUNCTION_REFERENCE.md'):
            if parsed.fragment in FUNCTIONS: target = lang_route(lang, f'reference/{parsed.fragment}.html')
            elif parsed.fragment == 'estimation_parameters': target = lang_route(lang, 'articles/estimation-parameters.html')
            else: target = lang_route(lang, 'reference/index.html')
        elif path.endswith('USER_GUIDE.md') and parsed.fragment in section_routes:
            target = lang_route(lang, 'articles/' + section_routes[parsed.fragment] + '.html')
        elif path.rsplit('/',1)[-1] in known_docs:
            target = lang_route(lang, known_docs[path.rsplit('/',1)[-1]])
        elif path in ('../README.md', '/FanZhang-LAB-SHOU/ALSCL/blob/main/README.md'):
            target = lang_route(lang, 'index.html')
        if target:
            tag[attr] = rel(route, target)
            if target.startswith('assets/manual/figures/'):
                asset = ROOT / 'docs' / target.removeprefix('assets/manual/')
                contents = asset.read_bytes()
                tag[attr] += '?v=' + hashlib.sha256(contents).hexdigest()[:12]
                # Reserve the space for the plot before loading it. Otherwise a
                # deep link jumps as earlier figures finish loading above it.
                if tag.name == 'img' and asset.suffix.lower() == '.png':
                    tag['width'], tag['height'] = map(str, png_size(contents))
                    show_copies(soup, tag, route, asset)
        elif not parsed.scheme and not url.startswith('#') and path and not path.endswith('.html'):
            # Remaining source-file links refer to versioned repository content.
            source = posixpath.normpath(posixpath.join('docs', path))
            tag[attr] = REPO + '/blob/main/' + source + ('#'+parsed.fragment if parsed.fragment else '')
        if tag.name == 'img':
            tag['loading'] = 'lazy'; tag['decoding'] = 'async'
    return soup

def show_copies(soup, img, route, asset):
    """Show a smaller copy of a figure that suits the screen, linked to the original file."""
    img['data-size'] = f'{asset.stat().st_size / 1000:.0f} KB'
    copies = ', '.join(f'{rel(route, "assets/manual/figures/" + name)}?v={version} {width}w'
                       for name, width, version in FIGURE_COPIES[asset.relative_to(ROOT / 'docs/figures').as_posix()])
    picture = img.wrap(soup.new_tag('picture'))
    picture.insert(0, soup.new_tag('source', attrs={
        'type': 'image/webp', 'srcset': copies, 'sizes': '(min-width: 980px) 760px, 100vw'}))
    link = img.find_parent('a') or picture.wrap(soup.new_tag('a', href=img['src']))
    if link['href'] == img['src']:
        link['class'] = 'open-figure'


def box_results(soup):
    """Printed results that are part of the displayed code: one box for neighboring `#>` lines."""
    for line in soup.select('.highlight .c1'):
        if not line.get_text().startswith('#>'): continue
        box = line.previous_sibling
        if isinstance(box, Tag) and box.get('class') == ['r-output'] and box.get_text().endswith('\n'):
            box.append(line.extract().get_text())
        else:
            box = line
            box['class'] = ['r-output']
        # The box is a block of its own, so the line break after it belongs inside.
        after = box.next_sibling
        if isinstance(after, NavigableString) and after.startswith('\n'):
            box.append('\n')
            after.replace_with(after[1:]) if after[1:] else after.extract()


def link_calls(soup, route, route_base, lang):
    """Link the functions that a code block calls to their help pages.

    The R lexer gives a name the class `nf` when the next character that is not
    white space is `(`. Names in comments, strings and recorded results have
    other classes, and so has the name in `run_acl <- function(`.
    Websites built with pkgdown link every call of a function of the package
    (https://pkgdown.r-lib.org/articles/linking.html). Here only the first call
    of each function in a block is a link, so that a reader who moves with the
    Tab key passes few links.
    """
    for pre in soup.select('.highlight pre'):
        text, linked = pre.get_text(), set()
        for token in pre.select('.nf'):
            name = token.get_text().rstrip()
            target = f'reference/{name}.html'
            # A help page needs no link to itself.
            if name not in FUNCTIONS or name in linked or target == route_base or token.find_parent('a'): continue
            # pkg::name() and x$name() call something else; after ALSCL:: only the name is linked.
            before = ''.join(node.get_text() for node in reversed(list(token.previous_siblings)[:2]))
            if before.endswith(('::', '$', '@')) and before != 'ALSCL::': continue
            linked.add(name)
            a = soup.new_tag('a', href=rel(route, lang_route(lang, target)))
            a.string = name
            token.string.replace_with(a, token.get_text()[len(name):])
        if pre.get_text() != text:
            raise SystemExit(f'{route}: links to the help pages changed the text of a code block')

def text_width(text):
    """Width of a text in half-width characters. A Chinese character counts as two."""
    return sum(2 if unicodedata.east_asian_width(c) in 'WF' else 1 for c in text)

def fit_tables(soup):
    """Give the columns of a table the room that their text needs.

    Browsers share the width of a table by the longest cell of each column. Next
    to a long column, a label of six characters then breaks into two lines. Cells
    marked `narrow` never break, `label` cells only on narrow windows, and `wide`
    labels also on windows of a middle size. On phones, a `stacked` table shows
    each row as a block with the column titles in it.
    """
    for table in soup.select('table:not(.arguments, .reference-index)'):
        if table.find_parent(class_='data-table-scroll') or table.select('[colspan], [rowspan]'): continue
        titles = [cell.get_text(' ', strip=True) for cell in table.select('thead th')]
        rows = [row.find_all(['th', 'td']) for row in table.select('tbody tr')]
        if not rows: continue
        columns = range(min(map(len, rows)))
        # The longest cell of each column, and the longest word of its title.
        words = [max(map(text_width, re.split(r'[\s，、（）()/-]+', title))) for title in titles] + [0] * len(rows[0])
        widths = [max(text_width(row[i].get_text(' ', strip=True)) for row in rows) for i in columns]
        def room(kept):
            """Width in pixels when the other columns get up to 24 characters."""
            padding = 28 if len(widths) < 6 else 18
            return sum(max(width if i in kept else min(width, 24), words[i]) * 7.8 + padding for i, width in enumerate(widths))
        kept = {i: ['narrow'] for i in columns if widths[i] <= 12}
        # The text is 760 pixels wide, and at least 620 when the menu stands beside it.
        for limit, name in (620, ['label']), (760, ['label', 'wide']):
            for i in sorted(columns, key=widths.__getitem__):
                if i not in kept and widths[i] <= 34 and room({*kept, i}) <= limit: kept[i] = name
        for row in rows:
            for i, name in kept.items(): row[i]['class'] = [*row[i].get('class', []), *name]
        if sum(width > 14 for width in widths) >= 2 and sum(widths) > 44 and max(widths[1:]) > 24:
            table['class'] = [*table.get('class', []), 'stacked']
            for row in rows:
                for cell, title in list(zip(row, titles))[1:]:
                    if title and cell.get_text(strip=True): cell['data-label'] = title

INLINE = ['a', 'b', 'code', 'em', 'i', 'kbd', 'span', 'strong', 'sub', 'sup']

def name_parts(name):
    """Parts of a name in code that may stand on lines of their own: plot_compare_, selectivity(). Names of up to 20 characters have one."""
    if len(name) <= 20: return [name]
    parts = []
    for part in re.findall(r'[^_.$(/,:]*[_.$(/,:]+|[^_.$(/,:]+', name):
        if parts and min(len(parts[-1]), len(part)) < 4: parts[-1] += part
        else: parts.append(part)
    return parts

def break_names(soup):
    """Let long names in tables break between their parts, and Chinese lists of names or quoted values after every comma.

    Browsers do not break a line before a quotation mark, and Safari not before a name
    in a label (site.js). A long list then makes its table too wide.
    """
    def mark(text, parts):
        if len(parts) > 1: text.replace_with(*[node for part in parts for node in (soup.new_tag('wbr'), part)][1:])
    for text in soup.find_all(string=re.compile('[、，；：](?:["“]|$)')):
        if type(text) is not NavigableString or text.find_parent(['pre', 'code', 'script', 'style']): continue
        named = text.endswith(('、', '，', '；', '：')) and isinstance(text.next_sibling, Tag) and text.next_sibling.name in INLINE
        mark(text, re.split('(?<=[、，；：])(?=["“])', text) + [''] * named)
    for code in soup.select('td code, th code'):
        for text in code.find_all(string=re.compile(r'\S{21}')):
            mark(text, re.sub(r'\S{21,}', lambda name: '\0'.join(name_parts(name[0])), text).split('\0'))

# A number stays on the line of its unit, and a version on the line of its program.
UNITS = r'(?:cm|mm|km|kg|g|m|s|ms|min|h|KB|MB|GB|px|dpi)(?![A-Za-z])'
JOINED = [(re.compile(rf'(\d) (?={UNITS}|[\u3400-\u9fff])'), '\\1\u00a0'),
          (re.compile(r'(\d) × (?=\d)'), '\\1\u00a0×\u00a0'),
          (re.compile(r'(第|\b(?:ALSCL|TMB|R|macOS|page|Table|Figure|Section|Step|step)) (?=\d)'), '\\1\u00a0')]
# A range such as 1.4-1.9. Browsers may break a line after its hyphen.
RANGE = re.compile(r'((?<![\w./-])\d[\d.,]*-\d+(?:[.,]\d+)*%?(?![\w/-]))')

def join_numbers(soup):
    for text in soup.find_all(string=re.compile(r'\d')):
        if type(text) is not NavigableString or text.find_parent(['pre', 'code', 'script', 'style']) \
                or text.find_parent(class_=['math-display', 'math-inline', 'data-table-scroll']): continue
        joined = str(text)
        for pattern, replacement in JOINED: joined = pattern.sub(replacement, joined)
        parts = RANGE.split(joined)
        if len(parts) > 1:
            for i in range(1, len(parts), 2):
                span = soup.new_tag('span', attrs={'class': 'together'})
                span.string = parts[i]
                parts[i] = span
            text.replace_with(*[part for part in parts if part])
        elif joined != text: text.replace_with(joined)
    # The same for a number at the end of a name in code.
    for code in soup.select('code'):
        after = code.next_sibling
        if type(after) is NavigableString and re.match(' [\u3400-\u9fff]', after) and re.search(r'\d$', code.get_text()):
            after.replace_with('\u00a0' + after[1:])

BLOCKS = ['p', 'ul', 'ol', 'dl', 'div', 'table', 'pre', 'figure', 'blockquote', 'details', 'section', 'h2', 'h3', 'h4']

def keep_endings(soup):
    """Keep the last characters of a Chinese paragraph together, so that no line holds one or two characters only.

    Browsers do this for words between spaces (text-wrap: pretty), which Chinese does not have.
    """
    def keep(node, least, most):
        """Join the end of a text, or a short link or name with the full stop after it."""
        text = str(node)
        for count in range(least, 1, -1):
            tail = re.search(r'(?:[\u3400-\u9fff][^\u3400-\u9fff]*){%d}$' % count, text)
            if tail and text_width(tail[0]) <= 2 * count + 4: break
        else:
            before = node.previous_sibling
            if not isinstance(before, Tag) or before.name in BLOCKS or not re.search('[\u3400-\u9fff]', before.get_text() + text): return
            if text_width(before.get_text() + text) <= most:
                span = before.wrap(soup.new_tag('span', attrs={'class': 'together'}))
                span.append(node.extract())
            elif before.string: keep(before.string, least, most)
            return
        if tail.start() == 0: return
        span = soup.new_tag('span', attrs={'class': 'together'})
        span.string = tail[0]
        node.replace_with(text[:tail.start()], span)
    for block in soup.select('p, li, td, dd, figcaption, .guide-list span'):
        # The script marks the words of these labels (site.js).
        if block.find_parent('ul') and block.find_parent('ul').find_previous_sibling(id='contents') or 'label' in block.get('class', []): continue
        inline = []
        for child in block.children:
            if isinstance(child, Tag) and child.name in BLOCKS: break
            inline.append(child)
        while inline and not inline[-1].get_text().strip(): inline.pop()
        if not inline or text_width(''.join(node.get_text() for node in inline)) < 16: continue
        last = inline[-1]
        while isinstance(last, Tag) and last.name in ('a', 'em', 'strong', 'span') and last.contents: last = last.contents[-1]
        if isinstance(last, NavigableString): keep(last, *((3, 12) if block.name == 'td' or block.find_parent('td') else (5, 24)))

def page_group(kind, route_base, lang):
    """Title and address of the group that a page belongs to: a group of guides, cases or functions."""
    slug = Path(route_base).stem
    if kind == 'article':
        for group in ARTICLE_GROUPS:
            if slug in group['articles']: return group['title'][lang], 'index.html#guide-' + group['id']
    if kind == 'case':
        for case in CASES:
            if case['slug'] == slug: return case['group_title'][lang], 'articles/index.html#' + case['group']
    if kind == 'reference':
        for key, en, zh, names in GROUPS:
            if slug in names: return (en if lang == 'en' else zh), 'reference/index.html#' + key
    return None

def site_nav(route, route_base, lang, kind):
    """The menu beside every page. On a narrow window it is a panel that the menu button opens.

    The guides are listed on every page. The cases and the functions are listed
    on their own pages, below the entry that leads to them.
    """
    ui = UI[lang]
    def entry(target, label, glyph=''):
        current = {'aria_current': 'page'} if target == route_base else {}
        return '<li>' + link(route, lang_route(lang, target), glyph + f'<span>{label}</span>', **current) + '</li>'
    def group(title, items, glyph='', opened=None):
        opened = 'aria-current' in items if opened is None else opened
        return (f'<li><details{" open" if opened else ""}><summary>{glyph}<span>{html.escape(title)}</span></summary>'
                f'<ul>{items}</ul></details></li>')
    start = 'articles/getting-started.html'
    guides = ''
    for item in ARTICLE_GROUPS:
        # The first group is open on the home page and on the page of the first fit,
        # which has an entry of its own above the groups.
        items = ''.join(entry(f'articles/{slug}.html', html.escape(ARTICLES_BY_SLUG[slug]['title'][lang]))
                        for slug in item['articles'])
        first = 'getting-started' in item['articles'] and route_base in ('index.html', start)
        if route_base == start: items = items.replace(' aria-current="page"', '')
        guides += group(item['title'][lang], items, icon(item['id']), first or None)
    cases = functions = ''
    if kind == 'case':
        cases = '<ul>' + ''.join(entry(f'articles/{case["slug"]}.html', html.escape(case['title'][lang]))
                                 for key in case_groups() for case in CASES if case['group'] == key) + '</ul>'
    if kind == 'reference':
        functions = '<ul>' + ''.join(
            group(en if lang == 'en' else zh, ''.join(entry(f'reference/{name}.html', f'<code>{"<wbr>".join(name_parts(name + "()"))}</code>') for name in names))
            for key, en, zh, names in GROUPS) + '</ul>'
    def section(target, label, glyph, pages):
        return entry(target, label, icon(glyph)).removesuffix('</li>') + pages + '</li>'
    return (f'<nav class="site-nav" aria-label="{ui["site"]}"><ul>{entry("index.html", ui["home"], icon("home"))}'
            f'{entry(start, ui["start"], icon("play"))}</ul>'
            f'<p class="site-nav-title">{ui["guides"]}</p><ul>{guides}</ul>'
            f'<ul class="site-nav-more">{section("articles/index.html", ui["articles"], "folder", cases)}'
            f'{section("reference/index.html", ui["functions"], "code", functions)}'
            f'{entry("news/index.html", ui["news"], icon("tag"))}</ul></nav>')

def pagination(entries, i, lang):
    """Links to the previous and the next guide or case."""
    body = '<nav class="article-pagination" aria-label="' + ('Article navigation' if lang == 'en' else '文章导航') + '">'
    for step, key in ((-1, 'previous'), (1, 'next')):
        if 0 <= i + step < len(entries):
            entry = entries[i + step]
            body += (f'<a class="{key}" href="{entry["slug"]}.html"><small>{UI[lang][key]}</small>'
                     f'<span>{html.escape(entry["title"][lang])}</span></a>')
    return body + '</nav>'

def package_year(lang):
    """Year of the package reference in the Citation section of the homepage, which the sidebar cites."""
    match = re.search(r'^Lin, H\., Zhang, F\. and Dong, S\. \((\d{4})\)\.',
                      (WEB / 'content' / lang / 'index.md').read_text(encoding='utf-8'), re.M)
    if match is None:
        sys.exit(f'website/content/{lang}/index.md: the Citation section must give the package reference '
                 '"Lin, H., Zhang, F. and Dong, S. (year). ..." on one line.')
    return match[1]

def render_page(out, route_base, lang, title, body, source='', kind='article', description=''):
    route = lang_route(lang, route_base)
    ui = UI[lang]
    soup = BeautifulSoup(body, 'html.parser')
    if kind == 'home':
        add_fit_example(soup, lang, md)
    # Stable bilingual section IDs allow language switching to preserve position.
    headings = [h for h in soup.select('h2, h3') if not h.find_parent('details')]
    toc = []
    for i, heading in enumerate(headings):
        if not heading.has_attr('id'): heading['id'] = f'section-{i+1}'
        # The changelog has the same few subheadings under every version.
        if kind == 'news' and heading.name != 'h2': continue
        # The home page lists the guides twice in its text already.
        if kind == 'home' and (heading.name != 'h2' or heading['id'] == 'contents'): continue
        toc.append(f'<li class="level-{heading.name}"><a href="#{heading["id"]}">{html.escape(heading.get_text(" ", strip=True))}</a></li>')
    soup = rewrite_links(soup, route, lang)
    box_results(soup)
    for code in soup.select('code'):
        if code.find_parent('pre'): continue
        name = code.get_text().removesuffix('()')
        if name in FUNCTIONS and not code.find_parent('a'):
            a = soup.new_tag('a', href=rel(route, lang_route(lang, f'reference/{name}.html')))
            code.wrap(a)
    link_calls(soup, route, route_base, lang)
    # Ignore table values and copy buttons. Preserve R expressions such as
    # x$data.CatL across the individual tokens emitted by the highlighter.
    searchable = copy.deepcopy(soup)
    for node in searchable.select('.data-table-scroll, .article-pagination'): node.decompose()
    # Recorded results are not searchable text either.
    for pre in searchable.select('pre'): pre.replace_with(without_results(pre.get_text()))
    # A space between blocks and between links that stand side by side, none within a sentence.
    def apart(tag):
        return tag.name not in INLINE or not any(isinstance(node, NavigableString) and node.strip() for node in tag.parent.children)
    for node in searchable.find_all(apart):
        node.insert_before(' ')
        node.insert_after(' ')
    plain = ' '.join(searchable.get_text().split())
    section_label = {'reference':ui['reference'], 'case':ui['articles'],
                     'news':ui['news'], 'home':ui['home']}.get(kind, ui['guides'])
    if route_base != '404.html':
        SEARCH[lang].append({'title':title, 'url':route_base, 'type':section_label, 'text':plain})
    fit_tables(soup)
    break_names(soup)
    join_numbers(soup)
    keep_endings(soup)
    # Reserve the horizontal scroll box before first paint and without JS.
    for table in soup.select('table'):
        if table.find_parent(class_='data-table-scroll') is None:
            table.wrap(soup.new_tag('div', attrs={'class': 'table-scroll'}))
    for pre in soup.select('pre'):
        button = soup.new_tag('button', attrs={'type':'button','class':'copy','aria-label':('复制代码' if lang=='zh' else 'Copy code')})
        button.string = ui['copy']
        pre.insert_before(button)
    other = 'zh' if lang=='en' else 'en'
    switch = link(route, lang_route(other, route_base), icon('language', 16) + ('简体中文' if lang=='en' else 'English'),
                  id='language-switch', hreflang='zh-Hans' if other=='zh' else 'en', lang='zh-Hans' if other=='zh' else 'en')
    sidebar = '<nav class="toc" aria-label="'+ui['contents']+'"><h2>'+ui['contents']+'</h2><ul>'+''.join(toc)+'</ul></nav>' if toc else ''
    mobile_toc = ''
    if toc:
        mobile_toc = (f'<details class="mobile-toc"><summary>{ui["contents"]}</summary>'
                      f'<nav aria-label="{ui["contents"]}"><ul>'
                      + ''.join(item for item in toc if item.startswith('<li class="level-h2">'))
                      + '</ul></nav></details>')
    if kind=='home':
        def rows(*items): return '<ul>' + ''.join(f'<li>{item}</li>' for item in items) + '</ul>'
        def person(name, role, orcid=''):
            return f'<span class="author-name">{name} {orcid_link(route, name, orcid) if orcid else ""}</span><small>{role}</small>'
        def badge(workflow, label):
            page = f'{REPO}/actions/workflows/{workflow}.yaml'
            return f'<a href="{page}?query=branch%3Amain"><img src="{page}/badge.svg?branch=main" alt="{label}" height="20"></a>'
        en = lang == 'en'
        facts = [
            ('Resources' if en else '资源', rows(
                f'<a href="{REPO}">{icon("code", 17)}{"GitHub repository" if en else "GitHub 代码库"}</a>',
                f'<a href="{REPO}/issues">{icon("bug", 17)}{"Report a bug" if en else "问题反馈"}</a>',
                link(route, lang_route(lang, 'articles/data-preparation.html'), icon('table', 17) + ('Data and Excel templates' if en else '数据与 Excel 模板')),
                link(route, lang_route(lang, 'articles/case-model-validation.html'), icon('diagnostics', 17) + ('Check a fitted model' if en else '检验拟合结果')))),
            ('Citation' if en else '引用', rows(
                link(route, lang_route(lang, 'articles/sources.html'), 'Methods and data sources' if en else '方法与数据来源'),
                '<a href="#citation">' + ('Zhang and Cadigan (2022)' if en else 'Zhang 和 Cadigan (2022)') + '</a>',
                f'<a href="#citation">Lin et al. ({package_year(lang)})</a>', '<a href="#krill-paper">Dong et al. (2025)</a>')),
            ('Developers' if en else '开发者', rows(
                person('Hongyu Lin', 'Author, maintainer' if en else '作者、维护者', '0000-0001-6226-179X'),
                person('Fan Zhang', 'Author' if en else '作者', '0000-0003-0214-1790'),
                person('Sisong Dong', 'Author, contributor' if en else '作者、贡献者'))),
            ('License' if en else '许可证', rows(f'<a href="{REPO}/blob/main/LICENSE">GPL-3</a>')),
            ('Dev status' if en else '开发状态', rows(
                badge('R-CMD-check', 'R package check status' if en else 'R 包检查状态'),
                badge('documentation', 'Documentation build and deployment status' if en else '文档构建与部署状态')))]
        sidebar = ''.join(f'<section{" class=" + chr(34) + "dev-status" + chr(34) if i == len(facts) - 1 else ""}><h2>{title}</h2>{body}</section>'
                          for i, (title, body) in enumerate(facts)) + sidebar
    source_link = f' · <a class="source-link" href="{REPO}/blob/main/{source}">{ui["source"]} ↗</a>' if source else ''
    description = description or plain[:180]
    canonical = BASE + route
    # Pages serves the same 404 document at missing URLs of any depth. Resolve
    # links against its real path. Keep direct previews outside the project prefix.
    base_tag = ''
    if route_base == '404.html':
        prefix = urllib.parse.urlsplit(BASE).path
        base_tag = f"""<base href="{prefix}{route}">
<script>
if (!location.pathname.startsWith("{prefix}")) {{
  const base = document.querySelector("base");
  if (location.pathname.endsWith("/{route}")) base.remove();
  else base.href = "/{route}";
}}
</script>"""
    logo_file = rel(route, 'assets/logo.png') + '?v=' + ASSET_VERSION['logo.png']
    def brand(extra=''):
        return (f'<a class="brand{extra}" href="{rel(route, lang_route(lang, "index.html"))}" aria-label="ALSCL · {ui["home"]}">'
                f'<img class="package-logo" src="{logo_file}" alt="ALSCL" width="44" height="44">ALSCL</a>')
    page_heading = f'<div class="page-header"><h1>{html.escape(title)}</h1></div>'
    features = []
    if kind == 'home':
        features.extend(['home', 'fit-example'])
        intro = soup.select_one('.home-intro').extract()
        intro.h1['id'] = 'home-title'
        for a, glyph in zip(intro.select('.home-actions a'), ['arrow', 'table']):
            sign = BeautifulSoup(icon(glyph), 'html.parser').svg
            if glyph == 'table':
                a.insert(0, sign)
            else:
                a.append(sign)
        page_heading = str(intro)
        for group in ARTICLE_GROUPS:
            a = soup.select_one('#contents + ul a[href="#guide-' + group['id'] + '"]')
            a.insert(0, BeautifulSoup(icon(group['id'], 20), 'html.parser').svg)
    elif route_base == 'reference/index.html':
        features.append('reference')
    def asset(name):
        return rel(route, 'assets/'+name) + '?v=' + ASSET_VERSION[name]
    styles = ''.join(f'<link rel="stylesheet" href="{asset(f+".css")}">' for f in features)
    scripts = ''.join(f'<script defer src="{asset(f+".js")}"></script>' for f in features if f+'.js' in ASSET_VERSION)
    parent = {'article': 'index.html#contents', 'reference': 'reference/index.html',
              'case': 'articles/index.html'}.get(kind)
    if parent and parent != route_base:
        section_label = link(route, lang_route(lang, parent), section_label)
    group = page_group(kind, route_base, lang)
    if group:
        section_label += ' <span>/</span> ' + link(route, lang_route(lang, group[1]), html.escape(group[0]))
    breadcrumb = '' if kind=='home' or route_base=='404.html' else (f'<nav class="breadcrumb" aria-label="{ui["path"]}">{link(route,lang_route(lang,"index.html"),ui["home"])} '
                                          f'<span>/</span> {section_label}</nav>')
    keys = ''.join(f'<span>{signs} {label}</span>' for signs, label in (
        ('<kbd>↑</kbd><kbd>↓</kbd>', 'Select' if lang == 'en' else '选择'),
        ('<kbd>↵</kbd>', 'Open' if lang == 'en' else '打开'), ('<kbd>esc</kbd>', ui['close'])))
    # Only the pages with formulas load the scripts and fonts that draw them.
    math = bool(soup.select_one('.math-display, .math-inline'))
    katex = rel(route, 'assets/katex/katex.min')
    page_title = title
    if kind == 'home':
        page_title = '基于体长数据的渔业资源评估' if lang == 'zh' else 'Stock assessment from length data'
    document = f'''<!doctype html>
<html lang="{'en' if lang=='en' else 'zh-Hans'}"><head><meta charset="utf-8">{base_tag}
<meta name="viewport" content="width=device-width, initial-scale=1"><title>{html.escape(page_title)} • ALSCL</title>
<meta name="description" content="{html.escape(description, quote=True)}"><meta name="theme-color" content="#ffffff">
<link rel="canonical" href="{canonical}"><link rel="alternate" hreflang="en" href="{BASE+route_base}">
<link rel="alternate" hreflang="zh-Hans" href="{BASE+'zh/'+route_base}"><link rel="alternate" hreflang="x-default" href="{BASE+route_base}">
<link rel="icon" href="{logo_file}"><script>{THEME}</script>{FRAME}
<link rel="stylesheet" href="{rel(route,'assets/site.css')}?v={ASSET_VERSION['site.css']}"><link rel="stylesheet" href="{rel(route,'assets/syntax.css')}?v={ASSET_VERSION['syntax.css']}">
{f'<link rel="stylesheet" href="{katex}.css">' if math else ''}{styles}
<noscript><style>
#search-open,#search-open-small,.menu-toggle,.copy,#theme-toggle{{display:none!important}}.toolbar::before{{opacity:1}}
@media(max-width:979px){{.sidebar{{position:static;visibility:visible;transform:none;width:auto;border:0}}.sidebar .brand-row{{display:none}}.site-nav{{overflow:visible}}}}
</style></noscript>
{f'<script defer src="{katex}.js"></script>' if math else ''}
<script defer src="{rel(route,'assets/site.js')}?v={ASSET_VERSION['site.js']}"></script>{scripts}{AHEAD}</head>
<body data-page="{kind}" data-language="{lang}" data-root="{rel(route,lang_route(lang,'index.html')).removesuffix('index.html')}" data-search="{rel(route,lang_route(lang,'search.json'))}">
<a class="skip-link" href="#main">{ui['skip']}</a>
<div class="sidebar" id="navigation">
<div class="brand-row">{brand()}<span class="version">{VERSION}</span><button class="menu-close" type="button" aria-label="{ui['close']}">{icon('close', 19)}</button></div>
<button id="search-open" class="search-open" type="button" aria-keyshortcuts="/ Control+k Meta+k" aria-label="{ui['search']}">{icon('search', 16)}<span>{'Search' if lang=='en' else '搜索'}</span><kbd>/</kbd></button>
{site_nav(route, route_base, lang, kind)}{MENU_PLACE}</div>
<div class="content"><header class="toolbar" id="toolbar"><div class="frame">
<button class="menu-toggle" type="button" aria-expanded="false" aria-controls="navigation" aria-label="{ui['menu']}">{icon('menu', 20)}</button>{brand(' brand-small')}
<div class="tools"><button id="search-open-small" class="search-open" type="button" aria-label="{ui['search']}">{icon('search', 19)}</button>{switch}
<button id="theme-toggle" type="button" aria-pressed="false" aria-label="{ui['night']}" title="{ui['night']}">{icon('moon', 17)}{icon('sun', 17)}</button>
<a class="github" href="{REPO}" aria-label="GitHub"><svg viewBox="0 0 24 24" width="18" height="18" fill="currentColor" aria-hidden="true"><path d="{GITHUB_MARK}"/></svg></a></div></div></header>
{breadcrumb}<div class="layout frame"><main id="main">{page_heading}
{mobile_toc}{soup}</main><aside>{sidebar}</aside></div>
<footer class="frame"><span>{'Developed by' if lang=='en' else '开发者'} <span class="author-name">Hongyu Lin {orcid_link(route, "Hongyu Lin", "0000-0001-6226-179X")}</span>, <span class="author-name">Fan Zhang {orcid_link(route, "Fan Zhang", "0000-0003-0214-1790")}</span>, Sisong Dong.</span><span>ALSCL {VERSION}{source_link}</span></footer></div>
<div id="copy-status" class="sr-only" role="status"></div>
<dialog id="search-dialog" aria-labelledby="search-title"><h2 id="search-title" class="sr-only">{ui['search']}</h2>
<div class="search-head">{icon('search', 20)}<label class="sr-only" for="search-input">{ui['search']}</label><input id="search-input" type="search" autocomplete="off" placeholder="{'Function, argument or topic' if lang=='en' else '函数、参数或主题'}"><button id="search-close" type="button" aria-label="{ui['close']}"><kbd>esc</kbd>{icon('close', 18)}</button></div>
<p id="search-status" aria-live="polite"></p><div id="search-results"></div>
<p class="search-keys" aria-hidden="true">{keys}</p></dialog>
</body></html>'''
    path = out / route; path.parent.mkdir(parents=True, exist_ok=True); path.write_text(document, encoding='utf-8')

def help_sections(name, meta):
    path = WEB / '.build/api' / (name + '.Rd.html')
    if not path.exists():
        candidates = list((WEB / '.build/api').glob('*.html'))
        path = next((p for p in candidates if re.search(r'\b'+re.escape(name)+r'\(', p.read_text(encoding='utf-8'))), None)
    if not path: return {}
    soup = BeautifulSoup(path.read_text(encoding='utf-8'), 'html.parser')
    result = {}
    for heading in soup.select('h3'):
        nodes = []
        for node in heading.next_siblings:
            if getattr(node,'name',None) in ('h2','h3'): break
            nodes.append(str(node))
        result[heading.get_text(strip=True)] = ''.join(nodes).strip()
    return result

def load_reference():
    pieces = re.split(r'<a id="([^"]+)"></a>', (ROOT / 'docs/FUNCTION_REFERENCE.md').read_text(encoding='utf-8'))
    blocks = dict(zip(pieces[1::2],pieces[2::2]))
    extracted = json.loads((WEB / '.build/api/functions.json').read_text(encoding='utf-8'))
    reference = {}
    for entry in extracted:
        name = entry['name']; block = blocks[name]
        entry['summary'] = re.search(r'## `[^`]+`\s*\n\n([^\n]+)', block)[1]
        rows = []
        # Later sections can contain model/type support tables. Only the
        # argument section before the return value defines function arguments.
        argument_block = block.split('**返回 / Returns:**', 1)[0]
        for line in argument_block.splitlines():
            if line.startswith('| `'):
                cols = [c.strip() for c in re.split(r'(?<!\\)\|',line)[1:-1]]
                if len(cols)==4: rows.append(cols)
        args = {row[0].strip('`'):row for row in rows}
        defaults = entry['defaults'] or {}
        if set(args) != set(defaults): raise ValueError(f'Argument documentation differs from R source for {name}: {set(args)^set(defaults)}')
        entry['arguments'] = args
        entry['help'] = help_sections(name,entry)
        example_part = block.split('**示例 / Example:**',1)[-1]
        entry['example'] = re.search(r'```r\n(.*?)```',example_part,re.S)[1]
        reference[name] = entry
    return reference

def example_setup(name, lang):
    """Prepare only the objects the example reads, especially the expensive fits."""
    setup = ['library(ALSCL)']
    # These captions combine the two plots and call expand_limits().
    if name in {'plot_natural_mortality', 'plot_survey_catchability'}:
        setup.extend(['library(ggplot2)', 'library(patchwork)'])
    both = name.startswith('plot_compare_') or name in {
        'compare_models', 'extract_parameters', 'acl_save_plot'}
    acl = both or name in {
        'acl_figure_size', 'plot_self_test', 'read_assessment', 'refit_model',
        'relative_catch', 'self_test', 'ssb_at_age'}
    alscl = both or name in {
        'check_fit', 'diagnose_model', 'diagnostic_metrics', 'extract_estimates',
        'length_at_age', 'project_model', 'save_assessment'} or (
        name.startswith('plot_') and name not in {'plot_self_test', 'plot_retro'})
    bundle = acl or alscl or name in {
        'run_acl', 'run_alscl', 'retro_acl', 'retro_alscl', 'retro_model', 'plot_retro', 'sim_acl'}
    if bundle or name in {
            'prepare_alscl_data', 'read_survey_csv', 'check_alscl_data', 'inspect_parameters',
            'fit_scenarios', 'profile_model', 'sim_model', 'sim_alscl', 'simulate_fit',
            'hindcast_model', 'summarize_simulations'}:
        setup.append('data("YTF_example")')
    if bundle:
        setup.append('x <- YTF_example')
    if name in {'compare_models', 'diagnose_model', 'diagnostic_metrics', 'plot_compare_CatL',
                'plot_compare_metrics', 'plot_compare_residuals'}:
        setup.append('dat <- x$data.CatL')
    if acl:
        setup.append('a <- run_acl(x, silent = TRUE)')
    if alscl:
        setup.append('b <- run_alscl(x, silent = TRUE)')
    if name == 'plot_retro':
        setup.append('rb <- retro_alscl(x, nyear = 3, silent = TRUE)')
    if name in {'sim_cal', 'sim_data', 'sim_acl'}:
        setup.append('pa <- initialize_params(species = "flatfish")')
    if name in {'sim_data', 'sim_acl'}:
        setup.append('bio <- sim_cal(pa)')
    if name == 'sim_acl':
        setup.append('sm <- sim_data(bio, pa, iter_range = 4:5, return_iter = 4,\n'
                     '               output_dir = "simulation_examples/flatfish")')
    return '\n'.join(setup)

def reference_body(name, entry, lang, supplements):
    ui = UI[lang]; extra = supplements[name]
    summary = choose(entry['summary'],lang)
    description = extra.get('description',{}).get(lang,summary)
    body = md(description)
    if name in ('run_acl', 'run_alscl'):
        intro = ('Try the simulated data first. The first fit requires a C++ compiler. '
                 '[Prepare your own data](../articles/case-fit-survey.html) or '
                 '[check the fit](../articles/diagnostics.html).' if lang == 'en' else
                 '先用模拟数据试跑，首次拟合需要 C++ 编译器。'
                 '也可以[准备自己的调查数据](../articles/case-fit-survey.html)'
                 '或[检查拟合结果](../articles/diagnostics.html)。')
        body += md(intro + '\n\n```r\nlibrary(ALSCL)\ndata("YTF_example")\nx <- YTF_example\n'
                   + f'fit <- {name}(x)\n```')
    arguments=[arg + (' = '+default if default else '') for arg,default in (entry['defaults'] or {}).items()]
    signature=name+'('+', '.join(arguments)+')'
    if len(signature)>78: signature=name+'(\n  '+',\n  '.join(arguments)+'\n)'
    usage = md('```r\n'+signature+'\n```')
    if name in ('run_acl', 'run_alscl'):
        label = 'Full call and defaults' if lang == 'en' else '完整调用与参数默认值'
        usage = f'<details class="full-call"><summary>{label}</summary>{usage}</details>'
    body += f'<h2 id="usage">{ui["usage"]}</h2>' + usage
    body += f'<h2 id="arguments">{ui["arguments"]}</h2>'
    if not entry['arguments']: body += '<p>'+('This function takes no arguments.' if lang=='en' else '此函数不接受参数。')+'</p>'
    else:
        body += f'<table class="arguments"><thead><tr><th>{ui["argument"]}</th><th>{ui["default"]}</th><th>{ui["description"]}</th></tr></thead><tbody>'
        for arg,row in entry['arguments'].items():
            default=entry['defaults'][arg] or ('…' if arg=='...' else ui['required'])
            cell_class = ' class="no-default"' if not entry['defaults'][arg] else ''
            explanation=row[3 if lang=='en' else 2]
            body+=f'<tr><th scope="row"><code>{html.escape(arg)}</code></th><td{cell_class}><code>{html.escape(default)}</code></td><td>{md(explanation)}</td></tr>'
        body+='</tbody></table>'
    body += f'<h2 id="value">{ui["returns"]}</h2>'+md(extra['value'][lang])
    body += f'<h2 id="details">{ui["details"]}</h2>'+md(extra['details'][lang])
    if lang=='en' and entry['help'].get('Details'):
        body += ('<details class="help-details"><summary>Additional details from R help</summary>'
                 + entry['help']['Details'] + '</details>')
    body += f'<h2 id="examples">{ui["examples"]}</h2>'
    body += '<p>'+('Run the setup before the example. Fitting examples require an R-compatible C++ toolchain; simulation and export examples may write files.' if lang=='en' else '先运行准备代码，再运行示例。拟合需要与 R 匹配的 C++ 工具链；模拟与导出示例可能写入文件。')+'</p>'
    results = Results('reference/' + name, lang)
    show = lambda code, block: results.fill(md('```r\n' + results.code(code, block) + '\n```'))
    body += results.note()
    body += f'<details class="example-setup" open><summary>{ui["setup"]}</summary>'+show(example_setup(name,lang),'setup')+'</details>'
    body += show(code_language(entry['example'],lang),'example')
    body += results.plots('example')
    if extra.get('figure'):
        fig = extra['figure']
        caption = fig['caption'][lang] + ': <code>' + html.escape(fig['code']) + '</code>'
        body += (f'<figure class="example-figure"><img src="{REPO}/blob/main/docs/{fig["src"]}?raw=true" alt="{html.escape(fig["caption"][lang])}">'
                 f'<figcaption>{caption}</figcaption></figure>')
    body += f'<h2 id="see-also">{ui["related"]}</h2><ul>'
    for slug in extra['articles']:
        item=next(a for a in ARTICLES + CASES if a['slug']==slug)
        body+=f'<li><a href="../articles/{slug}.html">{item["title"][lang]}</a></li>'
    body+='</ul>'
    return summary,body

def build(out):
    global FUNCTIONS, SEARCH, ASSET_VERSION
    subprocess.run(['Rscript',str(WEB/'export_reference.R')],cwd=ROOT,check=True)
    FUNCTIONS=load_reference(); SEARCH={'en':[],'zh':[]}
    supplements=json.loads((WEB/'reference-notes.json').read_text(encoding='utf-8'))
    if set(supplements)!=set(FUNCTIONS): raise ValueError('Each public function must have bilingual editorial notes.')
    grouped=[n for group in GROUPS for n in group[3]]
    assert len(grouped)==len(set(grouped)) and set(grouped)==set(FUNCTIONS)
    article_slugs = [slug for group in ARTICLE_GROUPS for slug in group['articles']]
    assert len(article_slugs)==len(set(article_slugs)) and set(article_slugs)==set(ARTICLES_BY_SLUG), 'Every article must belong to exactly one category.'
    out.mkdir(parents=True,exist_ok=True)
    prepare_katex(WEB/'assets/katex')
    shutil.copytree(WEB/'assets',out/'assets',dirs_exist_ok=True)
    shutil.copy2(ROOT/'ALSCLlogo.png',out/'assets/ALSCLlogo.png')
    (out/'assets/logo.png').write_bytes(small_logo(ROOT/'ALSCLlogo.png'))
    for folder in ['figures','data']:
        shutil.copytree(ROOT/'docs'/folder,out/'assets/manual'/folder,dirs_exist_ok=True)
    FIGURE_COPIES.update(make_copies(ROOT/'docs/figures', out/'assets/manual/figures', WEB/'.build/figures'))
    # A documentation-only deployment can change scripts without changing the R version.
    ASSET_VERSION = {name: hashlib.sha256((out/'assets'/name).read_bytes()).hexdigest()[:12]
                     for name in ('logo.png', 'site.css', 'syntax.css', 'site.js', 'home.css',
                                 'reference.css', 'reference.js', 'fit-example.css', 'fit-example.js')}
    for lang in ['en','zh']:
        home=(WEB/'content'/lang/'index.md').read_text(encoding='utf-8').replace('{{VERSION}}', VERSION)
        category_contents = ''
        for group in ARTICLE_GROUPS:
            category_contents += '- [' + group['title'][lang] + '](#guide-' + group['id'] + ')\n'
            category_contents += ''.join('    - [' + ARTICLES_BY_SLUG[slug]['title'][lang] + '](articles/' + slug + '.html)\n' for slug in group['articles'])
        home = home.replace('<!-- ARTICLE_CONTENTS -->\n', category_contents)
        home_body = with_results(home, 'index', lang, md).replace('<!-- ARTICLE_GUIDE -->', article_sections(lang))
        render_page(out,'index.html',lang,'ALSCL',home_body,'website/content/'+lang+'/index.md','home')
        for i,article in enumerate(ARTICLES):
            text=(WEB/'content'/lang/'articles'/(article['slug']+'.md')).read_text(encoding='utf-8')
            text=re.sub(r'^# [^\n]+\n','',text)
            body=with_results(text,'articles/'+article['slug'],lang,lambda t:article_html(t,lang))
            body+=pagination(ARTICLES, i, lang)
            # 'View source' opens the file this page is rendered from, not a generated copy.
            render_page(out,'articles/'+article['slug']+'.html',lang,article['title'][lang],body,
                        'website/content/'+lang+'/articles/'+article['slug']+'.md')
        # The previous and next links follow the order of the menu.
        ordered_cases = [case for group in case_groups() for case in CASES if case['group'] == group]
        case_index = md('Worked cases organized around a concrete question, with inputs, steps and interpretation. For individual tools and basic usage, start with the [homepage Contents](../index.html#contents).' if lang=='en' else '围绕具体问题组织的案例，逐步说明输入、操作与结果解释。各项工具与基本使用方法见 [首页目录](../index.html#contents)。')
        for group in case_groups():
            cases = [case for case in CASES if case['group']==group]
            case_index += f'<h2 id="{group}">{html.escape(cases[0]["group_title"][lang])}</h2>' + guide_list(cases, lang)
            for case in cases:
                text = (WEB/'content'/lang/'articles'/(case['slug']+'.md')).read_text(encoding='utf-8')
                body = with_results(re.sub(r'^# [^\n]+\n','',text),'articles/'+case['slug'],lang,lambda t:article_html(t,lang))
                body += pagination(ordered_cases, ordered_cases.index(case), lang)
                render_page(out,'articles/'+case['slug']+'.html',lang,case['title'][lang],body,
                            'website/content/'+lang+'/articles/'+case['slug']+'.md','case')
        render_page(out,'articles/index.html',lang,UI[lang]['articles'],case_index,kind='case')
        reference_index=md(f'All {len(FUNCTIONS)} exported functions, grouped by task. Signatures and defaults are read directly from the R source when this website is built.' if lang=='en' else f'按任务分类的全部 {len(FUNCTIONS)} 个公开函数。函数签名和默认值在建站时直接从 R 源代码读取。')
        for key,en,zh,names in GROUPS:
            reference_index+=f'<h2 id="{key}">{en if lang=="en" else zh}</h2><table class="reference-index"><tbody>'
            for name in names:
                summary,body=reference_body(name,FUNCTIONS[name],lang,supplements)
                render_page(out,f'reference/{name}.html',lang,name+'()',body,FUNCTIONS[name]['source'],'reference',summary)
                reference_index+=f'<tr><td><a href="{name}.html"><code>{name}()</code></a></td><td>{html.escape(summary)}</td></tr>'
            reference_index+='</tbody></table>'
        reference_index+='<h2 id="data">'+('Datasets' if lang=='en' else '内置数据')+'</h2>'+md('See [the worked YTF example](../articles/first-model.html) for `YTF_example`, the biological parameter list `YTF`, and the legacy tables `example_data`. `whiting_example` holds the North Sea whiting survey index of 1983-2026 with the tables used to check a fit; see [What can a fit to a real survey be used for?](../articles/case-north-sea-whiting.html).' if lang=='en' else '参见 [YTF 完整示例](../articles/first-model.html)，了解 `YTF_example`、生物参数列表 `YTF` 以及旧版输入表 `example_data` 的区别。`whiting_example` 是 1983-2026 年北海牙鳕的调查指数和核对拟合结果用的表，见[真实调查数据的拟合结果，哪些可以用？](../articles/case-north-sea-whiting.html)。')
        render_page(out,'reference/index.html',lang,UI[lang]['functions'],reference_index,'NAMESPACE','reference')
        render_page(out,'news/index.html',lang,UI[lang]['news'],md((WEB/'content'/lang/'news.md').read_text(encoding='utf-8')),'website/content/'+lang+'/news.md','news')
        render_page(out,'404.html',lang,'Page not found' if lang=='en' else '页面未找到',md('[Return to the home page](index.html) or use the search in the navigation bar.' if lang=='en' else '[返回首页](index.html)，或使用导航栏中的搜索功能。'))
        # Browsers normally disallow fetch() between file URLs. A local
        # preview loads the same records as a classic script on first search.
        payload = json.dumps(SEARCH[lang], ensure_ascii=False, separators=(',', ':'))
        (out/lang_route(lang,'search.json')).write_text(payload, encoding='utf-8')
        (out/lang_route(lang,'search.js')).write_text('window.alsclSearchIndex=' + payload + ';\n', encoding='utf-8')
    (out/'.nojekyll').touch()
    urls=[BASE+p.relative_to(out).as_posix() for p in sorted(out.rglob('*.html')) if p.name!='404.html']
    (out/'sitemap.xml').write_text('<?xml version="1.0" encoding="UTF-8"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">'+''.join('<url><loc>'+u+'</loc></url>' for u in urls)+'</urlset>', encoding='utf-8')
    (out/'robots.txt').write_text('User-agent: *\nAllow: /\nSitemap: '+BASE+'sitemap.xml\n', encoding='utf-8')
    print(f'Built {len(list(out.rglob("*.html")))} pages, {len(FUNCTIONS)} functions per language → {out}')

if __name__=='__main__':
    # Print progress even when the console encoding cannot show a character.
    for stream in (sys.stdout,sys.stderr):
        if hasattr(stream,'reconfigure'):stream.reconfigure(errors='replace')
    parser=argparse.ArgumentParser(); parser.add_argument('--output',type=Path,default=ROOT/'_site')
    build(parser.parse_args().output.resolve())
