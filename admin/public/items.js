import {
  store, el, changed, sign, biomeSign, creatureSign, familySign, biomeName, creatureName, familyName,
  itemIcon, placeLabel,
} from './ui.js';

const state = { tab: 'biomes', q: '', selected: null, adding: null };
let root;

const TABS = [
  ['biomes', 'Biomes'],
  ['types', 'Monster types'],
  ['families', 'Families'],
  ['states', 'States'],
  ['zones', 'Zones'],
];

const LISTS = {
  biomes: { field: 'biomes', keys: () => store.data.biomes, name: biomeName, sign: biomeSign },
  types: { field: 'types', keys: () => store.data.creatures.map(c => c.key), name: creatureName, sign: creatureSign },
  families: { field: 'families', keys: () => store.data.families.map(f => f.key), name: familyName, sign: familySign },
};

const STATES = {
  WATER: { name: 'Water', has: it => !!it.water, add: it => { it.water = true; }, remove: it => { delete it.water; } },
  MOUNT: { name: 'Mount', has: it => !!it.mount, add: it => { it.mount = it.mount || {}; }, remove: it => { delete it.mount; } },
  DAY: { name: 'Day', has: it => !!it.day, add: it => { it.day = true; }, remove: it => { delete it.day; } },
  NIGHT: { name: 'Night', has: it => !!it.night, add: it => { it.night = true; }, remove: it => { delete it.night; } },
};
const STATE_ICONS = { WATER: 'Water', MOUNT: 'Mount', DAY: 'Day', NIGHT: 'Night' };

export function render(container) {
  root = container;
  draw();
}

const item = id => store.data.items.find(it => it.id === id);

function roles(it) {
  return (it.biomes || []).length + (it.zones || []).length + (it.types || []).length + (it.families || []).length
    + (it.water ? 1 : 0) + (it.mount ? 1 : 0) + (it.day ? 1 : 0) + (it.night ? 1 : 0);
}

function columnsFor(tab) {
  if (LISTS[tab]) {
    const def = LISTS[tab];
    return def.keys().map(k => ({
      key: k,
      title: def.name(k),
      icon: def.sign(k, 28),
      items: store.data.items.filter(it => (it[def.field] || []).includes(k)),
    }));
  }
  if (tab === 'states') {
    return Object.entries(STATES).map(([k, s]) => ({
      key: k,
      title: s.name,
      icon: sign(STATE_ICONS[k], 28, s.name),
      items: store.data.items.filter(s.has),
    }));
  }
  return [];
}

function hasRole(it, tab, key) {
  if (LISTS[tab]) return (it[LISTS[tab].field] || []).includes(key);
  return STATES[key].has(it);
}

function addRole(it, tab, key) {
  if (LISTS[tab]) {
    const f = LISTS[tab].field;
    it[f] = it[f] || [];
    if (!it[f].includes(key)) it[f].push(key);
  } else {
    STATES[key].add(it);
  }
}

function removeRole(it, tab, key) {
  if (LISTS[tab]) {
    const f = LISTS[tab].field;
    it[f] = (it[f] || []).filter(k => k !== key);
    if (!it[f].length) delete it[f];
  } else {
    STATES[key].remove(it);
  }
}

function moveRole(it, tab, from, to, copy) {
  if (from === to || hasRole(it, tab, to) && copy) return;
  if (copy || from === '~unused') { addRole(it, tab, to); return; }
  if (LISTS[tab]) {
    const f = LISTS[tab].field;
    const list = it[f] || [];
    if (list.includes(to)) it[f] = list.filter(k => k !== from);
    else it[f] = list.map(k => (k === from ? to : k));
  } else {
    STATES[from].remove(it);
    STATES[to].add(it);
  }
}

function noteFor(it) {
  const notes = [];
  if (it.mount && state.tab === 'states') {
    const m = it.mount;
    if (m.biomes && m.biomes.length) notes.push(m.biomes.map(biomeName).join(', ') + ' only');
    if (m.zones && m.zones.length) notes.push(m.zones.map(placeLabel).join(', ') + ' only');
  }
  if (it.set !== undefined && (state.tab === 'biomes' || state.tab === 'states')) notes.push('Set ' + it.set);
  return notes.join(' · ');
}

function itemCard(it, tab, key) {
  const q = state.q.trim().toLowerCase();
  const hit = q && (it.name.toLowerCase().includes(q) || String(it.id) === q);
  const note = noteFor(it);
  const card = el('div', {
    class: 'item-card' + (it.id === state.selected ? ' sel' : '') + (hit ? ' hit' : q ? ' dim' : ''),
    draggable: 'true',
    title: '#' + it.id,
    onclick: e => {
      if (e.target.classList.contains('x')) return;
      state.selected = state.selected === it.id ? null : it.id;
      draw();
    },
  },
  itemIcon(it),
  el('span', { class: 'name' }, it.name, note ? el('span', { class: 'note' }, note) : null),
  key === '~unused' ? null : el('span', { class: 'x', title: 'Remove from this column', onclick: () => {
    removeRole(it, tab, key);
    changed();
    draw();
  } }, '×'));
  card.addEventListener('dragstart', e => {
    e.dataTransfer.setData('text/plain', JSON.stringify({ id: it.id, from: key }));
    e.dataTransfer.effectAllowed = 'copyMove';
  });
  return card;
}

function addItemForm(tab, key) {
  const id = el('input', { placeholder: 'Item id', inputmode: 'numeric' });
  const name = el('input', { placeholder: 'Name (for a new item)' });
  const error = el('div', { class: 'small', style: { color: 'var(--danger)', gridColumn: '1 / -1' } });
  id.addEventListener('input', () => {
    const existing = item(Number(id.value));
    name.placeholder = existing ? existing.name : 'Name (for a new item)';
    error.textContent = '';
  });
  const submit = () => {
    const n = Number(id.value);
    if (!Number.isInteger(n) || n <= 0) { error.textContent = 'Enter an item id.'; return; }
    let it = item(n);
    if (!it) {
      if (!name.value.trim()) { error.textContent = 'Enter a name for this new item.'; return; }
      it = { id: n, name: name.value.trim() };
      store.data.items.push(it);
    }
    if (tab === 'zones') it.zones = it.zones || [];
    else addRole(it, tab, key);
    state.adding = null;
    state.selected = it.id;
    changed();
    draw();
  };
  for (const input of [id, name]) input.addEventListener('keydown', e => { if (e.key === 'Enter') submit(); });
  setTimeout(() => id.focus());
  return el('div', { class: 'add-form' },
    el('span', { class: 'small muted' }, 'Id'), id,
    el('span', { class: 'small muted' }, 'Name'), name,
    error,
    el('div', { class: 'row' },
      el('button', { onclick: () => { state.adding = null; draw(); } }, 'Cancel'),
      el('button', { class: 'primary', onclick: submit }, 'Add')));
}

function column(tab, col) {
  const node = el('div', { class: 'column' + (col.key === '~unused' ? ' unused' : '') },
    el('header', null, col.icon, el('div', null, el('b', null, col.title), el('div', { class: 'small muted' }, col.items.length + ' items'))),
    col.items.map(it => itemCard(it, tab, col.key)),
    col.key === '~unused' ? el('p', { class: 'hint' }, 'Used nowhere: drop them in a column, or delete them.')
      : state.adding === col.key ? addItemForm(tab, col.key)
        : el('span', { class: 'add', onclick: () => { state.adding = col.key; draw(); } }, '+ Add item'));
  if (col.key === '~unused') return node;
  node.addEventListener('dragover', e => {
    e.preventDefault();
    e.dataTransfer.dropEffect = e.altKey ? 'copy' : 'move';
    node.classList.add('over');
  });
  node.addEventListener('dragleave', e => { if (!node.contains(e.relatedTarget)) node.classList.remove('over'); });
  node.addEventListener('drop', e => {
    e.preventDefault();
    node.classList.remove('over');
    let info;
    try { info = JSON.parse(e.dataTransfer.getData('text/plain')); } catch { return; }
    const it = item(info.id);
    if (!it) return;
    moveRole(it, tab, info.from, col.key, e.altKey);
    changed();
    draw();
  });
  return node;
}

function zoneAdder(it, field, after) {
  const select = el('select', { style: { maxWidth: '180px', height: '28px', fontSize: '12px' } },
    el('option', { value: '' }, 'Add a place…'),
    store.data.places.map(p => el('option', { value: JSON.stringify(p.id) }, p.name + (p.parent !== undefined ? ' (' + placeLabel(p.parent) + ')' : ''))),
    el('option', { value: '~other' }, 'Other name…'));
  select.addEventListener('change', () => {
    let value = select.value;
    if (!value) return;
    if (value === '~other') {
      const name = prompt('Place name, as the game shows it (for example a subzone without an id):');
      if (!name || !name.trim()) { select.value = ''; return; }
      value = JSON.stringify(name.trim());
    }
    const ref = JSON.parse(value);
    const target = field === 'mount' ? (it.mount.zones = it.mount.zones || []) : (it.zones = it.zones || []);
    if (!target.includes(ref)) target.push(ref);
    changed();
    after();
  });
  return select;
}

function zoneChips(it, field, after) {
  const list = field === 'mount' ? (it.mount.zones || []) : (it.zones || []);
  return list.map(ref => el('span', { class: 'chip' }, placeLabel(ref), el('span', { class: 'x', onclick: () => {
    if (field === 'mount') {
      it.mount.zones = it.mount.zones.filter(z => z !== ref);
      if (!it.mount.zones.length) delete it.mount.zones;
    } else {
      it.zones = it.zones.filter(z => z !== ref);
      if (!it.zones.length) delete it.zones;
    }
    changed();
    after();
  } }, '×')));
}

function zonesTab() {
  const list = store.data.items.filter(it => it.zones);
  const q = state.q.trim().toLowerCase();
  return el('div', null,
    list.map(it => {
      const hit = q && (it.name.toLowerCase().includes(q) || String(it.id) === q);
      return el('div', { class: 'zone-card' + (hit ? ' hit' : ''), style: q && !hit ? { opacity: 0.35 } : null },
        el('div', { class: 'row' }, itemIcon(it), el('b', { style: { cursor: 'pointer' }, onclick: () => { state.selected = it.id; draw(); } }, it.name),
          el('span', { class: 'small muted' }, '#' + it.id)),
        el('div', { style: { marginTop: '8px' } }, zoneChips(it, 'zones', draw), zoneAdder(it, 'zones', draw)));
    }),
    state.adding === '~zone' ? el('div', { class: 'zone-card' }, addItemForm('zones', null))
      : el('span', { class: 'add', onclick: () => { state.adding = '~zone'; draw(); } }, '+ Add zone item'));
}

function roleChips(it) {
  const chips = [];
  for (const [tab, def] of Object.entries(LISTS)) {
    for (const k of it[def.field] || []) {
      chips.push(el('span', { class: 'chip' }, def.sign(k, 16), def.name(k),
        el('span', { class: 'x', onclick: () => { removeRole(it, tab, k); changed(); draw(); } }, '×')));
    }
  }
  for (const [k, s] of Object.entries(STATES)) {
    if (s.has(it)) chips.push(el('span', { class: 'chip' }, sign(STATE_ICONS[k], 16, s.name), s.name,
      el('span', { class: 'x', onclick: () => { s.remove(it); changed(); draw(); } }, '×')));
  }
  if (it.zones) chips.push(el('span', { class: 'chip' }, 'Zones: ' + (it.zones.map(placeLabel).join(', ') || 'none')));
  return chips.length ? chips : el('span', { class: 'small', style: { color: 'var(--warn)' } }, 'Used nowhere.');
}

function editor() {
  const it = item(state.selected);
  if (!it) return null;
  const name = el('input', { value: it.name });
  name.addEventListener('change', () => { it.name = name.value.trim() || it.name; changed(); draw(); });
  const id = el('input', { value: String(it.id), inputmode: 'numeric' });
  const idError = el('div', { class: 'small', style: { color: 'var(--danger)' } });
  id.addEventListener('change', () => {
    const n = Number(id.value);
    if (!Number.isInteger(n) || n <= 0) { idError.textContent = 'An item id is a whole number.'; return; }
    if (n !== it.id && item(n)) { idError.textContent = 'Another item already has this id.'; return; }
    it.id = n;
    state.selected = n;
    changed();
    draw();
  });
  const set = el('input', { value: it.set === undefined ? '' : String(it.set), placeholder: 'none', style: { width: '80px' } });
  set.addEventListener('change', () => {
    const v = set.value.trim();
    if (v === '') delete it.set; else if (/^\d+$/.test(v)) it.set = Number(v);
    changed();
    draw();
  });
  const redraw = () => draw();
  return el('div', { class: 'editor' },
    el('div', { class: 'row' }, itemIcon(it), el('h2', null, it.name), el('span', { class: 'spacer' }),
      el('button', { onclick: () => { state.selected = null; draw(); }, title: 'Close' }, '×')),
    el('div', { class: 'field', style: { marginTop: '12px' } },
      el('span', { class: 'small muted' }, 'Name'), name,
      el('span', { class: 'small muted' }, 'Id'), el('div', null, id, idError),
      el('span', { class: 'small muted' }, 'Set group'), set),
    el('p', { class: 'small' }, el('a', { href: 'https://www.wowhead.com/forever/item=' + it.id, target: '_blank', rel: 'noopener' }, 'Open on Wowhead')),
    el('h4', null, 'Used in'),
    el('div', null, roleChips(it)),
    it.mount ? [
      el('h4', null, 'Mount: only in these biomes'),
      el('div', { class: 'signs', style: { gap: '5px' } }, store.data.biomes.map(b => el('span', {
        class: 'toggle' + ((it.mount.biomes || []).includes(b) ? '' : ' off'),
        onclick: () => {
          const list = it.mount.biomes || [];
          it.mount.biomes = list.includes(b) ? list.filter(x => x !== b) : store.data.biomes.filter(x => x === b || list.includes(x));
          if (!it.mount.biomes.length) delete it.mount.biomes;
          changed();
          draw();
        },
      }, biomeSign(b, 26)))),
      el('h4', null, 'Mount: only in these places'),
      el('div', null, zoneChips(it, 'mount', redraw), zoneAdder(it, 'mount', redraw)),
      el('p', { class: 'hint' }, 'No biome and no place: the item works everywhere while mounted.'),
    ] : null,
    it.zones ? [el('h4', null, 'Zones'), el('div', null, zoneChips(it, 'zones', redraw), zoneAdder(it, 'zones', redraw))] : null,
    el('div', { class: 'row', style: { marginTop: '16px' } }, el('span', { class: 'spacer' }),
      el('button', { class: 'danger', onclick: () => {
        if (!confirm('Delete ' + it.name + ' (#' + it.id + ') everywhere?')) return;
        store.data.items = store.data.items.filter(x => x !== it);
        state.selected = null;
        changed();
        draw();
      } }, 'Delete item')));
}

function draw() {
  const search = el('input', { placeholder: 'Find an item or id', value: state.q, style: { width: '190px' } });
  search.addEventListener('input', e => {
    state.q = e.target.value;
    const pos = e.target.selectionStart;
    draw();
    const again = root.querySelector('.subtabs input');
    again.focus();
    again.setSelectionRange(pos, pos);
  });
  const unused = store.data.items.filter(it => !roles(it) && !it.zones);
  let body;
  if (state.tab === 'zones') {
    body = zonesTab();
  } else {
    const cols = columnsFor(state.tab);
    if (unused.length) cols.push({ key: '~unused', title: 'Unused', icon: null, items: unused });
    body = el('div', { class: 'board' }, cols.map(c => column(state.tab, c)));
  }
  const open = item(state.selected);
  const scroll = window.scrollY;
  root.replaceChildren(...[
    el('div', { class: 'subtabs' },
      TABS.map(([k, label]) => el('a', { class: k === state.tab ? 'on' : '', onclick: () => { state.tab = k; state.adding = null; draw(); } }, label)),
      el('span', { class: 'spacer' }), search),
    el('div', { class: 'items-layout' + (open ? '' : ' closed') }, body, open ? editor() : null),
    state.tab !== 'zones' ? el('p', { class: 'hint' }, 'Drag a card to move it to another column. Hold Alt while dropping to copy it instead. × removes it from that column only.') : null,
  ].filter(Boolean));
  window.scrollTo(0, scroll);
}
