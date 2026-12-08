import { store, el, fill, changed, refreshTexts } from './ui.js';

const NAMES = {
  enUS: 'English', frFR: 'Français', deDE: 'Deutsch', esES: 'Español', itIT: 'Italiano', ptBR: 'Português',
  ruRU: 'Русский', koKR: '한국어', zhCN: '简体中文', zhTW: '繁體中文',
};
const state = { q: '', issues: false, used: null, adding: false, limit: 60 };
let root;

export async function render(container) {
  root = container;
  if (!state.used) {
    try { state.used = new Set(await fetch('/api/texts/used').then(r => r.json())); } catch { state.used = new Set(); }
  }
  draw();
}

const L = () => store.data.locales;
const placeholders = s => (String(s).match(/%[sd]/g) || []).join('');

function issues(k) {
  const out = [];
  const en = k.texts.enUS || '';
  for (const lang of L().languages) {
    if (lang === 'enUS') continue;
    const t = k.texts[lang];
    if (t === undefined || t === '') out.push({ kind: 'missing', lang });
    else if (placeholders(t) !== placeholders(en)) out.push({ kind: 'placeholder', lang });
  }
  if (state.used && !state.used.has(k.key)) out.push({ kind: 'unused' });
  return out;
}

function totals() {
  const t = { missing: 0, placeholder: 0, unused: 0 };
  for (const g of L().groups) for (const k of g.keys) for (const i of issues(k)) t[i.kind]++;
  return t;
}

function edited(k) {
  refreshTexts();
  changed();
  const card = root.querySelector('[data-key="' + k.key + '"]');
  if (card && card.refresh) card.refresh();
  const summary = document.getElementById('locale-summary');
  if (summary) summary.replaceWith(summaryRow());
}

function field(k, lang) {
  const input = el(lang === 'enUS' ? 'textarea' : 'input', { class: lang === 'enUS' ? 'en-text' : '', placeholder: lang === 'enUS' ? '' : 'missing: English is shown' });
  input.value = k.texts[lang] || '';
  input.addEventListener('change', () => {
    const v = input.value;
    if (lang !== 'enUS' && v === '') delete k.texts[lang];
    else k.texts[lang] = v;
    edited(k);
  });
  return input;
}

function keyCard(k, g) {
  const list = issues(k);
  const unused = list.some(i => i.kind === 'unused');
  const labels = {};
  const notes = el('div');
  const refresh = () => {
    const now = issues(k);
    const bad = now.filter(i => i.kind === 'placeholder').map(i => i.lang);
    const missing = now.filter(i => i.kind === 'missing').map(i => i.lang);
    for (const [lang, node] of Object.entries(labels)) {
      node.className = 'small' + (missing.includes(lang) ? ' warn' : bad.includes(lang) ? ' bad' : ' muted');
    }
    notes.replaceChildren(...[
      missing.length ? el('div', { class: 'small warn' }, 'Missing: ' + missing.join(', ') + '. The game shows English there.') : null,
      bad.length ? el('div', { class: 'small bad' }, bad.join(', ') + ': not the same %s and %d as English. Saving is blocked until it matches.') : null,
    ].filter(Boolean));
  };
  const card = el('div', { class: 'key-card', dataset: { key: k.key } },
    el('div', { class: 'row' }, el('span', { class: 'mono' }, k.key), el('span', { class: 'small muted' }, g.name),
      unused ? el('span', { class: 'pill muted-pill' }, 'Not used in the Lua files') : null,
      el('span', { class: 'spacer' }),
      el('button', { class: 'danger', onclick: () => {
        if (!confirm('Delete the text ' + k.key + ' in every language?')) return;
        g.keys = g.keys.filter(x => x !== k);
        delete L().esMX[k.key];
        refreshTexts();
        changed();
        draw();
      } }, 'Delete')),
    field(k, 'enUS'),
    el('div', { class: 'lang-grid' }, L().languages.filter(l => l !== 'enUS').map(lang => [
      labels[lang] = el('span', { class: 'small muted', title: NAMES[lang] || lang }, lang),
      field(k, lang),
    ])),
    notes);
  card.refresh = refresh;
  refresh();
  return card;
}

function summaryRow() {
  const t = totals();
  return el('div', { id: 'locale-summary', class: 'row wrap' },
    el('span', { class: 'pill warn-pill' }, t.missing + ' missing'),
    el('span', { class: 'pill bad-pill' }, t.placeholder + ' placeholder mismatch' + (t.placeholder === 1 ? '' : 'es')),
    el('span', { class: 'pill muted-pill' }, t.unused + ' unused'));
}

function addForm() {
  const key = el('input', { placeholder: 'KEY_NAME', class: 'mono', style: { width: '220px' } });
  const group = el('select', null, L().groups.map(g => el('option', { value: g.name }, g.name)));
  group.value = 'addon';
  const en = el('input', { placeholder: 'English text', style: { flex: '1' } });
  const error = el('span', { class: 'small bad' });
  const add = () => {
    const name = key.value.trim().toUpperCase();
    if (!/^[A-Z][A-Z0-9_]*$/.test(name)) { error.textContent = 'Use capitals, digits and _ only.'; return; }
    if (L().groups.some(g => g.keys.some(k => k.key === name))) { error.textContent = 'This key already exists.'; return; }
    if (!en.value.trim()) { error.textContent = 'Enter the English text.'; return; }
    L().groups.find(g => g.name === group.value).keys.push({ key: name, texts: { enUS: en.value } });
    state.adding = false;
    state.q = name;
    refreshTexts();
    changed();
    draw();
  };
  return el('div', { class: 'key-card' }, el('div', { class: 'row' }, key, group, en,
    el('button', { onclick: () => { state.adding = false; draw(); } }, 'Cancel'), el('button', { class: 'primary', onclick: add }, 'Add')), error);
}

function esmxBox() {
  const map = L().esMX;
  const keys = Object.keys(map);
  const pick = el('select', null, el('option', { value: '' }, 'Add an override…'),
    L().groups.flatMap(g => g.keys).filter(k => !(k.key in map)).map(k => el('option', { value: k.key }, k.key)));
  pick.addEventListener('change', () => {
    if (!pick.value) return;
    const k = L().groups.flatMap(g => g.keys).find(x => x.key === pick.value);
    map[pick.value] = k.texts.esES || k.texts.enUS;
    changed();
    draw();
  });
  return el('div', { class: 'key-card' },
    el('div', { class: 'row' }, el('b', null, 'Mexican Spanish (esMX)'), el('span', { class: 'small muted' }, 'uses Spanish (esES), except these texts')),
    keys.map(k => {
      const input = el('input', { value: map[k], style: { flex: '1' } });
      input.addEventListener('change', () => { map[k] = input.value; changed(); });
      return el('div', { class: 'row', style: { marginTop: '6px' } }, el('span', { class: 'mono', style: { width: '200px' } }, k), input,
        el('button', { onclick: () => { delete map[k]; changed(); draw(); } }, '×'));
    }),
    el('div', { style: { marginTop: '8px' } }, pick));
}

function draw() {
  const q = state.q.trim().toLowerCase();
  const search = el('input', { placeholder: 'Find a key or a text', value: state.q, style: { width: '220px' } });
  search.addEventListener('input', () => {
    state.q = search.value;
    state.limit = 60;
    const pos = search.selectionStart;
    draw();
    const again = root.querySelector('.locale-search');
    again.focus();
    again.setSelectionRange(pos, pos);
  });
  search.classList.add('locale-search');
  const onlyIssues = el('input', { type: 'checkbox', checked: state.issues });
  onlyIssues.addEventListener('change', () => { state.issues = onlyIssues.checked; state.limit = 60; draw(); });
  const shown = [];
  for (const g of L().groups) {
    for (const k of g.keys) {
      if (state.issues && !issues(k).length) continue;
      if (q && !k.key.toLowerCase().includes(q) && !Object.values(k.texts).some(t => t.toLowerCase().includes(q))) continue;
      shown.push([k, g]);
    }
  }
  fill(root,
    el('div', { class: 'filters' }, summaryRow(), el('span', { class: 'spacer' }),
      el('label', { class: 'row small' }, onlyIssues, 'Issues only'), search,
      el('button', { onclick: () => { state.adding = true; draw(); } }, 'Add key')),
    state.adding ? addForm() : null,
    el('div', { class: 'small muted', style: { margin: '0 0 8px' } }, shown.length + ' text' + (shown.length === 1 ? '' : 's')),
    shown.slice(0, state.limit).map(([k, g]) => keyCard(k, g)),
    shown.length > state.limit ? el('button', { onclick: () => { state.limit += 100; draw(); } }, 'Show more') : null,
    !q && !state.issues ? esmxBox() : null);
}
