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
  assert.equal(await find('.site-nav details a').count(),articles.length);
  const focused = selector => find(selector).evaluate(el => document.activeElement === el);
  const ground = () => page.evaluate(() => getComputedStyle(document.documentElement).backgroundColor);
  const theme = name => page.waitForFunction(name => document.documentElement.dataset.theme === name, name);
  // Wait until boxes, buttons and figures have come to rest.
  const settled = () => page.waitForFunction(() => !document.documentElement.dataset.move
    && document.getAnimations().every(move => move.playState !== 'running'));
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
    // The menu stands beside the page. On a narrow window it opens as a panel.
    const side = find('#navigation');
    if (width < 980) {
      assert(!await side.isVisible());
      await find('.menu-toggle').click();
      assert.equal(await find('.menu-toggle').getAttribute('aria-expanded'),'true');
      assert(await focused('.menu-close'));
      await page.keyboard.press('Escape');
      await side.waitFor({state:'hidden'});
      assert(await focused('.menu-toggle'));
      await find('.menu-toggle').click();
      await page.mouse.click(width - 8, 400);
      await side.waitFor({state:'hidden'});
      await find('.menu-toggle').click();
    }
    const group = find('.site-nav details').nth(1);
    const summary = group.locator('summary');
    assert(!await group.locator('a').first().isVisible());
    await summary.click();
    assert(await group.locator('a').first().isVisible());
    await settled();
    await checkSize();
    // A box that slides closed is closed at the end, also after a quick second click.
    const isOpen = () => group.evaluate(box => box.open && !box.classList.contains('closing'));
    await summary.click();
    await settled();
    assert(!await isOpen());
    await summary.dblclick();
    await settled();
    assert(!await isOpen());
    if (width < 980) {
      await find('.menu-close').click();
      await side.waitFor({state:'hidden'});
    }
    // Night mode follows the system. A choice stays for the next pages, and prints stay light.
    await theme('light');
    assert.equal(await ground(),'rgb(255, 255, 255)');
    await find('#theme-toggle').click();
    await theme('dark');
    assert.equal(await find('#theme-toggle').getAttribute('aria-pressed'),'true');
    await page.goto(url('articles/glossary.html'));
    await theme('dark');
    assert.equal(await ground(),'rgb(26, 26, 28)');
    await page.emulateMedia({media:'print'});
    assert.equal(await ground(),'rgb(255, 255, 255)');
    for (const part of ['#navigation', '.skip-link', '.toolbar']) assert(!await find(part).isVisible(), part + ' is printed');
    assert(await page.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth));
    await page.emulateMedia({media:'screen'});
    await find('#theme-toggle').click();
    assert.equal(await page.evaluate(() => localStorage.getItem('alscl-theme')),null);
    // Two clicks in the same moment lead back to the start.
    await find('#theme-toggle').evaluate(button => { button.click(); button.click(); });
    await settled();
    await theme('light');
    assert.equal(await find('#theme-toggle').getAttribute('aria-pressed'),'false');
    assert.equal(await page.evaluate(() => localStorage.getItem('alscl-theme')),null);
    for (const colorScheme of ['dark', 'light']) {
      await page.emulateMedia({colorScheme});
      await theme(colorScheme);
    }
    await page.keyboard.press('/');
    await find('#search-input').fill('run_alscl');
    await find('#search-results mark').first().waitFor();
    assert.match(await find('#search-results a').first().getAttribute('href'),/reference\/run_alscl\.html$/);
    await find('#search-input').fill('x$data.CatL');
    await find('#search-results mark').first().waitFor();
    await page.keyboard.press('Escape');
    await find('#search-dialog').waitFor({state:'hidden'});
    await page.goto(url('articles/model-comparison.html'));
    assert.equal(await find('.open-figure img').count(), await find('main img').count());
    assert(await find('main img').first().getAttribute('height'));
    const image = find('main .open-figure').first();
    await image.scrollIntoViewIfNeeded();
    const file = await image.evaluate(link => link.href);
    // The page shows a smaller copy. The enlarged view shows the original and links to it.
    await page.waitForFunction(() => document.querySelector('main .open-figure img').currentSrc.includes('.webp'));
    await image.click();
    await find('.figure-viewer').waitFor();
    assert(await find('.figure-size').evaluate(button => document.activeElement === button));
    assert.equal(await find('.figure-original').evaluate(link => link.href), file);
    assert.match(await find('.figure-original').textContent(), lang ? /^原图 PNG, \d+ KB$/ : /^Original PNG, \d+ KB$/);
    await page.waitForFunction(url => {
      const large = document.querySelector('.figure-canvas img');
      return large.src === url && large.complete && large.naturalWidth >= 1950;
    }, file);
    await find('.figure-size').click();
    assert(await find('.figure-canvas.expanded').isVisible());
    await find('.figure-size').click();
    // The arrow keys and buttons lead to the other figures. The page then goes on at the last one.
    const total = await find('main .open-figure').count();
    const position = () => find('.figure-count').textContent();
    assert.equal(await position(), `1 / ${total}`);
    await page.keyboard.press('ArrowRight');
    assert.equal(await position(), `2 / ${total}`);
    const second = find('main .open-figure').nth(1);
    assert.equal(await find('.figure-original').evaluate(link => link.href), await second.evaluate(link => link.href));
    assert.equal(await find('.figure-caption').textContent(), await second.locator('img').getAttribute('alt'));
    await find('.figure-step').first().click();
    await page.keyboard.press('ArrowLeft');
    assert.equal(await position(), `${total} / ${total}`);
    await page.keyboard.press('Escape');
    await find('.figure-viewer').waitFor({state:'hidden'});
    await settled();
    const last = find('main .open-figure').last();
    assert(await last.evaluate(el => document.activeElement === el));
    assert(await last.evaluate(el => el.getBoundingClientRect().top < innerHeight && el.getBoundingClientRect().bottom > 0));
    // The page scrolls again and has no style of the move left.
    assert(await page.evaluate(() => getComputedStyle(document.documentElement).overflowY !== 'hidden'
      && !document.querySelector('[style*="view-transition-name"]')));
    await checkSize();
    // The button at the lower right leads back to the top. On a narrow window it waits until the reader turns back.
    const up = find('.back-top');
    // Scroll there and wait for the frame in which the page follows.
    const scrollTo = y => page.evaluate(y => new Promise(done => {
      window.scrollTo(0, y);
      requestAnimationFrame(() => requestAnimationFrame(done));
    }), y);
    const offered = () => up.evaluate(button => button.classList.contains('shown'));
    await scrollTo(0);
    assert(!await offered());
    await scrollTo(2000);
    if (width < 980) {
      assert(!await offered());
      await scrollTo(1900);
    }
    assert(await offered());
    await up.click();
    await page.waitForFunction(() => scrollY === 0);
    await up.waitFor({state:'hidden'});
    // Long results are folded and open in a box of limited height that scrolls.
    // Names stay on one line in tables and in the menu. Beside the menu, tables need no scroll bar.
    const broken = names => find(names).evaluateAll(all => all.filter(el =>
      new Set([...el.getClientRects()].map(box => Math.round(box.y))).size > 1).map(el => el.textContent));
    await page.goto(url('articles/fitting-controls.html'));
    assert.deepEqual((await broken('main td code')).filter(name => name.length <= 20 && !/\s/.test(name)),[]);
    if (width >= 980) assert.equal(await find('.table-scroll').evaluateAll(all => all.filter(el => el.scrollWidth > el.clientWidth + 1).length),0);
    if (width >= 980) {
      // The wheel moves the page also while the pointer rests on the menu.
      await find('.site-nav a[aria-current=page]').hover();
      await page.mouse.wheel(0, 300);
      await page.waitForFunction(() => scrollY > 0);
    }
    if (width >= 980 && endpoint.protocol !== 'file:') {
      // From page to page the menu, its mark and the toolbar stay in view, so both pages hand them over.
      await page.addInitScript(() => window.addEventListener('pagereveal', ({viewTransition}) => viewTransition?.ready.then(() => {
        window.parts = document.getAnimations().map(move => move.effect.pseudoElement);
      })));
      await Promise.all([page.waitForURL('**/articles/speed.html'), find('.site-nav a[href$="speed.html"]').click()]);
      await page.waitForFunction(() => window.parts);
      const parts = await page.evaluate(() => window.parts);
      for (const name of ['menu','here','tools']) for (const side of ['old','new'])
        assert(parts.includes(`::view-transition-${side}(${name})`), `${side} ${name} is missing in ${parts}`);
    }
    await page.goto(url('reference/plot_compare_selectivity.html'));
    assert.deepEqual(await broken('.site-nav details[open] code'),[]);
    if (width >= 980) {
      // A menu that is longer than the window scrolls by itself.
      const place = await find('.site-nav').evaluate(menu => menu.scrollTop);
      await find('.site-nav a[aria-current=page]').hover();
      await page.mouse.wheel(0, -300);
      await page.waitForFunction(place => document.querySelector('.site-nav').scrollTop < place, place);
      await page.mouse.wheel(0, 9000);
      await page.waitForFunction(() => {
        const {scrollTop, clientHeight, scrollHeight} = document.querySelector('.site-nav');
        return scrollTop + clientHeight >= scrollHeight - 1;
      });
      await page.mouse.wheel(0, 300);
      await scrollTo(await page.evaluate(() => scrollY));
      assert.equal(await page.evaluate(() => scrollY), 0);
    }
    await page.goto(url('articles/first-model.html'));
    const longest = await find('.fold-toggle').evaluateAll(all => {
      const lines = all.map(el => el.previousElementSibling.textContent.split('\n').length);
      return lines.indexOf(Math.max(...lines));
    });
    const toggle = find('.fold-toggle').nth(longest);
    const box = () => toggle.evaluate(el => {
      const {clientHeight, scrollHeight, scrollTop, tabIndex} = el.previousElementSibling;
      return {clientHeight, scrollHeight, scrollTop, tabIndex};
    });
    const folded = await box();
    assert.equal(await toggle.getAttribute('aria-expanded'),'false');
    await toggle.click();
    assert.equal(await toggle.getAttribute('aria-expanded'),'true');
    await settled();
    const opened = await box();
    assert(opened.clientHeight > folded.clientHeight && opened.clientHeight <= 440);
    assert(opened.scrollHeight > opened.clientHeight && opened.tabIndex === 0);
    await toggle.locator('xpath=preceding-sibling::*[1]').hover();
    await page.mouse.wheel(0, 120);
    await page.waitForFunction(() => document.querySelector('.opened').scrollTop > 0);
    await toggle.click();
    await settled();
    assert.deepEqual(await box(),folded);
    // Readers whose system asks for less motion get each view at once.
    await page.emulateMedia({reducedMotion:'reduce'});
    const moving = () => page.evaluate(() => document.getAnimations().length);
    await toggle.click();
    assert.deepEqual([await box(), await moving()],[opened, 0]);
    await toggle.click();
    assert.deepEqual([await box(), await moving()],[folded, 0]);
    await find('#theme-toggle').click();
    assert.deepEqual([await ground(), await moving()],['rgb(26, 26, 28)', 0]);
    await find('#theme-toggle').click();
    assert.equal(await ground(),'rgb(255, 255, 255)');
    await page.emulateMedia({reducedMotion:'no-preference'});
    assert.equal(await toggle.textContent(),'');
    assert.equal(await find('.site-nav').isVisible(), width >= 980);
    assert.equal(await find('.site-nav a[aria-current=page]').count(),1);
    assert.equal(await find('.breadcrumb a').count(),3);
    await checkSize();
    // Copying gives the code of the article, without links and results.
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
    for (const button of ['#search-open', '#search-open-small', '#theme-toggle', '.menu-toggle', '.menu-close'])
      assert(!await find(button).isVisible(), button);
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
  const runs = ['', 'zh/'].flatMap(lang => [[lang,1280],[lang,360],[lang,390,false]]);
  try {
    // From files, all windows run at the same time. A small preview server refuses that many connections.
    if (endpoint.protocol === 'file:') {
      const results = await Promise.allSettled(runs.map(settings => run(browser,...settings)));
      for (const {reason} of results) if (reason) throw reason;
    } else for (const settings of runs) await run(browser,...settings);
  } finally { await browser.close(); }
})().catch(error=>{ console.error(error); process.exitCode=1; });
