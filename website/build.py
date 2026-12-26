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
import urllib.parse

import markdown
from bs4 import BeautifulSoup, NavigableString, Tag
from pygments.formatters import HtmlFormatter
from vendor import prepare_katex
from home import contours, icon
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
               close='Close', functions='Function reference', setup='Example setup'),
    'zh': dict(reference='函数参考', guides='教程', articles='专题案例', start='开始使用', news='更新日志',
               search='搜索文档', contents='本页目录', source='查看源代码',
               usage='用法', arguments='参数', returns='返回值', details='使用说明', examples='示例',
               related='相关内容', argument='参数', default='默认值', description='说明',
               required='必填', home='首页', copy='复制', copied='已复制', previous='上一篇', next='下一篇',
               skip='跳转到正文', menu='菜单', noresults='没有找到结果，请尝试函数名或其他关键词。',
               close='关闭', functions='函数参考', setup='示例准备')}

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

def article_sections(lang, home=False):
    sections = []
    for group in ARTICLE_GROUPS:
        tag = 'h2'
        anchor = 'guide-' + group['id'] if home else group['id']
        items = ''
        for slug in group['articles']:
            article = ARTICLES_BY_SLUG[slug]
            href = ('articles/' if home else '') + slug + '.html'
            items += (f'<div class="guide-entry"><h3 id="basic-{slug}"><a href="{href}">'
                      f'{html.escape(article["title"][lang])}</a></h3>'
                      f'<p>{html.escape(article["description"][lang])}</p></div>')
        sections.append(f'<section class="article-group"><{tag} id="{anchor}">{html.escape(group["title"][lang])}</{tag}>'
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
        'type': 'image/webp', 'srcset': copies, 'sizes': '(min-width: 931px) 756px, 100vw'}))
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

def menu_lists(route, route_base, lang, kind):
    """Links to every page of one kind ('guide', 'case' or 'reference'), as (group title, group key, <li> items)."""
    def item(target, label):
        current = {'aria_current': 'page'} if target == route_base else {}
        return '<li>' + link(route, lang_route(lang, target), label, **current) + '</li>'
    if kind == 'guide':
        return [(group['title'][lang], group['id'],
                 ''.join(item(f'articles/{slug}.html', html.escape(ARTICLES_BY_SLUG[slug]['title'][lang]))
                         for slug in group['articles'])) for group in ARTICLE_GROUPS]
    if kind == 'case':
        return [(next(case['group_title'][lang] for case in CASES if case['group'] == key), key,
                 ''.join(item(f'articles/{case["slug"]}.html', html.escape(case['title'][lang]))
                         for case in CASES if case['group'] == key)) for key in case_groups()]
    return [(en if lang == 'en' else zh, key,
             ''.join(item(f'reference/{name}.html', f'<code>{name}()</code>') for name in names))
            for key, en, zh, names in GROUPS]

def site_nav(route, route_base, lang, kind):
    """The list of all guides and cases, or of all functions, beside a page on wide screens."""
    ui = UI[lang]
    if kind == 'reference':
        parts = ''
        for title, key, items in menu_lists(route, route_base, lang, 'reference'):
            is_open = ' open' if 'aria-current' in items else ''
            parts += f'<details{is_open}><summary>{html.escape(title)}</summary><ul>{items}</ul></details>'
        label = ui['functions']
        body = f'<p class="site-nav-title">{link(route, lang_route(lang, "reference/index.html"), label)}</p>{parts}'
    else:
        label = ui['guides'] + (' and ' if lang == 'en' else '与') + (ui['articles'].lower() if lang == 'en' else ui['articles'])
        body = ''
        for part, index in (('guide', 'index.html#contents'), ('case', 'articles/index.html')):
            body += f'<p class="site-nav-title">{link(route, lang_route(lang, index), ui["guides" if part == "guide" else "articles"])}</p>'
            body += ''.join(f'<p class="site-nav-group">{html.escape(title)}</p><ul>{items}</ul>'
                            for title, key, items in menu_lists(route, route_base, lang, part))
    return f'<nav class="site-nav" aria-label="{label}">{body}</nav>'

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
    for node in searchable.select('.data-table-scroll'): node.decompose()
    # Recorded results are not searchable text either.
    for pre in searchable.select('pre'): pre.replace_with(without_results(pre.get_text()))
    plain = ' '.join(searchable.get_text(' ', strip=True).split())
    section_label = {'reference':ui['reference'], 'case':ui['articles'],
                     'news':ui['news'], 'home':ui['home']}.get(kind, ui['guides'])
    if route_base != '404.html':
        SEARCH[lang].append({'title':title, 'url':route_base, 'type':section_label, 'text':plain})
    # Reserve the horizontal scroll box before first paint and without JS.
    for table in soup.select('table'):
        if table.find_parent(class_='data-table-scroll') is None:
            table.wrap(soup.new_tag('div', attrs={'class': 'table-scroll'}))
    for pre in soup.select('pre'):
        button = soup.new_tag('button', attrs={'type':'button','class':'copy','aria-label':('复制代码' if lang=='zh' else 'Copy code')})
        button.string = ui['copy']
        pre.insert_before(button)
    def dropdown(part, label, all_pages, all_label):
        lists = ''.join(f'<section><p class="dropdown-heading">{html.escape(title)}</p><ul>{items}</ul></section>'
                        for title, key, items in menu_lists(route, route_base, lang, part))
        active = ' is-active' if kind == {'guide': 'article'}.get(part, part) and route_base not in (
            '404.html', 'articles/getting-started.html') else ''
        return (f'<details class="articles-dropdown {part}s-dropdown{active}"><summary>{label}<span class="caret" aria-hidden="true"></span></summary>'
                f'<div class="articles-menu"><div class="menu-groups">{lists}</div><div class="all-articles">'
                f'{link(route, lang_route(lang, all_pages), all_label)}</div></div></details>')
    menus = (dropdown('guide', ui['guides'], 'index.html#contents', 'All guides' if lang=='en' else '全部教程')
             + dropdown('case', ui['articles'], 'articles/index.html', 'All case studies' if lang=='en' else '全部专题案例'))
    nav = link(route, lang_route(lang, 'articles/getting-started.html'), ui['start'],
               **({'aria_current': 'page'} if route_base == 'articles/getting-started.html' else {}))
    nav += menus
    nav += link(route, lang_route(lang, 'reference/index.html'), ui['reference'],
                **({'aria_current': 'page'} if route_base == 'reference/index.html' else
                   {'aria_current': 'true'} if kind == 'reference' else {}))
    nav += link(route, lang_route(lang, 'news/index.html'), ui['news'], **({'aria_current':'page'} if route_base=='news/index.html' else {}))
    other = 'zh' if lang=='en' else 'en'
    switch = link(route, lang_route(other, route_base), '简体中文' if lang=='en' else 'English', id='language-switch', hreflang='zh-Hans' if other=='zh' else 'en', lang='zh-Hans' if other=='zh' else 'en')
    sidebar = '<nav class="toc" aria-label="'+ui['contents']+'"><h2>'+ui['contents']+'</h2><ul>'+''.join(toc)+'</ul></nav>'
    mobile_toc = ''
    if kind != 'home' and toc:
        mobile_toc = (f'<details class="mobile-toc"><summary>{ui["contents"]}</summary>'
                      f'<nav aria-label="{ui["contents"]}"><ul>'
                      + ''.join(item for item in toc if item.startswith('<li class="level-h2">'))
                      + '</ul></nav></details>')
    if kind=='home':
        sidebar = f'''<section><h2>{'Resources' if lang=='en' else '资源'}</h2>
        <p><a href="{REPO}">{'GitHub repository' if lang=='en' else 'GitHub 代码库'}</a></p>
        <p><a href="{REPO}/issues">{'Report a bug' if lang=='en' else '问题反馈'}</a></p>
        <p>{link(route, lang_route(lang,'articles/data-preparation.html'), 'Data and Excel templates' if lang=='en' else '数据与 Excel 模板')}</p></section>
        <section><h2>{'License' if lang=='en' else '许可证'}</h2><a href="{REPO}/blob/main/LICENSE">GPL-3</a></section>
        <section><h2>{'Citation' if lang=='en' else '引用'}</h2><p>{link(route, lang_route(lang, 'articles/sources.html'), 'Methods and data sources' if lang=='en' else '方法与数据来源')}</p><p><a href="#citation">{'Zhang and Cadigan (2022)' if lang=='en' else 'Zhang 和 Cadigan (2022)'}</a></p><p><a href="#citation">Lin et al. ({package_year(lang)})</a></p><p><a href="#krill-paper">Dong et al. (2025)</a></p></section>
        <section><h2>{'Developers' if lang=='en' else '开发者'}</h2>
        <p><span class="author-name">Hongyu Lin {orcid_link(route, 'Hongyu Lin', '0000-0001-6226-179X')}</span><small>{'Author, maintainer' if lang=='en' else '作者、维护者'}</small></p>
        <p><span class="author-name">Fan Zhang {orcid_link(route, 'Fan Zhang', '0000-0003-0214-1790')}</span><small>{'Author' if lang=='en' else '作者'}</small></p>
        <p>Sisong Dong<small>{'Author, contributor' if lang=='en' else '作者、贡献者'}</small></p></section>
        <section class="dev-status"><h2>{'Dev status' if lang=='en' else '开发状态'}</h2>
        <p><a href="{REPO}/actions/workflows/R-CMD-check.yaml?query=branch%3Amain"><img src="{REPO}/actions/workflows/R-CMD-check.yaml/badge.svg?branch=main" alt="{'R package check status' if lang=='en' else 'R 包检查状态'}" height="20"></a></p>
        <p><a href="{REPO}/actions/workflows/documentation.yaml?query=branch%3Amain"><img src="{REPO}/actions/workflows/documentation.yaml/badge.svg?branch=main" alt="{'Documentation build and deployment status' if lang=='en' else '文档构建与部署状态'}" height="20"></a></p></section>'''
    source_link = f'<a class="source-link" href="{REPO}/blob/main/{source}">{ui["source"]} ↗</a>' if source else ''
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
    logo = f'<img class="package-logo" src="{logo_file}" alt="ALSCL" width="44" height="44">'
    page_heading = f'<div class="page-header"><h1>{html.escape(title)}</h1>{source_link}</div>'
    features = []
    hero = ''
    if kind == 'home':
        features.extend(['home', 'fit-example'])
        page_heading = ''
        intro = soup.select_one('.home-intro').extract()
        intro.h1['id'] = 'home-title'
        for a, glyph in zip(intro.select('.home-actions a'), ['arrow', 'table']):
            sign = BeautifulSoup(icon(glyph), 'html.parser').svg
            if glyph == 'table':
                a.insert(0, sign)
            else:
                a.append(sign)
        title_tag = 'R 软件包文档' if lang == 'zh' else 'R package documentation'
        hero = (f'<header class="hero" aria-labelledby="home-title">{contours()}<div class="hero-inner">'
                f'<div class="hero-kicker">{icon("waves", 22)} {title_tag}</div>{intro}</div></header>')
        for group in ARTICLE_GROUPS:
            a = soup.select_one('#contents + ul a[href="#guide-' + group['id'] + '"]')
            a.insert(0, BeautifulSoup(icon(group['id'], 20), 'html.parser').svg)
        resources = BeautifulSoup(sidebar, 'html.parser')
        first = resources.section
        for caption, href in [('检验拟合结果' if lang == 'zh' else 'Check a fitted model', 'articles/case-model-validation.html'),
                              ('本页源码' if lang == 'zh' else 'Page source', REPO+'/blob/main/'+source)]:
            row = resources.new_tag('p')
            anchor = resources.new_tag('a', href=href)
            anchor.string = caption
            row.append(anchor)
            first.append(row)
        for a, glyph in zip(first.select('p a'), ['code', 'bug', 'table', 'diagnostics', 'book']):
            a.insert(0, BeautifulSoup(icon(glyph), 'html.parser').svg)
        sidebar = str(resources)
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
    breadcrumb = '' if kind=='home' else f'<div class="breadcrumb">{link(route,lang_route(lang,"index.html"),ui["home"])} <span>/</span> {section_label}</div>'
    pages = '' if kind == 'home' or route_base == '404.html' else site_nav(route, route_base, lang, kind)
    page_title = title
    if kind == 'home':
        page_title = '基于体长数据的渔业资源评估' if lang == 'zh' else 'Stock assessment from length data'
    document = f'''<!doctype html>
<html lang="{'en' if lang=='en' else 'zh-Hans'}"><head><meta charset="utf-8">{base_tag}
<meta name="viewport" content="width=device-width, initial-scale=1"><title>{html.escape(page_title)} • ALSCL</title>
<meta name="description" content="{html.escape(description, quote=True)}"><meta name="theme-color" content="#ffffff">
<link rel="canonical" href="{canonical}"><link rel="alternate" hreflang="en" href="{BASE+route_base}">
<link rel="alternate" hreflang="zh-Hans" href="{BASE+'zh/'+route_base}"><link rel="alternate" hreflang="x-default" href="{BASE+route_base}">
<link rel="icon" href="{logo_file}">
<link rel="stylesheet" href="{rel(route,'assets/site.css')}?v={ASSET_VERSION['site.css']}"><link rel="stylesheet" href="{rel(route,'assets/syntax.css')}?v={ASSET_VERSION['syntax.css']}">
<link rel="stylesheet" href="{rel(route,'assets/katex/katex.min.css')}">{styles}
<noscript><style>
#search-open,.menu-toggle,.copy{{display:none!important}}
@media(max-width:930px){{.navbar{{position:static}}.nav-inner{{flex-wrap:wrap;gap:4px;padding-block:8px}}
.navigation{{display:flex;order:5;flex-wrap:wrap;position:static;gap:2px 16px;border:none;box-shadow:none;padding:0}}
.navigation a,.navigation summary{{font-size:14px;padding:6px 0}}.articles-dropdown[open]{{flex-basis:100%}}}}
</style></noscript>
<script defer src="{rel(route,'assets/katex/katex.min.js')}"></script>
<script defer src="{rel(route,'assets/site.js')}?v={ASSET_VERSION['site.js']}"></script>{scripts}</head>
<body data-page="{kind}" data-language="{lang}" data-root="{rel(route,lang_route(lang,'index.html')).removesuffix('index.html')}" data-search="{rel(route,lang_route(lang,'search.json'))}">
<a class="skip-link" href="#main">{ui['skip']}</a>
<header class="navbar"><nav class="nav-inner" aria-label="{'Site navigation' if lang=='en' else '网站导航'}">
<div class="brand"><a href="{rel(route, lang_route(lang, 'index.html'))}" aria-label="ALSCL · {ui['home']}">{logo}ALSCL</a><span>{VERSION}</span></div>
<button class="menu-toggle" aria-expanded="false" aria-controls="navigation" aria-label="{ui['menu']}"><span>{ui['menu']}</span> <svg aria-hidden="true" viewBox="0 0 20 20" width="20" height="20"><path d="M2 4h16M2 10h16M2 16h16" stroke="currentColor" stroke-width="1.7"/></svg></button>
<div id="navigation" class="navigation">{nav}</div>
<div class="nav-tools"><button id="search-open" aria-keyshortcuts="/ Control+k Meta+k" aria-label="{ui['search']}"><svg aria-hidden="true" viewBox="0 0 20 20" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.8"><circle cx="8.5" cy="8.5" r="6"/><path d="m13 13 5 5"/></svg> {'Search' if lang=='en' else '搜索'} <kbd>/</kbd></button><span class="language">{icon('language', 17)}{switch}</span><a class="github" href="{REPO}" aria-label="GitHub"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 .8a11.2 11.2 0 0 0-3.54 21.83c.56.1.77-.24.77-.54v-2.1c-3.12.68-3.78-1.33-3.78-1.33-.51-1.29-1.24-1.64-1.24-1.64-1.02-.7.08-.69.08-.69 1.13.08 1.72 1.16 1.72 1.16 1 1.72 2.63 1.22 3.27.93.1-.72.39-1.22.71-1.5-2.49-.28-5.11-1.25-5.11-5.54 0-1.23.44-2.23 1.16-3.02-.12-.28-.5-1.43.11-2.98 0 0 .95-.3 3.08 1.15a10.72 10.72 0 0 1 5.6 0c2.14-1.45 3.08-1.15 3.08-1.15.61 1.55.23 2.7.12 2.98.72.79 1.15 1.79 1.15 3.02 0 4.3-2.62 5.25-5.12 5.53.4.35.76 1.03.76 2.08v3.1c0 .3.2.65.77.54A11.2 11.2 0 0 0 12 .8Z"/></svg></a></div></nav></header>
{hero}<div class="layout">{pages}<main id="main">{breadcrumb}{page_heading}
{mobile_toc}{soup}</main><aside>{sidebar}</aside></div>
<footer><span>{'Developed by' if lang=='en' else '开发者'} <span class="author-name">Hongyu Lin {orcid_link(route, "Hongyu Lin", "0000-0001-6226-179X")}</span>, <span class="author-name">Fan Zhang {orcid_link(route, "Fan Zhang", "0000-0003-0214-1790")}</span>, Sisong Dong.</span><span>ALSCL {VERSION} · <a href="{REPO}">{'Source & documentation' if lang=='en' else '源代码与文档'}</a></span></footer>
<div id="copy-status" class="sr-only" role="status"></div>
<dialog id="search-dialog" aria-labelledby="search-title"><div class="search-head"><h2 id="search-title">{ui['search']}</h2><button id="search-close" aria-label="{ui['close']}">×</button></div>
<label class="sr-only" for="search-input">{ui['search']}</label><input id="search-input" type="search" autocomplete="off" placeholder="{'Function, argument or topic…' if lang=='en' else '函数、参数或主题…'}">
<p id="search-status" aria-live="polite"></p><div id="search-results"></div></dialog>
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
    (out/'assets/syntax.css').write_text(HtmlFormatter(style='friendly').get_style_defs('.highlight'), encoding='utf-8')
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
        home_body = with_results(home, 'index', lang, md).replace('<!-- ARTICLE_GUIDE -->', article_sections(lang, home=True))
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
            case_index += f'<h2 id="{group}">{html.escape(cases[0]["group_title"][lang])}</h2>'
            for case in cases:
                case_index += f'<h3><a href="{case["slug"]}.html">{html.escape(case["title"][lang])}</a></h3><p>{html.escape(case["description"][lang])}</p>'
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
