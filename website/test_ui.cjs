// Optional local browser checks. See website/README.md for setup.
// No public network requests, release credentials or package installation needed.
const { chromium } = require('playwright-core');
const assert = require('node:assert/strict');
const articles = require('./articles.json');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const {pathToFileURL} = require('node:url');
const base = process.argv[2] || pathToFileURL(resolve(__dirname, '../_site') + '/').href;
const endpoint = new URL(base);
assert(endpoint.protocol === 'file:' || ['localhost','127.0.0.1'].includes(endpoint.hostname));

function verifyDownload(text) {
  const lines = text.trim().split(/\r?\n/);
  assert.equal(lines.shift(), 'Year,Quantity,ACL,ALSCL,Simulated');
  const source = {};
  for (const file of ['estimates', 'truth']) {
    const csv = readFileSync(resolve(__dirname,'../docs/results',file+'.csv'),'utf8');
    for (const line of csv.trim().split(/\r?\n/).slice(1)) {
      const [year, q, v, model='Simulated'] = line.replaceAll('"','').split(',');
      source[[year,q,model]] = Number(v);
    }
  }
  for (const line of lines) {
    const [year,q,...values] = line.split(',');
    assert.equal(values.length, 3);
    ['ACL','ALSCL','Simulated'].forEach((model,i) => {
      const key = [year,q,model];
      assert.equal(+values[i], source[key], String(key));
      delete source[key];
    });
  }
  assert.equal(Object.keys(source).length, 0);
}

// The first R block in the Markdown source of an article.
function firstCode(lang, slug) {
  const file = resolve(__dirname,'content',lang ? 'zh' : 'en','articles',slug+'.md');
  return readFileSync(file,'utf8').match(/^```r[ \t]*\r?\n([^]*?)^```/m)[1].replaceAll('\r','').trim();
}

async function run(browser, lang, width, js=true) {
  const url = file => new URL(lang+file,base).href;
  const errors = [];
  const page = await browser.newPage({viewport:{width, height:850}, javaScriptEnabled:js});
  page.setDefaultTimeout(6000);
  page.on('pageerror',e=>errors.push(e.message));
  page.on('requestfailed', request => {
    const asset = new URL(request.url());
    if (asset.origin === endpoint.origin && /\.(js|css)$/.test(asset.pathname)) {
      const message = asset.pathname + ': ' + request.failure().errorText;
      console.error(message);
      errors.push(message);
    }
  });
  await page.route('**/*', r => {
    const target = new URL(r.request().url());
    return target.origin === endpoint.origin || target.protocol === 'blob:' ? r.continue() : r.abort();
  });
  const find = selector => page.locator(selector);
  async function switchLanguage() {
    const before = await find('html').getAttribute('lang');
    const link = find('#language-switch');
    const target = await link.evaluate(el => new URL(el.href).pathname);
    await Promise.all([
      page.waitForURL(url => url.pathname === target, {waitUntil:'load'}),
      link.click()
    ]);
    assert.notEqual(await find('html').getAttribute('lang'), before);
  }
  async function checkSize() {
    assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth+1),
      'Horizontal overflow at ' + width + 'px on ' + page.url());
  }
  await page.goto(url('index.html'));
  await checkSize();
  assert.equal(await find('#contents + ul ul a').count(),articles.length);
  if (js) {
    const plot = find('.plot');
    assert.equal(await plot.locator('polyline').count(),3);
    await find('#metric').selectOption('Rec');
    await plot.press('Home');
    await plot.press('ArrowRight');
    assert.equal(await plot.getAttribute('aria-valuenow'),'2001');
    await find('.year-pick button').first().click();
    assert.equal(await plot.getAttribute('aria-valuenow'),'2000');
    for (const key of ['ACL','ALSCL']) await find('[data-series="'+key+'"]').click();
    assert.equal(await plot.locator('polyline').count(),1);
    assert.equal(await find('[data-series="truth"]').getAttribute('aria-disabled'),'true');
    const [download] = await Promise.all([page.waitForEvent('download'),find('.download').click()]);
    verifyDownload(readFileSync(await download.path(),'utf8'));
    for (const key of ['alscl','both','acl']) {
      await find('.fit-choice label:has(input[value="'+key+'"])').click();
      const codes = await find('main .highlight[data-fit-view]:visible pre').allTextContents();
      assert.equal(codes.length,2);
      assert.equal(codes[0].includes('run_acl('),key!=='alscl');
      assert.equal(codes[0].includes('run_alscl('),key!=='acl');
      assert.equal(codes[1].includes('compare_models('),key==='both');
    }
    await switchLanguage();
    assert.equal(await find('#metric').inputValue(),'Rec');
    assert.equal(await find('.plot').getAttribute('aria-valuenow'),'2000');
    assert.equal(await find('.plot polyline').count(),1);
    assert.equal(await find('.fit-choice input:checked').inputValue(),'acl');
    await switchLanguage();
    if (width <= 930) {
      await find('.menu-toggle').click();
      assert.equal(await find('.menu-toggle').getAttribute('aria-expanded'),'true');
    }
    for (const [menu, count] of [['.guides-dropdown', articles.length], ['.cases-dropdown', 7]]) {
      await find(menu + ' summary').click();
      assert(await find(menu + ' .articles-menu').isVisible());
      assert.equal(await find('.articles-menu:visible').count(), 1);
      assert.equal(await find(menu + ' .menu-groups a').count(), count);
      await checkSize();
      await page.keyboard.press('Escape');
      assert(!await find(menu + ' .articles-menu').isVisible());
    }
    if (width <= 930) {
      await find('#search-open').focus();
      assert(!await find('#navigation').isVisible());
    }
    await page.keyboard.press('/');
    await find('#search-input').fill('run_alscl');
    await find('#search-results mark').first().waitFor();
    assert.match(await find('#search-results a').first().getAttribute('href'),/reference\/run_alscl\.html$/);
    await find('#search-input').fill('x$data.CatL');
    await find('#search-results mark').first().waitFor();
    await page.keyboard.press('Escape');
    await page.goto(url('articles/model-comparison.html'));
    assert.equal(await find('.open-figure img').count(), await find('main img').count());
    assert(await find('main img').first().getAttribute('height'));
    const image = find('main .open-figure').first();
    await image.scrollIntoViewIfNeeded();
    await image.click();
    assert(await find('.figure-viewer').isVisible());
    await find('.figure-size').click();
    assert(await find('.figure-canvas.expanded').isVisible());
    await page.keyboard.press('Escape');
    assert(await image.evaluate(el=>document.activeElement===el));
    await checkSize();
    // Long results are folded, open completely and stay out of the copied code.
    await page.goto(url('articles/diagnostics.html'));
    const toggle = find('.fold-toggle').first();
    const height = () => toggle.evaluate(el => el.previousElementSibling.getBoundingClientRect().height);
    const folded = await height();
    assert.equal(await toggle.getAttribute('aria-expanded'),'false');
    await toggle.click();
    assert.equal(await toggle.getAttribute('aria-expanded'),'true');
    assert(await height() > folded);
    assert.equal(await toggle.textContent(),'');
    assert.equal(await find('.site-nav').isVisible(), width >= 1240);
    assert.equal(await find('.site-nav a[aria-current=page]').count(),1);
    assert.equal(await find('.breadcrumb a').count(),3);
    await checkSize();
    // Copying gives the code of the article, without links and results.
    await page.goto(url('articles/first-model.html'));
    const block = find('main .highlight').first();
    assert(await block.locator('pre a').count() && await block.locator('.r-output').count());
    await page.evaluate(() => { navigator.clipboard.writeText = async text => { window.copied = text; }; });
    await block.locator('.copy').click();
    assert.equal((await page.evaluate(() => window.copied)).trim(),firstCode(lang,'first-model'));
    // A function name in the code opens its help page in the same language.
    const call = block.locator('pre a').first();
    const name = await call.textContent();
    await Promise.all([page.waitForURL('**/'+lang+'reference/'+name+'.html'),call.click()]);
    assert.equal(await find('h1').textContent(),name+'()');
    assert.equal(await find('html').getAttribute('lang'),lang ? 'zh-Hans' : 'en');
  } else {
    assert(await find('.chart-static img').isVisible());
    assert(await find('#navigation').isVisible());
    assert(!await find('#search-open').isVisible());
    assert(!await find('.copy').first().isVisible());
    assert.equal(await find('main .highlight[data-fit-view]:visible').count(),2);
    assert(!await find('.fit-choice').isVisible());
  }
  await page.goto(url('reference/index.html'));
  const visible = find('table.reference-index tr:visible');
  assert.equal(await visible.count(),81);
  if (js) {
    await find('#reference-task').selectOption('fit');
    assert.equal(await visible.count(),9);
    await find('#reference-filter').fill('plot_SSB');
    assert.equal(await visible.count(),0);
    await find('#reference-clear').click();
    await find('#reference-filter').fill('Run_ACL()');
    assert.equal(await visible.count(),1);
    await switchLanguage();
    assert.equal(await visible.count(),1);
    await find('#reference-filter').press('Enter');
    await page.waitForURL('**/reference/run_acl.html');
    await find('.full-call summary').click();
    assert(await find('.full-call pre').isVisible());
    await checkSize();
  }
  await checkSize();
  assert.deepEqual(errors,[]);
  await page.close();
  console.log('PASS', lang || 'en/', width, js ? 'interactive' : 'without JS');
}

(async()=>{
  const browser = await chromium.launch(process.env.CHROME ? {executablePath:process.env.CHROME} : {channel:'chrome'});
  try {
    for (const lang of ['', 'zh/']) {
      await run(browser,lang,1280);
      await run(browser,lang,360);
      await run(browser,lang,390,false);
    }
  } finally { await browser.close(); }
})().catch(error=>{ console.error(error); process.exitCode=1; });
