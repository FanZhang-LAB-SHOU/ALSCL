// Exercise the generated script and search indexes with a small DOM fixture.
// Run from the project root after website/build.py. No network or npm packages.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const site = fs.readFileSync('_site/assets/site.js', 'utf8');

function element() {
  return {
    children: [], listeners: {}, style: { setProperty() {} }, classList: { toggle() {} },
    setAttribute(key, val) { this[key] = String(val); },
    getAttribute(key) { return this[key]; },
    toggleAttribute(key, on) { this[key] = on; },
    getClientRects() { return []; },
    getBoundingClientRect() { return { top: 0 }; },
    append(...args) { this.children.push(...args); },
    replaceChildren(...args) { this.children = args; },
    addEventListener(type, fn) { (this.listeners[type] ??= []).push(fn); },
    emit(type, event) { return Promise.all(this.listeners[type].map(fn => fn(event))); },
    querySelector() { return element(); },
    querySelectorAll() { return []; },
    remove() {}, focus() {}
  };
}

async function check(lang, offline, missing = false) {
  const subdir = lang === 'zh' ? 'zh/' : '';
  const root = (offline ? 'file:///tmp/ALSCL/' : 'https://example.org/ALSCL/') + subdir;
  const dir = '_site/' + subdir;
  const page = missing ? '404.html' : 'articles/first-model.html';
  const html = fs.readFileSync(dir + page, 'utf8');
  const dataset = Object.fromEntries(Array.from(
    html.matchAll(/data-(language|root|search)="([^"]*)"/g), m => [m[1], m[2]]));
  const elements = {};
  const get = id => elements[id] ??= element();
  get('language-switch').href = root;
  const code = element(), sample = element(), menu = get('.menu-toggle');
  const navigation = get('navigation'), content = get('.content'), stored = {}, system = element();
  const source = 'a <- run_acl(x)\n  x$data.CatL\n';
  code.textContent = source;
  sample.nextElementSibling = code;
  sample.textContent = lang === 'zh' ? '复制' : 'Copy';
  let copied, selected, clicked, focused, expanded;
  const selection = { removeAllRanges() {}, addRange(range) { selected = range.target; } };
  const clipboard = { async writeText(value) { copied = value; } };
  menu.setAttribute = (key, value) => { menu[key] = value; };
  menu.getAttribute = key => menu[key];
  for (const node of [menu, navigation]) node.contains = other => other === node;
  system.matches = false;
  navigation.classList = { toggle(key, value) { expanded = value; } };
  const document = {
    ...element(), baseURI: root + page, body: { ...element(), dataset },
    documentElement: { dataset: { theme: 'light' }, classList: { toggle() {} } },
    createTextNode: textContent => ({textContent}),
    getElementById: get, querySelector: get, createElement: element, head: element(),
    createRange: () => ({ selectNodeContents(el) { this.target = el; } }),
    querySelectorAll(selector) { return selector === '.copy' ? [sample] : []; }
  };
  let loads = 0;
  const context = vm.createContext({
    scrollY: 0, innerHeight: 800, requestAnimationFrame(fn) { fn(); return 1; },
    document, URL, navigator: { clipboard }, setTimeout() { return 1; }, clearTimeout() {},
    localStorage: {
      getItem: key => stored[key] ?? null, setItem(key, value) { stored[key] = value; }, removeItem(key) { delete stored[key]; }
    },
    window: { ...element(), matchMedia: query => query.includes('color') ? system : element(), location: new URL(document.baseURI), getSelection: () => selection },
    async fetch(url, options) {
      assert.equal(offline, false);
      assert.equal(url.href, root + 'search.json');
      assert.equal(options.cache, 'no-cache');
      loads++;
      return { ok: true, json: () => JSON.parse(fs.readFileSync(dir + 'search.json', 'utf8')) };
    }
  });
  document.head.append = script => {
    assert.equal(offline, true);
    assert.equal(script.src, root + 'search.js');
    loads++;
    vm.runInContext(fs.readFileSync(dir + 'search.js', 'utf8'), context);
    script.onload();
  };
  vm.runInContext(site, context);
  await sample.emit('click');
  assert.equal(copied, source);
  assert.equal(get('copy-status').textContent, lang === 'zh' ? '已复制' : 'Copied');
  clipboard.writeText = async () => { throw Error('blocked'); };
  await sample.emit('click');
  assert.equal(selected, code);
  assert.match(get('copy-status').textContent, /Selected|已选中/);
  await menu.emit('click');
  assert.equal(expanded, true);
  assert.equal(content.inert, true);
  await document.emit('click', { target: code });
  assert.equal(expanded, false);
  assert.equal(content.inert, false);
  assert.equal(menu['aria-expanded'], 'false');

  // Night mode follows the system. Only a choice that differs from it is stored.
  const night = get('theme-toggle'), shown = document.documentElement.dataset;
  const setSystem = dark => { system.matches = dark; return system.emit('change'); };
  await setSystem(true);
  assert.equal(shown.theme, 'dark');
  await setSystem(false);
  assert.equal(shown.theme, 'light');
  await night.emit('click');
  assert.deepEqual([shown.theme, night['aria-pressed'], stored['alscl-theme']], ['dark', 'true', 'dark']);
  await setSystem(true);
  await setSystem(false);
  assert.equal(shown.theme, 'dark');
  await night.emit('click');
  assert.deepEqual([shown.theme, night['aria-pressed'], stored['alscl-theme']], ['light', 'false', undefined]);

  const input = get('search-input'), results = get('search-results'), status = get('search-status');
  const run = value => { input.value = value; return input.emit('input'); };
  await run('');
  assert.equal(loads, 0);
  assert.equal(results['data-query'], false);
  assert.equal(results.children.length, 4);
  assert.equal(results.children[0].href, root + 'articles/getting-started.html');
  await run('read_survey_csv');
  assert.equal(results.children[0].href, root + 'reference/read_survey_csv.html');
  // Enter opens the first result, which is marked while there is a query.
  assert.equal(results['data-query'], true);
  await Promise.all([run('read_survey_csv'), run('check_fit'), run('read_survey_csv')]);
  assert.equal(results.children.length, new Set(results.children.map(a => a.href)).size);
  await run('library(ALSCL)');
  assert.equal(results.children.length, 20);
  assert.match(status.textContent, /20/);
  await run('x$data.CatL');
  assert.ok(results.children.some(a => a.children[2].children.some(
    piece => piece.textContent?.toLowerCase() === 'x$data.catl')));
  assert.ok(results.children.length >= 2);
  assert.ok(results.children.every(a => a.href.startsWith(root) && !a.href.includes('404.html')));
  const [first, second] = results.children;
  first.click = () => { clicked = true; };
  for (const node of [first, second, input]) node.focus = () => { focused = node; };
  first.nextElementSibling = second;
  second.previousElementSibling = first;
  results.querySelector = () => first;
  await input.emit('keydown', { key: 'Enter', isComposing: true });
  await input.emit('keydown', { key: 'Enter', keyCode: 229 });
  assert.ok(!clicked);
  await input.emit('keydown', { key: 'Enter' });
  assert.ok(clicked);
  await input.emit('keydown', { key: 'ArrowDown', preventDefault() {} });
  assert.equal(focused, first);
  await results.emit('keydown', { key: 'ArrowDown', target: first, preventDefault() {} });
  assert.equal(focused, second);
  await results.emit('keydown', { key: 'ArrowUp', target: first, preventDefault() {} });
  assert.equal(focused, input);
  await Promise.all([run('run_acl'), run('check_alscl_data')]);
  assert.equal(results.children[0].href, root + 'reference/check_alscl_data.html');
  await run('nonexistentword5656');
  assert.equal(results.children.length, 0);
  assert.match(status.textContent, /No results|没有找到结果/);
  assert.equal(loads, 1);
  console.log('PASS', lang, offline ? 'file' : 'https', page);
}

async function main() {
  for (const lang of ['en', 'zh']) {
    await check(lang, true);
    await check(lang, false);
    await check(lang, false, true);
  }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
