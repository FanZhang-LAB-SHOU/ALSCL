(() => {
  'use strict';
  const zh = document.body.dataset.language === 'zh';
  const home = document.body.dataset.page === 'home';
  // Night mode follows the system until the reader chooses with the button. The page
  // sets the colors before the first paint (build.py). A choice that equals the
  // system is not stored, so that the page follows the system again.
  const root = document.documentElement;
  // Motion is short, and left out for readers whose system asks for less of it.
  const calm = window.matchMedia('(prefers-reduced-motion: reduce)');
  const ease = 'cubic-bezier(.22,.8,.24,1)';
  // Let the browser lead from the present view of the page to the view after `update`.
  // Site.css draws each kind of move. Returns nothing when the view changes at once.
  let moving;
  const lead = (kind, update) => {
    if (calm.matches || !document.startViewTransition) { update(); return; }
    const move = moving = document.startViewTransition(update);
    root.dataset.move = kind;
    const end = () => { if (moving === move) delete root.dataset.move; };
    move.finished.then(end, end);
    // A later move ends an earlier one before it starts. That is no error.
    move.ready.catch(() => {});
    return move;
  };
  // Between pages opened as files the browser starts a move and then gives it up with a message.
  if (window.location.protocol === 'file:') window.addEventListener('pageswap', event => event.viewTransition?.skipTransition());
  // Change the height of a box step by step, also from the middle of an earlier change.
  const slide = (box, update) => {
    const from = box.offsetHeight;
    for (const move of box.getAnimations?.() || []) move.cancel();
    update();
    const to = box.offsetHeight;
    if (calm.matches || !box.animate || from === to) return;
    const frame = height => ({height: height + 'px', maxHeight: height + 'px', overflow: 'hidden'});
    return box.animate([frame(from), frame(to)], {duration: Math.min(320, 180 + Math.abs(to - from) / 3), easing: ease});
  };
  // A dialog hides the scroll bar of the page. Its room stays, so that the text does not move.
  const openDialog = box => {
    root.style.setProperty('--scroll-bar', innerWidth - root.clientWidth + 'px');
    box.showModal();
  };
  // Icons of the buttons that this script makes, drawn like those of home.py.
  const icon = (path, size = 18) => `<svg aria-hidden="true" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="${path}"/></svg>`;
  const system = window.matchMedia('(prefers-color-scheme: dark)');
  const night = document.getElementById('theme-toggle');
  const setTheme = dark => {
    root.dataset.theme = dark ? 'dark' : 'light';
    night.setAttribute('aria-pressed', String(dark));
    document.querySelector('meta[name="theme-color"]').content = dark ? '#1a1a1c' : '#ffffff';
  };
  const stored = () => { try { return localStorage.getItem('alscl-theme'); } catch { return null; } };
  setTheme(root.dataset.theme === 'dark');
  night.addEventListener('click', () => {
    const dark = night.getAttribute('aria-pressed') !== 'true';
    // The colors change with the next picture. A second click may come before it.
    night.setAttribute('aria-pressed', String(dark));
    try {
      if (dark === system.matches) localStorage.removeItem('alscl-theme');
      else localStorage.setItem('alscl-theme', dark ? 'dark' : 'light');
    } catch { /* The choice then lasts for this page only. */ }
    // The new colors spread from the button.
    lead('night', () => setTheme(dark))?.ready.then(() => {
      const box = night.getBoundingClientRect(), x = box.x + box.width / 2, y = box.y + box.height / 2;
      const reach = Math.hypot(Math.max(x, innerWidth - x), Math.max(y, innerHeight - y));
      root.animate({clipPath: [`circle(0 at ${x}px ${y}px)`, `circle(${reach}px at ${x}px ${y}px)`]},
                   {duration: 460, easing: 'cubic-bezier(.45,0,.25,1)', pseudoElement: '::view-transition-new(root)'});
    }).catch(() => {});
  });
  system.addEventListener('change', () => { if (!stored()) setTheme(system.matches); });
  window.addEventListener('storage', () => setTheme((stored() || (system.matches ? 'dark' : 'light')) === 'dark'));

  // The menu stands beside the page. On a narrow window it is a panel over the page.
  const menu = document.querySelector('.menu-toggle');
  const navigation = document.getElementById('navigation');
  const content = document.querySelector('.content');
  const isOpen = () => menu.getAttribute('aria-expanded') === 'true';
  function setMenu(expanded) {
    menu.setAttribute('aria-expanded', String(expanded));
    navigation.classList.toggle('open', expanded);
    content.inert = expanded;
  }
  const showCurrent = () => document.querySelectorAll('.site-nav a[aria-current]').forEach(link => {
    // Keep the entry of this page in view in the menu.
    const list = link.closest('.site-nav');
    const offset = link.getBoundingClientRect().top - list.getBoundingClientRect().top;
    if (offset < 0 || offset > list.clientHeight - 60) list.scrollTop += offset - list.clientHeight / 2;
  });
  showCurrent();
  // The wheel moves the page also while the pointer rests on the menu or on the list of
  // sections. Only a list that is longer than the window keeps it (site.css).
  if ('ResizeObserver' in window) for (const list of document.querySelectorAll('.site-nav, .toc')) {
    const observer = new ResizeObserver(() => list.classList.toggle('long', list.scrollHeight > list.clientHeight + 1));
    for (const box of [list, ...list.children]) observer.observe(box);
  }
  // The next page starts with the menu at the same place (build.py).
  window.addEventListener('pagehide', () => {
    try { sessionStorage.setItem('alscl-menu', document.querySelector('.site-nav').scrollTop); } catch { /* Not kept. */ }
  });
  // Groups of the menu and other boxes slide open and closed.
  for (const summary of document.querySelectorAll('summary')) summary.addEventListener('click', event => {
    const box = summary.parentElement;
    if (calm.matches || !box.animate) return;
    event.preventDefault();
    const opens = !box.open || box.classList.contains('closing');
    const move = slide(box, () => { box.open = opens; });
    box.classList.toggle('closing', !opens);
    // The content stays visible until a closing box has reached its last height.
    box.open = true;
    const end = () => { box.open = opens; box.classList.remove('closing'); };
    if (move) move.finished.then(end, () => {}); else end();
  });
  menu.addEventListener('click', () => {
    setMenu(!isOpen());
    if (isOpen()) { showCurrent(); document.querySelector('.menu-close').focus(); }
  });
  document.querySelector('.menu-close').addEventListener('click', () => { setMenu(false); menu.focus(); });
  document.addEventListener('click', event => {
    if (isOpen() && !navigation.contains(event.target) && !menu.contains(event.target)) setMenu(false);
  });
  document.addEventListener('keydown', event => {
    if (event.key === 'Escape' && !dialog.open && isOpen()) {
      setMenu(false);
      menu.focus();
    }
  });
  navigation.querySelectorAll('a').forEach(link => link.addEventListener('click', () => setMenu(false)));
  const narrow = window.matchMedia('(max-width: 979px)');
  narrow.addEventListener('change', () => setMenu(false));

  // Chinese has no spaces between words. Mark the words of labels, so that a label
  // that needs two lines breaks between words. Site.css keeps the characters of a word
  // together; Safari then breaks at spaces and at these marks only.
  if (zh && window.Intl?.Segmenter) {
    const words = new Intl.Segmenter('zh', {granularity: 'word'});
    const labels = 'main :is(h1,h2,h3,h4,th,td:first-child,.label,.home-intro p), .toc a, .mobile-toc a, .site-nav a, .site-nav summary, .article-pagination span, #contents + ul a';
    for (const label of document.querySelectorAll(labels)) {
      if (label.closest('.data-table') || !/[\u3400-\u9fff]{2}/.test(label.textContent)) continue;
      label.classList.add('words');
      const texts = document.createTreeWalker(label, NodeFilter.SHOW_TEXT), nodes = [];
      while (texts.nextNode()) if (/[\u3400-\u9fff]/.test(texts.currentNode.data)) nodes.push(texts.currentNode);
      for (const node of nodes) {
        // A word may start a line after a Chinese word, comma or closing bracket.
        const pieces = [...words.segment(node.data)].flatMap(({segment, isWordLike}, i, all) =>
          i && isWordLike && /[\u3400-\u9fff、，；：。？！）》”’」】]$/.test(all[i - 1].segment)
            ? [document.createElement('wbr'), segment] : [segment]);
        node.replaceWith(...pieces);
      }
    }
  }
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
    const y = document.querySelector('.toolbar').getBoundingClientRect().bottom + 45;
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
  // Long results and signatures start folded. The button opens them in a box with a
  // scroll bar, so that the text below stays close. The label of the button is drawn
  // by CSS, so that it is neither copied nor found as part of the code.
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
      node.classList.toggle('opened', !folded);
      node.scrollTop = 0;
      const scrolls = !folded && node.scrollHeight > node.clientHeight + 1;
      for (const [name, value] of [['tabindex', '0'], ['role', 'region'],
                                   ['aria-label', zh ? '全部结果，可上下滚动' : 'All lines, scrollable']]) {
        if (scrolls) node.setAttribute(name, value);
        else node.removeAttribute(name);
      }
      toggle.setAttribute('aria-expanded', String(!folded));
      toggle.dataset.label = folded ? (zh ? `显示全部 ${lines} 行` : `Show all ${lines} lines`)
                                    : (zh ? '收起' : 'Show fewer lines');
      toggle.setAttribute('aria-label', toggle.dataset.label);
    };
    toggle.addEventListener('click', () => {
      const folded = !node.classList.contains('folded');
      slide(node, () => fold(folded));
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
        button.setAttribute('data-done', 'copied');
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
        button.setAttribute('data-done', '');
      }
      copyStatus.textContent = button.textContent;
      timer = setTimeout(() => {
        button.textContent = label;
        button.removeAttribute('data-done');
      }, 2400);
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
    const list = toc.querySelector('ul');
    let current, frame;
    function trackSection() {
      frame = null;
      if (!toc.getClientRects().length) return;
      const threshold = document.querySelector('.toolbar').getBoundingClientRect().bottom + 36;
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
      if (current !== next) {
        current?.removeAttribute('aria-current');
        current?.classList.remove('active');
        next?.classList.add('active');
        next?.setAttribute('aria-current', 'location');
      }
      const changed = current !== next;
      current = next;
      // One mark moves along the line to the section in view.
      list.style.setProperty('--mark', (current?.offsetTop || 0) + 'px');
      list.style.setProperty('--mark-size', (current?.offsetHeight || 0) + 'px');
      if (changed && current) {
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
    const button = (name, label, path) => {
      const node = document.createElement('button');
      node.type = 'button';
      node.className = name;
      node.setAttribute('aria-label', label);
      node.title = label;
      node.innerHTML = icon(path);
      return node;
    };
    const bar = document.createElement('div');
    bar.className = 'figure-bar';
    const steps = document.createElement('div');
    steps.className = 'figure-steps';
    const previous = button('figure-step', zh ? '上一张图（←）' : 'Previous figure (←)', 'M15 5l-7 7 7 7');
    const next = button('figure-step', zh ? '下一张图（→）' : 'Next figure (→)', 'M9 5l7 7-7 7');
    steps.append(previous, next);
    const caption = document.createElement('span');
    caption.className = 'figure-caption';
    caption.setAttribute('aria-live', 'polite');
    const count = document.createElement('small');
    count.className = 'figure-count';
    const close = button('figure-close', zh ? '关闭' : 'Close', 'M6 6l12 12M18 6 6 18');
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
      detail.innerHTML = icon('M17 10.5a6.5 6.5 0 1 1-13 0 6.5 6.5 0 1 1 13 0m-1.8 4.7 5.3 5.3M7.8 10.5h5.4' + (expanded ? '' : 'm-2.7-2.7v5.4'), 16);
      detail.append(expanded ? (zh ? '适应窗口' : 'Fit to window') : (zh ? '放大' : 'Zoom in'));
      canvas.scrollTop = canvas.scrollLeft = 0;
    };
    bar.append(steps, caption, count, original, detail, close);
    canvas.append(large);
    viewer.append(bar, canvas);
    document.body.append(viewer);
    // The figures that a reader can open now. The home page hides those of the other models.
    const shown = () => [...figures].filter(img => img.closest('.open-figure')?.getClientRects().length);
    let img;
    const show = figure => {
      img = figure;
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
      const all = shown(), i = all.indexOf(img);
      steps.hidden = count.hidden = all.length < 2;
      count.textContent = `${i + 1} / ${all.length}`;
      for (const near of [all[i - 1], all[i + 1]]) if (near) near.loading = 'eager';
    };
    const step = by => {
      const all = shown(), target = all[(all.indexOf(img) + by + all.length) % all.length];
      if (target === img) return;
      slide(canvas, () => show(target));
      if (!calm.matches) large.animate?.({opacity: [0, 1], transform: [`translateX(${by * 28}px)`, 'none']}, {duration: 240, easing: ease});
    };
    previous.addEventListener('click', () => step(-1));
    next.addEventListener('click', () => step(1));
    // The figure grows out of the page and returns to its place. A picture that is
    // still loading does not hold up the move for more than a moment.
    const fly = (from, to, update) => {
      from.style.viewTransitionName = 'figure';
      const move = lead('figure', async () => {
        from.style.viewTransitionName = '';
        to.style.viewTransitionName = 'figure';
        update();
        await Promise.race([to.decode?.().catch(() => {}), new Promise(done => setTimeout(done, 150))]);
      });
      const end = () => { from.style.viewTransitionName = to.style.viewTransitionName = ''; };
      if (move) move.finished.then(end, end); else end();
    };
    const shut = () => {
      if (!viewer.open) return;
      const link = img.closest('.open-figure');
      // After steps to other figures the page follows, so that the reader goes on from there.
      const box = link.getBoundingClientRect();
      if (box.bottom < 80 || box.top > innerHeight - 80) link.scrollIntoView({block: 'center'});
      fly(large, img, () => { viewer.close(); link.focus({preventScroll: true}); });
    };
    close.addEventListener('click', shut);
    viewer.addEventListener('cancel', event => { if (event.cancelable) { event.preventDefault(); shut(); } });
    viewer.addEventListener('click', event => { if (event.target === viewer) shut(); });
    viewer.addEventListener('keydown', event => {
      const by = {ArrowLeft: -1, ArrowRight: 1}[event.key];
      // In an enlarged figure the arrow keys move the figure.
      if (!by || event.altKey || event.metaKey || event.ctrlKey || canvas.classList.contains('expanded')) return;
      event.preventDefault();
      step(by);
    });
    // On a phone a swipe leads to the next figure as well, unless the figure is enlarged.
    let touch;
    canvas.addEventListener('touchstart', event => { touch = event.touches.length === 1 ? event.touches[0] : null; }, {passive:true});
    canvas.addEventListener('touchend', event => {
      if (!touch || canvas.classList.contains('expanded') || window.visualViewport?.scale > 1.05) return;
      const end = event.changedTouches[0], x = end.clientX - touch.clientX, y = end.clientY - touch.clientY;
      if (Math.abs(x) > 48 && Math.abs(x) > 2 * Math.abs(y)) step(x < 0 ? 1 : -1);
    }, {passive:true});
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
    for (const figure of figures) {
      const link = figure.closest('.open-figure');
      if (!link) continue;
      link.setAttribute('aria-label', (zh ? '放大图片，' : 'Enlarge figure: ') + figure.alt);
      link.setAttribute('aria-haspopup', 'dialog');
      const sign = document.createElement('span');
      sign.innerHTML = icon('M14 4h6v6M20 4l-7 7M10 20H4v-6M4 20l7-7', 17);
      sign.setAttribute('aria-hidden', 'true');
      link.append(sign);
      // The place of a figure is gray until the figure has arrived, which then comes up softly.
      if (!figure.complete || !figure.naturalWidth) {
        link.classList.add('loading');
        for (const event of ['load', 'error']) figure.addEventListener(event, () => link.classList.remove('loading'), {once:true});
      }
      link.addEventListener('click', event => {
        // Keep the gestures of the browser that open the original file in a new tab.
        if (event.metaKey || event.ctrlKey || event.altKey || event.shiftKey) return;
        event.preventDefault();
        fly(figure, large, () => { show(figure); openDialog(viewer); });
      });
    }
  }
  // Links to a section of the page and the button below glide there. A distant section
  // starts close to its place, so that the figures on the way are not loaded.
  const glide = distance => {
    if (calm.matches) return;
    const near = .7 * innerHeight;
    if (Math.abs(distance) > 2 * innerHeight) window.scrollBy({top: distance - Math.sign(distance) * near, behavior: 'instant'});
    root.style.scrollBehavior = 'smooth';
    setTimeout(() => { root.style.scrollBehavior = ''; }, 900);
  };
  document.addEventListener('click', event => {
    const link = event.target.closest?.('a[href^="#"]');
    const section = link && document.getElementById(decodeURIComponent(link.hash.slice(1)));
    if (section?.getClientRects().length && !event.metaKey && !event.ctrlKey && !event.shiftKey) glide(section.getBoundingClientRect().top);
  });
  // Leave the page's first view free of floating controls.
  const top = document.createElement('button');
  top.className = 'back-top';
  top.type = 'button';
  top.innerHTML = icon('M12 19V5m-6 6 6-6 6 6');
  top.title = zh ? '返回顶部' : 'Back to top';
  top.setAttribute('aria-label', top.title);
  top.addEventListener('click', () => {
    glide(-scrollY);
    window.scrollTo(0, 0);
    [...document.querySelectorAll('.brand')].find(link => link.getClientRects().length)?.focus({preventScroll:true});
    if (location.hash) {
      try { history.replaceState(history.state, '', location.pathname + location.search); } catch { /* file preview */ }
      updateLanguageHash();
    }
  });
  document.body.append(top);
  const footer = document.querySelector('footer');
  let place = scrollY, upward = false;
  const updateTop = () => {
    // On a narrow window the button would cover the text. It appears there when the reader
    // turns back, and at the end of the page.
    if (Math.abs(scrollY - place) > 6) { upward = scrollY < place; place = scrollY; }
    const end = scrollY + innerHeight > root.scrollHeight - 60;
    top.classList.toggle('shown', scrollY >= Math.max(640, innerHeight) && (!narrow.matches || upward || end));
    // The ring around the button shows how much of the page is read.
    top.style.setProperty('--read', Math.min(1, scrollY / (root.scrollHeight - innerHeight || 1)).toFixed(3));
    top.style.setProperty('--lift', Math.min(0, footer.getBoundingClientRect().top - innerHeight) + 'px');
    // The toolbar gets a ground of its own as soon as the text moves below it.
    root.classList.toggle('scrolled', scrollY > 4);
  };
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
    results.toggleAttribute('data-query', Boolean(query));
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
        status.textContent = zh ? '搜索暂时无法载入，请从菜单中选择页面。' : 'Search could not load. Choose a page from the menu instead.';
      }
    }
  }
  function openSearch() { setMenu(false); openDialog(dialog); input.focus(); input.select(); search(); }
  for (const id of ['search-open', 'search-open-small']) document.getElementById(id).addEventListener('click', openSearch);
  document.getElementById('search-close').addEventListener('click', () => dialog.close());
  input.addEventListener('input', search);
  input.addEventListener('keydown', event => {
    // Enter confirms the selected character while a Chinese IME is composing.
    if (event.isComposing || event.keyCode === 229) return;
    // Without this line, the first Escape only clears the text.
    if (event.key === 'Escape') { event.preventDefault(); dialog.close(); }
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
