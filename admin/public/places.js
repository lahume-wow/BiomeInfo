import {
  store, el, changed, biomeSign, creatureSign, familySign, creatureName, familyName,
  place, zoneOf, dots, activeItems, activeCount, itemIcon, placeLabel,
} from './ui.js';
import { densityEditor, gridOf } from './density.js';

const GROUPS = ['Eastern Kingdoms', 'Kalimdor', 'Dungeons and raids', 'Battlegrounds'];
const state = { group: '', biomes: new Set(), type: '', family: '', q: '', selected: null, adding: false, density: false };
let root;

export function render(container) {
  root = container;
  draw();
}

const groupOf = p => (p.parent !== undefined ? (place(p.parent) || {}).group : p.group);
const zones = () => store.data.places.filter(p => p.parent === undefined);

function matches(p) {
  const zone = zoneOf(p);
  if (state.group && groupOf(p) !== state.group) return false;
  for (const b of state.biomes) if (!(p.biomes || []).includes(b)) return false;
  if (state.type && !(zone.types && zone.types[state.type] !== undefined)) return false;
  if (state.family && !(zone.families || []).includes(state.family)) return false;
  const q = state.q.trim().toLowerCase();
  if (q && !p.name.toLowerCase().includes(q) && String(p.id).toLowerCase() !== q) return false;
  return true;
}

function sortedTypes(types) {
  return Object.entries(types || {}).sort((a, b) => b[1] - a[1]);
}

function select(id) {
  state.selected = state.selected === id ? null : id;
  state.adding = false;
  draw();
}

const provisional = p => p.provisional === true || (p.parent !== undefined && (place(p.parent) || {}).provisional === true);

function provisionalBadge() {
  return el('span', { class: 'prov', title: 'Provisional data: a ? shows next to the biomes in game' }, '?');
}

function card(p) {
  const zone = zoneOf(p);
  const sub = p.parent !== undefined ? 'Subzone of ' + placeLabel(p.parent) : 'Zone ' + p.id;
  return el('div', { class: 'card' + (p.id === state.selected ? ' sel' : ''), dataset: { id: String(p.id) }, onclick: () => select(p.id) },
    el('h3', null, p.name, provisional(p) ? provisionalBadge() : null),
    el('div', { class: 'sub' }, sub),
    el('div', { class: 'signs' }, (p.biomes || []).map(b => biomeSign(b, 22))),
    sortedTypes(zone.types).slice(0, 3).map(([t, v]) => el('div', { class: 'row', style: { marginTop: '4px' } },
      creatureSign(t, 16), el('span', { class: 'bar' }, el('i', { style: { width: v + '%' } })), el('span', { class: 'share' }, v + '%'))),
    el('div', { class: 'signs', style: { marginTop: '6px' } }, (zone.families || []).map(f => familySign(f, 20))),
    el('div', { class: 'sub', style: { margin: '6px 0 0' } }, activeCount(p) + ' active items'));
}

function filters() {
  const groupSelect = el('select', { onchange: e => { state.group = e.target.value; draw(); } },
    el('option', { value: '' }, 'All groups'), GROUPS.map(g => el('option', { value: g }, g)));
  groupSelect.value = state.group;
  const typeSelect = el('select', { onchange: e => { state.type = e.target.value; draw(); } },
    el('option', { value: '' }, 'Any monster type'), store.data.creatures.map(c => el('option', { value: c.key }, creatureName(c.key))));
  typeSelect.value = state.type;
  const familySelect = el('select', { onchange: e => { state.family = e.target.value; draw(); } },
    el('option', { value: '' }, 'Any family'), store.data.families.map(f => el('option', { value: f.key }, familyName(f.key))));
  familySelect.value = state.family;
  const search = el('input', { placeholder: 'Find a place or id', value: state.q, style: { width: '170px' } });
  search.addEventListener('input', e => { state.q = e.target.value; drawCards(); });
  return el('div', { class: 'filters' },
    groupSelect,
    el('span', { class: 'label' }, 'Biomes'),
    el('span', { class: 'row', style: { gap: '3px' } }, store.data.biomes.map(b => {
      const t = el('span', { class: 'toggle' + (state.biomes.has(b) ? '' : ' off'), onclick: () => {
        if (state.biomes.has(b)) state.biomes.delete(b); else state.biomes.add(b);
        draw();
      } }, biomeSign(b, 24));
      return t;
    })),
    typeSelect, familySelect, search,
    el('span', { class: 'spacer' }),
    el('button', { onclick: () => { state.adding = true; state.selected = null; draw(); } }, 'Add place'));
}

function cardList() {
  const list = el('div', { class: 'cards', id: 'place-cards' });
  for (const g of GROUPS) {
    const shown = [];
    for (const z of zones().filter(p => p.group === g)) {
      if (matches(z)) shown.push(z);
      for (const s of store.data.places.filter(p => p.parent === z.id)) if (matches(s)) shown.push(s);
    }
    if (!shown.length) continue;
    list.append(el('div', { class: 'group-title' }, g + ' · ' + shown.length), ...shown.map(card));
  }
  if (!list.children.length) list.append(el('p', { class: 'muted' }, 'No place matches these filters.'));
  return list;
}

function drawCards() {
  const old = document.getElementById('place-cards');
  if (old) old.replaceWith(cardList());
}

function refreshCard(p) {
  const old = root.querySelector('.card[data-id="' + CSS.escape(String(p.id)) + '"]');
  if (old) old.replaceWith(card(p));
}

function toggles(all, chosen, signOf, size, onToggle, disabled) {
  return el('div', { class: 'signs', style: { gap: '5px' } }, all.map(k => {
    const blocked = disabled && disabled(k);
    return el('span', {
      class: 'toggle' + (chosen.includes(k) ? '' : ' off') + (blocked && !chosen.includes(k) ? ' blocked' : ''),
      title: blocked || undefined,
      onclick: () => { if (!blocked || chosen.includes(k)) onToggle(k); },
    }, signOf(k, size));
  }));
}

function typeRows(p) {
  const types = p.types || {};
  const total = el('span', { class: 'total' });
  const showTotal = () => {
    const sum = Object.values(p.types || {}).reduce((a, b) => a + b, 0);
    total.textContent = 'Total ' + sum + '%';
    total.className = 'total ' + (!p.types || Math.abs(sum - 100) <= 3 ? 'ok' : 'bad');
  };
  showTotal();
  const rows = store.data.creatures.map(c => {
    const value = types[c.key] || 0;
    const number = el('input', { type: 'number', min: 0, max: 100, value: String(value) });
    const range = el('input', { type: 'range', min: 0, max: 100, step: 1, value: String(value) });
    const presence = el('span', null, value ? dots(value) : '');
    const sign = el('span', { class: 'toggle' + (value ? '' : ' off') }, creatureSign(c.key, 24));
    const set = (v, final) => {
      v = Math.max(0, Math.min(100, Math.round(Number(v) || 0)));
      p.types = p.types || {};
      if (v) p.types[c.key] = v; else delete p.types[c.key];
      if (!Object.keys(p.types).length) delete p.types;
      number.value = String(v);
      range.value = String(v);
      presence.replaceChildren(v ? dots(v) : '');
      sign.className = 'toggle' + (v ? '' : ' off');
      showTotal();
      refreshCard(p);
      changed();
      if (final) {
        if (p.types) p.types = Object.fromEntries(sortedTypes(p.types));
        drawEditor();
      }
    };
    range.addEventListener('input', e => set(e.target.value, false));
    range.addEventListener('change', e => set(e.target.value, true));
    number.addEventListener('change', e => set(e.target.value, true));
    return el('div', { class: 'type-row' }, sign, el('span', null, creatureName(c.key)), range, number, presence);
  });
  return [el('div', { class: 'row' }, el('h4', null, 'Monster types'), el('span', { class: 'spacer' }), total), rows];
}

function familyToggles(p) {
  const present = new Set(Object.keys(p.types || {}));
  const byKey = new Map(store.data.families.map(f => [f.key, f]));
  const needs = k => {
    const f = byKey.get(k);
    return f.types.some(t => present.has(t)) ? null : 'Needs ' + f.types.map(creatureName).join(' or ');
  };
  return [
    el('h4', null, 'Families'),
    toggles(store.data.families.map(f => f.key), p.families || [], familySign, 30, k => {
      const list = p.families || [];
      p.families = list.includes(k) ? list.filter(x => x !== k) : store.data.families.map(f => f.key).filter(x => x === k || list.includes(x));
      if (!p.families.length) delete p.families;
      changed();
      draw();
    }, needs),
    el('p', { class: 'hint' }, 'The faintest signs need a monster type this place does not have.'),
  ];
}

function densitySection(p) {
  const grid = gridOf(p.id);
  const points = grid ? Object.values(grid).reduce((s, cells) => s + cells.reduce((a, b) => a + b, 0), 0) : 0;
  return [
    el('div', { class: 'row' }, el('h4', null, 'Density'), el('span', { class: 'spacer' }),
      el('span', { class: 'small muted' }, grid ? points + ' spawn points' : 'No density yet: the window uses the whole zone'),
      el('button', { onclick: () => { state.density = !state.density; drawEditor(); } }, state.density ? 'Hide map' : 'Show map')),
    state.density ? densityEditor(p) : null,
  ];
}

function itemChips(list) {
  return list.length ? list.map(it => el('span', { class: 'chip', title: '#' + it.id }, itemIcon(it), it.name)) : el('span', { class: 'muted small' }, 'None');
}

function activeSection(p) {
  const a = activeItems(p);
  const part = (title, list) => [el('div', { class: 'small muted', style: { margin: '6px 0 3px' } }, title + ' · ' + list.length), el('div', null, itemChips(list))];
  return [
    el('h4', null, 'Active here'),
    part('Terrain', a.terrain), part('Zone', a.zone), part('Monster types', a.monster), part('Families', a.family),
    part('While mounted', a.mount),
  ];
}

function removePlace(p) {
  const children = store.data.places.filter(s => s.parent === p.id);
  if (children.length) {
    alert('Remove its subzones first: ' + children.map(s => s.name).join(', ') + '.');
    return;
  }
  const users = store.data.items.filter(it => (it.zones || []).includes(p.id) || ((it.mount && it.mount.zones) || []).includes(p.id));
  const message = 'Delete ' + p.name + '?' + (users.length ? '\nIt is also removed from ' + users.length + ' zone item(s).' : '');
  if (!confirm(message)) return;
  store.data.places = store.data.places.filter(x => x !== p);
  for (const it of users) {
    if (it.zones) { it.zones = it.zones.filter(z => z !== p.id); if (!it.zones.length) delete it.zones; }
    if (it.mount && it.mount.zones) { it.mount.zones = it.mount.zones.filter(z => z !== p.id); if (!it.mount.zones.length) delete it.mount.zones; }
  }
  store.data.grid = store.data.grid.filter(([z]) => z !== p.id);
  state.selected = null;
  changed();
  draw();
}

function editor() {
  if (state.adding) return addForm();
  const p = place(state.selected);
  if (!p) return null;
  const name = el('input', { value: p.name });
  name.addEventListener('change', e => { p.name = e.target.value.trim() || p.name; changed(); draw(); });
  let where;
  if (p.parent !== undefined) {
    where = el('select', { onchange: e => { p.parent = Number(e.target.value); changed(); draw(); } },
      zones().map(z => el('option', { value: String(z.id) }, z.name)));
    where.value = String(p.parent);
  } else {
    where = el('select', { onchange: e => { p.group = e.target.value; changed(); draw(); } }, GROUPS.map(g => el('option', { value: g }, g)));
    where.value = p.group;
  }
  const zone = zoneOf(p);
  return el('div', { class: 'editor' },
    el('div', { class: 'row' }, el('h2', null, p.name), el('span', { class: 'spacer' }),
      el('button', { onclick: () => select(p.id), title: 'Close' }, '×')),
    el('div', { class: 'small muted', style: { marginBottom: '10px' } }, (p.parent !== undefined ? 'Subzone' : 'Zone') + ' · id ' + p.id),
    el('div', { class: 'field' }, el('span', { class: 'small muted' }, 'Name'), name,
      el('span', { class: 'small muted' }, p.parent !== undefined ? 'Zone' : 'Group'), where),
    el('h4', null, 'Biomes'),
    toggles(store.data.biomes, p.biomes || [], biomeSign, 30, b => {
      const list = p.biomes || [];
      p.biomes = list.includes(b) ? list.filter(x => x !== b) : store.data.biomes.filter(x => x === b || list.includes(x));
      changed();
      draw();
    }),
    el('label', { class: 'row small', style: { marginTop: '10px' } },
      el('input', { type: 'checkbox', checked: p.provisional === true, onchange: e => {
        if (e.target.checked) p.provisional = true; else delete p.provisional;
        changed();
        draw();
      } }),
      el('span', null, 'Provisional'),
      el('span', { class: 'muted' }, p.parent !== undefined && provisional(place(p.parent) || {})
        ? 'already provisional through ' + placeLabel(p.parent)
        : 'shows a ? next to the biomes in game until the data is confirmed')),
    p.parent !== undefined
      ? el('p', { class: 'hint' }, 'Monster types and families come from ' + zone.name + '.')
      : [typeRows(p), familyToggles(p), densitySection(p)],
    activeSection(p),
    el('div', { class: 'row', style: { marginTop: '14px' } }, el('span', { class: 'spacer' }),
      el('button', { class: 'danger', onclick: () => removePlace(p) }, 'Delete place')));
}

function addForm() {
  const kind = el('select', null, el('option', { value: 'zone' }, 'Zone'), el('option', { value: 'subzone' }, 'Subzone'));
  const id = el('input', { placeholder: 'Area id, or a name for an unnumbered subzone' });
  const name = el('input', { placeholder: 'English name' });
  const group = el('select', null, GROUPS.map(g => el('option', { value: g }, g)));
  const parent = el('select', null, zones().map(z => el('option', { value: String(z.id) }, z.name)));
  const error = el('div', { class: 'small', style: { color: 'var(--danger)', minHeight: '18px' } });
  const whereLabel = el('span', { class: 'small muted' }, 'Group');
  const where = el('span', null, group);
  kind.addEventListener('change', () => {
    const sub = kind.value === 'subzone';
    whereLabel.textContent = sub ? 'Zone' : 'Group';
    where.replaceChildren(sub ? parent : group);
  });
  const create = () => {
    const raw = id.value.trim();
    const sub = kind.value === 'subzone';
    const value = /^\d+$/.test(raw) ? Number(raw) : raw;
    if (!raw || !name.value.trim()) { error.textContent = 'Enter an id and a name.'; return; }
    if (!sub && typeof value !== 'number') { error.textContent = 'A zone needs a numeric area id.'; return; }
    if (store.data.places.some(p => p.id === value)) { error.textContent = 'This id is already used.'; return; }
    const p = sub
      ? { id: value, name: name.value.trim(), parent: Number(parent.value), biomes: [] }
      : { id: value, name: name.value.trim(), group: group.value, biomes: [] };
    store.data.places.push(p);
    state.adding = false;
    state.selected = p.id;
    changed();
    draw();
  };
  for (const input of [id, name]) input.addEventListener('input', () => { error.textContent = ''; });
  return el('div', { class: 'editor' },
    el('div', { class: 'row' }, el('h2', null, 'New place'), el('span', { class: 'spacer' }),
      el('button', { onclick: () => { state.adding = false; draw(); } }, '×')),
    el('div', { class: 'field', style: { marginTop: '12px' } },
      el('span', { class: 'small muted' }, 'Kind'), kind,
      el('span', { class: 'small muted' }, 'Id'), id,
      el('span', { class: 'small muted' }, 'Name'), name,
      whereLabel, where),
    error,
    el('div', { class: 'row' }, el('span', { class: 'spacer' }), el('button', { class: 'primary', onclick: create }, 'Create')));
}

function drawEditor() {
  const holder = document.getElementById('place-editor');
  if (holder) holder.replaceChildren(editor() || '');
}

function draw() {
  const open = state.adding || place(state.selected);
  const scroll = window.scrollY;
  root.replaceChildren(
    filters(),
    el('div', { class: 'places' + (open ? '' : ' closed') }, cardList(), el('div', { id: 'place-editor' }, editor() || '')));
  window.scrollTo(0, scroll);
}
