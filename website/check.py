#!/usr/bin/env python3
"""Check generated links, bilingual coverage, argument coverage and R syntax."""
from decimal import Decimal
from pathlib import Path
from urllib.parse import urlsplit, unquote, parse_qs
import hashlib
import json
import csv
import re
import subprocess
import sys
import tempfile
from bs4 import BeautifulSoup
from terms import former_terms

ROOT=Path(__file__).resolve().parents[1]
SITE=ROOT/'_site'
# Report problems even when the console encoding cannot show a character.
for stream in (sys.stdout,sys.stderr):
    if hasattr(stream,'reconfigure'):stream.reconfigure(errors='replace')
errors=[]
for command in [
    [sys.executable, str(ROOT/'scripts/test_manual_builder.py')],
    [sys.executable, str(ROOT/'scripts/test_figure_cache.py')],
    [sys.executable, str(ROOT/'scripts/build_manual.py'), '--check'],
    [sys.executable, str(ROOT/'scripts/build_wiki.py'), '--check'],
    [sys.executable, str(ROOT/'scripts/build_readme_images.py'), '--check'],
    ['Rscript', str(ROOT/'scripts/test_tutorial_workflows.R')],
]:
    result=subprocess.run(command, cwd=ROOT, capture_output=True, text=True, encoding='utf-8', errors='replace')
    if result.returncode:
        errors.append('Documentation workflow check failed: '+command[1]+'\n'+result.stdout+result.stderr)
    else:
        output = (result.stdout + result.stderr).strip()
        if output:
            print(output)
version=re.search(r'^Version: (.+)$',(ROOT/'DESCRIPTION').read_text(encoding='utf-8'),re.M)[1].strip()
# main carries the latest release; a development version (fourth component
# 9000 or more, for example 2.5.4.9000) is also accepted, and then 'Latest
# release' and the first numbered NEWS entry name the release.
components=re.split(r'[.-]',version)
development=len(components)>3 and components[3].isdigit() and int(components[3])>=9000
release='.'.join(components[:3]) if development else version
minimum_r=re.search(r'R \(>= ([0-9.]+)\)',(ROOT/'DESCRIPTION').read_text(encoding='utf-8'))[1]
minimum_r=minimum_r[:-2] if minimum_r.endswith('.0') else minimum_r
for language,readme in [('en','README.md'),('zh','README.zh-CN.md')]:
    for name in [readme,f'website/content/{language}/articles/getting-started.md']:
        requirement=re.search(r'R ([0-9]+\.[0-9]+(?:\.[0-9]+)?)', (ROOT/name).read_text(encoding='utf-8'))
        if not requirement or requirement[1]!=minimum_r:
            errors.append(f'{name}: minimum R version must match DESCRIPTION ({minimum_r})')
pages={p:BeautifulSoup(p.read_text(encoding='utf-8'),'html.parser') for p in SITE.rglob('*.html')}
functions=json.loads((ROOT/'website/.build/api/functions.json').read_text(encoding='utf-8'))
# The inventory covers every figure under docs/figures, the folder the website copies.
with (ROOT/'docs/results/manual-figure-inventory.csv').open(encoding='utf-8',newline='') as handle:
    inventory=list(csv.DictReader(handle))
actual={p.relative_to(ROOT).as_posix() for p in (ROOT/'docs/figures').rglob('*')
        if p.suffix.lower() in ('.png','.svg')}
if actual != {row['path'] for row in inventory}:
    errors.append('Manual figure inventory does not cover all image assets')
for row in inventory:
    asset=ROOT/row['path']
    if not asset.exists() or hashlib.sha256(asset.read_bytes()).hexdigest()!=row['sha256']:
        errors.append('Manual figure inventory is stale: '+row['path'])
# Text must stay readable in both color sets of site.css.
def luminance(color):
    parts=[v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in color]
    return .2126*parts[0]+.7152*parts[1]+.0722*parts[2]
def contrast(text,*grounds):
    """Contrast of a text color on a ground, below any translucent layers on it."""
    base=(1,1,1)
    for value in grounds:
        value=value[1:]
        if len(value)==3:value=''.join(c*2 for c in value)
        *color,alpha=[int(value[i:i+2],16)/255 for i in range(0,len(value),2)]+[1]*(len(value)==6)
        base=[c*alpha+b*(1-alpha) for c,b in zip(color,base)]
    text=''.join(c*2 for c in text[1:]) if len(text)==4 else text[1:]
    low,high=sorted([luminance(base),luminance([int(text[i:i+2],16)/255 for i in (0,2,4)])])
    return (high+.05)/(low+.05)
sheet=(ROOT/'website/assets/site.css').read_text(encoding='utf-8')
read=lambda start:dict(re.findall(r'--([a-z-]+):(#[0-9a-fA-F]+)',sheet[sheet.index(start):].split('}')[0]))
day=read(':root {')
for mode,colors in (('day',day),('night',{**day,**read(':root[data-theme=dark] {')})):
    for text,grounds in {'ink':'page card side inset control row pressed mark side+hover side+selected card+hover card+selected',
                         'body':'page card side inset stripe row page+hover page+selected',
                         'muted':'page card side inset row page+hover page+selected','link':'page card inset page+hover',
                         'function':'card','string':'card','value':'card','on-solid':'solid solid-hover'}.items():
        for ground in grounds.split():
            ratio=contrast(colors[text],*(colors[layer] for layer in ground.split('+')))
            if ratio<4.5:errors.append(f'site.css: {text} on {ground} has a contrast of {ratio:.1f} in {mode} mode; use at least 4.5')
blocks=[]
for path,soup in pages.items():
    name=path.relative_to(SITE).as_posix()
    for paragraph in soup.select('main p'):
        prose=''.join(str(part) for part in paragraph.find_all(string=True)
                      if part.find_parent(['code','pre']) is None)
        if r'\n\n' in prose:
            errors.append(f'{name}: escaped paragraph break is visible in prose')
    # Former terms without a published source; the changelog keeps old wording.
    if not name.endswith(('news/index.html','articles/glossary.html')) and soup.main:
        language='zh' if name.startswith('zh/') else 'en'
        prose=' '.join(' '.join(str(part) for part in soup.main.find_all(string=True)
                       if part.find_parent(['code','pre','script','style']) is None).split())
        prose+=' '+' '.join(image.get('alt','') for image in soup.main.select('img'))
        for term,use in dict.fromkeys(former_terms(prose,language)):
            errors.append(f'{name}: former term "{term}"; use: {use} (website/terms.py)')
    if path.name == '404.html':
        # Pages can serve this document at any missing URL, including nested paths.
        base = soup.select_one('base[href]')
        canonical = soup.select_one('link[rel="canonical"]')
        if not base or not canonical or base['href'] != urlsplit(canonical['href']).path:
            errors.append(f'{name}: missing base path for nested 404 responses')
    if name in ('index.html','zh/index.html'):
        current=soup.select_one('.current-version')
        if current is None or current.get_text(strip=True)!=version:
            errors.append(f'{name}: installation version must match DESCRIPTION ({version})')
        if '{{VERSION}}' in soup.get_text():errors.append(f'{name}: unresolved version placeholder')
    if not soup.find('h1') or len(soup.find_all('h1'))!=1:errors.append(f'{name}: expected one h1')
    ids=[n['id'] for n in soup.select('[id]')]
    if len(ids)!=len(set(ids)):errors.append(f'{name}: duplicate anchor IDs')
    for node in soup.select('a[href], img[src], script[src], link[href]'):
        value=node.get('href',node.get('src','')); u=urlsplit(value)
        if u.scheme or u.netloc:continue
        target=(path.parent/unquote(u.path)).resolve() if u.path else path
        if target.is_dir():target=target/'index.html'
        if not target.exists():errors.append(f'{name}: missing {value}')
        elif u.fragment and target.suffix=='.html' and target in pages:
            if not pages[target].find(id=unquote(u.fragment)):errors.append(f'{name}: missing anchor {value}')
        if node.name == 'img' and target.suffix == '.png' and '/assets/manual/figures/' in target.as_posix():
            if not all(node.get(attr, '').isdigit() and int(node[attr]) > 0 for attr in ('width', 'height')):
                errors.append(f'{name}: missing plot dimensions for {value}')
        if node.name=='img' and not node.get('alt'):errors.append(f'{name}: image without alt')
        if target.is_file() and (target.name in ('logo.png', 'site.css', 'syntax.css', 'site.js', 'home.css',
                                                       'fit-example.css', 'fit-example.js', 'reference.css', 'reference.js')
                                 or (node.name=='img' and '/assets/manual/figures/' in target.as_posix())):
            digest=hashlib.sha256(target.read_bytes()).hexdigest()[:12]
            if parse_qs(u.query).get('v') != [digest]:
                errors.append(f'{name}: stale or missing asset content version: {value}')
    # Each figure shows smaller copies and links to the original file, or to the page that explains it.
    for image in soup.select('main img[src*="/assets/manual/figures/"], main img[src^="assets/manual/figures/"]'):
        if not image.find_parent('a'):errors.append(f'{name}: no link to the original of {image["src"]}')
        source=image.find_previous_sibling('source')
        copies=[copy.split() for copy in source['srcset'].split(', ')] if source and image.parent.name=='picture' else []
        if len(copies)<2:errors.append(f'{name}: no smaller copies of {image["src"]}')
        for value,_ in copies:
            u=urlsplit(value);copy=(path.parent/unquote(u.path)).resolve()
            if not copy.is_file():errors.append(f'{name}: missing {value}')
            elif parse_qs(u.query).get('v')!=[hashlib.sha256(copy.read_bytes()).hexdigest()[:12]]:
                errors.append(f'{name}: stale or missing asset content version: {value}')
    # A printed result is one box. Neighboring boxes would leave a gap after each line.
    for box in soup.select('.r-output'):
        after=box.next_sibling
        if after is not None and getattr(after,'name',None)!='span' and not str(after).strip('\n'):after=after.next_sibling
        if getattr(after,'name',None)=='span' and 'r-output' in after.get('class',[]):
            errors.append(f'{name}: a printed result is split into several boxes at {box.get_text()[:60]!r}');break
    # The menu marks the entry of the page. The colors are set before the style sheets load.
    marked=soup.select('.site-nav a[aria-current="page"]')
    if len(marked)!=(path.name!='404.html'):errors.append(f'{name}: {len(marked)} menu entries are marked as this page')
    head=str(soup.head)
    if not -1<head.find('alscl-theme')<head.find('rel="stylesheet"'):
        errors.append(f'{name}: night mode must be set before the style sheets')
    if not soup.select_one('#copy-status[role="status"]'):
        errors.append(f'{name}: missing announcement for copy actions')
    for table in soup.select('main table'):
        if not table.find_parent(class_=['table-scroll', 'data-table-scroll']):
            errors.append(f'{name}: table has no narrow-screen scroll container')
    for pre in soup.select('main .highlight pre'):
        button=pre.find_previous_sibling()
        if not button or button.name!='button' or 'copy' not in button.get('class',[]) or not button.get('aria-label'):
            errors.append(f'{name}: code block without an accessible copy button')
        # Usage blocks restate the signature; they are not calls to check.
        heading=pre.find_previous(['h2','h3'])
        if heading is None or heading.get('id')!='usage': blocks.append((name,pre.get_text()))
    switch=soup.select_one('#language-switch')
    if not switch:errors.append(f'{name}: missing language switch')
    else:
        counterpart=(path.parent/urlsplit(switch['href']).path).resolve()
        if counterpart not in pages:errors.append(f'{name}: missing translated counterpart')
        elif {h['id'] for h in soup.select('main h2[id], main h3[id]')} != {h['id'] for h in pages[counterpart].select('main h2[id], main h3[id]')}:
            errors.append(f'{name}: section anchors do not match the translated page')
    if not name.startswith('zh/'):
        main=soup.select_one('main')
        if re.search('[\u3400-\u9fff]',main.get_text()):errors.append(f'{name}: untranslated Chinese in English content')
        if re.search('[\u3000-\u303f\uff00-\uffef]',main.get_text()):errors.append(f'{name}: full-width punctuation in English content')
        if re.search('[\u2013\u2014]',main.get_text()):errors.append(f'{name}: en or em dash in English content; use a hyphen for ranges and compounds')
# Links in code blocks: each one stands on the name of a called function, outside
# comments, strings and recorded results, and opens the help page of that function
# in the language of the page. Both languages link the same names in each block.
linked={}
for path,soup in pages.items():
    name=path.relative_to(SITE).as_posix()
    help_pages=SITE/('zh/reference' if name.startswith('zh/') else 'reference')
    linked[name]=[[a.get_text() for a in pre.select('a')] for pre in soup.select('.highlight pre')]
    for a in soup.select('.highlight pre a'):
        function=a.get_text()
        if (path.parent/a['href']).resolve()!=help_pages/(function+'.html'):
            errors.append(f'{name}: the link on {function} in a code block opens {a["href"]}')
        # The name, white space in up to three pieces (a line break splits it) and the bracket.
        call=''.join(a.find_all_next(string=True,limit=5))
        if a.find_parent(class_=['c1','s','r-output']) or not re.match(r'[\w.]+\s*\(',call):
            errors.append(f'{name}: the link on {function} in a code block is not on the name of a called function')
for name,names in linked.items():
    if not name.startswith('zh/') and linked.get('zh/'+name)!=names:
        errors.append(f'{name}: the code blocks of the two languages link different functions')
for page in ('index.html','articles/speed.html','articles/first-model.html'):
    for name in (page,'zh/'+page):
        if not any(linked.get(name,[])):errors.append(f'{name}: no code block links a function to its help page')
n_linked=sum(len(block) for names in linked.values() for block in names)
# A guide in the home index must open the article directly. Keep the
# short call visible before the optional full signature in both languages.
guide_slugs = {row['slug'] for row in json.loads((ROOT/'website/articles.json').read_text(encoding='utf-8'))}
english_citations = set()
for prefix in ('', 'zh/'):
    home = pages.get(SITE/(prefix+'index.html'))
    if home is None:
        errors.append(f'{prefix}index.html: missing home page')
        continue
    # Interactive examples must still have a complete, copyable no-JS comparison.
    views = {e['value'] for e in home.select('.fit-choice input[name="fit-model"]')}
    if views != {'acl', 'alscl', 'both'}:
        errors.append(prefix+'index.html: missing home model choices')
    for view in ('acl', 'alscl', 'both'):
        scripts = home.select(f'.highlight[data-fit-view="{view}"] pre')
        if len(scripts) != 2:
            errors.append(prefix+'index.html: missing fit or diagnostics for '+view)
            continue
        setup, diagnostics = (block.get_text() for block in scripts)
        if 'library(ALSCL)' not in setup or 'data("YTF_example")' not in setup:
            errors.append(prefix+'index.html: missing setup for '+view)
        for model in ('acl', 'alscl'):
            if (f'run_{model}(' in setup) != (view in ('both', model)):
                errors.append(prefix+'index.html: unexpected model in '+view)
        if ('compare_models(' in diagnostics) != (view == 'both'):
            errors.append(prefix+'index.html: comparison requires both fits')
    links = {a['href'] for a in home.select('#contents + ul a[href]')}
    for slug in guide_slugs:
        if f'articles/{slug}.html' not in links:
            errors.append(f'{prefix}index.html: missing direct contents link for {slug}')
    for fit in ('run_acl', 'run_alscl'):
        name = f'{prefix}reference/{fit}.html'
        page = pages.get(SITE/name)
        intro = page.select_one('main > .highlight pre') if page else None
        if not intro or f'fit <- {fit}(x)' not in intro.get_text() or intro.find_previous('h2'):
            errors.append(f'{name}: missing introductory call with a data bundle')
        if not page or not page.select_one('#usage + details.full-call pre'):
            errors.append(f'{name}: missing full usage')
    sources = pages.get(SITE/(prefix+'articles/sources.html'))
    if sources is None:
        errors.append(f'{prefix}articles/sources.html: missing source guide')
    else:
        citations = {a['href'] for a in sources.select('main a[href^="https://doi.org/"]')}
        if prefix and citations != english_citations:
            errors.append('The two methods and data source guides cite different DOIs')
        if not prefix:
            english_citations = citations
# Data tables: each data-table line of an article names an existing CSV file, and
# the built page shows one table per line with the file's rows, columns and labels.
# Each value must be written in decimals with the stated number of decimals and lie
# within half a unit of the last decimal of the value in the file.
sys.path.insert(0,str(ROOT/'scripts'))
from build_manual import DATA_TABLE,data_table_lines
from example_output import FIGURES,PLAN,load,pages as example_pages,without_results
n_tables=0
for language in ['en','zh']:
    for source in sorted((ROOT/'website/content'/language/'articles').glob('*.md')):
        name=source.relative_to(ROOT).as_posix()
        lines=data_table_lines(source.read_text(encoding='utf-8'))
        page=SITE/(('zh/' if language=='zh' else '')+'articles/'+source.stem+'.html')
        figures=pages[page].select('main figure.data-table') if page in pages else []
        if len(figures)!=len(lines):
            errors.append(f'{name}: {len(lines)} data-table line(s), but {len(figures)} data table(s) on the built page');continue
        for line,figure in zip(lines,figures):
            match=DATA_TABLE.fullmatch(line.strip())
            if not match:errors.append(f'{name}: malformed data-table line: {line.strip()}');continue
            path,digits=match[1],int(match[2])
            if not (ROOT/path).is_file():errors.append(f'{name}: the data table names a missing file {path}');continue
            with (ROOT/path).open(encoding='utf-8',newline='') as handle:records=list(csv.reader(handle))
            shown=[[cell.get_text() for cell in row.find_all(['th','td'])] for row in figure.select('table tr')]
            n_tables+=1
            if figure.get('data-source')!=path or [len(row) for row in shown]!=[len(row) for row in records]:
                errors.append(f'{name}: the table for {path} has {len(shown)} rows and {max(map(len,shown),default=0)} columns '
                              f'with the header; the file has {len(records)} and {len(records[0]) if records else 0}');continue
            if shown[0]!=records[0] or [row[0] for row in shown]!=[row[0] for row in records]:
                errors.append(f'{name}: the header row or the first column of the table differs from {path}');continue
            number=re.compile(r'-?\d+'+(rf'\.\d{{{digits}}}' if digits else ''))
            half=Decimal(5).scaleb(-digits-1)
            for row_shown,row_file in zip(shown[1:],records[1:]):
                bad=[(s,f) for s,f in zip(row_shown[1:],row_file[1:])
                     if (s!=f.strip() if f.strip() in ('','NA') else not number.fullmatch(s) or abs(Decimal(s)-Decimal(f))>half)]
                if bad:
                    errors.append(f'{name}: {path}, row {row_file[0]}: {bad[0][0]!r} shown for {bad[0][1]!r} ({digits} decimals expected)');break
# A data-table line left in a Markdown manual, the book, the Wiki or a README would be an invisible comment.
for path in sorted((ROOT/'docs').rglob('*.md'))+[ROOT/'README.md',ROOT/'README.zh-CN.md']:
    if data_table_lines(path.read_text(encoding='utf-8')):
        errors.append(f'{path.relative_to(ROOT).as_posix()}: unrendered data-table line; data tables belong in the article pairs under website/content')
# Recorded results: every R block was run with the code now on the page, or
# plan.json says why not, and every recorded plot is used.
recorded_figures=set(); n_results=0
listed=example_pages()
for name in set(PLAN['pages'])-set(listed):errors.append(f'website/outputs/plan.json: no such page {name}')
for name,page_blocks in listed.items():
    record=load(name); rerun=f'run Rscript scripts/record_manual_outputs.R {name}'
    if record is None:errors.append(f'website/outputs/{name}.json is missing; {rerun}');continue
    if [(b['id'],b['lines']) for b in page_blocks]!=[(b['id'],b['lines']) for b in record['blocks']]:
        errors.append(f'website/outputs/{name}.json: the code of the page changed; {rerun}');continue
    for now,then in zip(page_blocks,record['blocks']):
        n_results+=len(then['results'])
        if now['skip']!=then.get('skip'):errors.append(f'website/outputs/{name}.json: block {now["id"]} is skipped for another reason; {rerun}')
        # A block with plots=[] shows its plot as a figure of the page.
        if not now['skip'] and not then['results'] and now['plots']!=[] and now['id']!='setup' and now['id'] not in PLAN['pages'].get(name,{}).get('silent',{}):
            errors.append(f'{name}: block {now["id"]} shows no result; print one, or give the reason under "silent" in website/outputs/plan.json')
        recorded_figures|={r['figure'] for r in then['results'] if 'figure' in r}
present={p.name for p in (ROOT/FIGURES).glob('*.png')}
for figure in sorted(recorded_figures^present):errors.append(f'{FIGURES}/{figure}: '+('missing' if figure in recorded_figures else 'not used by any page'))
reference_examples = {}
for language in ['','zh/']:
    for f in functions:
        path=SITE/(language+'reference/'+f['name']+'.html')
        soup=pages.get(path)
        if not soup:errors.append(f'Missing function {path}');continue
        documented={x.get_text(strip=True) for x in soup.select('table.arguments tbody th')}
        if documented!=set(f['defaults'] or {}):errors.append(f'{path}: argument coverage mismatch')
        for section in ['usage','arguments','value','details','examples','see-also']:
            if not soup.find(id=section):errors.append(f'{path}: missing {section}')
        setup=soup.select_one('details.example-setup')
        example=setup.find_next_sibling('div', class_='highlight') if setup else None
        if not setup or not setup.pre or not example or not example.pre:
            errors.append(f'{path}: missing example setup or example')
        else:
            reference_examples[path.relative_to(SITE).as_posix()] = {
                'setup': setup.pre.get_text(), 'example': example.pre.get_text()}
    payload = (SITE/language/'search.json').read_text(encoding='utf-8')
    search = json.loads(payload)
    if (SITE/language/'search.js').read_text(encoding='utf-8') != 'window.alsclSearchIndex=' + payload + ';\n':
        errors.append(f'{language}search.js: local preview has a different search index')
    expected = {page.relative_to(SITE/language).as_posix() for page in pages
                if page.name != '404.html' and (page.relative_to(SITE).parts[0] == 'zh') == bool(language)}
    if sorted(entry['url'] for entry in search) != sorted(expected):
        errors.append(f'{language}search.json: expected exactly one entry per page')
    for entry in search:
        if entry['url']=='404.html':errors.append(f'{language}search.json: error page in search results')
        page=pages.get(SITE/language/entry['url'])
        if page is None:
            errors.append('Invalid search entry '+entry['url'])
            continue
        # Highlighting must not insert spaces into calls, names or the $ operator.
        for code in page.select('main pre code'):
            if ' '.join(without_results(code.get_text()).split()) not in entry['text']:
                errors.append(f"{language}{entry['url']}: search index does not preserve the displayed code")
                break

# The reference index, the counts quoted in the manuals and the version strings.
reference=(ROOT/'docs/FUNCTION_REFERENCE.md').read_text(encoding='utf-8')
gallery=(ROOT/'docs/PLOT_GALLERY.md').read_text(encoding='utf-8')
deprecated=dict(re.findall(r'(\w+) *= *"(\w+)"',re.search(r'\.acl_deprecated_functions *<- *c\((.*?)\)',(ROOT/'R/deprecations.R').read_text(encoding='utf-8'),re.S)[1]))
# The Markdown manuals get the same code checks as the site, so that hand-written
# reference text cannot keep a former function or argument name. The book and
# the Wiki are generated from these files.
manual_sources=[p for p in sorted((ROOT/'docs').glob('*.md')) if p.name!='BOOK.md']+[ROOT/'README.md',ROOT/'README.zh-CN.md']
inline=[]
for md in manual_sources:
    name=md.relative_to(ROOT).as_posix(); text=md.read_text(encoding='utf-8')
    for code in re.findall(r'^```r[ \t]*\n(.*?)^```',text,re.S|re.M):
        # A usage block restates the signature as "name (arguments)"; it is not a call.
        if not re.match(r'[\w.]+ \(',code):blocks.append((name,code))
    # A deprecated function may be named in its own reference section and index line only.
    elsewhere=text
    for former,current in deprecated.items():
        elsewhere=re.sub(rf'<a id="{former}"></a>.*?(?=<a id="|\Z)','',elsewhere,flags=re.S)
        elsewhere=re.sub(rf'^- \[{former}\]\(#{former}\).*$','',elsewhere,flags=re.M)
        if re.search(rf'\b{former}\b',elsewhere):
            errors.append(f'{name}: deprecated function {former} is named outside its own reference section; use {current}')
    # Calls quoted in running text; those that are not complete R are skipped by the checker.
    prose=re.sub(r'^```.*?^```','',elsewhere,flags=re.S|re.M)
    inline+=[(name,span) for span in re.findall(r'`([A-Za-z.][\w.]*\([^`\n]*\))`',prose)]
for f in functions:
    if f'- [{f["name"]}](#{f["name"]})' not in reference:errors.append(f'docs/FUNCTION_REFERENCE.md: index lacks {f["name"]}')
n_functions=len(functions)
n_plots=len([f for f in functions if f['name'].startswith('plot_') and f['name'] not in deprecated])
n_figures=len(re.findall(r'^## \d+\. ',gallery,re.M))
n_cases=len(json.loads((ROOT/'website/cases.json').read_text(encoding='utf-8')))
n_chapters=len(list((ROOT/'docs/wiki').glob('[0-9][0-9]-*.md')))
number_en=dict(enumerate('zero one two three four five six seven eight nine ten eleven twelve'.split()))
number_zh=dict(enumerate('零一二三四五六七八九十'))|{11:'十一',12:'十二'}
quoted=[('docs/FUNCTION_REFERENCE.md',reference,[f'对应 ALSCL {version}，覆盖 **{n_functions} 个公开函数**',f'All **{n_functions} exported functions** of ALSCL {version}']),
        ('README.md',(ROOT/'README.md').read_text(encoding='utf-8'),[f'Package version {version}',f'all {n_functions} functions',f'{n_figures} figures with their code',f'{n_plots} plotting functions',f'{number_en[n_cases]} worked cases',f'{n_chapters} chapters']),
        ('README.zh-CN.md',(ROOT/'README.zh-CN.md').read_text(encoding='utf-8'),[f'软件包版本 {version}',f'{n_functions} 个函数的参考',f'{n_figures} 张示例图',f'{n_plots} 个绘图函数',f'{number_zh[n_cases]}个应用案例',f'{n_chapters} 章']),
        ('docs/PLOT_GALLERY.md',gallery,[f'**{n_figures} 张图，覆盖 {n_plots} 个公开绘图函数及主要类型。{n_figures} figures covering all {n_plots} public plotting functions and major variants.**']),
        ('website/content/en/index.md',(ROOT/'website/content/en/index.md').read_text(encoding='utf-8'),[f'ALSCL {version}']),
        ('website/content/zh/index.md',(ROOT/'website/content/zh/index.md').read_text(encoding='utf-8'),[f'ALSCL {version}'])]
for name,text,needles in quoted:
    for needle in needles:
        if needle not in text:errors.append(f'{name}: expected {needle.strip()!r}')
# A release updates the package citation ("R package version X.Y.Z", in the
# reference and in the BibTeX entry) and the install line of a specific
# release ("ALSCL@vX.Y.Z" or ref = "vX.Y.Z"), if there is one, in both
# READMEs. They name the release tag, even when
# DESCRIPTION has a development version. The whole tag is read, with a suffix
# such as "-rc1"; it ends in an ASCII letter or digit, so that a full stop,
# comma, backtick, bracket or Chinese text after it is not taken.
described=version if version==release else f'{version}, a development version of {release}'
for name in ('README.md','README.zh-CN.md'):
    text=(ROOT/name).read_text(encoding='utf-8')
    cited=re.findall(r'R package version (\d+(?:\.\d+)+)',text)
    if not cited:errors.append(f'{name}: expected the package citation with "R package version {release}"')
    for found in sorted(set(cited)-{release}):
        errors.append(f'{name}: the package citation gives "R package version {found}"; DESCRIPTION has {described}')
    tags=re.findall(r'/ALSCL@v?(\d(?:[\w.\-]*\w)?)',text,re.A)+re.findall(r'''\bref\s*=\s*["']v?(\d(?:[\w.\-]*\w)?)["']''',text,re.A)
    for found in sorted(set(tags)-{release}):
        errors.append(f'{name}: the install line of a specific release names {found}; DESCRIPTION has {described}')
for name,level in [('NEWS.md','#'),('website/content/en/news.md','##'),('website/content/zh/news.md','##')]:
    text=(ROOT/name).read_text(encoding='utf-8')
    numbered=list(re.finditer(rf'^{level} ALSCL (\d\S*)',text,re.M))
    # A development version may have its own numbered heading above the release.
    if development and numbered and numbered[0][1]==version:numbered=numbered[1:]
    if not numbered or numbered[0][1]!=release:errors.append(f'{name}: the first release entry is not {release}')
    elif development and not re.search(rf'^{level} (Unreleased|未发布|ALSCL \(development version\)|ALSCL {re.escape(version)})\s*$',text[:numbered[0].start()],re.M):
        errors.append(f'{name}: DESCRIPTION has the development version {version}, so the changes since {release} need an "Unreleased" heading above the {release} entry')
    elif not development and re.search(rf'^{level} (Unreleased|未发布|ALSCL \(development version\))\s*$',text[:numbered[0].start()],re.M):
        errors.append(f'{name}: unreleased changes are listed above {release}; use a development version such as {release}.9000 in DESCRIPTION, or give them the heading of the new release')

# The News section of the READMEs: both languages list the same releases, the newest first,
# each with its entry in NEWS.md and its release page. The pinned item and the text of its
# figure quote the recorded fit times that scripts/build_readme_images.py draws.
sys.path.insert(0,str(ROOT/'scripts'))
from build_readme_images import fit_times
released=re.findall(r'^# ALSCL (\d+(?:\.\d+)+)',(ROOT/'NEWS.md').read_text(encoding='utf-8'),re.M)
day_of_release=re.search(r'^Date: (.+)$',(ROOT/'DESCRIPTION').read_text(encoding='utf-8'),re.M)[1].strip()
listed={}
for name,heading,unit in [('README.md','News',' s'),('README.zh-CN.md','新闻',' 秒')]:
    section=re.search(rf'^## {heading}\n(.*?)(?=^## )',(ROOT/name).read_text(encoding='utf-8'),re.S|re.M)
    if not section:errors.append(f'{name}: no section "{heading}"');continue
    news=re.findall(r'^- \*\*(\d{4}-\d\d-\d\d)\*\* · \[([\d.]+)\]\((\S+)\) · \S',section[1],re.M)
    listed[name]=[row[:2] for row in news]
    versions=[row[1] for row in news]
    if versions[:1]!=[release]:errors.append(f'{name}: the first release in the section "{heading}" must be {release}; add a line for it')
    elif not development and news[0][0]!=day_of_release:errors.append(f'{name}: {release} is dated {news[0][0]} in the news and {day_of_release} in DESCRIPTION')
    if versions!=released[:len(versions)]:errors.append(f'{name}: the releases in the section "{heading}" must follow NEWS.md without a gap')
    for _,number,link in news:
        if link!=f'https://github.com/FanZhang-LAB-SHOU/ALSCL/releases/tag/v{number}':errors.append(f'{name}: {number} links to {link}')
    alt=''.join(re.findall(r'speed\.svg"[^>]*\balt="([^"]*)"',section[1]))
    for seconds in fit_times().values():
        for place,text in [('text of the figure',alt),('pinned item',re.sub(r'<[^>]*>','',section[1]))]:
            if f'{seconds:.0f}{unit}' not in text:errors.append(f'{name}: the {place} does not give the recorded fit time of {seconds:.0f}{unit}')
if len(listed)==2 and listed['README.md']!=listed['README.zh-CN.md']:
    errors.append('README.md and README.zh-CN.md list different releases or dates in their news')

# Parse all displayed code and verify explicitly named arguments to direct
# public-function calls. This does not execute expensive models or file writes.
with tempfile.TemporaryDirectory(prefix='alscl-doc-code-') as directory:
    directory=Path(directory)
    examples=directory/'examples';examples.mkdir()
    quoted=directory/'inline';quoted.mkdir()
    for i,(name,code) in enumerate(blocks):
        (examples/f'{i:04d}.R').write_text(code,encoding='utf-8')
    for i,(name,code) in enumerate(inline):
        (quoted/f'{i:04d}.R').write_text(code,encoding='utf-8')
    pairs=directory/'reference-examples.json'
    pairs.write_text(json.dumps(reference_examples), encoding='utf-8')
    script=r'''
args <- commandArgs(trailingOnly=TRUE)
env <- new.env(parent=baseenv())
for (p in list.files("R", "\\.R$", full.names=TRUE)) {
 for (x in parse(p, encoding="UTF-8")) {
  if (is.call(x) && is.symbol(x[[1]]) && as.character(x[[1]]) %in% c("<-","=") &&
      is.symbol(x[[2]]) && is.call(x[[3]]) && (identical(x[[3]][[1]], as.name("function")) ||
      as.character(x[[2]]) %in% c(".acl_renamed_arguments", ".acl_deprecated_functions"))) eval(x,env)
 }
}
renamed <- get(".acl_renamed_arguments", env); deprecated_functions <- get(".acl_deprecated_functions", env)
check_call <- function(x) {
 if (!is.call(x) && !is.expression(x)) return(invisible(NULL))
 if (is.call(x) && is.symbol(x[[1]])) {
  name <- as.character(x[[1]])
  if (name %in% names(deprecated_functions))
   stop(name, ": deprecated function; use ", deprecated_functions[[name]])
  if (exists(name,env,inherits=FALSE)) {
   f <- get(name,env); formal <- names(formals(f)); actual <- names(as.list(x)[-1])
   former <- intersect(actual, names(renamed[[name]]))
   if (length(former)) stop(name, ": former argument name(s): ", paste(former, collapse=", "),
    "; use ", paste(renamed[[name]][former], collapse=", "))
   if (!"..." %in% formal && length(actual)) {
    invalid <- setdiff(actual[nzchar(actual)],formal)
    if (length(invalid)) stop(name, ": unknown named argument(s): ",paste(invalid,collapse=", "))
   }
  }
 }
 for (i in seq_along(x)) {
  if (identical(x[[i]],quote(expr=))) next
  check_call(x[[i]])
 }
 invisible(NULL)
}
failed <- FALSE
files <- list.files(args[1],"\\.R$",full.names=TRUE)
stopifnot(length(files) > 0, exists("run_acl", env, inherits=FALSE))
for (p in files) {
 tryCatch({ expr <- parse(p, encoding="UTF-8"); check_call(expr) },error=function(e) {
  cat(basename(p),conditionMessage(e),"\n"); failed <<- TRUE
 })
}
# Calls quoted in running text: check those that parse, skip fragments.
for (p in list.files(args[2],"\\.R$",full.names=TRUE)) {
 expr <- tryCatch(parse(p, encoding="UTF-8"), error=function(e) NULL)
 if (is.null(expr)) next
 tryCatch(check_call(expr),error=function(e) {
  cat("inline",basename(p),conditionMessage(e),"\n"); failed <<- TRUE
 })
}
# Walk each displayed example backwards through its setup. An assignment
# supplies a name only to later statements. Fields such as fit$x are not x.
variables <- function(x) {
    if (!is.call(x)) return(all.vars(x))
    if (identical(x[[1]], as.name("$"))) return(variables(x[[2]]))
    unlist(lapply(as.list(x)[-1], variables), use.names = FALSE)
}
check_setup <- function(pair) {
    setup <- parse(text = pair$setup)
    code <- c(setup, parse(text = pair$example))
    needed <- character()
    for (i in rev(seq_along(code))) {
        x <- code[[i]]
        if (identical(x, quote(data("YTF_example")))) {
            needed <- setdiff(needed, "YTF_example")
            next
        }
        if (is.call(x) && identical(x[[1]], as.name("<-")) && is.symbol(x[[2]])) {
            name <- as.character(x[[2]])
            # sim_acl() reads the files written by sim_data(), not its return value.
            if (i <= length(setup) && name != "sm" && !name %in% needed)
                stop("Unused setup object: ", name)
            needed <- setdiff(needed, name)
            x <- x[[3]]
        }
        needed <- union(needed, variables(x))
    }
    missing <- intersect(needed, c("YTF_example", "x", "inputs", "dat", "a", "b",
                                   "ra", "rb", "pa", "bio", "sm"))
    if (length(missing)) stop("Missing setup object(s): ", paste(missing, collapse = ", "))
}
pairs <- jsonlite::fromJSON(args[3], simplifyVector = FALSE)
for (name in names(pairs)) {
    tryCatch(check_setup(pairs[[name]]), error = function(e) {
        cat(name, conditionMessage(e), "\n")
        failed <<- TRUE
    })
}
if (failed) quit(status=1)
'''
    test_script=directory/'check.R';test_script.write_text(script,encoding='utf-8')
    # The checker stays outside the folders scanned for examples.
    result=subprocess.run(['Rscript',str(test_script),str(examples),str(quoted),str(pairs)],cwd=ROOT,capture_output=True,text=True,encoding='utf-8',errors='replace')
    if result.returncode:
        for line in result.stdout.splitlines():
            match=re.match(r'(inline )?(\d+)\.R (.*)',line)
            if not match:errors.append(line)
            elif match[1]:errors.append(inline[int(match[2])][0]+': `'+inline[int(match[2])][1]+'`: '+match[3])
            else:errors.append(blocks[int(match[2])][0]+': '+match[3])
        if result.stderr:errors.append(result.stderr)

# Relative links and anchors inside the Markdown manuals, the README and NEWS.
def slug(text):
    text = re.sub(r'`|\*|\[|\]|\(.*?\)', '', text).strip().lower()
    text = re.sub(r'[^\w\u3000-\u9fff\- ]', '', text)
    return text.replace(' ', '-')
markdown = [p for p in (ROOT/'docs').glob('*.md')] + [ROOT/'README.md', ROOT/'README.zh-CN.md', ROOT/'NEWS.md']
anchors = {}
for md in markdown:
    text = md.read_text(encoding='utf-8')
    ids = set(re.findall(r'<(?:a|h[1-6])[^>]*\bid="([^"]+)"', text))
    ids |= {slug(h) for h in re.findall(r'^#{1,6} +(.+?)\s*$', text, re.M)}
    anchors[md] = ids
link_count = 0
for md in markdown:
    text = re.sub(r'```.*?```', '', md.read_text(encoding='utf-8'), flags=re.S)
    for target in (re.findall(r'(?<!!)\[[^\]]*\]\(([^)\s]+)\)', text) + re.findall(r'!\[[^\]]*\]\(([^)\s]+)\)', text)
                   + re.findall(r'<(?:a|img)\b[^>]*\b(?:href|src)="([^"]+)"', text)):
        u = urlsplit(target)
        if u.scheme or u.netloc or target.startswith('#') and not u.path: 
            if target.startswith('#') and unquote(u.fragment) not in anchors[md]:
                errors.append(f'{md.relative_to(ROOT)}: missing anchor {target}')
            continue
        link_count += 1
        file = (md.parent/unquote(u.path)).resolve()
        if not file.exists():
            errors.append(f'{md.relative_to(ROOT)}: missing {target}')
        elif u.fragment and file in anchors and unquote(u.fragment) not in anchors[file]:
            errors.append(f'{md.relative_to(ROOT)}: missing anchor {target}')
if errors:
    print('\n'.join(errors));raise SystemExit(f'{len(errors)} documentation check(s) failed')
print(f'PASS: {len(pages)} pages; bilingual counterparts; local links/assets/anchors; {n_tables} data tables match their CSV files; {len(functions)} functions and all arguments per language; {len(reference_examples)} example setups checked; {len(blocks)} R code blocks parsed (site and Markdown manuals) and {len(inline)} calls quoted in text screened, direct named calls and former names checked; {n_linked} links from code blocks to help pages; {link_count} Markdown manual links resolved; reference index, quoted counts and version strings verified.')
