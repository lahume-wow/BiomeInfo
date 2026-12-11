const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..');
const DATA_FILES = ['biomes', 'creatures', 'families', 'places', 'items', 'grid', 'exclusions', 'defaults', 'locales', 'news'];
const NEWS_SCENES = ['layout', 'doubleBar', 'items', 'swap', 'queue', 'colors', 'fade', 'dayNight', 'priority', 'provisional', 'sign'];
const NEWS_TABS = ['GENERAL', 'DISPLAY', 'EQUIPMENT', 'KEYBINDINGS'];
const WIDTH = 120;

function readData(root = ROOT) {
  const data = {};
  for (const name of DATA_FILES) {
    data[name] = JSON.parse(fs.readFileSync(path.join(root, 'data', name + '.json'), 'utf8'));
  }
  return data;
}

function formatJson(value, indent = '') {
  const inner = indent + '  ';
  if (Array.isArray(value)) {
    if (value.every(v => v === null || typeof v !== 'object')) return '[' + value.map(v => JSON.stringify(v)).join(', ') + ']';
    return '[\n' + value.map(v => inner + formatJson(v, inner)).join(',\n') + '\n' + indent + ']';
  }
  if (value && typeof value === 'object') {
    const keys = Object.keys(value);
    if (!keys.length) return '{}';
    const simple = keys.every(k => value[k] === null || typeof value[k] !== 'object'
      || (Array.isArray(value[k]) && value[k].every(v => typeof v !== 'object')));
    const flat = '{ ' + keys.map(k => JSON.stringify(k) + ': ' + formatJson(value[k], inner)).join(', ') + ' }';
    if (simple && flat.length + indent.length <= 118) return flat;
    return '{\n' + keys.map(k => inner + JSON.stringify(k) + ': ' + formatJson(value[k], inner)).join(',\n') + '\n' + indent + '}';
  }
  return JSON.stringify(value);
}

function writeData(root, data) {
  const written = [];
  for (const name of DATA_FILES) {
    const file = path.join(root, 'data', name + '.json');
    const content = formatJson(data[name]) + '\n';
    const current = fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : null;
    if (current !== content) {
      fs.writeFileSync(file, content);
      written.push('data/' + name + '.json');
    }
  }
  return written;
}

function luaString(s) {
  return '"' + String(s).replace(/\\/g, '\\\\').replace(/"/g, '\\"').replace(/\n/g, '\\n') + '"';
}

function luaText(s) {
  s = String(s);
  if (s.includes('"') && !s.includes("'")) return "'" + s.replace(/\\/g, '\\\\').replace(/\n/g, '\\n') + "'";
  return luaString(s);
}

function luaValue(v) {
  if (typeof v === 'string') return luaString(v);
  if (typeof v === 'number' || typeof v === 'boolean') return String(v);
  if (Array.isArray(v)) return v.length ? '{ ' + v.map(luaValue).join(', ') + ' }' : '{}';
  if (v && typeof v === 'object') {
    const keys = Object.keys(v);
    return keys.length ? '{ ' + keys.map(k => k + ' = ' + luaValue(v[k])).join(', ') + ' }' : '{}';
  }
  throw new Error('Unsupported value');
}

function placeholders(s) {
  return (String(s).match(/%[sd]/g) || []).join('');
}

function pad(s, n) {
  return s + ' '.repeat(Math.max(0, n - s.length));
}

function key(id) {
  return typeof id === 'number' ? '[' + id + ']' : '[' + luaString(id) + ']';
}

function keyed(entries) {
  const width = Math.max(...entries.filter(e => e).map(e => key(e.id).length));
  return entries.map(e => e ? '  ' + pad(key(e.id), width) + ' = ' + e.value + ',' : '').join('\n');
}

function grouped(list, groupOf, order) {
  const groups = new Map(order.map(g => [g, []]));
  for (const item of list) {
    const g = groupOf(item);
    if (!groups.has(g)) groups.set(g, []);
    groups.get(g).push(item);
  }
  const out = [];
  for (const items of groups.values()) {
    if (!items.length) continue;
    if (out.length) out.push(null);
    out.push(...items);
  }
  return out;
}

function wrapList(prefix, values, close, indent) {
  const lines = [];
  let line = prefix;
  values.forEach((v, i) => {
    const piece = v + (i < values.length - 1 ? ',' : '');
    const sep = line === prefix || line === indent ? '' : ' ';
    if ((line + sep + piece + (i === values.length - 1 ? close : '')).length > WIDTH && line !== prefix && line !== indent) {
      lines.push(line);
      line = indent + piece;
    } else {
      line += sep + piece;
    }
  });
  lines.push(line + close);
  return lines.join('\n');
}

function locals(names, values, perLine) {
  const lines = [];
  for (let i = 0; i < names.length; i += perLine) {
    const n = names.slice(i, i + perLine);
    const v = values.slice(i, i + perLine);
    lines.push('local ' + n.join(', ') + ' = ' + v.map(luaString).join(', '));
  }
  return lines.join('\n');
}

function greedyLocals(names, values) {
  const lines = [];
  let start = 0;
  while (start < names.length) {
    let end = start + 1;
    while (end < names.length) {
      const candidate = 'local ' + names.slice(start, end + 1).join(', ') + ' = '
        + values.slice(start, end + 1).map(luaString).join(', ');
      if (candidate.length > WIDTH) break;
      end++;
    }
    lines.push('local ' + names.slice(start, end).join(', ') + ' = ' + values.slice(start, end).map(luaString).join(', '));
    start = end;
  }
  return lines.join('\n');
}

function zoneRefs(list) {
  return '{ ' + list.map(z => typeof z === 'number' ? String(z) : luaString(z)).join(', ') + ' }';
}

function validate(data) {
  const errors = [];
  const err = (msg) => errors.push(msg);
  const biomes = new Set(data.biomes);
  if (biomes.size !== data.biomes.length) err('biomes: duplicate key');
  const creatures = new Set(data.creatures.map(c => c.key));
  if (creatures.size !== data.creatures.length) err('creatures: duplicate key');
  for (const c of data.creatures) if (!Number.isInteger(c.typeID)) err('creatures: ' + c.key + ' has no typeID');
  const families = new Set(data.families.map(f => f.key));
  if (families.size !== data.families.length) err('families: duplicate key');
  const aliases = new Set();
  for (const f of data.families) {
    const a = f.alias || f.key;
    if (!/^[A-Z][A-Z0-9_]*$/.test(a)) err('families: invalid name ' + a);
    if (aliases.has(a) || biomes.has(a) || creatures.has(a)) err('families: name already used ' + a);
    aliases.add(a);
    for (const t of f.types) if (!creatures.has(t)) err('families: ' + f.key + ' targets unknown type ' + t);
  }
  for (const k of [...data.biomes, ...creatures]) if (!/^[A-Z][A-Z0-9_]*$/.test(k)) err('invalid key ' + k);
  const places = new Map();
  for (const p of data.places) {
    if (places.has(p.id)) err('places: duplicate id ' + p.id);
    places.set(p.id, p);
    if (!p.name) err('places: ' + p.id + ' has no name');
    if (p.parent === undefined && typeof p.id !== 'number') err('places: zone ' + p.id + ' needs a numeric id');
    for (const b of p.biomes || []) if (!biomes.has(b)) err('places: ' + p.name + ' has unknown biome ' + b);
    for (const [t, v] of Object.entries(p.types || {})) {
      if (!creatures.has(t)) err('places: ' + p.name + ' has unknown type ' + t);
      if (!Number.isInteger(v) || v < 0 || v > 100) err('places: ' + p.name + ' ' + t + ' share must be 0 to 100');
    }
    for (const f of p.families || []) if (!families.has(f)) err('places: ' + p.name + ' has unknown family ' + f);
    if (p.provisional !== undefined && p.provisional !== true) err('places: ' + p.name + ' provisional must be true or absent');
  }
  for (const p of data.places) {
    if (p.parent !== undefined) {
      const parent = places.get(p.parent);
      if (!parent || parent.parent !== undefined) err('places: ' + p.name + ' has an unknown parent zone ' + p.parent);
    }
  }
  const items = new Set();
  for (const it of data.items) {
    if (!Number.isInteger(it.id) || it.id <= 0) err('items: invalid id ' + it.id);
    if (items.has(it.id)) err('items: duplicate id ' + it.id);
    items.add(it.id);
    if (!it.name) err('items: ' + it.id + ' has no name');
    const roles = (it.biomes || []).length + (it.zones || []).length + (it.types || []).length
      + (it.families || []).length + (it.water ? 1 : 0) + (it.mount ? 1 : 0) + (it.day ? 1 : 0) + (it.night ? 1 : 0);
    if (!roles) err('items: ' + it.name + ' is used nowhere');
    for (const flag of ['water', 'day', 'night']) {
      if (it[flag] !== undefined && it[flag] !== true) err('items: ' + it.name + ' ' + flag + ' must be true or absent');
    }
    for (const b of [...(it.biomes || []), ...((it.mount && it.mount.biomes) || [])]) {
      if (!biomes.has(b)) err('items: ' + it.name + ' has unknown biome ' + b);
    }
    for (const z of [...(it.zones || []), ...((it.mount && it.mount.zones) || [])]) {
      if (typeof z === 'number' && !places.has(z)) err('items: ' + it.name + ' has unknown zone ' + z);
      if (typeof z !== 'number' && (typeof z !== 'string' || !z)) err('items: ' + it.name + ' has an invalid zone');
    }
    for (const t of it.types || []) if (!creatures.has(t)) err('items: ' + it.name + ' has unknown type ' + t);
    for (const f of it.families || []) if (!families.has(f)) err('items: ' + it.name + ' has unknown family ' + f);
    if (it.set !== undefined && !Number.isInteger(it.set)) err('items: ' + it.name + ' set must be a number');
    if (it.icon !== undefined && !/^[a-z0-9_-]+$/i.test(it.icon)) err('items: ' + it.name + ' has an invalid icon name');
  }
  for (const [zone, types] of data.grid) {
    if (!places.has(zone)) err('grid: unknown zone ' + zone);
    for (const [t, cells] of Object.entries(types)) {
      if (!creatures.has(t)) err('grid: zone ' + zone + ' has unknown type ' + t);
      if (!Array.isArray(cells) || cells.length !== 100) err('grid: zone ' + zone + ' ' + t + ' needs 100 cells');
      else if (cells.some(n => !Number.isInteger(n) || n < 0 || n > 1295)) err('grid: zone ' + zone + ' ' + t + ' has an invalid count');
    }
  }
  const settings = new Set();
  for (const d of data.defaults) {
    if (!/^[a-zA-Z][a-zA-Z0-9]*$/.test(d.key || '')) err('defaults: invalid key ' + d.key);
    if (settings.has(d.key)) err('defaults: duplicate key ' + d.key);
    settings.add(d.key);
    if (d.value === undefined || d.value === null) err('defaults: ' + d.key + ' has no value');
    if (d.choices && !d.choices.some(c => c.value === d.value)) err('defaults: ' + d.key + ' is not one of its choices');
    if (d.min !== undefined && (typeof d.value !== 'number' || d.value < d.min || d.value > d.max)) {
      err('defaults: ' + d.key + ' must be between ' + d.min + ' and ' + d.max);
    }
    if (d.color && !/^[0-9A-Fa-f]{6}$/.test(String(d.value))) err('defaults: ' + d.key + ' must be a color like BF9E59');
  }
  const L = data.locales;
  if (!L.languages.includes('enUS')) err('locales: enUS is required');
  const textKeys = new Set();
  for (const g of L.groups) {
    for (const k of g.keys) {
      if (!/^[A-Z][A-Z0-9_]*$/.test(k.key || '')) err('locales: invalid key ' + k.key);
      if (textKeys.has(k.key)) err('locales: duplicate key ' + k.key);
      textKeys.add(k.key);
      const en = k.texts.enUS;
      if (typeof en !== 'string' || !en) { err('locales: ' + k.key + ' has no English text'); continue; }
      for (const [lang, t] of Object.entries(k.texts)) {
        if (!L.languages.includes(lang)) err('locales: ' + k.key + ' has an unknown language ' + lang);
        else if (typeof t !== 'string') err('locales: ' + k.key + ' ' + lang + ' is not a text');
        else if (placeholders(t) !== placeholders(en)) err('locales: ' + k.key + ' ' + lang + ' needs the same %s and %d as English');
      }
    }
  }
  for (const [k, t] of Object.entries(L.esMX || {})) {
    if (!textKeys.has(k)) err('locales: esMX has an unknown key ' + k);
    else if (typeof t !== 'string') err('locales: esMX ' + k + ' is not a text');
  }
  const news = data.news;
  if (!news || typeof news.version !== 'string' || !news.version) err('news: a version is required');
  const slideIds = new Set();
  for (const s of (news && news.slides) || []) {
    if (!/^[A-Z][A-Z0-9_]*$/.test(s.id || '')) { err('news: invalid id ' + s.id); continue; }
    if (slideIds.has(s.id)) err('news: duplicate id ' + s.id);
    slideIds.add(s.id);
    if (!NEWS_SCENES.includes(s.scene)) err('news: ' + s.id + ' has an unknown scene ' + s.scene);
    if (s.scene === 'sign' && !s.icon) err('news: ' + s.id + ' needs an icon for its sign');
    if (s.tab !== undefined && !NEWS_TABS.includes(s.tab)) err('news: ' + s.id + ' opens an unknown tab ' + s.tab);
    if (s.tab === 'KEYBINDINGS' && s.focus) err('news: ' + s.id + ' opens Key Bindings: nothing of ours to flash there');
    for (const part of ['TITLE', 'TEXT']) {
      if (!textKeys.has('NEWS_' + s.id + '_' + part)) err('news: ' + s.id + ' has no text NEWS_' + s.id + '_' + part);
    }
  }
  return errors;
}

function newsLua(data) {
  const news = data.news;
  const out = [
    'local ADDON_NAME, ns = ...',
    'local L = ns.L',
    '',
    'local function Media(file)',
    '  return "Interface\\\\AddOns\\\\" .. ADDON_NAME .. "\\\\Media\\\\" .. file',
    'end',
    '',
    'ns.NEWS = {',
    '  version = ' + luaString(news.version) + ',',
    '  slides = {',
  ];
  for (const s of news.slides) {
    const parts = ['id = ' + luaString(s.id), 'scene = ' + luaString(s.scene)];
    if (s.icon) parts.push('icon = Media(' + luaString(s.icon) + ')');
    if (s.tab) parts.push('tab = ' + luaString(s.tab));
    if (s.focus) parts.push('focus = ' + luaString(s.focus));
    parts.push('title = L.NEWS_' + s.id + '_TITLE', 'text = L.NEWS_' + s.id + '_TEXT');
    out.push('    { ' + parts.join(', ') + ' },');
  }
  out.push('  },');
  out.push('}');
  return out.join('\n') + '\n';
}

function defaultsLua(data) {
  const out = ['local _, ns = ...', ''];
  for (const d of data.defaults) out.push('ns.DEFAULTS.' + d.key + ' = ' + luaValue(d.value));
  return out.join('\n') + '\n';
}

function localesLua(data) {
  const L = data.locales;
  const out = [
    'local ADDON_NAME, ns = ...',
    '',
    'local LOCALE = GetLocale()',
    'local LOCALES = {}',
    'local KEEP = { enUS = true, [LOCALE] = true, esES = LOCALE == "esMX" or nil }',
    '',
    'local function Add(locale, texts)',
    '  if not KEEP[locale] then return end',
    '  LOCALES[locale] = LOCALES[locale] or {}',
    '  for key, text in pairs(texts) do LOCALES[locale][key] = text end',
    'end',
    '',
  ];
  for (const g of L.groups) {
    for (const lang of L.languages) {
      const keys = g.keys.filter(k => typeof k.texts[lang] === 'string');
      if (!keys.length) continue;
      out.push('Add("' + lang + '", {');
      for (const k of keys) out.push('  ' + k.key + ' = ' + luaText(k.texts[lang]) + ',');
      out.push('})');
    }
    out.push('');
  }
  const esmx = Object.entries(L.esMX || {}).map(([k, t]) => k + ' = ' + luaText(t));
  out.push('LOCALES.enGB = LOCALES.enUS');
  out.push('if LOCALE == "esMX" then');
  out.push('  LOCALES.esMX = setmetatable({ ' + esmx.join(', ') + ' },');
  out.push('                              { __index = LOCALES.esES })');
  out.push('end');
  out.push('');
  out.push('local current = LOCALES[LOCALE] or LOCALES.enUS');
  out.push('local english = LOCALES.enUS');
  out.push('ns.L = setmetatable({}, {');
  out.push('  __index = function(L, key)');
  out.push('    local text = current[key] or english[key] or key');
  out.push('    rawset(L, key, text)');
  out.push('    return text');
  out.push('  end,');
  out.push('})');
  out.push('ns.LOCALES = LOCALES');
  return out.join('\n') + '\n';
}

function dataLua(data) {
  const B = data.biomes;
  const C = data.creatures.map(c => c.key);
  const F = data.families;
  const alias = new Map(F.map(f => [f.key, f.alias || f.key]));
  const out = [];
  out.push('local ADDON_NAME, ns = ...');
  out.push('local L = ns.L');
  out.push('');
  out.push(locals(B, B, 5));
  out.push(locals(C, C, 4));
  out.push('');
  out.push('local function Media(file)');
  out.push('  return "Interface\\\\AddOns\\\\" .. ADDON_NAME .. "\\\\Media\\\\" .. file');
  out.push('end');
  out.push('');
  out.push('local function Icon(key)');
  out.push('  return Media("Biome_" .. key)');
  out.push('end');
  out.push('');
  out.push('ns.BIOME_ORDER = { ' + B.join(', ') + ' }');
  out.push('');
  const bw = Math.max(...B.map(b => b.length)) + 1;
  const bn = Math.max(...B.map(b => ('L.BIOME_' + b + ',').length)) + 1;
  out.push('ns.BIOMES = {');
  for (const b of B) out.push('  ' + pad(b, bw) + '= { name = ' + pad('L.BIOME_' + b + ',', bn) + 'icon = Icon(' + b + ') },');
  out.push('}');
  out.push('');
  out.push('ns.CREATURE_ORDER = { ' + C.join(', ') + ' }');
  out.push('');
  const cw = Math.max(...C.map(c => c.length)) + 1;
  const cn = Math.max(...C.map(c => ('L.CREATURE_' + c + ',').length)) + 1;
  const ci = Math.max(...C.map(c => ('Media("Creature_' + c + '"),').length)) + 1;
  out.push('ns.CREATURES = {');
  for (const c of data.creatures) {
    out.push('  ' + pad(c.key, cw) + '= { name = ' + pad('L.CREATURE_' + c.key + ',', cn)
      + 'icon = ' + pad('Media("Creature_' + c.key + '"),', ci) + 'typeID = ' + c.typeID + ' },');
  }
  out.push('}');
  out.push('');
  out.push('ns.UNKNOWN_ICON = Icon("DEFAULT")');
  out.push('ns.STATES = {');
  out.push('  WATER = { name = L.CAT_WATER, icon = Media("Water") },');
  out.push('  MOUNT = { name = L.CAT_MOUNT, icon = Media("Mount") },');
  out.push('  DAY   = { name = L.STATE_DAY, icon = Media("Day") },');
  out.push('  NIGHT = { name = L.STATE_NIGHT, icon = Media("Night") },');
  out.push('}');
  out.push('ns.CATEGORY_ICONS = {');
  out.push('  TERRAIN = Media("Category_TERRAIN"), ENEMY = Media("Category_ENEMY"), ZONE = Media("Category_ZONE"),');
  out.push('  WATER = Media("Water"), MOUNT = Media("Mount"), TIME = Media("Category_TIME"),');
  out.push('}');
  for (const [k, f] of [['AUTO_EQUIP', 'AutoEquip'], ['ARROW', 'Arrow'], ['BACK', 'Back'], ['GEAR', 'Gear'],
    ['COLLAPSE', 'Collapse'], ['EXPAND', 'Expand'], ['LOCK', 'Lock'], ['UNLOCK', 'Unlock'], ['LOGO', 'Logo'], ['DOT', 'Dot']]) {
    out.push('ns.' + k + '_ICON = Media("' + f + '")');
  }
  out.push('ns.MISSING_ITEM_ICON = "Interface\\\\Icons\\\\INV_Misc_QuestionMark"');
  out.push('');

  const zones = data.places.filter(p => p.parent === undefined);
  const subzones = data.places.filter(p => p.parent !== undefined);
  const groupNames = [...new Set(zones.map(p => p.group))];
  const flags = p => (p.provisional ? ['provisional = true'] : []);
  const zoneEntry = p => ({ id: p.id, value: '{ ' + [luaString(p.name), ...p.biomes, ...flags(p)].join(', ') + ' }' });
  out.push('ns.ZONES = {');
  out.push(keyed(grouped(zones, p => p.group, groupNames).map(p => p && zoneEntry(p))));
  out.push('}');
  out.push('');
  out.push('ns.SUBZONES = {');
  out.push(keyed(subzones.map(p => ({ id: p.id, value: '{ ' + [luaString(p.name), ...p.biomes, 'zone = ' + p.parent, ...flags(p)].join(', ') + ' }' }))));
  out.push('}');
  out.push('');

  const terrain = data.items.filter(it => (it.biomes && it.biomes.length) || (it.zones && it.zones.length));
  const terrainGroup = it => it.biomes && it.biomes.length ? it.biomes[0] : '~zones';
  out.push('ns.ITEMS = {');
  out.push(keyed(grouped(terrain, terrainGroup, [...B, '~zones']).map(it => it && {
    id: it.id,
    value: '{ ' + [luaString(it.name), ...(it.biomes || []),
      ...(it.zones && it.zones.length ? ['zones = ' + zoneRefs(it.zones)] : []),
      ...(it.set !== undefined ? ['set = ' + it.set] : [])].join(', ') + ' }',
  })));
  out.push('}');
  out.push('');
  out.push('ns.WATER_ITEMS = {');
  out.push(keyed(data.items.filter(it => it.water).map(it => ({ id: it.id, value: '{ ' + luaString(it.name) + ' }' }))));
  out.push('}');
  out.push('');
  out.push('ns.MOUNT_ITEMS = {');
  out.push(keyed(data.items.filter(it => it.mount).map(it => ({
    id: it.id,
    value: '{ ' + [luaString(it.name), ...(it.mount.biomes || []),
      ...(it.mount.zones && it.mount.zones.length ? ['zones = ' + zoneRefs(it.mount.zones)] : [])].join(', ') + ' }',
  }))));
  out.push('}');
  out.push('');
  for (const [table, flag] of [['DAY_ITEMS', 'day'], ['NIGHT_ITEMS', 'night']]) {
    out.push('ns.' + table + ' = {');
    out.push(keyed(data.items.filter(it => it[flag]).map(it => ({
      id: it.id,
      value: '{ ' + [luaString(it.name), ...(it.set !== undefined ? ['set = ' + it.set] : [])].join(', ') + ' }',
    }))));
    out.push('}');
    out.push('');
  }

  const withTypes = data.places.filter(p => p.types);
  out.push('ns.MONSTERS = {');
  out.push(keyed(grouped(withTypes, p => p.group || (data.places.find(z => z.id === p.parent) || {}).group, groupNames)
    .map(p => p && { id: p.id, value: '{ ' + Object.entries(p.types).map(([t, v]) => t + ' = ' + v).join(', ') + ' }' })));
  out.push('}');
  out.push('');
  out.push('ns.MONSTER_ITEMS = {');
  out.push(keyed(grouped(data.items.filter(it => it.types && it.types.length), it => it.types[0], C)
    .map(it => it && { id: it.id, value: '{ ' + [luaString(it.name), ...it.types].join(', ') + ' }' })));
  out.push('}');
  out.push('');

  const names = F.map(f => alias.get(f.key));
  out.push(greedyLocals(names, F.map(f => f.key)));
  out.push('');
  out.push('ns.FAMILY_ORDER = {');
  out.push(wrapList('  ', names, ',', '  '));
  out.push('}');
  out.push('');
  const fw = Math.max(...F.map(f => f.key.length)) + 1;
  const fn = Math.max(...F.map(f => ('L.FAMILY_' + f.key + ',').length)) + 1;
  out.push('ns.FAMILIES = {');
  for (const f of F) out.push('  ' + pad(f.key, fw) + '= { name = ' + pad('L.FAMILY_' + f.key + ',', fn) + 'types = { ' + f.types.join(', ') + ' } },');
  out.push('}');
  out.push('for key, family in pairs(ns.FAMILIES) do family.icon = Media("Family_" .. key) end');
  out.push('');
  out.push('ns.FAMILY_ITEMS = {');
  out.push(keyed(grouped(data.items.filter(it => it.families && it.families.length), it => it.families[0], F.map(f => f.key))
    .map(it => it && { id: it.id, value: '{ ' + [luaString(it.name), ...it.families.map(f => alias.get(f))].join(', ') + ' }' })));
  out.push('}');
  out.push('');
  out.push('ns.FAMILY_ZONES = {');
  for (const f of F) {
    const ids = data.places.filter(p => (p.families || []).includes(f.key)).map(p => p.id)
      .sort((a, b) => (typeof a === 'number' ? a : Infinity) - (typeof b === 'number' ? b : Infinity));
    const prefix = '  ' + pad(f.key, fw) + '= { ';
    out.push(ids.length ? wrapList(prefix, ids.map(String), ' },', ' '.repeat(prefix.length)) : '  ' + pad(f.key, fw) + '= {},');
  }
  out.push('}');
  return out.join('\n') + '\n';
}

function gridLua(data) {
  const out = ['local _, ns = ...', '', 'ns.MONSTER_GRID = {'];
  for (const [zone, types] of data.grid) {
    const parts = Object.entries(types).map(([t, cells]) => {
      let s = '';
      cells.forEach((n, i) => { if (n > 0) s += i.toString(36).padStart(2, '0') + n.toString(36).padStart(2, '0'); });
      return t + ' = "' + s + '"';
    });
    out.push('  [' + zone + '] = { ' + parts.join(', ') + ' },');
  }
  out.push('}');
  return out.join('\n') + '\n';
}

function build(root = ROOT, data = readData(root)) {
  const errors = validate(data);
  if (errors.length) return { errors, files: [] };
  return {
    errors,
    files: [
      { path: 'Data.lua', content: dataLua(data) },
      { path: 'MonsterGrid.lua', content: gridLua(data) },
      { path: 'Defaults.lua', content: defaultsLua(data) },
      { path: 'Locales.lua', content: localesLua(data) },
      { path: 'NewsData.lua', content: newsLua(data) },
    ],
  };
}

function write(root = ROOT, data) {
  const result = build(root, data);
  if (result.errors.length) return { errors: result.errors, written: [] };
  const written = [];
  for (const f of result.files) {
    const file = path.join(root, f.path);
    const current = fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : null;
    if (current !== f.content) {
      fs.writeFileSync(file, f.content);
      written.push(f.path);
    }
  }
  return { errors: [], written };
}

function save(root, data) {
  const errors = validate(data);
  if (errors.length) return { errors, written: [] };
  const written = writeData(root, data);
  return { errors: [], written: written.concat(write(root, data).written) };
}

module.exports = { ROOT, DATA_FILES, NEWS_SCENES, NEWS_TABS, readData, validate, build, write, save, formatJson };

if (require.main === module) {
  const check = process.argv.includes('--check');
  if (check) {
    const result = build();
    if (result.errors.length) {
      console.error(result.errors.join('\n'));
      process.exit(1);
    }
    const stale = result.files.filter(f => fs.readFileSync(path.join(ROOT, f.path), 'utf8') !== f.content).map(f => f.path);
    if (stale.length) {
      console.error('Out of date with data/: ' + stale.join(', '));
      process.exit(1);
    }
    console.log('Lua files match data/.');
  } else {
    const result = write();
    if (result.errors.length) {
      console.error(result.errors.join('\n'));
      process.exit(1);
    }
    console.log(result.written.length ? 'Written: ' + result.written.join(', ') : 'Nothing to write.');
  }
}
