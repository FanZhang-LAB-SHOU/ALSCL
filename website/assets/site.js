(() => {
  'use strict';
  const zh = document.body.dataset.language === 'zh';
  const menu = document.querySelector('.menu-toggle');
  const articles = document.querySelector('.articles-dropdown');
  const closeArticles = () => { articles.open = false; };
  const navigation = document.getElementById('navigation');
  function setMenu(expanded) {
    menu.setAttribute('aria-expanded', String(expanded));
    navigation.classList.toggle('open', expanded);
    if (!expanded) closeArticles();
  }
  document.addEventListener('click', event => {
    if (!articles.contains(event.target)) closeArticles();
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
  articles.addEventListener('keydown', event => {
    if (event.key === 'Escape' && articles.open) {
      event.preventDefault();
      closeArticles();
      articles.querySelector('summary').focus();
    }
  });
  articles.addEventListener('focusout', event => {
    if (!articles.contains(event.relatedTarget)) closeArticles();
  });
  navigation.querySelectorAll('a').forEach(link => link.addEventListener('click', () => setMenu(false)));
  menu.addEventListener('click', () => setMenu(menu.getAttribute('aria-expanded') !== 'true'));
  const language = document.getElementById('language-switch');
  const updateLanguageHash = () => {
    const target = new URL(language.href);
    target.hash = window.location.hash;
    language.href = target.href;
  };
  updateLanguageHash();
  window.addEventListener('hashchange', updateLanguageHash);
  const copyStatus = document.getElementById('copy-status');
  document.querySelectorAll('.copy').forEach(button => {
    const code = button.nextElementSibling;
    const label = button.textContent;
    let timer;
    button.addEventListener('click', async () => {
      clearTimeout(timer);
      copyStatus.textContent = '';
      try {
        await navigator.clipboard.writeText(code.textContent);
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
  document.querySelectorAll('main table').forEach(table => {
    // Data tables come with their own scroll box (build.py).
    if (table.closest('.data-table-scroll')) return;
    const wrapper = document.createElement('div');
    wrapper.className = 'table-scroll';
    wrapper.tabIndex = 0;
    wrapper.setAttribute('role', 'region');
    wrapper.setAttribute('aria-label', zh ? '可横向滚动的表格' : 'Scrollable table');
    table.before(wrapper); wrapper.append(table);
  });
  if (window.katex) {
    document.querySelectorAll('.math-display, .math-inline').forEach(node => {
      katex.render(node.textContent, node, { displayMode: node.classList.contains('math-display'), throwOnError: false, strict: 'ignore' });
    });
  }
  const tocLinks = Array.from(document.querySelectorAll('.toc a'));
  if ('IntersectionObserver' in window) {
    const observer = new IntersectionObserver(entries => {
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        tocLinks.forEach(a => a.classList.toggle('active', a.hash === '#' + entry.target.id));
      }
    }, { rootMargin: '-80px 0px -65% 0px' });
    document.querySelectorAll('main h2, main h3').forEach(h => observer.observe(h));
  }
  const dialog = document.getElementById('search-dialog');
  const input = document.getElementById('search-input');
  const results = document.getElementById('search-results');
  const status = document.getElementById('search-status');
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
    if (!query) { status.textContent = zh ? '输入函数名、参数或主题。' : 'Enter a function, argument or topic.'; return; }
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
      const base = new URL(document.body.dataset.root || './', document.baseURI);
      ranked.slice(0, 20).forEach(page => {
        const a = document.createElement('a'); a.href = new URL(page.url, base).href;
        const kind = document.createElement('small'); kind.textContent = page.type;
        const title = document.createElement('strong'); title.textContent = page.title;
        const excerpt = document.createElement('p');
        const position = Math.max(0, page.textKey.indexOf(words[0]) - 45);
        excerpt.textContent = (position ? '…' : '') + page.text.slice(position, position + 170) + '…';
        a.append(kind,title,excerpt); results.append(a);
      });
    } catch {
      if (request === searchId) {
        status.textContent = zh ? '搜索暂时无法载入，请使用函数参考或文章目录。' : 'Search could not load. Browse Reference or Articles instead.';
      }
    }
  }
  function openSearch() { dialog.showModal(); input.focus(); search(); }
  document.getElementById('search-open').addEventListener('click', openSearch);
  document.getElementById('search-close').addEventListener('click', () => dialog.close());
  input.addEventListener('input', search);
  input.addEventListener('keydown', event => {
    // Enter confirms the selected character while a Chinese IME is composing.
    if (event.isComposing || event.keyCode === 229) return;
    if (event.key === 'ArrowDown') { event.preventDefault(); results.querySelector('a')?.focus(); }
    if (event.key === 'Enter') results.querySelector('a')?.click();
  });
  results.addEventListener('keydown', event => {
    if (event.key !== 'ArrowUp' && event.key !== 'ArrowDown') return;
    event.preventDefault();
    const next = event.key === 'ArrowUp' ? event.target.previousElementSibling || input : event.target.nextElementSibling;
    next?.focus();
  });
  dialog.addEventListener('click', event => { if (event.target === dialog) dialog.close(); });
  document.addEventListener('keydown', event => {
    if (event.key === '/' && !event.metaKey && !event.ctrlKey && !['INPUT','TEXTAREA','SELECT'].includes(document.activeElement.tagName) && !document.activeElement.isContentEditable && !dialog.open) {
      event.preventDefault(); openSearch();
    }
  });
})();
