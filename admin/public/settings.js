import { store, el, changed, text } from './ui.js';

let root;

export function render(container) {
  root = container;
  draw();
}

function label(d) {
  return d.label ? text(d.label, d.key) : d.key;
}

function choiceText(c) {
  return c.label ? text(c.label, c.value) : c.text || c.value;
}

const NONE = '"__none__"';

function offSwitch(d) {
  return d.offKey ? store.data.defaults.find(x => x.key === d.offKey) : null;
}

function control(d) {
  const set = value => { d.value = value; changed(); };
  const off = offSwitch(d);
  if (off && d.choices) {
    const options = [el('option', { value: NONE }, text(d.offLabel, 'None'))]
      .concat(d.choices.map(c => el('option', { value: JSON.stringify(c.value) }, choiceText(c))));
    const select = el('select', { style: { minWidth: '180px' } }, options);
    select.value = off.value ? JSON.stringify(d.value) : NONE;
    select.addEventListener('change', () => {
      off.value = select.value !== NONE;
      if (off.value) d.value = JSON.parse(select.value);
      changed();
    });
    return select;
  }
  if (typeof d.value === 'boolean') {
    const box = el('input', { type: 'checkbox', checked: d.value });
    box.addEventListener('change', () => set(box.checked));
    return el('label', { class: 'switch' }, box, el('span'));
  }
  if (d.choices) {
    const select = el('select', { style: { minWidth: '180px' } }, d.choices.map(c => el('option', { value: JSON.stringify(c.value) }, choiceText(c))));
    select.value = JSON.stringify(d.value);
    select.addEventListener('change', () => set(JSON.parse(select.value)));
    return select;
  }
  if (d.color) {
    const hex = el('span', { class: 'small muted', style: { width: '60px' } }, d.value);
    const color = el('input', { type: 'color', value: '#' + d.value, style: { width: '46px', height: '30px', padding: '0' } });
    color.addEventListener('input', () => { const v = color.value.slice(1).toUpperCase(); hex.textContent = v; set(v); });
    return el('span', { class: 'row' }, color, hex);
  }
  if (typeof d.value === 'number' && d.min !== undefined) {
    const shown = el('span', { class: 'small', style: { width: '54px', textAlign: 'right' } }, d.value + (d.unit || ''));
    const range = el('input', { type: 'range', min: d.min, max: d.max, step: d.step || 1, value: String(d.value), style: { width: '180px' } });
    range.addEventListener('input', () => { const v = Number(range.value); shown.textContent = v + (d.unit || ''); set(v); });
    return el('span', { class: 'row' }, range, shown);
  }
  if (typeof d.value === 'number') {
    const input = el('input', { type: 'number', value: String(d.value), style: { width: '110px' } });
    input.addEventListener('change', () => { if (input.value !== '' && !Number.isNaN(Number(input.value))) set(Number(input.value)); });
    return input;
  }
  if (typeof d.value === 'string') {
    const input = el('input', { value: d.value, style: { width: '220px' } });
    input.addEventListener('change', () => set(input.value));
    return input;
  }
  const area = el('input', { value: JSON.stringify(d.value), class: 'mono', style: { width: '300px' } });
  const error = el('span', { class: 'small', style: { color: 'var(--danger)' } });
  area.addEventListener('change', () => {
    try {
      const v = JSON.parse(area.value);
      if (typeof v !== 'object' || v === null) throw new Error();
      error.textContent = '';
      set(v);
    } catch {
      error.textContent = 'Not valid JSON: a list like [1, 2] or {}';
    }
  });
  return el('span', { class: 'row' }, area, error);
}

function draw() {
  const sections = [];
  const folded = new Set(store.data.defaults.filter(d => d.offKey).map(d => d.offKey));
  for (const d of store.data.defaults) {
    if (folded.has(d.key)) continue;
    let s = sections.find(x => x.name === d.section);
    if (!s) { s = { name: d.section, list: [] }; sections.push(s); }
    s.list.push(d);
  }
  const ORDER = ['General', 'Reports', 'Item clicks', 'Visibility', 'Display', 'Appearance', 'Content', 'Automatic equipment',
    'Item lists', 'Internal'];
  const rank = name => (ORDER.includes(name) ? ORDER.indexOf(name) : ORDER.length - 1);
  sections.sort((a, b) => rank(a.name) - rank(b.name));
  root.replaceChildren(
    el('p', { class: 'muted small', style: { marginTop: '0' } },
      'Default values for new players, written to Defaults.lua. Players who already changed a setting keep their own value.'),
    el('div', { class: 'settings' }, sections.map(s => el('section', { class: 'settings-box' },
      el('h3', null, s.name),
      s.name === 'Internal' ? el('p', { class: 'hint', style: { marginTop: '0' } }, 'Kept by the addon itself (positions, lists, per character data): change these only with a reason.') : null,
      s.list.map(d => el('div', { class: d.sub ? 'setting sub' : 'setting' },
        el('span', null, label(d), d.hint ? el('span', { class: 'note' }, d.hint) : null, el('span', { class: 'key' }, d.key)),
        control(d)))))));
}
