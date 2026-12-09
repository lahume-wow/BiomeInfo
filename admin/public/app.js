import { store, el, snapshot, isDirty, onChange } from './ui.js';
import * as places from './places.js';
import * as items from './items.js';
import * as icons from './icons.js';
import * as settings from './settings.js';
import * as translations from './locales.js';
import * as imports from './imports.js';
import * as news from './news.js';

const TABS = { places, items, icons, settings, translations, news, imports };
const view = document.getElementById('view');
const report = document.getElementById('report');
const dirty = document.getElementById('dirty');

function showReport(kind, title, lines) {
  report.hidden = false;
  report.className = 'report ' + kind;
  report.replaceChildren(el('b', null, title), ...(lines && lines.length ? [el('ul', null, lines.map(l => el('li', null, l)))] : []));
}

function refreshDirty() {
  dirty.textContent = isDirty() ? 'Unsaved changes' : '';
}

function route() {
  const name = (location.hash || '#places').slice(1);
  const tab = TABS[name] || places;
  for (const a of document.querySelectorAll('#tabs a')) a.classList.toggle('on', a.getAttribute('href') === '#' + name);
  tab.render(view);
}

async function save() {
  const body = snapshot();
  const response = await fetch('/api/data', { method: 'PUT', headers: { 'Content-Type': 'application/json' }, body });
  const result = await response.json();
  if (!response.ok) {
    showReport('bad', 'Not saved: fix these first.', result.errors);
    return;
  }
  store.saved = body;
  refreshDirty();
  showReport('ok', result.written.length ? 'Saved.' : 'Saved, nothing changed.',
    result.written.length ? ['Written: ' + result.written.join(', ')] : []);
  setTimeout(() => { if (report.classList.contains('ok')) report.hidden = true; }, 4000);
}

async function boot() {
  const response = await fetch('/api/data');
  store.data = await response.json();
  store.saved = snapshot();
  onChange(refreshDirty);
  window.addEventListener('hashchange', route);
  document.getElementById('save').addEventListener('click', save);
  window.addEventListener('keydown', e => {
    if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 's') {
      e.preventDefault();
      save();
    }
  });
  window.addEventListener('beforeunload', e => {
    if (isDirty()) e.preventDefault();
  });
  route();
}

boot().catch(error => {
  view.replaceChildren(el('p', { class: 'muted' }, 'Could not load the data: ' + error.message));
});
