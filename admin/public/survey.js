import { store, el, changed, biomeSign, biomeName, creatureSign, place } from './ui.js';

const state = { survey: null, text: '', error: '', saved: null, shots: [], choice: {}, message: '' };

const asList = v => (Array.isArray(v) ? v : v && typeof v === 'object' ? Object.values(v) : []);
const asSet = v => (Array.isArray(v) ? v : Object.keys(v || {}).filter(k => v[k]));

function normalize(raw) {
  const entries = asList(raw.entries).map(e => ({
    key: e.key,
    zone: e.zone || '',
    subzone: e.subzone || '',
    instance: e.instance || '',
    areas: asList(e.areas).map(Number),
    place: e.place ? { id: e.place.id, parent: e.place.parent, biomes: asList(e.place.biomes) } : null,
    biomes: asSet(e.biomes),
    types: asSet(e.types),
    seen: Object.entries(e.seen || {}).map(([name, type]) => ({ name, type })),
    buffs: Object.entries(e.buffs || {}).map(([id, b]) => ({ id: Number(id), name: (b && b.name) || id })),
    items: Object.entries(e.items || {}).map(([id, biomes]) => ({ id: Number(id), biomes: asList(biomes) })),
    text: e.text || '',
    shots: asList(e.shots),
    visits: e.visits || 0,
  }));
  const count = new Map();
  for (const e of entries) for (const b of e.buffs) count.set(b.id, (count.get(b.id) || 0) + 1);
  for (const e of entries) for (const b of e.buffs) b.newHere = entries.length > 1 && count.get(b.id) < entries.length;
  return { started: raw.started, recording: raw.recording === true, entries };
}

function zoneLabel(e) {
  return e.zone || e.instance;
}

function parentOf(e) {
  if (!e.place) return null;
  const id = e.place.parent !== undefined && e.place.parent !== null ? e.place.parent : e.place.id;
  return place(id) || null;
}

function knownSubzone(e) {
  return e.place && e.place.parent !== undefined && e.place.parent !== null ? place(e.place.id) : null;
}

function targetId(e) {
  const known = knownSubzone(e);
  if (known) return known.id;
  if (state.choice[e.key] !== undefined) return state.choice[e.key];
  const parent = parentOf(e);
  if (!e.areas.length) return null;
  if (!parent) return e.areas[0];
  return e.areas.reduce((best, id) => (Math.abs(id - parent.id) < Math.abs(best - parent.id) ? id : best), e.areas[0]);
}

function ordered(keys) {
  return store.data.biomes.filter(k => keys.includes(k));
}

function subzoneTypes(parent, checked) {
  if (!checked.length) return null;
  const base = parent.types || {};
  const known = Object.values(base).filter(v => v > 0);
  const floor = known.length ? Math.min(...known) : 1;
  const raw = checked.map(t => [t, base[t] > 0 ? base[t] : floor]);
  const sum = raw.reduce((a, [, v]) => a + v, 0);
  const out = raw.map(([t, v]) => [t, Math.max(1, Math.round(v * 100 / sum))]).sort((a, b) => b[1] - a[1]);
  const total = out.reduce((a, [, v]) => a + v, 0);
  out[0][1] += 100 - total;
  return Object.fromEntries(out);
}

function plan(e) {
  const parent = parentOf(e);
  if (!parent) return { error: 'The addon did not recognize ' + zoneLabel(e) + ': add the zone first.' };
  if (!e.biomes.length) return { error: 'No biome chosen in game.' };
  const biomes = ordered(e.biomes);
  if (!e.subzone) {
    return { parent, zone: true, biomes, text: 'Sets the biomes of ' + parent.name + ' itself.' };
  }
  const id = targetId(e);
  if (id === null) return { error: 'No area number for this subzone.' };
  const existing = store.data.places.find(p => p.id === id);
  const types = subzoneTypes(parent, e.types);
  const text = existing ? 'Updates the subzone ' + existing.name + ' (#' + id + ').' : 'Adds the subzone #' + id + ' to ' + parent.name + '.';
  return { parent, id, existing, biomes, types, text };
}

function apply(e) {
  const p = plan(e);
  if (p.error) return;
  if (p.zone) {
    p.parent.biomes = p.biomes;
  } else {
    let target = p.existing;
    if (!target) {
      target = { id: p.id, name: e.subzone, parent: p.parent.id, biomes: [] };
      store.data.places.push(target);
    }
    target.biomes = p.biomes;
    if (p.types) target.types = p.types;
    else delete target.types;
  }
  state.message = 'Applied: ' + (e.subzone || zoneLabel(e)) + '. Save to write the files.';
  changed();
}

function shotName(shot) {
  const exact = state.shots.find(f => shot.file && f.name.startsWith(shot.file));
  if (exact) return exact.name;
  const at = Number(shot.at) * 1000;
  let best = null;
  let gap = 3001;
  for (const f of state.shots) {
    const m = /^WoWScrnShot_(\d\d)(\d\d)(\d\d)_(\d\d)(\d\d)(\d\d)/.exec(f.name);
    if (!m) continue;
    const t = new Date(2000 + Number(m[3]), Number(m[1]) - 1, Number(m[2]), Number(m[4]), Number(m[5]), Number(m[6])).getTime();
    if (Math.abs(t - at) < gap) {
      gap = Math.abs(t - at);
      best = f.name;
    }
  }
  return best;
}

async function loadShots() {
  try {
    const r = await fetch('/api/screenshots');
    state.shots = r.ok ? await r.json() : [];
  } catch (error) {
    state.shots = [];
  }
}

async function loadFromWow(draw) {
  state.error = '';
  state.message = '';
  try {
    const r = await fetch('/api/survey');
    const body = await r.json();
    if (!body.survey) throw new Error((body.errors || ['No survey.']).join(' '));
    state.survey = normalize(body.survey);
    state.saved = body.saved || null;
  } catch (error) {
    state.survey = null;
    state.error = error.message;
  }
  await loadShots();
  draw();
}

async function readPasted(draw) {
  state.error = '';
  state.message = '';
  try {
    const raw = JSON.parse(state.text);
    if (raw.survey !== 1) throw new Error('this is not a survey copied from the Dev tab.');
    state.survey = normalize(raw);
    state.saved = null;
  } catch (error) {
    state.survey = null;
    state.error = 'Could not read this: ' + error.message;
  }
  await loadShots();
  draw();
}

function itemName(id) {
  const item = store.data.items.find(it => it.id === id);
  return item ? item.name : '#' + id;
}

function card(e, draw) {
  const p = plan(e);
  const known = knownSubzone(e);
  const areaPick = !known && e.areas.length > 1
    ? el('select', { onchange: ev => { state.choice[e.key] = Number(ev.target.value); draw(); } },
      e.areas.map(id => el('option', { value: id, selected: id === targetId(e) }, '#' + id)))
    : el('span', { class: 'muted' }, known ? '#' + known.id : e.areas.length ? '#' + e.areas[0] : 'no area number');
  const parent = parentOf(e);
  const shots = e.shots.map(shotName).filter(Boolean);
  return el('div', { class: 'survey-card' },
    el('div', { class: 'row' },
      el('strong', null, e.subzone || zoneLabel(e) + ' (no subzone)'),
      areaPick,
      el('span', { class: 'spacer' }),
      el('span', { class: 'small muted' }, parent ? 'in ' + parent.name : 'unknown zone')),
    el('div', { class: 'survey-line' },
      el('span', { class: 'label' }, 'Your biomes'),
      e.biomes.length ? ordered(e.biomes).map(k => biomeSign(k, 22)) : el('span', { class: 'muted' }, 'none chosen'),
      el('span', { class: 'label', style: { marginLeft: '14px' } }, 'Addon today'),
      e.place && e.place.biomes.length ? e.place.biomes.map(k => biomeSign(k, 18)) : el('span', { class: 'muted' }, '—')),
    el('div', { class: 'survey-line' },
      el('span', { class: 'label' }, 'Monsters'),
      e.types.length ? e.types.map(k => creatureSign(k, 22)) : el('span', { class: 'muted' }, 'none checked'),
      e.seen.length ? el('span', { class: 'small muted' }, 'Seen: ' + e.seen.map(s => s.name).join(', ')) : null),
    e.buffs.some(b => b.newHere)
      ? el('div', { class: 'survey-line' }, el('span', { class: 'label' }, 'Buffs here'),
        el('span', { class: 'small' }, e.buffs.filter(b => b.newHere).map(b => b.name).join(', ')))
      : null,
    e.items.length
      ? el('div', { class: 'survey-line' }, el('span', { class: 'label' }, 'Items worn'),
        el('span', { class: 'small muted' }, e.items.map(it => itemName(it.id) + ' (' + it.biomes.map(biomeName).join(', ') + ')').join(' · ')))
      : null,
    e.text ? el('div', { class: 'survey-text' }, e.text) : null,
    shots.length
      ? el('div', { class: 'survey-shots' }, shots.map(name => el('a', { href: '/screenshots/' + encodeURIComponent(name), target: '_blank' },
        el('img', { class: 'shot', src: '/screenshots/' + encodeURIComponent(name), alt: name, loading: 'lazy' }))))
      : e.shots.length ? el('div', { class: 'small muted' }, e.shots.length + ' screenshot(s) not found in the Screenshots folder.') : null,
    el('div', { class: 'row', style: { marginTop: '8px' } },
      el('span', { class: 'small ' + (p.error ? 'bad' : 'muted') }, p.error || p.text),
      el('span', { class: 'spacer' }),
      el('button', { class: 'primary', disabled: !!p.error, onclick: () => { apply(e); draw(); } }, 'Apply')));
}

export function surveyPanel(draw) {
  const area = el('textarea', { class: 'code', placeholder: 'Or paste what Copy survey gave in the Dev tab.' });
  area.value = state.text;
  area.addEventListener('input', () => { state.text = area.value; });
  const s = state.survey;
  const saved = state.saved ? new Date(state.saved).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }) : null;
  return el('section', { class: 'import-box survey-box' },
    el('h3', null, 'Dev survey'),
    el('p', { class: 'hint' }, 'What the Dev tab of your dev copy recorded, subzone by subzone. Load from WoW reads the saved settings of the addon: do a /reload in game first. Apply writes the subzone, its biomes and its monster types; nothing is duplicated if you import again.'),
    el('div', { class: 'row' },
      el('button', { class: 'primary', onclick: () => loadFromWow(draw) }, 'Load from WoW'),
      el('button', { onclick: () => readPasted(draw) }, 'Read pasted'),
      s ? el('span', { class: 'small muted' }, (saved ? 'saved ' + saved + ' · ' : '') + s.entries.length + ' places' + (s.recording ? ' · still recording' : '')) : null),
    area,
    state.error ? el('div', { class: 'small bad' }, state.error) : null,
    state.message ? el('div', { class: 'report ok', style: { margin: '8px 0 0' } }, state.message) : null,
    s ? el('div', { class: 'survey-cards' }, s.entries.map(e => card(e, draw))) : null);
}
