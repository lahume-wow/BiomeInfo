const fs = require('fs');
const path = require('path');

const WOW_DIR = process.env.WOW_DIR || (process.platform === 'win32'
  ? 'C:\\Program Files (x86)\\World of Warcraft\\_forever_'
  : '/mnt/c/Program Files (x86)/World of Warcraft/_forever_');
const ADDON_FILE = 'BiomeInfo.lua';
const DB_NAME = 'BiomeInfoDB';
const SHOT = /^[A-Za-z0-9_.\-]+\.(jpe?g|png)$/i;

function parseLua(text) {
  let i = 0;
  const n = text.length;
  const fail = message => { throw new Error(message + ' (character ' + i + ')'); };
  const NAME = /[A-Za-z_][A-Za-z0-9_]*/y;

  function skip() {
    for (;;) {
      while (i < n && /\s/.test(text[i])) i++;
      if (!text.startsWith('--', i)) return;
      if (text.startsWith('--[[', i)) {
        const end = text.indexOf(']]', i + 4);
        i = end < 0 ? n : end + 2;
      } else {
        const end = text.indexOf('\n', i);
        i = end < 0 ? n : end + 1;
      }
    }
  }

  function name() {
    NAME.lastIndex = i;
    const m = NAME.exec(text);
    if (!m) return null;
    i += m[0].length;
    return m[0];
  }

  function string() {
    const quote = text[i++];
    let out = '';
    while (i < n) {
      const c = text[i++];
      if (c === quote) return out;
      if (c !== '\\') {
        out += c;
        continue;
      }
      const e = text[i++];
      if (e === 'n') out += '\n';
      else if (e === 't') out += '\t';
      else if (e === 'r') out += '\r';
      else if (/\d/.test(e)) {
        let digits = e;
        while (digits.length < 3 && /\d/.test(text[i])) digits += text[i++];
        out += String.fromCharCode(Number(digits));
      } else out += e;
    }
    return fail('unterminated string');
  }

  function number() {
    const m = /-?(?:0[xX][0-9a-fA-F]+|(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)/y;
    m.lastIndex = i;
    const found = m.exec(text);
    if (!found) fail('bad number');
    i += found[0].length;
    return Number(found[0]);
  }

  function value() {
    skip();
    const c = text[i];
    if (c === '{') return table();
    if (c === '"' || c === "'") return string();
    if (c === '-' || c === '.' || /\d/.test(c)) return number();
    const word = name();
    if (word === 'true') return true;
    if (word === 'false') return false;
    if (word === 'nil') return null;
    return fail('unexpected ' + (word || c));
  }

  function table() {
    i++;
    const list = [];
    const keyed = {};
    let hasKeys = false;
    for (;;) {
      skip();
      if (i >= n) fail('unterminated table');
      if (text[i] === '}') {
        i++;
        break;
      }
      if (text[i] === '[') {
        i++;
        const key = value();
        skip();
        if (text[i++] !== ']') fail('expected ]');
        skip();
        if (text[i++] !== '=') fail('expected =');
        keyed[String(key)] = value();
        hasKeys = true;
      } else {
        const start = i;
        const word = name();
        skip();
        if (word && text[i] === '=' && text[i + 1] !== '=') {
          i++;
          keyed[word] = value();
          hasKeys = true;
        } else {
          i = start;
          list.push(value());
        }
      }
      skip();
      if (text[i] === ',' || text[i] === ';') i++;
    }
    if (!hasKeys) return list;
    list.forEach((v, k) => { keyed[String(k + 1)] = v; });
    return keyed;
  }

  const globals = {};
  for (;;) {
    skip();
    if (i >= n) break;
    const word = name();
    if (!word) fail('expected a name');
    skip();
    if (text[i++] !== '=') fail('expected =');
    globals[word] = value();
  }
  return globals;
}

function savedFiles(wowDir) {
  const accounts = path.join(wowDir, 'WTF', 'Account');
  if (!fs.existsSync(accounts)) return [];
  const files = [];
  for (const account of fs.readdirSync(accounts)) {
    const file = path.join(accounts, account, 'SavedVariables', ADDON_FILE);
    if (fs.existsSync(file)) files.push({ file, mtime: fs.statSync(file).mtimeMs });
  }
  return files.sort((a, b) => b.mtime - a.mtime);
}

const asList = v => (Array.isArray(v) ? v : v && typeof v === 'object' ? Object.values(v) : []);

function readSurvey(wowDir = WOW_DIR) {
  const files = savedFiles(wowDir);
  if (!files.length) {
    return { errors: ['No saved settings of the addon in ' + path.join(wowDir, 'WTF', 'Account') + '. Do a /reload in game, or set WOW_DIR.'] };
  }
  const { file, mtime } = files[0];
  let globals;
  try {
    globals = parseLua(fs.readFileSync(file, 'utf8'));
  } catch (error) {
    return { errors: ['The saved settings could not be read: ' + error.message], saved: mtime };
  }
  const survey = (globals[DB_NAME] || {}).devSurvey;
  if (!survey || typeof survey !== 'object') {
    return { errors: ['No survey in the saved settings yet: press Start in the Dev tab, then /reload.'], saved: mtime };
  }
  const entries = survey.entries || {};
  return {
    errors: [],
    saved: mtime,
    survey: {
      survey: 1,
      started: survey.started,
      recording: survey.recording === true,
      entries: asList(survey.order).filter(key => entries[key]).map(key => ({ ...entries[key], key })),
    },
  };
}

function listShots(wowDir = WOW_DIR) {
  const dir = path.join(wowDir, 'Screenshots');
  if (!fs.existsSync(dir)) return [];
  return fs.readdirSync(dir).filter(f => SHOT.test(f)).map(f => ({ name: f, mtime: fs.statSync(path.join(dir, f)).mtimeMs }));
}

function shotFile(name, wowDir = WOW_DIR) {
  if (!SHOT.test(name)) return null;
  const file = path.join(wowDir, 'Screenshots', name);
  return fs.existsSync(file) ? file : null;
}

module.exports = { WOW_DIR, parseLua, readSurvey, listShots, shotFile };
