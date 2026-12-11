import { store, el, changed, text } from './ui.js';

const SCENES = [
  ['layout', 'Layout: a window moves on a screen, with its fixed point and arrows'],
  ['doubleBar', 'Double bar: a bar gains its line of items'],
  ['items', 'Items: All, then To change'],
  ['swap', 'Swap: one button, the items jump from the bag to their slots'],
  ['queue', 'Queue: combat, the item waits, then goes on'],
  ['colors', 'Colors: the window changes colors'],
  ['fade', 'Fade: a bar fades, the mouse brings it back'],
  ['dayNight', 'Day and night: the sign turns from sun to moon, the item changes'],
  ['priority', 'Priority: a list of categories, one moves up a row'],
  ['provisional', 'Provisional: a window, then the orange ? pops in and pulses'],
  ['sign', 'Sign: one big icon that bobs (pick it below)'],
];
const TABS = [['', 'No button'], ['GENERAL', 'General tab'], ['DISPLAY', 'Display tab'], ['EQUIPMENT', 'Equipment tab'],
  ['KEYBINDINGS', 'Game\'s Key Bindings (when the game has them)']];
const ROWS = [['shape', 'Display: Shape tiles'], ['grow', 'Display: Grows tiles'], ['reading', 'Display: Reading order tiles'],
  ['show', 'Display: Content tiles'], ['items', 'Display: Items tiles'], ['extra', 'Display: Also show tiles'],
  ['TERRAIN', 'Equipment: Terrains category'], ['ENEMY', 'Equipment: Enemies category'], ['ZONE', 'Equipment: Zone category'],
  ['WATER', 'Equipment: Water category'], ['MOUNT', 'Equipment: Mount category'], ['TIME', 'Equipment: Day and night category'],
  ['priority', 'Equipment: Priority order list']];
const WINDOW_ICONS = ['Logo', 'Gear', 'Lock', 'Unlock', 'Arrow', 'Back', 'AutoEquip', 'Water', 'Mount', 'Day', 'Night',
  'Collapse', 'Expand'];
const TITLE_MAX = 28;
const TEXT_MAX = 90;

let root;

export function render(container) {
  root = container;
  draw();
}

const news = () => store.data.news;
const L = () => store.data.locales;
const textKey = (id, part) => 'NEWS_' + id + '_' + part;

function entry(key) {
  for (const g of L().groups) {
    const k = g.keys.find(x => x.key === key);
    if (k) return k;
  }
  return null;
}

function newsGroup() {
  let g = L().groups.find(x => x.name === 'news');
  if (!g) {
    g = { name: 'news', keys: [] };
    L().groups.push(g);
  }
  return g;
}

function removeKey(key) {
  for (const g of L().groups) g.keys = g.keys.filter(k => k.key !== key);
}

function iconNames() {
  return [
    ...store.data.biomes.map(k => 'Biome_' + k),
    ...store.data.creatures.map(c => 'Creature_' + c.key),
    ...store.data.families.map(f => 'Family_' + f.key),
    ...WINDOW_ICONS,
  ];
}

function focusChoices() {
  const settings = store.data.defaults
    .filter(d => d.section !== 'Internal' && d.label)
    .map(d => [d.key, d.section + ': ' + text(d.label, d.key)]);
  return [['', 'Nothing in particular'], ...ROWS, ...settings];
}

function select(options, value, onChange) {
  const s = el('select', null, options.map(([v, label]) => el('option', { value: v }, label)));
  s.value = value || '';
  s.addEventListener('change', () => onChange(s.value));
  return s;
}

function counter(input, max) {
  const out = el('span', { class: 'small muted' });
  const update = () => {
    out.textContent = input.value.length + ' / ' + max;
    out.style.color = input.value.length > max ? 'var(--danger)' : '';
  };
  input.addEventListener('input', update);
  update();
  return out;
}

function englishField(key, max, multiline) {
  const k = entry(key);
  const input = el(multiline ? 'textarea' : 'input', { class: multiline ? 'en-text' : '', style: { width: '100%' } });
  input.value = k ? k.texts.enUS || '' : '';
  input.addEventListener('change', () => {
    const target = entry(key);
    if (target) target.texts.enUS = input.value;
    changed();
  });
  return [input, counter(input, max)];
}

function translations(id) {
  const langs = L().languages.filter(l => l !== 'enUS');
  const done = lang => ['TITLE', 'TEXT'].every(part => {
    const k = entry(textKey(id, part));
    return k && typeof k.texts[lang] === 'string' && k.texts[lang] !== '';
  });
  const missing = langs.filter(l => !done(l));
  return el('div', { class: 'row small' },
    el('span', { class: missing.length ? 'muted' : '' },
      missing.length ? 'Missing translations: ' + missing.join(', ') : 'Translated in every language'),
    el('a', { href: '#translations' }, 'Edit in Translations'));
}

function move(i, delta) {
  const slides = news().slides;
  const j = i + delta;
  if (j < 0 || j >= slides.length) return;
  [slides[i], slides[j]] = [slides[j], slides[i]];
  changed();
  draw();
}

function remove(i) {
  const [slide] = news().slides.splice(i, 1);
  removeKey(textKey(slide.id, 'TITLE'));
  removeKey(textKey(slide.id, 'TEXT'));
  changed();
  draw();
}

function slideCard(slide, i) {
  const set = (field, value) => {
    if (value) slide[field] = value; else delete slide[field];
    changed();
    draw();
  };
  const [title, titleCount] = englishField(textKey(slide.id, 'TITLE'), TITLE_MAX, false);
  const [body, bodyCount] = englishField(textKey(slide.id, 'TEXT'), TEXT_MAX, true);
  return el('section', { class: 'settings-box' },
    el('div', { class: 'row' },
      el('h3', { style: { margin: '0' } }, 'Slide ' + (i + 1)),
      el('span', { class: 'mono muted' }, slide.id),
      el('span', { style: { flex: '1' } }),
      el('button', { onclick: () => move(i, -1), title: 'Move up' }, '↑'),
      el('button', { onclick: () => move(i, 1), title: 'Move down' }, '↓'),
      el('button', { class: 'danger', onclick: () => remove(i) }, 'Delete')),
    el('div', { class: 'setting' }, el('span', null, 'Title (English)', el('span', { class: 'note' }, 'a few words')),
      el('span', { class: 'row', style: { width: '60%' } }, title, titleCount)),
    el('div', { class: 'setting' }, el('span', null, 'Text (English)', el('span', { class: 'note' }, 'one short sentence')),
      el('span', { class: 'row', style: { width: '60%' } }, body, bodyCount)),
    el('div', { class: 'setting' }, el('span', null, 'Animated scene'),
      select(SCENES, slide.scene, v => set('scene', v))),
    slide.scene === 'sign'
      ? el('div', { class: 'setting' }, el('span', null, 'Icon of the sign'),
        select(iconNames().map(n => [n, n]), slide.icon, v => set('icon', v)))
      : null,
    el('div', { class: 'setting' }, el('span', null, 'Try it button', el('span', { class: 'note' }, 'opens this tab')),
      select(TABS, slide.tab, v => { if (!v || v === 'KEYBINDINGS') delete slide.focus; set('tab', v); })),
    slide.tab && slide.tab !== 'KEYBINDINGS'
      ? el('div', { class: 'setting' }, el('span', null, 'Setting to flash', el('span', { class: 'note' }, 'after opening the tab')),
        select(focusChoices(), slide.focus, v => set('focus', v)))
      : null,
    translations(slide.id));
}

function addForm() {
  const id = el('input', { placeholder: 'ID, like DOUBLE_BAR', class: 'mono', style: { width: '200px' } });
  const error = el('span', { class: 'small', style: { color: 'var(--danger)' } });
  const add = () => {
    const value = id.value.trim().toUpperCase();
    if (!/^[A-Z][A-Z0-9_]*$/.test(value)) { error.textContent = 'Letters, digits and _ only, starting with a letter.'; return; }
    if (news().slides.some(s => s.id === value)) { error.textContent = 'This slide already exists.'; return; }
    news().slides.push({ id: value, scene: 'sign', icon: 'Logo' });
    const g = newsGroup();
    if (!entry(textKey(value, 'TITLE'))) g.keys.push({ key: textKey(value, 'TITLE'), texts: { enUS: 'New feature' } });
    if (!entry(textKey(value, 'TEXT'))) g.keys.push({ key: textKey(value, 'TEXT'), texts: { enUS: 'Say what it does in one sentence.' } });
    changed();
    draw();
  };
  return el('section', { class: 'settings-box' },
    el('h3', null, 'Add a slide'),
    el('div', { class: 'row' }, id, el('button', { onclick: add }, 'Add slide'), error));
}

function draw() {
  const version = el('input', { value: news().version, class: 'mono', style: { width: '120px' } });
  version.addEventListener('change', () => { news().version = version.value.trim(); changed(); });
  root.replaceChildren(
    el('p', { class: 'muted small', style: { marginTop: '0' } },
      "The game's What's new tab shows these slides one at a time, with their scene. Keep titles short and texts to one " +
      'sentence. Players see the tab glow and an on-screen message once per version: change the version for each release.'),
    el('section', { class: 'settings-box', style: { marginBottom: '14px' } },
      el('div', { class: 'setting' }, el('span', null, 'Version', el('span', { class: 'note' }, 'the release these news ship with')),
        version)),
    el('div', { class: 'settings' }, news().slides.map(slideCard), addForm()));
}
