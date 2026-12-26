(() => {
  'use strict';
  const zh = document.body.dataset.language === 'zh';
  const home = document.body.dataset.page === 'home';
  const menu = document.querySelector('.menu-toggle');
  const dropdowns = [...document.querySelectorAll('.articles-dropdown')];
  const closeDropdowns = except => dropdowns.forEach(menu => { if (menu !== except) menu.open = false; });
  const navigation = document.getElementById('navigation');
  function setMenu(expanded) {
    menu.setAttribute('aria-expanded', String(expanded));
    navigation.classList.toggle('open', expanded);
    if (!expanded) closeDropdowns();
  }
  document.addEventListener('click', event => {
    closeDropdowns(dropdowns.find(dropdown => dropdown.contains(event.target)));
    if (menu.getAttribute('aria-expanded') === 'true' && !navigation.contains(event.target) && !menu.contains(event.target)) {
      setMenu(false);
    }
  });
  document.addEventListener('keydown', event => {
    if (event.key === 'Escape' && !event.defaultPrevented && !dialog.open && menu.getAttribute('aria-expanded') === 'true') {
      setMenu(false);
      menu.focus();
    }
  });
  for (const dropdown of dropdowns) {
    dropdown.addEventListener('keydown', event => {
      if (event.key === 'Escape' && dropdown.open) {
        event.preventDefault();
        dropdown.open = false;
        dropdown.querySelector('summary').focus();
      }
    });
    dropdown.addEventListener('focusout', event => {
      if (!dropdown.contains(event.relatedTarget)) dropdown.open = false;
    });
  }
  // Keep the entry of this page in view in the list of all pages.
  document.querySelectorAll('.site-nav a[aria-current]').forEach(link => {
    const list = link.closest('.site-nav');
    const offset = link.getBoundingClientRect().top - list.getBoundingClientRect().top;
    if (offset > list.clientHeight - 60) list.scrollTop = offset - list.clientHeight / 2;
  });
  navigation.querySelectorAll('a').forEach(link => link.addEventListener('click', () => setMenu(false)));
  menu.addEventListener('click', () => setMenu(menu.getAttribute('aria-expanded') !== 'true'));
  // Two independent menus share a compact header on narrow screens.
  window.matchMedia('(max-width: 930px)').addEventListener('change', () => setMenu(false));
  document.addEventListener('focusin', event => {
    if (menu.getAttribute('aria-expanded') === 'true' && !navigation.contains(event.target) && event.target !== menu)
      setMenu(false);
  });
  const language = document.getElementById('language-switch');
  const updateLanguageHash = () => {
    const target = new URL(language.href);
    target.hash = window.location.hash;
    if (home) {
      const params = new URLSearchParams(location.search);
      for (const name of ['fit', 'year', 'metric', 'show']) {
        if (params.has(name)) target.searchParams.set(name, params.get(name));
        else target.searchParams.delete(name);
      }
    }
    language.href = target.href;
  };
  updateLanguageHash();
  for (const event of ['hashchange','popstate','alscl:location'])
    window.addEventListener(event, updateLanguageHash);
  language.addEventListener('click', () => {
    updateLanguageHash();
    if (home || !document.querySelector('.toc') || window.scrollY < 100) return;
    const y = document.querySelector('.navbar').getBoundingClientRect().bottom + 45;
    const section = [...document.querySelectorAll('main :is(h2,h3)[id]')].reverse()
      .find(h => h.getClientRects().length && h.getBoundingClientRect().top <= y);
    if (section) language.hash = section.id;
  });
  // If a remote status badge cannot load, keep the workflow link readable.
  for (const image of document.querySelectorAll('.dev-status img')) {
    const fallback = () => image.replaceWith(document.createTextNode(image.alt));
    image.addEventListener('error', fallback, {once:true});
    if (image.complete && !image.naturalWidth) fallback();
  }
  // Long results and signatures start folded. The label of the button is drawn by
  // CSS, so that it is neither copied nor found as part of the code.
  // On the home page, the first lines give the outcome of the checks.
  const folding = home ? {limit: 8, shown: 6} : {limit: 18, shown: 12};
  document.querySelectorAll('.r-output, #usage + .highlight pre').forEach((node, i) => {
    const lines = node.textContent.trimEnd().split('\n').length;
    if (lines <= folding.limit) return;
    const toggle = document.createElement('button');
    toggle.type = 'button';
    toggle.className = 'fold-toggle';
    node.id ||= 'fold-' + (i + 1);
    toggle.setAttribute('aria-controls', node.id);
    node.style.setProperty('--fold', `calc(${folding.shown} * 1lh + 12px)`);
    const fold = folded => {
      node.classList.toggle('folded', folded);
      toggle.setAttribute('aria-expanded', String(!folded));
      toggle.dataset.label = folded ? (zh ? `显示全部 ${lines} 行` : `Show all ${lines} lines`)
                                    : (zh ? '收起' : 'Show fewer lines');
      toggle.setAttribute('aria-label', toggle.dataset.label);
    };
    toggle.addEventListener('click', () => {
      const folded = !node.classList.contains('folded');
      fold(folded);
      if (folded && node.getBoundingClientRect().top < 0) node.scrollIntoView({block: 'center'});
    });
    fold(true);
    node.after(toggle);
  });
  const copyStatus = document.getElementById('copy-status');
  document.querySelectorAll('.copy').forEach(button => {
    const code = button.nextElementSibling;
    const label = button.textContent;
    let timer;
    button.addEventListener('click', async () => {
      clearTimeout(timer);
      copyStatus.textContent = '';
      try {
        // Copy the code without the recorded results.
        await navigator.clipboard.writeText(code.textContent.replace(/^#>.*\n?/gm, ''));
        button.textContent = zh ? '已复制' : 'Copied';
      } catch {
        // Local files and browsers without clipboard permission still support selection.
        const selection = window.getSelection();
        if (selection) {
          const range = document.createRange();
          range.selectNodeContents(code);
          selection.removeAllRanges();
          selection.addRange(range);
        }
        button.textContent = selection ? (zh ? '已选中，请手动复制' : 'Selected. Copy manually')
                                       : (zh ? '请选择代码复制' : 'Select code to copy');
      }
      copyStatus.textContent = button.textContent;
      timer = setTimeout(() => { button.textContent = label; }, 2400);
    });
  });
  document.querySelectorAll('.table-scroll').forEach(wrapper => {
    const table = wrapper.querySelector('table');
    const updateRegion = () => {
      const scrollable = wrapper.scrollWidth > wrapper.clientWidth + 1;
      if (scrollable) {
        wrapper.tabIndex = 0;
        wrapper.setAttribute('role', 'region');
        wrapper.setAttribute('aria-label', zh ? '可横向滚动的表格' : 'Scrollable table');
      } else {
        for (const attr of ['tabindex', 'role', 'aria-label']) wrapper.removeAttribute(attr);
      }
    };
    updateRegion();
    if ('ResizeObserver' in window) {
      const observer = new ResizeObserver(updateRegion);
      observer.observe(wrapper);
      observer.observe(table);
    }
  });
  if (window.katex) {
    document.querySelectorAll('.math-display, .math-inline').forEach(node => {
      katex.render(node.textContent, node, { displayMode: node.classList.contains('math-display'), throwOnError: false, strict: 'ignore' });
    });
  }
  const mobileToc = document.querySelector('.mobile-toc');
  if (mobileToc) {
    mobileToc.querySelectorAll('a').forEach(link => link.addEventListener('click', () => {
      mobileToc.open = false;
    }));
  }
  const toc = document.querySelector('.toc');
  if (toc) {
    const sections = Array.from(toc.querySelectorAll('a'), link => ({
      link, heading: document.getElementById(decodeURIComponent(link.hash.slice(1)))
    })).filter(item => item.heading);
    let current, frame;
    function trackSection() {
      frame = null;
      if (!toc.getClientRects().length) return;
      const threshold = document.querySelector('.navbar').getBoundingClientRect().bottom + 36;
      let next;
      const visible = sections.filter(({heading}) => !heading.hidden);
      for (const {link, heading} of visible) {
        if (heading.getBoundingClientRect().top > threshold) break;
        next = link;
      }
      // Near the end of a page the browser cannot always align a linked
      // heading with the top. Keep a visible target selected in that case.
      if (window.scrollY > 0 && window.scrollY + innerHeight >= document.documentElement.scrollHeight - 1) {
        const target = visible.find(({link, heading}) =>
          link.hash === location.hash && heading.getBoundingClientRect().top >= threshold - 5);
        next = (target || visible[visible.length - 1])?.link;
      }
      if (current === next) return;
      if (current) {
        current.removeAttribute('aria-current');
        current.classList.remove('active');
      }
      current = next;
      if (current) {
        current.classList.add('active');
        current.setAttribute('aria-current', 'location');
        const linkBox = current.getBoundingClientRect(), box = toc.getBoundingClientRect();
        if (linkBox.top < box.top) toc.scrollTop += linkBox.top - box.top;
        if (linkBox.bottom > box.bottom) toc.scrollTop += linkBox.bottom - box.bottom;
      }
    }
    const schedule = () => { if (!frame) frame = requestAnimationFrame(trackSection); };
    for (const event of ['scroll', 'resize', 'load', 'hashchange']) window.addEventListener(event, schedule);
    if ('ResizeObserver' in window) new ResizeObserver(schedule).observe(document.querySelector('main'));
    schedule();
  }
  const dialog = document.getElementById('search-dialog');
  const figures = document.querySelectorAll('main img[src*="assets/manual/figures/"]');
  if (figures.length) {
    const viewer = document.createElement('dialog');
    viewer.className = 'figure-viewer';
    viewer.setAttribute('aria-label', zh ? '查看大图' : 'Figure viewer');
    const bar = document.createElement('div');
    const caption = document.createElement('span');
    const close = document.createElement('button');
    close.className = 'figure-close';
    close.type = 'button';
    close.textContent = '×';
    close.setAttribute('aria-label', zh ? '关闭' : 'Close');
    const detail = document.createElement('button');
    detail.type = 'button';
    detail.className = 'figure-size';
    detail.autofocus = true;
    const original = document.createElement('a');
    original.className = 'figure-original';
    original.target = '_blank';
    const canvas = document.createElement('div');
    canvas.className = 'figure-canvas';
    canvas.tabIndex = 0;
    const large = document.createElement('img');
    const zoom = expanded => {
      canvas.classList.toggle('expanded', expanded);
      detail.textContent = expanded ? (zh ? '适应窗口' : 'Fit to window') : (zh ? '放大' : 'Zoom in');
      canvas.scrollTop = canvas.scrollLeft = 0;
    };
    bar.append(caption,original,detail,close);
    canvas.append(large);
    viewer.append(bar,canvas);
    document.body.append(viewer);
    close.addEventListener('click', () => viewer.close());
    viewer.addEventListener('click', event => { if (event.target === viewer) viewer.close(); });
    const toggle = () => zoom(!canvas.classList.contains('expanded'));
    detail.addEventListener('click', toggle);
    large.addEventListener('click', toggle);
    // Load the figures of the next screens ahead of the reader, the nearest first.
    // Two at a time leave the connection free for a figure that is already in view.
    let loading = 0;
    const loadAhead = () => {
      for (const img of figures) {
        if (loading === 2) return;
        if (img.loading !== 'lazy') continue;
        const box = img.getBoundingClientRect();
        if (!box.width || box.bottom < 0 || box.top > 6 * innerHeight) continue;
        img.loading = 'eager';
        if (img.complete && img.naturalWidth) continue;
        loading += 1;
        const settled = () => {
          img.removeEventListener('load', settled);
          img.removeEventListener('error', settled);
          loading -= 1;
          loadAhead();
        };
        img.addEventListener('load', settled);
        img.addEventListener('error', settled);
      }
    };
    window.addEventListener('load', loadAhead);
    window.addEventListener('scroll', loadAhead, {passive:true});
    for (const img of figures) {
      // Preserve normal link handling for unrelated destinations, and the
      // browser's open-in-new-tab gesture on links to the original file.
      const open = img.closest('.open-figure');
      if (!open) continue;
      open.setAttribute('aria-label', (zh ? '放大图片，' : 'Enlarge figure: ') + img.alt);
      open.setAttribute('aria-haspopup','dialog');
      const sign = document.createElement('span');
      sign.textContent = '⤢';
      sign.setAttribute('aria-hidden', 'true');
      open.append(sign);
      open.addEventListener('click', event => {
        if (event.metaKey || event.ctrlKey || event.altKey || event.shiftKey) return;
        event.preventDefault();
        caption.textContent = large.alt = img.alt;
        // Show the copy from the page at once. The original replaces it when loaded.
        large.style.setProperty('--ratio', img.getAttribute('width') / img.getAttribute('height'));
        large.src = img.currentSrc || img.src;
        const full = new Image();
        full.addEventListener('load', () => { if (original.href === full.src) large.src = full.src; });
        original.href = full.src = img.src;
        original.textContent = zh ? '原图' : 'Original';
        const size = document.createElement('small');
        size.textContent = 'PNG, ' + img.dataset.size;
        original.append(' ', size);
        zoom(false);
        viewer.showModal();
      });
    }
  }
  // Leave the page's first view free of floating controls.
  const top = document.createElement('button');
  top.className = 'back-top';
  top.type = 'button';
  top.textContent = '↑';
  top.hidden = true;
  top.title = zh ? '返回顶部' : 'Back to top';
  top.setAttribute('aria-label', top.title);
  top.addEventListener('click', () => {
    window.scrollTo(0, 0);
    document.querySelector('.brand a').focus({preventScroll:true});
    if (location.hash) {
      try { history.replaceState(history.state, '', location.pathname + location.search); } catch { /* file preview */ }
      updateLanguageHash();
    }
  });
  document.body.append(top);
  const updateTop = () => { top.hidden = scrollY < Math.max(640, innerHeight); };
  window.addEventListener('scroll', updateTop, {passive:true});
  updateTop();
  const input = document.getElementById('search-input');
  const results = document.getElementById('search-results');
  const status = document.getElementById('search-status');
  const base = new URL(document.body.dataset.root || './', document.baseURI);
  function suggestions() {
    status.textContent = zh ? '常用入口' : 'Quick links';
    const links = [
      ['articles/getting-started.html', zh ? '安装并拟合第一个模型' : 'Install ALSCL and fit your first model'],
      ['articles/case-fit-survey.html', zh ? '拟合自己的调查数据' : 'Fit your own survey data'],
      ['reference/index.html', zh ? '按任务查找函数' : 'Find a function by task'],
      ['articles/case-model-validation.html', zh ? '模拟和后向预报检验' : 'Simulation and prediction checks']
    ];
    for (const [path, title] of links) {
      const a = document.createElement('a');
      a.href = new URL(path, base).href;
      a.textContent = title;
      results.append(a);
    }
  }
  function highlight(el, text, words) {
    const pattern = words.map(w => w.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|');
    for (const [i, part] of text.split(new RegExp('(' + pattern + ')', 'ig')).entries()) {
      if (i % 2 === 0) el.append(part);
      else {
        const mark = document.createElement('mark');
        mark.textContent = part;
        el.append(mark);
      }
    }
  }
  let indexPromise;
  let searchId = 0;
  const loadIndex = () => {
    const url = new URL(document.body.dataset.search, document.baseURI);
    if (url.protocol !== 'file:') {
      return fetch(url, { cache: 'no-cache' }).then(response => {
        if (!response.ok) throw new Error('Search unavailable');
        return response.json();
      });
    }
    return new Promise((resolve, reject) => {
      const script = document.createElement('script');
      script.src = new URL('search.js', url).href;
      script.onload = () => {
        if (Array.isArray(window.alsclSearchIndex)) resolve(window.alsclSearchIndex);
        else reject(new Error('Invalid search index'));
        script.remove();
      };
      script.onerror = () => { script.remove(); reject(new Error('Search unavailable')); };
      document.head.append(script);
    });
  };
  const index = () => indexPromise || (indexPromise = loadIndex()
    .then(pages => pages.map(page => ({ ...page, titleKey: page.title.toLowerCase(), textKey: page.text.toLowerCase() })))
    .catch(error => { indexPromise = null; throw error; }));
  async function search() {
    const request = ++searchId;
    const query = input.value.trim().toLowerCase();
    results.replaceChildren();
    if (!query) { suggestions(); return; }
    status.textContent = zh ? '正在搜索…' : 'Searching…';
    try {
      const data = await index();
      if (request !== searchId) return;
      const words = query.split(/\s+/);
      const ranked = data.map(page => {
        const { titleKey: title, textKey: text } = page;
        if (!words.every(word => title.includes(word) || text.includes(word))) return null;
        const score = (title === query || title === query + '()' ? 100 : 0) + words.reduce((n,w) => n + (title.includes(w) ? 15 : 1), 0);
        return { ...page, score };
      }).filter(Boolean).sort((a,b) => b.score - a.score);
      const count = ranked.length;
      if (count > 20) status.textContent = zh ? `共 ${count} 条结果，显示前 20 条` : `Showing the first 20 of ${count} results`;
      else if (count > 0) status.textContent = zh ? `找到 ${count} 条相关结果` : (count === 1 ? '1 result' : `${count} results`);
      else status.textContent = zh ? '没有找到结果，请尝试其他关键词。' : 'No results. Try a function name or another topic.';

      ranked.slice(0, 20).forEach(page => {
        const a = document.createElement('a'); a.href = new URL(page.url, base).href;
        const kind = document.createElement('small'); kind.textContent = page.type;
        const title = document.createElement('strong'); highlight(title, page.title, words);
        const excerpt = document.createElement('p');
        const position = Math.max(0, page.textKey.indexOf(words[0]) - 45);
        highlight(excerpt, (position ? '…' : '') + page.text.slice(position, position + 170) + (page.text.length > position + 170 ? '…' : ''), words);
        a.append(kind,title,excerpt); results.append(a);
      });
    } catch {
      if (request === searchId) {
        status.textContent = zh ? '搜索暂时无法载入，请使用函数参考或教程菜单。' : 'Search could not load. Browse Reference or Guides instead.';
      }
    }
  }
  function openSearch() { setMenu(false); dialog.showModal(); input.focus(); input.select(); search(); }
  document.getElementById('search-open').addEventListener('click', openSearch);
  document.getElementById('search-close').addEventListener('click', () => dialog.close());
  input.addEventListener('input', search);
  input.addEventListener('keydown', event => {
    // Enter confirms the selected character while a Chinese IME is composing.
    if (event.isComposing || event.keyCode === 229) return;
    if (event.key === 'ArrowDown') { event.preventDefault(); results.querySelector('a')?.focus(); }
    if (event.key === 'Enter' && input.value.trim()) results.querySelector('a')?.click();
  });
  results.addEventListener('keydown', event => {
    if (event.key !== 'ArrowUp' && event.key !== 'ArrowDown') return;
    event.preventDefault();
    const next = event.key === 'ArrowUp' ? event.target.previousElementSibling || input : event.target.nextElementSibling;
    next?.focus();
  });
  dialog.addEventListener('click', event => { if (event.target === dialog) dialog.close(); });
  document.addEventListener('keydown', event => {
    if (!event.isComposing && !event.altKey && ((event.key === '/' && !event.metaKey && !event.ctrlKey) || ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === 'k')) && !['INPUT','TEXTAREA','SELECT'].includes(document.activeElement.tagName) && !document.activeElement.isContentEditable && !document.querySelector('dialog[open]')) {
      event.preventDefault(); openSearch();
    }
  });
})();
