# ALSCL documentation website

English is the default at `https://fanzhang-lab-shou.github.io/ALSCL/`; Simplified Chinese uses `/zh/`. Every page links to its translated counterpart. Section IDs are stable across languages. The visual layout follows the familiar pkgdown documentation pattern used by the sdmTMB website; this is a small static generator, not a pkgdown build.

## Build and preview

Run from the repository root with Python 3.10+ and R:

```sh
python3 -m venv .venv-docs
.venv-docs/bin/python -m pip install -r website/requirements.txt
Rscript -e 'install.packages("jsonlite", repos="https://cloud.r-project.org")'
.venv-docs/bin/python website/build.py
.venv-docs/bin/python website/check.py
# Preview with persistent connections on Python 3.11 or later.
python3 -m http.server 8765 --bind 127.0.0.1 --protocol HTTP/1.1 --directory _site
```

Open `http://127.0.0.1:8765/` or `http://127.0.0.1:8765/zh/`. On Python 3.10, omit `--protocol HTTP/1.1` or open `_site/index.html` directly.

After building, run `node scripts/test_site_interactions.cjs` with Node.js 18 or later to check the generated navigation, clipboard fallback, keyboard controls and bilingual search. The test reads the local site and simulates hosted pages, nested error pages and offline articles. It requires no network connection or npm packages.

Committed figures and tables must come from the code of this checkout. The figure scripts `scripts/ytf_workflow.R` and `scripts/refresh_manual_figures.R` source `scripts/checkout_guard.R`, which loads the checkout with `pkgload::load_all()`, so no installation is needed. Without pkgload, or when an ALSCL namespace is already loaded, the guard compares the loaded package with the checkout (every function, the TMB templates, the bundled data and the version number) and stops when they differ. A version comparison cannot do this, because an installation built from an earlier commit keeps the same version number. `Rscript scripts/test_checkout_guard.R` checks the guard without fitting models, and `scripts/test_plot_exports.R` runs it. `scripts/case_studies.R`, `scripts/simulation_workflow.R`, `scripts/whiting_case_report.R`, `scripts/assessment_workflow.R` and `scripts/model_validation.R` apply the same check when they write into `docs/`. `scripts/whiting_case.R` and `scripts/residual_sd_refits.R` apply it whenever they run. `scripts/plot_sparse_panels.R`, `scripts/palette_swatches.R`, `scripts/plot_speed_benchmark.R` and `scripts/plot_parallel_benchmark.R` load the checkout with `pkgload::load_all()` themselves. `scripts/benchmark_parallel.R` applies the check to the installed package that it times, and `scripts/benchmark_speed.R` loads each source tree that it times with `pkgload::load_all()`. To install the checkout, build it in a clean folder and install that one file, for example `R CMD build . && R CMD INSTALL ALSCL_$(sed -n 's/^Version: //p' DESCRIPTION).tar.gz`; a pattern such as `ALSCL_*.tar.gz` would also install older tarballs left in the folder.

`ytf_workflow.R` saves its fits to `output/ytf-guide/fits.rds`. `refresh_manual_figures.R` reads only `output/own-data-example`, the folder that `scripts/fit_own_data_example.R` writes, and draws the two figures in `docs/figures/own-data-example` and the record `docs/results/own-data-example-checks.csv`; `Rscript scripts/refresh_manual_figures.R retrospective` also refits the retrospective analyses of the own-data example and writes `docs/results/own-data-retrospective.csv`. `output/` is not under version control, so run `fit_own_data_example.R` first on a fresh clone. `fit_own_data_example.R` is a tutorial script and attaches whichever ALSCL is installed. Before its output is used for committed figures, load the checkout first (`pkgload::load_all()`, then `source("scripts/fit_own_data_example.R", encoding = "UTF-8")`) or install the checkout.

After a figure script writes into `docs/figures`, run `python3 scripts/inventory_manual_figures.py`, which records the path, the drawing script and the SHA-256 hash of every PNG and SVG file there in `docs/results/manual-figure-inventory.csv` (it stops at a file in a folder that it does not know; add the folder to the script), then rebuild the site and run `website/check.py`, which fails when this record does not match the files.

Each release is prepared on a branch named after it, for example `release/2.5.4`. On that branch, set `Version` in `DESCRIPTION` to the new number and `Date` to the day of the release (`inst/CITATION` takes the year of the package reference from it), give the changes in `NEWS.md` and in `content/{en,zh}/news.md` a heading for that version, and update the version strings that `check.py` reports, among them the "Package version" line, the package citation ("R package version 2.5.4", also in the BibTeX entry) and the install line of a specific release (`ALSCL@v2.5.4`) of `README.md` and of `README.zh-CN.md`. Add a line for the release to the News section of both READMEs. The branch is merged into `main` through a pull request, on which the package check and the documentation check run. `main` therefore carries the latest release, and the site, the manuals and the Wiki print its number. Tag the merge commit on `main` (for example `v2.5.4`) and make the GitHub release from that tag. `check.py` also accepts a development version whose fourth component is 9000 or more (for example 2.5.4.9000), and then expects the "Package version" line to match the complete version and the package citation, the install line of a specific release and the first release entry of each news file to name the release of the first three components, with an "Unreleased" heading or a heading for the development version above that entry.

After editing a tutorial pair, regenerate the manuals, book and Wiki:

```sh
python3 scripts/build_manual.py
python3 scripts/build_wiki.py
python3 scripts/test_manual_builder.py
Rscript scripts/test_plot_exports.R
```

The export check executes the maintained plotting tutorials, creates their example fits when no cache is supplied, and writes example exports to a temporary directory. It checks all returned panels for visible gridlines. Use the equivalent virtual-environment Python path on Windows. The build installs no ALSCL package and does not fit models. KaTeX 0.16.22 is downloaded from the npm registry with a pinned SHA-256 and copied, with its MIT license and fonts, into the generated site. Only pages with formulas load it. The published site requires no external fonts, analytics, translation service or JavaScript CDN. Search and mathematics work from the bundled files. You can also open `_site/index.html` or `_site/zh/index.html` directly. The first search loads `search.json` on a web server or `search.js` for a local file. The site check verifies that both contain the same pages and that each function example has the setup it needs.

### Figures on the pages

The pages show smaller copies of the figures, because the PNG files in `docs/figures` are up to 3,000 pixels wide and load slowly. During the build, `figures.py` makes two WebP copies of each file, 800 and 1,200 pixels wide, and keeps them in `website/.build/figures` for the next build; they are not committed. A copy has 256 colors when this changes no more than 1 pixel in 1,000 visibly, and all colors otherwise. The browser chooses the copy that suits the screen. Each figure links to its PNG file. The enlarged view shows that file as soon as it has loaded, and its Original button opens the file by itself.

### Layout and colors

The menu on the left lists the guides. On the pages of the case studies and of the functions it lists these as well. When the window is narrower than 980 pixels, the menu opens with the button at the top left, or stands above the text if scripts are off. The sections of a page are listed on the right from a width of 1,240 pixels and in a box above the text below that.

`assets/site.css` starts with two sets of colors, for day and night. Every other rule uses their names, so a new color needs a value in both sets; `check.py` verifies that text has a contrast of at least 4.5 to 1 in both. Night mode follows the setting of the system. The button at the top right changes it, and the browser remembers the choice. A short script in the head of each page sets the colors before the page appears. Figures keep their white ground at night, and prints always use the light colors.

`build.py` keeps numbers with their units, ranges such as 1.4-1.9 and the last characters of a Chinese paragraph on one line. It gives short table columns the room that their text needs, and lets long function names in tables break only after signs such as the underscore. On phones, a table with long texts shows each row as a block. `assets/site.js` marks the words in Chinese headings and labels, so that lines break between words. Safari and Chrome break lines by different rules, so look at a new table in both.

### Buttons and motion

Buttons are round or have round ends, with a gray ground that darkens under the pointer; the first one of a group can be solid. A press makes a button slightly smaller. Buttons with a sign only have a name for screen readers and, in the enlarged view, a tooltip. On touch screens they are larger.

A change that the reader makes shows where it comes from. The groups of the menu, long results and other boxes slide open. An enlarged figure grows out of its place on the page and returns to it, and night mode spreads from its button. From page to page the menu and the toolbar stay still, the mark in the menu moves to the new entry and the text comes up; `build.py` lets the first picture of a page wait for the toolbar, because otherwise it would fade. Moves take less than half a second and never hold up a click. The variables `--quick`, `--move` and `--far` at the start of `assets/site.css` set the times. Every move is left out for readers whose system asks for less motion, so nothing may depend on one. Moves between pages, of figures and of night mode need view transitions; a browser without them changes the view at once. On a web server, Chrome and Edge also fetch a page of the site when the pointer rests on its link.

### News and images in the READMEs

The News section of `README.md` and `README.zh-CN.md` starts with one pinned item, for a change that matters to most users. Replace it when a later release has a more important one, and keep only one. Below it, each release has one line with its date, its number and what is new for users, in both languages. `check.py` compares the releases with `NEWS.md` and the date of the newest one with `DESCRIPTION`.

GitHub shows no styles or scripts of a README, so its buttons and the figure of the pinned item are SVG files in `docs/readme`, with colors for the light and the dark theme. `python3 scripts/build_readme_images.py` draws them; edit the script, not the files. The figure takes the fit times from `docs/results/speed/algorithms_260.csv`, and `check.py` verifies that the text next to it gives the same times.

### Interactive documentation

`fit_example.py` derives the ACL and ALSCL examples from the shared setup in each homepage. `assets/fit-example.js` selects the matching example and diagnostics. Keep the two-model comparison available in the HTML for readers who disable scripts. The selection uses `fit` in the URL. Long printed results start folded: on the home page to 6 lines when they have more than 8, on the other pages to 12 lines when they have more than 18. The button below them opens all lines in a box of up to 440 pixels with a scroll bar. On the function index, `assets/reference.js` filters the current language's tables and contents by name, description and task. Links with `?task=fit` or `?q=run_alscl` can be shared. Switching language preserves those parameters. The site search accepts / and Ctrl+K or Command+K. Readers can enlarge a figure in place, go to the other figures of the page with the arrow keys, the buttons or a swipe, and press Escape to close it. A button at the lower right leads back to the top; on narrow windows it appears when the reader scrolls up.

In a code block, the first call of each exported function links to its help page in the language of the page (a help page does not link to itself). `build.py` adds these links without changing the text of the block, so the copied code and the search index stay the same, and `check.py` verifies that both languages link the same names.

After the static checks, optionally test the rendered pages in Chrome. This test only needs `playwright-core` in a temporary folder and a locally installed Chrome browser. Set `CHROME` to the executable path if Chrome is in a nonstandard location. Neither the public pages nor the regular documentation build need Node dependencies.

```sh
tools_dir=$(mktemp -d)
npm install --prefix "$tools_dir" --ignore-scripts --no-fund --no-audit playwright-core@1.66.1
NODE_PATH="$tools_dir/node_modules" node website/test_ui.cjs
# With a preview server running, also check the HTTP search path.
NODE_PATH="$tools_dir/node_modules" node website/test_ui.cjs http://127.0.0.1:8765/
```

The browser checks cover English and Simplified Chinese, desktop and mobile layouts, the no-script fallback, the menu, night mode, printed results that fold and scroll, moves and their absence for readers who want less motion, example and diagnostic selection, filtering, search, links and copying in code blocks, keyboard navigation, smaller copies of the figures, the enlarged original and the way back to the top.

## Content sources

- `content/en/` and `content/zh/`: the tutorials, homepage and news, written in both languages with the same block structure. They are the only source of the tutorials: `scripts/build_manual.py` generates the bilingual manuals in `docs/` (USER_GUIDE.md, ASSESSMENT_WORKFLOWS.md, MODEL_VALIDATION.md, CASE_STUDIES.md, PLOT_STYLE.md, SPEED_GUIDE.md, ADVANCED_WORKFLOWS.md, CASES.md) from the article pairs, and `scripts/build_wiki.py` then builds the book and the Wiki from those manuals.
- `articles.json`: matching routes and titles; keep both languages together when adding a chapter. `source` names the Wiki chapter generated from an article and is used to rewrite Wiki links. The "View source" link of a page opens the article file in `content/`, which is the file to edit; every generated manual, Wiki chapter and the book starts with a comment that names its sources.
- `article-groups.json`: bilingual basic-function categories for the menu and for the Contents and summaries on the homepage. Each article belongs to exactly one category.
- `cases.json`: problem-oriented case studies grouped in the menu and on the index; separate from basic function guides.
- `reference-notes.json`: reviewed bilingual purposes, return values, interpretation notes and related articles for all public functions.
- `docs/FUNCTION_REFERENCE.md`: bilingual argument descriptions and function examples.
- `R/` and `NAMESPACE`: authoritative exported-function signatures and default expressions. `export_reference.R` parses function definitions without running package code.
- `man/`: R help details for English references.
- `docs/figures/` and `docs/data/`: existing figures and downloadable input data; the original directories are preserved. The CSV files in `docs/data/` also feed the data tables described below.
- `assets/site.css`, `assets/site.js`: colors, layout, menu, night mode, search, copy buttons, formula rendering, data tables and language switching. `assets/syntax.css` colors the R code, and `home.py` draws the icons.

When changing a public API, update its descriptions in the reference Markdown and editorial notes. The build fails if documented argument names and actual formals disagree. For a new or removed exported function, update these sources: its section and index line in `docs/FUNCTION_REFERENCE.md` (anchor, usage block, argument table, return value and example), its entry in `reference-notes.json`, the `GROUPS` table in `build.py` (and `example_setup()` there when the example needs no fitted model), and the function counts in the first lines of `docs/FUNCTION_REFERENCE.md`, in `README.md` and in `README.zh-CN.md`; a new plotting function also changes the count in the first line of `docs/PLOT_GALLERY.md`. `check.py` prints the count it expects. Then rebuild the manuals, the Wiki and the site; `docs/BOOK.md` and `docs/wiki/` are generated and must not be edited by hand. Keep English and Chinese article structure aligned so same-section language switching remains meaningful. Except in the North Sea whiting case, which uses a real survey index, the figures show synthetic datasets and conditional fits; do not relabel them as new or empirical results.

Keep the basic-guide order in `articles.json` aligned with the homepage groups:
first fit, own data, fitting choices, diagnostics, plots, simulation and reproducibility.
Introduce the objects a page needs before its first code block, state which output to
inspect, and place optional technical detail after the corresponding operation.
Worked cases remain under Articles. When reorganizing a page, retain its existing
section IDs and use matching explicit IDs for new English and Chinese sections.
Small screens have a collapsible table of contents; reference examples display
their preparation code by default.

## Results of the examples

Every displayed R block shows what it prints and draws. `scripts/record_manual_outputs.R` runs the code of the pages with the installed ALSCL and saves the printed lines in `website/outputs/` (one JSON file per page) and the plots in `docs/figures/manual/`. `website/example_output.py` inserts them when the site is built: printed lines start with `#>` and follow the line of code that prints them, and plots follow the block. The Markdown manuals, the book and the Wiki show the code without these results.

```sh
# All pages; or give page names such as articles/diagnostics or reference/plot_SSB
Rscript scripts/record_manual_outputs.R --jobs 4
Rscript scripts/record_manual_outputs.R articles/speed
python3 scripts/inventory_manual_figures.py
```

Install the checkout first, as described above. Run the script again after any change to displayed code and before each release, because `check.py` fails when the code of a page differs from the code that was run. Two pages take long: `articles/case-north-sea-whiting` fits a real survey series from several sets of starting values, and `articles/speed` should run alone so that its times are not affected by other jobs. The script works in temporary copies of the data and deletes no files; when a page no longer draws a figure, `check.py` names the unused file.

At the end the script runs `scripts/shrink_figures.py`, which stores the new figures with 256 colors and the same pixels. This makes them about 60% smaller. It needs the Python package Pillow, which `website/requirements.txt` installs (`ALSCL_DOCS_PYTHON` names the Python to use) and keeps a figure unchanged when the difference would be visible. Messages longer than 88 characters are wrapped on the page; tables are not.

`website/outputs/plan.json` holds the exceptions. For each page:

- `before`: code run before a block that uses objects the page does not create.
- `skip`: blocks that are not run, with the reason, for example installation commands.
- `silent`: blocks that run and show nothing, with the reason.
- `plots`: which plots of a block to show (`"all"` or their numbers). By default a block shows its plots unless the article already has a figure right after it.
- `max_lines`: the number of printed lines shown for one block; the rest is replaced by a line that gives the number of lines left out.

Write examples so that they show something short: print the columns that the text discusses, and end a block that only saves files with `list.files()`.

## Data tables

A tutorial shows an input table from a CSV file with a line of its own, outside code blocks and identical in the English and Chinese articles:

```
<!-- data-table: docs/data/data.CatL.csv digits=3 -->
```

The path is relative to the repository root and `digits` is the number of decimals shown. `website/build.py` replaces the line with a table read from the file when it builds the site: a box that scrolls in both directions, in which the header row and the first column stay in view, and a caption with the content and unit of the table, its numbers of rows and columns, the rounding and a link that downloads the file. `scripts/build_manual.py` writes the same values as a Markdown table into the manuals, and the book and the Wiki take it from there. Values are rounded half up to `digits` decimals and always written as decimals; when a nonzero value rounds to zero, the caption says so. The content and unit in the caption come from `DATA_TABLE_CONTENT` in `scripts/build_manual.py`, so a table from a new file needs an entry there. A line that starts like a data-table line but does not match this form stops both builders, so a typing error cannot leave an invisible comment where a table should be.

`check.py` verifies that every data-table line names an existing CSV file and that the built page shows one table for each line, with the file's header row, first column and numbers of rows and columns, and each value written with `digits` decimals and within half a unit of the last decimal of the value in the file. It also fails when a data-table line is left unrendered in a Markdown manual, the book, the Wiki or a README.

## Writing rules for tutorials

Every tutorial is a task page. Write the English and Chinese versions together, with the same sequence of headings, paragraphs, lists, tables, code blocks and figures, because `scripts/build_manual.py` interleaves the two files block by block to produce the bilingual manuals, book and Wiki. The two files may differ in wording and in the number of comments or blank lines inside a code block. Executable code must match. The merger checks that the generated code is unchanged; a different block sequence fails the build.

Structure of a task page:

1. Title names the task ("Prepare your survey data"), not the topic.
2. First paragraph: what the reader will have at the end, and what they need before starting (objects, files, an earlier page).
3. Numbered steps. Each step has, in this order: what to run (one code block), why this step is needed, what the output should look like, and what to do when it does not. Introduce every object before its first use.
4. A closing table "What next" that names the following pages by task.
5. Reference detail (every argument, edge cases) belongs in the function reference and in the reference notes, not in the tutorial. Link to it.
6. Version history belongs in `NEWS.md`, the changelog page and the News section of the READMEs only. Do not write "since 2.2.3", "in 2.2.9" or "consistency corrections" in a tutorial.

Sentences:

- Say what the function does and what the reader should look at. Write "does not" only where a reader would otherwise draw a wrong conclusion, and say it once.
- Define a term where it first appears, then use the same term everywhere. Use the terms listed below; do not invent new terms.
- Use plain verbs (run, read, compare, save). Avoid notably, crucially, robust, comprehensive, leverage, underscore.
- No em dashes or en dashes as punctuation; write a range as 2000-2019. Give numbers with two or three significant digits unless the exact value matters.
- Write the numbers that people read, in prose and in tables, as decimals when that needs at most four zeros after the decimal point (0.00005). Write smaller numbers, and numbers too large to read as decimals, as 3 × 10⁻⁹ with Unicode superscripts, in both languages; never as `3e-9`. Numbers inside code, and values in code font that the reader types as an argument (`tol = 1e-6`), stay as they are.
- Chinese pages use Chinese punctuation; English pages use English punctuation and contain no Chinese characters, including in code comments.

Terms: every technical term must be used by a published source that you have read. `content/{en,zh}/articles/glossary.md` lists the terms in use, their meaning in ALSCL and the source of each; use one term per concept and add a row there, with the place in the source, before using a new term. Where no published name is found, describe the quantity in words; do not make up a name. `terms.py` lists the former terms that were replaced, and `check.py` reports a page in which one of them comes back. The rules below complete the glossary:

| Concept | English | Chinese |
|---|---|---|
| The named list holding the three tables and the settings, passed to `run_acl(x)` | input list `x` | 输入列表 `x` |
| The three tables | survey index table `data.CatL`, weight table `data.wgt`, maturity table `data.mat` | 调查指数表、体重表、成熟比例表 |
| One row of the tables | length bin | 体长组 |
| One column of the tables | time step (a year, or a shorter step such as a quarter or a month; `growth_step` years) | 时间步 |
| Parameters estimated by maximizing the marginal likelihood | fixed-effect parameters (never "fixed parameters", which are those held at a value by `map`) | 固定效应参数 |
| Deviations of recruitment, F and initial numbers | random effects; one kind by its own name, such as recruitment deviations | 随机效应；单指一种时写补充量偏差等 |
| The TMB list that fixes parameters or makes them share a value | map | map |
| The values from which an optimization run begins (`nstarts` sets) | starting values, sets of starting values | 初值 |
| Checks of the gradient, the Hessian and covariance matrix, the bounds and parameters at their limit in practice (`fit$diagnostics$numerical_ok`); the optimizer code is reported but not used | convergence diagnostics; the `converged` columns are a smaller check | 收敛诊断 |
| Removing the last time steps and refitting (`retro_model()`) | retrospective analysis; each refit is a peel, the fit to all time steps the full model | 回溯性分析；每次截短为一轮；使用全部数据的拟合 |
| Fitting on earlier time steps and predicting later ones (`hindcast_model()`) | hindcast cross-validation | 后向预报检验 |
| Datasets generated from a fitted model (`simulate_fit()`) | simulation from the fitted model; the fit is the original fit | 从拟合模型模拟调查数据；原拟合 |
| Operating models (generators) whose population dynamics run by age, with a distribution of length at each age (`model_type = "age_based"` of `sim_cal()`), or by length and age (`"length_based"`) | age-based / length-based operating model | 年龄结构操作模型 / 体长结构操作模型 |
| A fit saved without the live TMB object (`save_assessment()`) | a fit saved with `save_assessment()`; afterwards the saved fit | 用 `save_assessment()` 保存的拟合 |
| Standard errors from `TMB::sdreport()` | standard errors | 标准误 |
| `B`, `SSB`, `Rec`, `N`, `F` | biomass, spawning stock biomass, recruitment, abundance, fishing mortality rate | 生物量、产卵生物量、补充量、丰度、捕捞死亡系数 |
| The matrix `pla`: the probability of each length bin at each age | age-length transition matrix | 年龄-体长转换矩阵 |
| Ages read from otoliths or other hard parts of sampled fish, and values computed from them (`observed`, `ref_data`, `x$age_readings`) | age readings | 年龄鉴定资料 |
| Proportions at age among the aged fish of each length class, used to divide a survey index among ages (North Sea whiting case only; not `pla`) | age-length key | 年龄体长换算表 |
| The named color sets of the plots (`palette`) | palette | 调色板 |
| ALSCL itself | the package | 软件包、本软件包 |

## Validation

`check.py` verifies every generated local link, asset, anchor and translation counterpart; public-function and argument coverage; English-language separation; the data tables against their CSV files; and syntax of all displayed R blocks. It also checks explicitly named arguments to direct public-function calls, on the site and in the R blocks of the Markdown manuals, the book and the Wiki, and it reports a deprecated function name mentioned outside its own reference section. The documentation workflow also verifies that generated manuals and Wiki files are current, and runs `scripts/test_tutorial_workflows.R` to check the early package-version gate and the hindcast-only route with recording stubs. This is documentation validation, not a rerun of expensive model fits or a statistical validation of the models. The repository's R-CMD-check workflow remains the package check.

## GitHub Pages

In the repository's **Settings → Pages**, select **GitHub Actions** as the source. The Documentation workflow builds and checks pull requests, then deploys successful builds of `main`. A manual workflow dispatch is also available. No custom domain or paid hosting is required.

Generated output is `_site/`, excluded from Git and R package builds. Do not replace the existing `docs/` directory with generated HTML.

## Author icons and development status

`assets/orcid.svg` is the unmodified ORCID iD icon from https://orcid.org/assets/vectors/orcid.logo.icon.svg. ORCID and the iD logo are trademarks of ORCID, Inc.; the icon links to the named author's supplied record. See https://info.orcid.org/brand-guidelines/.

The homepage's Dev status section uses live GitHub Actions badges for the existing `R-CMD-check.yaml` and `documentation.yaml` workflows on `main`. Badge images are loaded from GitHub and may briefly lag the linked workflow logs because of caching.
