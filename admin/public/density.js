import { store, el, changed, creatureSign, creatureName } from './ui.js';

export const COLORS = {
  BEAST: '#7fbf4a', DRAGONKIN: '#c45ad1', DEMON: '#e05555', ELEMENTAL: '#e0904a',
  GIANT: '#8f86e6', UNDEAD: '#8fc3d9', HUMANOID: '#4f9be0', MECHANICAL: '#c9c9c9',
};
const SIZE = 10;
const MIN_SPAWNS = 12;
const state = { type: null, brush: 1, at: null };

export function gridOf(zone) {
  const entry = store.data.grid.find(([z]) => z === zone);
  return entry ? entry[1] : null;
}

export function setGrid(zone, types) {
  const clean = {};
  for (const [t, cells] of Object.entries(types)) if (cells.some(n => n > 0)) clean[t] = cells;
  const index = store.data.grid.findIndex(([z]) => z === zone);
  if (!Object.keys(clean).length) {
    if (index >= 0) store.data.grid.splice(index, 1);
  } else if (index >= 0) {
    store.data.grid[index][1] = clean;
  } else {
    store.data.grid.push([zone, clean]);
  }
}

export function nearby(types, cell) {
  const cx = cell % SIZE;
  const cy = Math.floor(cell / SIZE);
  const around = radius => {
    const counts = {};
    let total = 0;
    for (const [t, cells] of Object.entries(types || {})) {
      let n = 0;
      for (let y = Math.max(0, cy - radius); y <= Math.min(SIZE - 1, cy + radius); y++) {
        for (let x = Math.max(0, cx - radius); x <= Math.min(SIZE - 1, cx + radius); x++) n += cells[x + y * SIZE] || 0;
      }
      counts[t] = n;
      total += n;
    }
    return { counts, total, radius };
  };
  let r = around(1);
  if (r.total < MIN_SPAWNS) r = around(2);
  return r;
}

export function heatmap(cells, color, size) {
  const canvas = el('canvas', { width: SIZE, height: SIZE, class: 'heat', style: { width: size + 'px', height: size + 'px' } });
  const ctx = canvas.getContext('2d');
  const max = Math.max(1, ...cells);
  ctx.fillStyle = '#0a0e14';
  ctx.fillRect(0, 0, SIZE, SIZE);
  cells.forEach((n, i) => {
    if (!n) return;
    ctx.globalAlpha = 0.25 + 0.75 * n / max;
    ctx.fillStyle = color;
    ctx.fillRect(i % SIZE, Math.floor(i / SIZE), 1, 1);
  });
  return canvas;
}

export function densityEditor(place) {
  const zone = place.id;
  const types = JSON.parse(JSON.stringify(gridOf(zone) || {}));
  const keys = store.data.creatures.map(c => c.key);
  if (!state.type || !keys.includes(state.type)) state.type = Object.keys(types)[0] || keys[0];
  const box = el('div', { class: 'density' });
  const commit = () => { setGrid(zone, types); changed(); };

  const chips = el('div', { class: 'row wrap', style: { gap: '4px' } });
  const cellsLayer = el('div', { class: 'density-cells' });
  const near = el('div', { class: 'density-near' });
  const where = el('span', { class: 'small muted' });

  const drawChips = () => chips.replaceChildren(...keys.map(k => {
    const total = (types[k] || []).reduce((a, b) => a + b, 0);
    return el('span', {
      class: 'type-chip' + (k === state.type ? ' on' : '') + (total ? '' : ' empty'),
      style: { '--c': COLORS[k] || '#bf9e59' },
      title: creatureName(k),
      onclick: () => { state.type = k; drawChips(); drawCells(); },
    }, creatureSign(k, 18), String(total));
  }));

  const drawNear = () => {
    if (state.at === null) { near.replaceChildren(el('span', { class: 'small muted' }, 'Hover a cell to see what "around you" shows there.')); return; }
    const r = nearby(types, state.at);
    where.textContent = 'Cell ' + 'ABCDEFGHIJ'[state.at % SIZE] + (Math.floor(state.at / SIZE) + 1)
      + ' · ' + r.total + ' points within ' + (r.radius === 1 ? '3 × 3' : '5 × 5') + ' cells';
    const rows = Object.entries(r.counts).filter(([, n]) => n > 0).sort((a, b) => b[1] - a[1]);
    near.replaceChildren(...(r.total < MIN_SPAWNS
      ? [el('span', { class: 'small muted' }, 'Fewer than ' + MIN_SPAWNS + ' points: the window shows the whole zone here.')]
      : rows.map(([t, n]) => {
        const pct = Math.round(n * 100 / r.total);
        return el('div', { class: 'row', style: { margin: '2px 0' } }, creatureSign(t, 16),
          el('span', { class: 'small', style: { width: '82px' } }, creatureName(t)),
          el('span', { class: 'bar' }, el('i', { style: { width: pct + '%', background: COLORS[t] } })),
          el('span', { class: 'share' }, pct + '%'));
      })));
  };

  const drawCells = () => {
    const cells = types[state.type] || new Array(100).fill(0);
    const max = Math.max(1, ...cells);
    cellsLayer.replaceChildren(...cells.map((n, i) => el('div', {
      class: 'cell',
      style: n ? { background: COLORS[state.type], opacity: String(0.3 + 0.6 * n / max) } : null,
      onmouseenter: () => { state.at = i; drawNear(); },
      onclick: e => {
        const list = types[state.type] = types[state.type] || new Array(100).fill(0);
        list[i] = Math.max(0, Math.min(1295, list[i] + state.brush * (e.shiftKey ? 5 : 1)));
        state.at = i;
        commit();
        drawChips();
        drawCells();
        drawNear();
      },
    }, n ? String(n) : '')));
  };

  const brush = (v, label) => el('span', { class: 'type-chip' + (state.brush === v ? ' on' : ''), onclick: e => {
    state.brush = v;
    for (const b of e.target.parentNode.querySelectorAll('.brush')) b.classList.toggle('on', b === e.target.closest('.type-chip'));
  } }, label);
  const plus = brush(1, '+1');
  const minus = brush(-1, '−1');
  plus.classList.add('brush');
  minus.classList.add('brush');

  const map = el('img', { class: 'density-map', src: '/api/wowhead/map/' + zone + '.jpg', alt: '' });
  const frame = el('div', { class: 'density-frame' }, map, cellsLayer);
  map.addEventListener('error', () => { frame.classList.add('no-map'); map.remove(); });

  drawChips();
  drawCells();
  drawNear();
  box.append(
    el('div', { class: 'row', style: { marginBottom: '6px' } }, el('span', { class: 'small muted' }, 'Brush'), plus, minus,
      el('span', { class: 'small muted' }, 'Shift: ×5')),
    chips, frame, where, near,
    el('p', { class: 'hint' }, 'Map from Wowhead, cached in admin/cache. Each cell counts the spawn points of the chosen type.'));
  return box;
}
