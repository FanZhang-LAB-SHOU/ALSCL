// Filter the generated tables in place so links, headings and no-JS pages
// use the same function list. The separate Datasets section stays available.
(() => {
  'use strict';
  const tables = [...document.querySelectorAll('main .reference-index')];
  if (!tables.length) return;
  const zh = document.body.dataset.language === 'zh';
  const normalize = value => value.normalize('NFKC').toLowerCase().replace(/\(\s*\)/g, '').trim();
  const groups = tables.map(table => {
    const box = table.closest('.table-scroll');
    const heading = box.previousElementSibling;
    const links = document.querySelectorAll(`.toc a[href="#${heading.id}"], .mobile-toc a[href="#${heading.id}"]`);
    const rows = [...table.rows].map(row => ({
      row, link: row.querySelector('a'),
      text: normalize([heading.textContent, ...[...row.cells].map(c => c.textContent)].join(' '))
    }));
    return {heading, box, links, rows};
  });
  const total = groups.reduce((n, group) => n + group.rows.length, 0);
  const controls = document.createElement('div');
  controls.className = 'reference-controls';
  controls.setAttribute('role', 'search');
  controls.setAttribute('aria-label', zh ? '筛选函数' : 'Filter functions');
  controls.innerHTML = `
    <label class="reference-query">
      <span class="sr-only">${zh ? '按函数名或说明筛选' : 'Filter by function name or description'}</span>
      <svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round">
        <circle cx="10.5" cy="10.5" r="7"/><path d="m16 16 5 5"/>
      </svg>
      <input id="reference-filter" type="search" autocomplete="off" spellcheck="false"
        placeholder="${zh ? '搜索函数名或说明' : 'Search names or descriptions'}">
    </label>
    <select id="reference-task" aria-label="${zh ? '按任务筛选' : 'Filter by task'}">
      <option value="">${zh ? '全部任务' : 'All tasks'}</option>
    </select>
    <div class="reference-feedback">
      <span id="reference-count" role="status" aria-atomic="true"></span>
      <button type="button" id="reference-clear">${zh ? '清除筛选' : 'Reset filters'}</button>
    </div>`;
  const input = controls.querySelector('input');
  const task = controls.querySelector('select');
  const count = controls.querySelector('#reference-count');
  const reset = controls.querySelector('button');
  for (const {heading} of groups) task.add(new Option(heading.textContent, heading.id));
  groups[0].heading.before(controls);

  const language = document.getElementById('language-switch');
  let first;
  function filter() {
    const query = normalize(input.value);
    const terms = query ? query.split(/\s+/) : [];
    let matches = 0;
    first = null;
    for (const {heading, box, links, rows} of groups) {
      const included = !task.value || task.value === heading.id;
      const before = matches;
      for (const {row, text, link} of rows) {
        row.hidden = !included || !terms.every(term => text.includes(term));
        if (!row.hidden) {
          matches++;
          if (!first || normalize(link.textContent) === query) first = link;
        }
      }
      heading.hidden = box.hidden = matches === before;
      for (const link of links) link.closest('li').hidden = box.hidden;
    }
    reset.hidden = !task.value && !input.value;
    count.textContent = zh ? `显示 ${matches} / ${total} 个函数` : `${matches} of ${total} functions`;
    if (!matches) {
      count.textContent = zh ? '没有匹配的函数。请尝试其他关键词或任务。'
                               : 'No matching functions. Try another name or task.';
    }
  }

  // Keep a filtered view shareable without creating a history entry per key.
  function update(changed) {
    filter();
    const url = new URL(location.href);
    if (changed) url.hash = '';
    for (const target of [url, new URL(language.href)]) {
      for (const [key, value] of [['q', input.value.trim()], ['task', task.value]]) {
        if (value) target.searchParams.set(key, value);
        else target.searchParams.delete(key);
      }
      if (target !== url) {
        target.hash = url.hash;
        language.href = target.href;
      }
    }
    if (changed && url.href !== location.href) {
      // Some browsers disallow URL changes on local file previews.
      try { history.replaceState(history.state, '', url); } catch { /* Keep filtering locally. */ }
    }
  }
  const params = new URLSearchParams(location.search);
  input.value = params.get('q') || '';
  task.value = params.get('task') || '';
  if (task.selectedIndex < 0) task.selectedIndex = 0;
  update(false);
  input.addEventListener('input', event => {
    if (!event.isComposing) update(true);
  });
  input.addEventListener('compositionend', () => update(true));
  task.addEventListener('change', () => update(true));
  reset.addEventListener('click', () => {
    input.value = task.value = '';
    update(true);
    input.focus();
  });
  input.addEventListener('keydown', event => {
    if (event.isComposing || event.keyCode === 229) return;
    if (event.key === 'Escape' && !reset.hidden) {
      event.preventDefault();
      reset.click();
    }
    if (first && event.key === 'ArrowDown') {
      event.preventDefault();
      first.focus();
    }
    if (first && event.key === 'Enter' && input.value.trim()) {
      event.preventDefault();
      first.click();
    }
  });
})();
