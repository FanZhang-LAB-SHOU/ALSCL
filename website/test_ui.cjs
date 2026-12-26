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
    // A printed result is one short box until the reader opens it.
    const boxes = await find('main .r-output:visible').evaluateAll(all => all.map(el => el.getBoundingClientRect().height));
    assert(boxes.length >= 4 && Math.max(...boxes) < 260, 'Printed results: ' + boxes);
    for (const key of ['alscl','both','acl']) {
      await find('.fit-choice label:has(input[value="'+key+'"])').click();
      const codes = await find('main .highlight[data-fit-view]:visible pre').allTextContents();
      assert.equal(codes.length,2);
      assert.equal(codes[0].includes('run_acl('),key!=='alscl');
      assert.equal(codes[0].includes('run_alscl('),key!=='acl');
      assert.equal(codes[1].includes('compare_models('),key==='both');
    }
    await switchLanguage();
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
    const file = await image.evaluate(link => link.href);
    // The page shows a smaller copy. The enlarged view shows the original and links to it.
    await page.waitForFunction(() => document.querySelector('main .open-figure img').currentSrc.includes('.webp'));
    await image.click();
    assert(await find('.figure-viewer').isVisible());
    assert(await find('.figure-size').evaluate(button => document.activeElement === button));
    assert.equal(await find('.figure-original').evaluate(link => link.href), file);
    assert.match(await find('.figure-original').textContent(), lang ? /^原图 PNG, \d+ KB$/ : /^Original PNG, \d+ KB$/);
    await page.waitForFunction(url => {
      const large = document.querySelector('.figure-canvas img');
      return large.src === url && large.complete && large.naturalWidth >= 1950;
    }, file);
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
    const plain = find('main p a:has(img)').first();
    assert.match(await plain.getAttribute('href'), /figures\/ytf\/compare_ts\.png\?v=/);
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
  // The two languages run at the same time, each in a browser of its own.
  const results = await Promise.allSettled(['', 'zh/'].map(async lang => {
    const browser = await chromium.launch(process.env.CHROME ? {executablePath:process.env.CHROME} : {channel:'chrome'});
    try {
      await run(browser,lang,1280);
      await run(browser,lang,360);
      await run(browser,lang,390,false);
    } finally { await browser.close(); }
  }));
  for (const {reason} of results) if (reason) throw reason;
})().catch(error=>{ console.error(error); process.exitCode=1; });
