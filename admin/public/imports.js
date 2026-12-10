import { store, el, fill, changed, creatureSign, creatureName, familySign, familyName, itemIcon, place } from './ui.js';
import { COLORS, gridOf, setGrid, heatmap } from './density.js';
import { surveyPanel } from './survey.js';

const state = {
  found: null, lookup: '', error: '', filling: false, fillDone: 0, message: null,
  monsters: null, monstersText: '', monstersParsed: null, monstersZone: null, monstersError: '',
  positions: null, positionsText: '', positionsError: '',
};
let root;

const NPC_COMMAND = "(() => { const m = location.href.match(/zone=(\\d+)/); if (!m || !window.g_listviews || !g_listviews.npcs) return console.log('Open a WoW Forever zone page on Wowhead first.'); const out = {}; out[m[1]] = g_listviews.npcs.data.filter(n => n.type !== 8).map(n => [n.name, n.type, n.classification, Array.isArray(n.react) ? n.react.join('/') : '']); const s = JSON.stringify(out); if (typeof copy === 'function') copy(s); else console.log(s); console.log('Copied ' + out[m[1]].length + ' NPCs of zone ' + m[1] + '.'); })()";

const POSITIONS_COMMAND = "(async () => { const m = location.href.match(/zone=(\\d+)/); if (!m || !window.g_listviews || !g_listviews.npcs) return console.log('Open a WoW Forever zone page on Wowhead first.'); const zone = m[1]; const key = 'biomePositions' + zone; const saved = JSON.parse(localStorage.getItem(key) || JSON.stringify({ zone: Number(zone), npcs: [] })); const done = new Set(saved.npcs.map(n => n.id)); const list = g_listviews.npcs.data.filter(n => n.type >= 1 && n.type <= 9 && n.type !== 8 && !(Array.isArray(n.react) && n.react.includes(1)) && (n.classification === 0 || n.classification === 1)); for (const n of list) { if (done.has(n.id)) continue; const r = await fetch('/forever/npc=' + n.id); if (!r.ok) return console.log('Stopped at ' + n.name + ': Wowhead answered ' + r.status + '. Pass its check, reload the page and run the command again: it goes on where it stopped.'); const html = await r.text(); const at = html.indexOf('g_mapperData = '); let coords = []; if (at >= 0) { const data = JSON.parse(html.slice(at + 15, html.indexOf(';\\n', at))); coords = (data[zone] || []).flatMap(p => p.coords || []); } saved.npcs.push({ id: n.id, name: n.name, type: n.type, cls: n.classification, react: Array.isArray(n.react) ? n.react.join('/') : '', coords }); localStorage.setItem(key, JSON.stringify(saved)); console.log(saved.npcs.length + ' / ' + list.length + ' ' + n.name); await new Promise(w => setTimeout(w, 1500)); } const s = JSON.stringify(saved); if (typeof copy === 'function') copy(s); else console.log(s); console.log('Done: copied. Paste it in the admin tool, then run localStorage.removeItem(\"' + key + '\")'); })()";

export function render(container) {
  root = container;
  draw();
}

const typeKey = id => (store.data.creatures.find(c => c.typeID === id) || {}).key;
const excluded = () => new Set(store.data.exclusions.map(n => n.toLowerCase()));
const sides = react => String(react || '').split('/');
const friendly = react => sides(react).includes('1');

function hostileForTypes(react, noReact) {
  return react === '-1/-1' || (noReact && react === '');
}

function keptForFamilies(react, noReact) {
  if (react === '') return noReact;
  if (friendly(react)) return false;
  return react !== '-1/0' && react !== '0/-1';
}

function wordStart(text, keyword) {
  let at = text.indexOf(keyword);
  while (at >= 0) {
    if (!/[a-z]/.test(text[at - 1] || ' ')) return true;
    at = text.indexOf(keyword, at + 1);
  }
  return false;
}

function parseMonsters(text) {
  const data = JSON.parse(text);
  if (data && Array.isArray(data.npcs)) {
    return { [data.zone]: data.npcs.map(n => [n.name, n.type, n.cls, n.react]) };
  }
  return data;
}

function proposeMonsters(zone, npcs) {
  const skip = excluded();
  const noReact = npcs.every(n => !n[3] || !typeKey(n[1]));
  const species = {};
  const families = {};
  let total = 0;
  for (const [name, type, cls, react] of npcs) {
    const t = typeKey(type);
    if (!t || skip.has(String(name).toLowerCase()) || !(cls === 0 || cls === 1)) continue;
    if (hostileForTypes(react, noReact)) {
      species[t] = species[t] || new Set();
      if (!species[t].has(name)) { species[t].add(name); total++; }
    }
  }
  for (const [name, type, cls, react] of npcs) {
    const t = typeKey(type);
    if (!(t || type === 10) || skip.has(String(name).toLowerCase()) || !(cls === 0 || cls === 1)) continue;
    if (!keptForFamilies(react, noReact)) continue;
    const lower = ' ' + String(name).toLowerCase();
    for (const f of store.data.families) {
      if (t && !f.types.includes(t)) continue;
      if (f.keywords.some(k => wordStart(lower, k))) (families[f.key] = families[f.key] || new Set()).add(name);
    }
  }
  const present = Object.keys(species);
  const grid = gridOf(zone);
  let shares = {};
  let source = 'species';
  if (grid && present.some(t => grid[t])) {
    source = 'density';
    const points = Object.fromEntries(present.map(t => [t, (grid[t] || []).reduce((a, b) => a + b, 0)]));
    const sum = Object.values(points).reduce((a, b) => a + b, 0);
    for (const t of present) if (points[t] > 0) shares[t] = Math.max(1, Math.round(points[t] * 100 / sum));
  } else {
    for (const t of present) shares[t] = Math.max(1, Math.round(species[t].size * 100 / total));
  }
  shares = Object.fromEntries(Object.entries(shares).sort((a, b) => b[1] - a[1]));
  return { zone, shares, source, species, families, total };
}

function monstersPanel() {
  const area = el('textarea', { class: 'code', placeholder: 'Paste what the NPC list command copied (one zone or several), or what the positions command copied.' });
  area.value = state.monstersText;
  area.addEventListener('input', () => { state.monstersText = area.value; });
  const read = () => {
    state.monstersError = '';
    state.monsters = null;
    try {
      const parsed = parseMonsters(state.monstersText);
      const zones = Object.keys(parsed).filter(z => place(Number(z)));
      if (!zones.length) throw new Error('none of these zones is a known place.');
      state.monstersParsed = parsed;
      state.monstersZone = zones[0];
      state.monsters = proposeMonsters(Number(zones[0]), parsed[zones[0]]);
    } catch (e) {
      state.monstersParsed = null;
      state.monstersError = 'Could not read this: ' + e.message;
    }
    draw();
  };
  let zoneSelect = null;
  if (state.monstersParsed) {
    const zones = Object.keys(state.monstersParsed).filter(z => place(Number(z)));
    if (zones.length > 1) {
      zoneSelect = el('select', null, zones.map(z => el('option', { value: z }, place(Number(z)).name + ' (' + state.monstersParsed[z].length + ' NPCs)')));
      zoneSelect.value = state.monstersZone;
      zoneSelect.addEventListener('change', () => {
        state.monstersZone = zoneSelect.value;
        state.monsters = proposeMonsters(Number(zoneSelect.value), state.monstersParsed[zoneSelect.value]);
        draw();
      });
    }
  }
  return el('section', { class: 'import-box' },
    el('h3', null, 'Zone monsters'),
    el('p', { class: 'hint' }, 'Types: NPCs hostile to both factions, normal and elite, one count per species, without the exclusions below. When the zone has a density grid, shares come from it and a type without any spawn point is left out. Families: same NPCs plus neutral ones, recognized by the keywords of each family.'),
    area,
    state.monstersError ? el('div', { class: 'small bad' }, state.monstersError) : null,
    el('div', { class: 'row', style: { marginTop: '6px' } }, el('button', { class: 'primary', onclick: read }, 'Read'), zoneSelect),
    state.monsters ? monstersResult() : null);
}

function monstersResult() {
  const r = state.monsters;
  const p = place(r.zone);
  const current = p.types || {};
  const typeKeys = store.data.creatures.map(c => c.key).filter(t => current[t] !== undefined || r.shares[t] !== undefined);
  const checks = {};
  const famChecks = {};
  const curFamilies = new Set(p.families || []);
  const famKeys = store.data.families.map(f => f.key).filter(f => curFamilies.has(f) || r.families[f]);
  const rows = typeKeys.map(t => {
    const before = current[t];
    const after = r.shares[t];
    const same = before === after;
    const box = checks[t] = el('input', { type: 'checkbox', checked: !same });
    if (same) box.disabled = true;
    return el('div', { class: 'cmp-row' }, creatureSign(t, 18), el('span', null, creatureName(t)),
      el('span', null, before === undefined ? '—' : before + '%'), el('span', null, after === undefined ? '—' : after + '%'),
      el('span', { class: 'small muted' }, same ? 'same' : after === undefined ? 'not found now' : r.species[t] ? [...r.species[t]].slice(0, 3).join(', ') + (r.species[t].size > 3 ? '…' : '') : ''), box);
  });
  const famRows = famKeys.map(f => {
    const was = curFamilies.has(f);
    const now = !!r.families[f];
    const box = famChecks[f] = el('input', { type: 'checkbox' });
    if (was === now) box.disabled = true;
    return el('div', { class: 'cmp-row' }, familySign(f, 18), el('span', null, familyName(f)),
      el('span', null, was ? 'yes' : '—'), el('span', null, now ? 'yes' : '—'),
      el('span', { class: 'small muted' }, now ? [...r.families[f]].slice(0, 3).join(', ') : was ? 'none of its NPCs found' : ''), box);
  });
  const apply = () => {
    p.types = p.types || {};
    for (const t of typeKeys) {
      if (!checks[t].checked) continue;
      if (r.shares[t] === undefined) delete p.types[t]; else p.types[t] = r.shares[t];
    }
    p.types = Object.fromEntries(Object.entries(p.types).sort((a, b) => b[1] - a[1]));
    if (!Object.keys(p.types).length) delete p.types;
    const fams = new Set(p.families || []);
    for (const f of famKeys) {
      if (!famChecks[f].checked) continue;
      if (r.families[f]) fams.add(f); else fams.delete(f);
    }
    p.families = store.data.families.map(f => f.key).filter(f => fams.has(f));
    if (!p.families.length) delete p.families;
    state.monsters = null;
    state.message = 'Applied to ' + p.name + '. Save to write the files.';
    changed();
    draw();
  };
  return el('div', { class: 'import-result' },
    el('div', { class: 'small muted' }, p.name + ': ' + r.total + ' hostile species kept · shares from ' + (r.source === 'density' ? 'the density grid' : 'the species count')),
    el('div', { class: 'cmp-row head' }, el('span'), el('span', null, 'Type'), el('span', null, 'Now'), el('span', null, 'Wowhead'), el('span', null, 'NPCs'), el('span', null, 'Apply')),
    rows,
    el('div', { class: 'cmp-row head', style: { marginTop: '10px' } }, el('span'), el('span', null, 'Family'), el('span', null, 'Now'), el('span', null, 'Wowhead'), el('span', null, 'NPCs'), el('span', null, 'Apply')),
    famRows.length ? famRows : el('div', { class: 'small muted' }, 'No family here.'),
    el('div', { class: 'row', style: { marginTop: '10px' } }, el('span', { class: 'spacer' }),
      el('button', { onclick: () => { state.monsters = null; draw(); } }, 'Cancel'), el('button', { class: 'primary', onclick: apply }, 'Apply selected')));
}

function proposeGrid(data) {
  const skip = excluded();
  const noReact = data.npcs.every(n => !n.react || !typeKey(n.type));
  const types = {};
  let points = 0;
  let kept = 0;
  for (const n of data.npcs) {
    const t = typeKey(n.type);
    if (!t || skip.has(String(n.name).toLowerCase()) || !(n.cls === 0 || n.cls === 1) || !hostileForTypes(n.react, noReact)) continue;
    if (!n.coords.length) continue;
    kept++;
    const cells = types[t] = types[t] || new Array(100).fill(0);
    for (const [x, y] of n.coords) {
      const cx = Math.min(9, Math.max(0, Math.floor(x / 10)));
      const cy = Math.min(9, Math.max(0, Math.floor(y / 10)));
      cells[cx + cy * 10]++;
      points++;
    }
  }
  return { zone: Number(data.zone), types, points, kept, read: data.npcs.length };
}

function positionsPanel() {
  const area = el('textarea', { class: 'code', placeholder: 'Paste what the positions command copied.' });
  area.value = state.positionsText;
  area.addEventListener('input', () => { state.positionsText = area.value; });
  const read = () => {
    state.positionsError = '';
    state.positions = null;
    try {
      const data = JSON.parse(state.positionsText);
      if (!data || !Array.isArray(data.npcs) || !data.zone) throw new Error('this is not the positions command output.');
      if (!place(Number(data.zone))) throw new Error('zone ' + data.zone + ' is not a known place.');
      state.positions = proposeGrid(data);
    } catch (e) {
      state.positionsError = 'Could not read this: ' + e.message;
    }
    draw();
  };
  return el('section', { class: 'import-box' },
    el('h3', null, 'Monster positions'),
    el('p', { class: 'hint' }, 'Rebuilds the density grid of one zone from Wowhead spawn points, with the same rules as the monster types.'),
    area,
    state.positionsError ? el('div', { class: 'small bad' }, state.positionsError) : null,
    el('div', { class: 'row', style: { marginTop: '6px' } }, el('button', { class: 'primary', onclick: read }, 'Read')),
    state.positions ? positionsResult() : null);
}

function positionsResult() {
  const r = state.positions;
  const p = place(r.zone);
  const current = gridOf(r.zone) || {};
  const keys = store.data.creatures.map(c => c.key).filter(t => current[t] || r.types[t]);
  const sum = cells => (cells || []).reduce((a, b) => a + b, 0);
  return el('div', { class: 'import-result' },
    el('div', { class: 'small muted' }, p.name + ': ' + r.kept + ' NPCs kept out of ' + r.read + ', ' + r.points + ' spawn points'),
    el('div', { class: 'heat-grid' }, keys.map(t => el('div', { class: 'heat-cell' },
      el('div', { class: 'row' }, creatureSign(t, 16), el('span', { class: 'small' }, creatureName(t))),
      el('div', { class: 'row' },
        el('div', null, heatmap(current[t] || new Array(100).fill(0), COLORS[t], 70), el('div', { class: 'small muted' }, 'Now ' + sum(current[t]))),
        el('div', null, heatmap(r.types[t] || new Array(100).fill(0), COLORS[t], 70), el('div', { class: 'small muted' }, 'Wowhead ' + sum(r.types[t]))))))),
    el('div', { class: 'row', style: { marginTop: '10px' } }, el('span', { class: 'spacer' }),
      el('button', { onclick: () => { state.positions = null; draw(); } }, 'Cancel'),
      el('button', { class: 'primary', onclick: () => {
        setGrid(r.zone, r.types);
        state.positions = null;
        state.message = 'Density of ' + p.name + ' replaced. Save to write the files.';
        changed();
        draw();
      } }, 'Replace the density')));
}

async function lookup(id) {
  state.error = '';
  state.found = null;
  const response = await fetch('/api/wowhead/item/' + id);
  const result = await response.json();
  if (!response.ok) state.error = result.errors.join(' ');
  else state.found = result;
  draw();
}

function itemPanel() {
  const input = el('input', { placeholder: 'Item id', value: state.lookup, inputmode: 'numeric', style: { width: '140px' } });
  const go = () => {
    state.lookup = input.value.trim();
    if (!/^\d+$/.test(state.lookup)) { state.error = 'Enter an item id.'; draw(); return; }
    lookup(state.lookup);
  };
  input.addEventListener('keydown', e => { if (e.key === 'Enter') go(); });
  const f = state.found;
  const existing = f && store.data.items.find(it => it.id === f.id);
  const missing = store.data.items.filter(it => !it.icon);
  return el('section', { class: 'import-box' },
    el('h3', null, 'Item by id'),
    el('div', { class: 'row' }, input, el('button', { class: 'primary', onclick: go }, 'Look up on Wowhead')),
    state.error ? el('div', { class: 'small bad', style: { marginTop: '6px' } }, state.error) : null,
    f ? el('div', { class: 'row', style: { marginTop: '10px' } }, itemIcon(f), el('b', { class: 'q' + (f.quality || 1) }, f.name), el('span', { class: 'small muted' }, '#' + f.id),
      el('span', { class: 'spacer' }),
      existing
        ? el('button', { onclick: () => { existing.name = f.name; existing.icon = f.icon; changed(); state.message = existing.name + ' updated.'; draw(); } }, 'Update name and icon')
        : el('button', { class: 'primary', onclick: () => {
          store.data.items.push({ id: f.id, name: f.name, icon: f.icon });
          changed();
          state.message = f.name + ' added: it waits in the Unused column of Items.';
          draw();
        } }, 'Add to items')) : null,
    el('div', { class: 'row', style: { marginTop: '14px' } },
      el('span', { class: 'small muted' }, missing.length + ' item' + (missing.length === 1 ? '' : 's') + ' without an icon'),
      el('span', { class: 'spacer' }),
      state.filling
        ? el('button', { onclick: () => { state.filling = false; } }, 'Stop (' + state.fillDone + ' / ' + state.fillTotal + ')')
        : el('button', { disabled: !missing.length, onclick: fillIcons }, 'Get the missing icons')));
}

async function fillIcons() {
  const todo = store.data.items.filter(x => !x.icon);
  state.filling = true;
  state.fillDone = 0;
  state.fillTotal = todo.length;
  draw();
  for (const it of todo) {
    if (!state.filling) break;
    try {
      const response = await fetch('/api/wowhead/item/' + it.id);
      if (response.ok) {
        const r = await response.json();
        if (r.icon) it.icon = r.icon;
      }
    } catch {
      break;
    }
    state.fillDone++;
    changed();
    if (root.isConnected) draw();
  }
  state.filling = false;
  state.message = 'Icons fetched. Save to keep them.';
  if (root.isConnected) draw();
}

function commandBox(title, help, command) {
  const area = el('textarea', { class: 'code', readonly: true, style: { minHeight: '70px' } });
  area.value = command;
  const done = el('span', { class: 'small ok-text' });
  return el('section', { class: 'import-box' },
    el('h3', null, title),
    el('p', { class: 'hint' }, help),
    area,
    el('div', { class: 'row', style: { marginTop: '6px' } }, el('button', { onclick: async () => {
      await navigator.clipboard.writeText(command);
      done.textContent = 'Copied.';
    } }, 'Copy the command'), done));
}

function exclusionsPanel() {
  const input = el('input', { placeholder: 'NPC name, as on Wowhead', style: { flex: '1' } });
  const add = () => {
    const name = input.value.trim();
    if (!name || store.data.exclusions.some(n => n.toLowerCase() === name.toLowerCase())) return;
    store.data.exclusions.push(name);
    changed();
    draw();
  };
  input.addEventListener('keydown', e => { if (e.key === 'Enter') add(); });
  return el('section', { class: 'import-box' },
    el('h3', null, 'Exclusions'),
    el('p', { class: 'hint' }, 'Never counted by the imports: event monsters, summons, quest creatures, training dummies.'),
    el('div', null, store.data.exclusions.map(name => el('span', { class: 'chip' }, name,
      el('span', { class: 'x', onclick: () => { store.data.exclusions = store.data.exclusions.filter(n => n !== name); changed(); draw(); } }, '×')))),
    el('div', { class: 'row', style: { marginTop: '6px' } }, input, el('button', { onclick: add }, 'Add')));
}

function draw() {
  fill(root,
    state.message ? el('div', { class: 'report ok', style: { margin: '0 0 12px' } }, state.message) : null,
    el('div', { class: 'imports' },
      el('div', null, itemPanel(), monstersPanel(), positionsPanel()),
      el('div', null,
        commandBox('Command: NPC list of a zone', 'Open the zone on wowhead.com/forever, press F12, Console tab, paste this and press Enter. The list is copied: paste it under Zone monsters.', NPC_COMMAND),
        commandBox('Command: monster positions of a zone', 'Same place. It opens each monster of the zone, one every 1.5 seconds, then copies the positions. If Wowhead shows a check, pass it, reload and run it again: it goes on where it stopped.', POSITIONS_COMMAND),
        exclusionsPanel())),
    surveyPanel(draw));
  state.message = null;
}
