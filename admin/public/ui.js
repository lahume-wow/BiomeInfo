import { tgaToDataUrl } from './tga.js';

export const store = { data: null, saved: '' };
const listeners = new Set();
const images = new Map();

export function el(tag, attrs, ...children) {
  const node = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k.startsWith('on')) node.addEventListener(k.slice(2), v);
    else if (k === 'class') node.className = v;
    else if (k === 'style' && typeof v === 'object') {
      for (const [p, value] of Object.entries(v)) {
        if (p.startsWith('--')) node.style.setProperty(p, value);
        else node.style[p] = value;
      }
    }
    else if (k === 'dataset') Object.assign(node.dataset, v);
    else if (k in node && typeof v !== 'string') node[k] = v;
    else node.setAttribute(k, v === true ? '' : v);
  }
  for (const child of children.flat(Infinity)) {
    if (child === undefined || child === null || child === false) continue;
    node.append(child instanceof Node ? child : document.createTextNode(String(child)));
  }
  return node;
}

export function fill(node, ...children) {
  node.replaceChildren(...children.flat(Infinity).filter(c => c !== null && c !== undefined && c !== false));
  return node;
}

let english = null;

export function payload() {
  return store.data;
}

export function snapshot() {
  return JSON.stringify(payload());
}

export function refreshTexts() {
  english = new Map();
  for (const g of store.data.locales.groups) for (const k of g.keys) english.set(k.key, k.texts.enUS);
}

export function isDirty() {
  return store.data !== null && snapshot() !== store.saved;
}

export function onChange(fn) {
  listeners.add(fn);
}

export function changed() {
  for (const fn of listeners) fn();
}

function imageUrl(name) {
  if (!images.has(name)) {
    images.set(name, fetch('/media/' + name + '.tga')
      .then(r => { if (!r.ok) throw new Error('missing'); return r.arrayBuffer(); })
      .then(tgaToDataUrl));
  }
  return images.get(name);
}

export function sign(name, size, title) {
  const img = el('img', { class: 'sign', width: size, height: size, alt: title || '', title: title || '' });
  imageUrl(name).then(url => { img.src = url; }).catch(() => img.classList.add('missing'));
  return img;
}

export function forgetImage(name) {
  images.delete(name);
}

export function text(key, fallback) {
  if (!english) refreshTexts();
  return english.get(key) || fallback;
}
export const biomeName = k => text('BIOME_' + k, k);
export const creatureName = k => text('CREATURE_' + k, k);
export const familyName = k => text('FAMILY_' + k, k);
export const biomeSign = (k, size) => sign('Biome_' + k, size, biomeName(k));
export const creatureSign = (k, size) => sign('Creature_' + k, size, creatureName(k));
export const familySign = (k, size) => sign('Family_' + k, size, familyName(k));

export const creatureKeys = () => store.data.creatures.map(c => c.key);
export const familyKeys = () => store.data.families.map(f => f.key);

export function place(id) {
  return store.data.places.find(p => p.id === id);
}

export function zoneOf(p) {
  return p.parent !== undefined ? place(p.parent) || p : p;
}

export function placeLabel(ref) {
  if (typeof ref !== 'number') return ref;
  const p = place(ref);
  return p ? p.name : '#' + ref;
}

export function presence(share) {
  return share >= 25 ? 3 : share >= 10 ? 2 : 1;
}

export function dots(share) {
  const n = presence(share);
  return el('span', { class: 'dots', title: share === 0 ? 'Only rares and bosses' : share + '%' },
    el('span', { class: 'on' }, '●'.repeat(n)), el('span', { class: 'off' }, '●'.repeat(3 - n)));
}

function letterIcon(item) {
  return el('span', { class: 'item-icon' }, (item.name || '?').replace(/^The /, '').charAt(0));
}

export function itemIcon(item) {
  if (!item.icon) return letterIcon(item);
  const img = el('img', { class: 'item-icon', loading: 'lazy', src: '/api/wowhead/icon/' + item.icon + '.jpg', alt: '' });
  img.addEventListener('error', () => img.replaceWith(letterIcon(item)));
  return img;
}

export function activeItems(p) {
  const zone = zoneOf(p);
  const biomes = new Set(p.biomes || []);
  const ids = new Set([p.id, zone.id]);
  const names = new Set([p.name, zone.name]);
  const types = new Set(Object.keys(zone.types || {}));
  const families = new Set(zone.families || []);
  const inZone = list => (list || []).some(z => ids.has(z) || names.has(z));
  const result = { terrain: [], zone: [], monster: [], family: [], mount: [] };
  for (const item of store.data.items) {
    if ((item.biomes || []).some(b => biomes.has(b))) result.terrain.push(item);
    if (inZone(item.zones)) result.zone.push(item);
    if ((item.types || []).some(t => types.has(t))) result.monster.push(item);
    if ((item.families || []).some(f => families.has(f))) result.family.push(item);
    if (item.mount) {
      const m = item.mount;
      const free = !(m.biomes && m.biomes.length) && !(m.zones && m.zones.length);
      if (free || (m.biomes || []).some(b => biomes.has(b)) || inZone(m.zones)) result.mount.push(item);
    }
  }
  return result;
}

export function activeCount(p) {
  const a = activeItems(p);
  return new Set([...a.terrain, ...a.zone, ...a.monster, ...a.family]).size;
}
