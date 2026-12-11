import { store, el, sign, forgetImage, biomeName, creatureName, familyName } from './ui.js';
import { renderSvg, encodeTga, toBase64 } from './tga.js';

const BLUE = '#1d5fae';
const BROWN = '#6b4226';
const TRANSFORM = /translate\(\s*([-\d.]+)[\s,]+([-\d.]+)\s*\)\s*scale\(\s*([-\d.]+)\s*\)/;
const state = { list: null, selected: null, model: null, saved: null, message: null, busy: false };
let root;
let previewTimer = null;

export async function render(container) {
  root = container;
  if (!state.list) {
    root.replaceChildren(el('p', { class: 'muted' }, 'Loading icons…'));
    await load();
  }
  draw();
}

async function load() {
  state.list = await fetch('/api/icons').then(r => r.json());
}

function entry(name) {
  return state.list.find(i => i.name === name) || { name, tga: false, width: 64, height: 64, svg: null };
}

function groups() {
  const biomes = [...store.data.biomes, 'DEFAULT'].map(k => ['Biome_' + k, k === 'DEFAULT' ? 'Unknown biome' : biomeName(k)]);
  const types = store.data.creatures.map(c => ['Creature_' + c.key, creatureName(c.key)]);
  const families = store.data.families.map(f => ['Family_' + f.key, familyName(f.key)]);
  const taken = new Set([...biomes, ...types, ...families].map(([n]) => n));
  const others = state.list.filter(i => !taken.has(i.name))
    .map(i => [i.name, /^(Biome|Creature|Family)_/.test(i.name) ? i.name + ' (not used)' : i.name]);
  return [['Biomes', biomes], ['Monster types', types], ['Families', families], ['Window', others]]
    .map(([title, list]) => [title, list.map(([name, label]) => ({ ...entry(name), label }))]);
}

function template(name) {
  if (/^Biome_/.test(name) || ['Water', 'Mount', 'Day', 'Night'].includes(name)) {
    return { mode: 'sign', color: BLUE, x: 10, y: 10, s: 0.6875, attrs: [], code: '' };
  }
  if (/^(Creature|Family)_/.test(name)) {
    return { mode: 'sign', color: BROWN, x: 32, y: 32.5, s: 1.65, attrs: [['fill', '#ffffff']], code: '' };
  }
  return { mode: 'free', code: "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256' viewBox='0 0 64 64'>\n</svg>" };
}

function parse(svg) {
  const doc = new DOMParser().parseFromString(svg, 'image/svg+xml');
  const top = doc.documentElement;
  const kids = [...top.children];
  if (top.tagName === 'svg' && kids.length === 3 && kids[0].tagName === 'rect' && kids[1].tagName === 'rect' && kids[2].tagName === 'g') {
    const m = (kids[2].getAttribute('transform') || '').match(TRANSFORM);
    if (m) {
      const serializer = new XMLSerializer();
      const code = [...kids[2].childNodes].map(n => serializer.serializeToString(n)).join('')
        .replace(/ xmlns="http:\/\/www\.w3\.org\/2000\/svg"/g, '');
      return {
        mode: 'sign',
        color: kids[0].getAttribute('fill') || BROWN,
        x: Number(m[1]),
        y: Number(m[2]),
        s: Number(m[3]),
        attrs: [...kids[2].attributes].filter(a => a.name !== 'transform').map(a => [a.name, a.value]),
        code: code.replace(/></g, '>\n<'),
      };
    }
  }
  return { mode: 'free', code: svg };
}

function build(model) {
  if (model.mode === 'free') return model.code.trim();
  const attrs = model.attrs.map(([k, v]) => ' ' + k + '="' + v + '"').join('');
  const code = model.code.replace(/>\s*\n\s*</g, '><').trim();
  return "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256' viewBox='0 0 64 64'>"
    + "<rect x='1' y='1' width='62' height='62' rx='7' fill='" + model.color + "'/>"
    + "<rect x='4' y='4' width='56' height='56' rx='5' fill='none' stroke='#ffffff' stroke-width='2'/>"
    + '<g transform="translate(' + model.x + ' ' + model.y + ') scale(' + model.s + ')"' + attrs + '>' + code + '</g></svg>';
}

function select(name) {
  const info = entry(name);
  state.selected = name;
  state.model = info.svg ? parse(info.svg) : template(name);
  state.saved = JSON.stringify(state.model);
  state.message = info.svg ? null : { kind: 'warn', text: info.tga ? 'No drawing for this icon yet: start a new one, it replaces the game image when saved.' : 'This icon is missing: draw it and save.' };
  draw();
}

function tile(i) {
  return el('div', { class: 'icon-tile' + (i.name === state.selected ? ' sel' : ''), title: i.name, onclick: () => select(i.name) },
    i.tga ? sign(i.name, 40, i.label) : el('span', { class: 'icon-missing' }, '+'),
    el('span', null, i.label),
    i.tga && !i.svg ? el('span', { class: 'small', style: { color: 'var(--warn)' } }, 'no drawing') : null);
}

function schedulePreview() {
  clearTimeout(previewTimer);
  previewTimer = setTimeout(updatePreview, 60);
}

async function updatePreview() {
  const holder = document.getElementById('icon-previews');
  if (!holder || !state.model) return;
  const info = entry(state.selected);
  const svg = build(state.model);
  const big = document.getElementById('icon-big');
  const error = document.getElementById('icon-error');
  try {
    const canvas = await renderSvg(svg, info.width, info.height);
    const url = canvas.toDataURL();
    big.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svg);
    for (const img of holder.querySelectorAll('img')) img.src = url;
    error.textContent = '';
  } catch (e) {
    error.textContent = e.message;
  }
}

function silhouette(img) {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 128;
  const ctx = canvas.getContext('2d');
  const k = Math.min(128 / img.width, 128 / img.height);
  ctx.drawImage(img, (128 - img.width * k) / 2, (128 - img.height * k) / 2, img.width * k, img.height * k);
  const d = ctx.getImageData(0, 0, 128, 128);
  let transparent = 0;
  for (let i = 3; i < d.data.length; i += 4) if (d.data[i] < 250) transparent++;
  const useAlpha = transparent > d.data.length / 4 * 0.05;
  for (let i = 0; i < d.data.length; i += 4) {
    const light = (d.data[i] + d.data[i + 1] + d.data[i + 2]) / 3;
    const alpha = useAlpha ? d.data[i + 3] : (light < 128 ? 255 : 0);
    d.data[i] = d.data[i + 1] = d.data[i + 2] = 255;
    d.data[i + 3] = alpha;
  }
  ctx.putImageData(d, 0, 0);
  return canvas.toDataURL('image/png');
}

function importImage(file) {
  const reader = new FileReader();
  reader.onload = () => {
    const img = new Image();
    img.onload = () => {
      const m = state.model;
      if (m.mode === 'sign') {
        const url = silhouette(img);
        m.code = Math.abs(m.x - 32) < 4
          ? '<image href="' + url + '" x="-12" y="-12" width="24" height="24"/>'
          : '<image href="' + url + '" x="0" y="0" width="64" height="64"/>';
      } else {
        m.code = "<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256' viewBox='0 0 64 64'><image href=\""
          + reader.result + '" x="0" y="0" width="64" height="64"/></svg>';
      }
      state.message = { kind: 'ok', text: file.name + (m.mode === 'sign' ? ' placed as a white silhouette.' : ' placed as the whole icon.') };
      draw();
    };
    img.onerror = () => { state.message = { kind: 'bad', text: 'This file is not an image the browser can read.' }; draw(); };
    img.src = reader.result;
  };
  reader.readAsDataURL(file);
}

async function save() {
  const info = entry(state.selected);
  state.busy = true;
  try {
    const svg = build(state.model);
    const canvas = await renderSvg(svg, info.width, info.height);
    const response = await fetch('/api/icons/' + state.selected, {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ svg, tga: toBase64(encodeTga(canvas)) }),
    });
    const result = await response.json();
    if (!response.ok) {
      state.message = { kind: 'bad', text: result.errors.join(' ') };
    } else {
      forgetImage(state.selected);
      await load();
      state.model = parse(entry(state.selected).svg);
      state.saved = JSON.stringify(state.model);
      state.message = { kind: 'ok', text: 'Saved: ' + result.written.join(', ') + '. Reload the game to see it.' };
    }
  } catch (e) {
    state.message = { kind: 'bad', text: e.message };
  }
  state.busy = false;
  draw();
}

function slider(label, min, max, step, value, onInput) {
  const out = el('span', { class: 'small', style: { width: '44px' } }, String(value));
  const input = el('input', { type: 'range', min, max, step, value: String(value), style: { flex: '1' } });
  input.addEventListener('input', () => { out.textContent = input.value; onInput(Number(input.value)); schedulePreview(); });
  return el('div', { class: 'row', style: { margin: '6px 0' } }, el('span', { class: 'small muted', style: { width: '70px' } }, label), input, out);
}

function editor() {
  const m = state.model;
  if (!m) return el('p', { class: 'muted' }, 'Pick an icon to edit it.');
  const info = entry(state.selected);
  const code = el('textarea', { spellcheck: 'false', class: 'code' });
  code.value = m.code;
  code.addEventListener('input', () => { m.code = code.value; schedulePreview(); });
  const file = el('input', { type: 'file', accept: 'image/*', style: { display: 'none' } });
  file.addEventListener('change', () => { if (file.files[0]) importImage(file.files[0]); });
  let controls = null;
  if (m.mode === 'sign') {
    const color = el('input', { type: 'color', value: m.color, style: { width: '46px', height: '30px', padding: '0' } });
    const hex = el('span', { class: 'small muted' }, m.color);
    color.addEventListener('input', () => {
      const old = m.color;
      m.color = color.value;
      m.code = m.code.replace(new RegExp(old.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'gi'), m.color);
      code.value = m.code;
      hex.textContent = m.color;
      schedulePreview();
    });
    controls = [
      el('div', { class: 'row', style: { margin: '6px 0' } }, el('span', { class: 'small muted', style: { width: '70px' } }, 'Background'), color, hex,
        el('span', { class: 'small muted' }, 'the white border is drawn for you')),
      slider('Size', 0.2, 3, 0.01, m.s, v => { m.s = v; }),
      slider('Position x', 0, 64, 0.5, m.x, v => { m.x = v; }),
      slider('Position y', 0, 64, 0.5, m.y, v => { m.y = v; }),
    ];
  }
  const message = state.message ? el('div', { class: 'small', style: { color: state.message.kind === 'ok' ? 'var(--ok)' : state.message.kind === 'warn' ? 'var(--warn)' : 'var(--danger)', margin: '8px 0' } }, state.message.text) : null;
  return el('div', { class: 'icon-editor' },
    el('div', null,
      el('div', { class: 'icon-big' }, el('img', { id: 'icon-big', width: 160, height: 160, alt: '' })),
      el('div', { id: 'icon-previews', class: 'icon-game' },
        el('img', { width: 64, height: 64, alt: '' }), el('img', { width: 30, height: 30, alt: '' }), el('img', { width: 24, height: 24, alt: '' })),
      el('div', { class: 'small muted' }, '64, 30 and 24 px from the game image, on the window background')),
    el('div', null,
      el('div', { class: 'row' }, el('h2', null, state.selected), el('span', { class: 'spacer' }),
        el('button', { title: 'Close', onclick: () => { state.selected = null; state.model = null; draw(); } }, '×')),
      el('div', { class: 'small muted', style: { marginBottom: '8px' } },
        (m.mode === 'sign' ? 'Sign' : 'Free icon') + ' · Media/' + state.selected + '.tga · ' + info.width + ' × ' + info.height),
      controls,
      el('div', { class: 'row', style: { margin: '10px 0 6px' } }, el('span', { class: 'small muted' }, m.mode === 'sign' ? 'Pictogram (SVG, white on the sign)' : 'Whole SVG'),
        el('span', { class: 'spacer' }), el('button', { onclick: () => file.click() }, 'Import image'), file),
      code,
      el('div', { id: 'icon-error', class: 'small', style: { color: 'var(--danger)' } }),
      message,
      el('div', { class: 'row', style: { marginTop: '10px' } }, el('span', { class: 'spacer' }),
        el('button', { onclick: () => { state.model = JSON.parse(state.saved); state.message = null; draw(); } }, 'Cancel'),
        el('button', { class: 'primary', disabled: state.busy, onclick: save }, 'Save icon'))));
}

function draw() {
  const scroll = window.scrollY;
  root.replaceChildren(el('div', { class: 'icons-layout' + (state.model ? '' : ' closed') },
    el('div', null, groups().map(([title, list]) => [
      el('div', { class: 'group-title' }, title + ' · ' + list.length),
      el('div', { class: 'icon-grid' }, list.map(tile)),
    ])),
    state.model ? editor() : null));
  window.scrollTo(0, scroll);
  if (state.model) updatePreview();
}
