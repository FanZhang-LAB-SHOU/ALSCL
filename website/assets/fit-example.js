(() => {
  'use strict';

  const choice = document.querySelector('.fit-choice');
  if (!choice) return;
  const radios = [...choice.querySelectorAll('input[name="fit-model"]')];
  const views = document.querySelectorAll('[data-fit-view]');

  const segments = choice.querySelector('div');

  // One thumb slides below the chosen segment (fit-example.css).
  function place() {
    const label = radios.find(item => item.checked)?.closest('label');
    if (!label) return;
    segments.style.setProperty('--left', label.offsetLeft + 'px');
    segments.style.setProperty('--width', label.offsetWidth + 'px');
  }

  function select(key) {
    for (const view of views) view.hidden = view.dataset.fitView !== key;
    place();
  }

  function restore() {
    const key = new URL(location.href).searchParams.get('fit');
    const radio = radios.find(item => item.value === key) || radios.find(item => item.defaultChecked);
    radio.checked = true;
    select(radio.value);
  }

  choice.addEventListener('change', event => {
    const key = event.target.value;
    choice.classList.add('used');
    select(key);
    const url = new URL(location.href);
    if (key === 'both') url.searchParams.delete('fit');
    else url.searchParams.set('fit', key);
    try {
      history.replaceState(history.state, '', url);
    } catch {
      // Some browsers restrict query changes when opening local HTML files.
      return;
    }
    window.dispatchEvent(new Event('alscl:location'));
  });

  // Load the plots of the other choices when the reader moves to the selector.
  for (const event of ['pointerenter', 'focusin']) choice.addEventListener(event, () => {
    for (const image of document.querySelectorAll('[data-fit-view] img')) image.loading = 'eager';
  }, {once:true});
  window.addEventListener('popstate', restore);
  restore();
  choice.hidden = false;
  place();
  if ('ResizeObserver' in window) new ResizeObserver(place).observe(segments);
})();
