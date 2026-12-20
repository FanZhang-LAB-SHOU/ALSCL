// Inspect the precomputed YTF fits. No fitting, user data or network access.
(() => {
  'use strict';
  const card = document.querySelector('[data-ytf]');
  if (!card) return;
  const {years, series} = JSON.parse(card.dataset.ytf);
  const metric = card.querySelector('#metric');
  const plot = card.querySelector('.plot');
  const svg = plot.querySelector('svg');
  const readout = card.querySelector('.year-pick span');
  const [prev, next] = card.querySelectorAll('.year-pick button');
  const buttons = [...card.querySelectorAll('[data-series]')];
  const last = years.length - 1;
  let index = last;
  let left, step, selected, scale;
  const label = button => button.firstElementChild.nextSibling.textContent;
  const active = button => button.getAttribute('aria-pressed') === 'true';
  const color = {ACL: '#002b5f', ALSCL: '#eb5c24', truth: '#41494c'};
  const x = i => left + i * step;
  const y = value => scale.bottom - value * scale.unit;
  function shape(parent, name, attrs, text) {
    const node = document.createElementNS('http://www.w3.org/2000/svg', name);
    for (const [key, value] of Object.entries(attrs)) node.setAttribute(key, value);
    if (text !== undefined) node.textContent = text;
    parent.append(node);
    return node;
  }
  // Share a selected year, not transient hover positions, with the translated page.
  function save() {
    const url = new URL(location.href);
    url.searchParams.set('metric', metric.value);
    url.searchParams.set('year', years[index]);
    const visible = buttons.filter(active).map(b => b.dataset.series);
    if (visible.length === buttons.length) url.searchParams.delete('show');
    else url.searchParams.set('show', visible.join(','));
    try { history.replaceState(history.state, '', url); } catch { /* Local preview. */ }
    window.dispatchEvent(new Event('alscl:location'));
  }
  function point(i) {
    if (!selected) return;
    const year = years[i];
    readout.textContent = year;
    prev.disabled = i === 0;
    next.disabled = i === last;
    selected.replaceChildren();
    const utterance = [year, metric.selectedOptions[0].textContent];
    shape(selected, 'line', {x1:x(i), x2:x(i), y1:5, y2:scale.bottom, stroke:'#9bb0b8', 'stroke-dasharray':'3 4'});
    for (const button of buttons) {
      const key = button.dataset.series;
      const value = series[metric.value][key][i];
      const shown = active(button);
      button.querySelector('b').textContent = shown ? value.toFixed(1) : '—';
      if (!shown) continue;
      utterance.push(label(button) + ' ' + value.toFixed(1));
      const coords = {cx:x(i), cy:y(value)};
      shape(selected, 'circle', {...coords, r:key === 'truth' ? 3 : 4.5, fill:color[key], stroke:'white', 'stroke-width':1.5});
    }
    plot.setAttribute('aria-valuenow', year);
    plot.setAttribute('aria-valuetext', utterance.join(', '));
  }
  function draw() {
    const {width, height} = plot.getBoundingClientRect();
    if (!width || !height) return;
    left = 33;
    step = (width - left - 17) / last;
    const data = series[metric.value];
    const only = buttons.filter(active).length === 1;
    for (const button of buttons) {
      button.setAttribute('aria-disabled', String(only && active(button)));
    }
    // Keep zero, axis limits and year spacing fixed when hiding a series.
    const top = Math.max(...Object.values(data).flat());
    const raw = top / 4;
    const base = 10 ** Math.floor(Math.log10(raw));
    const unit = [1, 1.5, 2, 2.5, 3, 4, 5, 6, 8, 10].find(n => n * base >= raw) * base;
    scale = {bottom:height - 25, unit:(height - 34)/(unit * 4)};
    svg.replaceChildren();
    shape(svg,'path',{d:'M' + left + ' 8 V' + scale.bottom + ' H' + x(last), stroke:'#bcced5', fill:'none'});
    for (let i=0; i<=4; i++) {
      shape(svg,'text',{x:left-9,y:y(unit*i)+4,'text-anchor':'end'},unit*i);
    }
    const ticks = width < 345 ? 3 : 4;
    for (let i=0; i<=ticks; i++) {
      const j = Math.min(last, Math.round(i*years.length/ticks));
      shape(svg,'text',{x:x(j),y:height-5,'text-anchor':'middle'},years[j]);
    }
    for (const button of buttons.filter(active)) {
      const key = button.dataset.series;
      const points = data[key].map((v,i) => x(i)+','+y(v)).join(' ');
      shape(svg, 'polyline', {points, fill:'none', stroke:color[key], 'stroke-linejoin':'round',
        'stroke-linecap':'round', 'stroke-width':key === 'truth' ? 1.7 : 2.7,
        'stroke-dasharray':key === 'truth' ? '5 5' : 'none'});
    }
    selected = shape(svg,'g',{});
    point(index);
  }
  function choose(i) {
    index = Math.min(last, Math.max(0,i));
    point(index);
    save();
  }
  function restore() {
    const query = new URLSearchParams(location.search);
    const key = query.get('metric');
    metric.value = Object.hasOwn(series, key) ? key : 'SSB';
    const at = years.indexOf(Number(query.get('year')));
    index = at < 0 ? last : at;
    const show = (query.get('show') || '').split(',');
    const valid = buttons.some(b => show.includes(b.dataset.series));
    for (const b of buttons) b.setAttribute('aria-pressed', String(!valid || show.includes(b.dataset.series)));
    card.hidden = false;
    draw();
  }
  const nearest = event => Math.max(0, Math.min(last,
    Math.round((event.clientX - plot.getBoundingClientRect().left - left) / step)));
  plot.addEventListener('pointermove', event => {
    if (event.pointerType === 'mouse') point(nearest(event));
  });
  plot.addEventListener('pointerleave', () => point(index));
  plot.addEventListener('click', event => choose(nearest(event)));
  plot.addEventListener('keydown', event => {
    const steps = {ArrowRight:index+1, ArrowUp:index+1, ArrowLeft:index-1, ArrowDown:index-1, Home:0, End:last};
    if (Object.hasOwn(steps, event.key)) {
      event.preventDefault();
      choose(steps[event.key]);
    }
  });
  prev.addEventListener('click', () => choose(index-1));
  next.addEventListener('click', () => choose(index+1));
  metric.addEventListener('change', () => {draw(); save();});
  buttons.forEach(button => button.addEventListener('click', () => {
    if (button.getAttribute('aria-disabled') === 'true') return;
    button.setAttribute('aria-pressed',String(!active(button)));
    draw();
    save();
  }));
  card.querySelector('.download').addEventListener('click', () => {
    const rows = [['Year','Quantity','ACL','ALSCL','Simulated']];
    for (const [key, values] of Object.entries(series)) {
      years.forEach((year,i) => rows.push([year,key,values.ACL[i],values.ALSCL[i],values.truth[i]]));
    }
    const file = new Blob([rows.map(r => r.join(',')).join('\r\n')+'\r\n'], {type:'text/csv;charset=utf-8'});
    const a = document.createElement('a');
    a.href = URL.createObjectURL(file);
    a.download = 'ALSCL-YTF-example.csv';
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href), 30000);
  });
  restore();
  if ('ResizeObserver' in window) new ResizeObserver(draw).observe(plot);
  else window.addEventListener('resize', draw);
  window.addEventListener('popstate',restore);
})();
