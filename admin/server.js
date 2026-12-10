const http = require('http');
const https = require('https');
const fs = require('fs');
const path = require('path');
const generate = require('./generate');
const survey = require('./survey');

const ROOT = generate.ROOT;
const PUBLIC = path.join(__dirname, 'public');
const PORT = Number(process.env.PORT) || 4173;
const TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.tga': 'application/octet-stream',
};

const MEDIA = path.join(ROOT, 'Media');
const ICONS = path.join(ROOT, 'data', 'icons');
const NAME = /^[A-Za-z0-9_]+$/;

function tgaSize(buffer) {
  if (buffer.length < 18 || buffer[2] !== 2 || buffer[16] !== 32) return null;
  const width = buffer[12] | (buffer[13] << 8);
  const height = buffer[14] | (buffer[15] << 8);
  if (!width || !height || width > 256 || height > 256 || buffer.length !== 18 + buffer[0] + width * height * 4) return null;
  return { width, height };
}

function listIcons() {
  const names = new Set();
  for (const f of fs.readdirSync(MEDIA)) if (f.endsWith('.tga')) names.add(f.slice(0, -4));
  if (fs.existsSync(ICONS)) for (const f of fs.readdirSync(ICONS)) if (f.endsWith('.svg')) names.add(f.slice(0, -4));
  return [...names].sort().map(name => {
    const tga = path.join(MEDIA, name + '.tga');
    const svg = path.join(ICONS, name + '.svg');
    const size = fs.existsSync(tga) ? tgaSize(fs.readFileSync(tga)) : null;
    return {
      name,
      tga: !!size,
      width: size ? size.width : 64,
      height: size ? size.height : 64,
      svg: fs.existsSync(svg) ? fs.readFileSync(svg, 'utf8') : null,
    };
  });
}

const CACHE = path.join(__dirname, 'cache');
const AGENT = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124 Safari/537.36';
let queue = Promise.resolve();

function download(url, redirects = 2) {
  return new Promise((resolve, reject) => {
    https.get(url, { headers: { 'User-Agent': AGENT } }, res => {
      if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.location && redirects > 0) {
        res.resume();
        resolve(download(new URL(res.headers.location, url).toString(), redirects - 1));
        return;
      }
      const chunks = [];
      res.on('data', c => chunks.push(c));
      res.on('end', () => resolve({ status: res.statusCode, type: res.headers['content-type'] || '', body: Buffer.concat(chunks) }));
      res.on('error', reject);
    }).on('error', reject);
  });
}

function remote(url) {
  const pause = url.includes('zamimg.com') ? 0 : 300;
  const job = queue.then(() => download(url)).then(r => new Promise(done => setTimeout(() => done(r), pause)));
  queue = job.catch(() => null);
  return job;
}

async function cached(file, fetchIt) {
  if (fs.existsSync(file)) return fs.readFileSync(file);
  const body = await fetchIt();
  if (!body) return null;
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, body);
  return body;
}

async function wowheadItem(id) {
  const body = await cached(path.join(CACHE, 'items', id + '.json'), async () => {
    const r = await remote('https://nether.wowhead.com/forever/tooltip/item/' + id);
    if (r.status !== 200 || !r.type.includes('json')) return null;
    const data = JSON.parse(r.body.toString('utf8'));
    if (!data.name) return null;
    return Buffer.from(JSON.stringify({ id, name: data.name, quality: data.quality, icon: data.icon }));
  });
  return body ? JSON.parse(body.toString('utf8')) : null;
}

function wowheadIcon(name) {
  return cached(path.join(CACHE, 'icons', name + '.jpg'), async () => {
    const r = await remote('https://wow.zamimg.com/images/wow/icons/large/' + name + '.jpg');
    return r.status === 200 && r.type.startsWith('image/') ? r.body : null;
  });
}

function wowheadMap(zone) {
  return cached(path.join(CACHE, 'maps', zone + '.jpg'), async () => {
    for (const url of [
      'https://wow.zamimg.com/images/wow/classicplus/maps/enus/normal/' + zone + '.jpg',
      'https://wow.zamimg.com/images/wow/classic/maps/enus/zoom/' + zone + '.jpg',
    ]) {
      const r = await remote(url);
      if (r.status === 200 && r.type.startsWith('image/')) return r.body;
    }
    return null;
  });
}

function usedTexts() {
  const keys = new Set();
  for (const f of fs.readdirSync(ROOT)) {
    if (!f.endsWith('.lua') || f === 'Locales.lua') continue;
    const lua = fs.readFileSync(path.join(ROOT, f), 'utf8');
    for (const m of lua.matchAll(/\bL\.([A-Z][A-Z0-9_]*)/g)) keys.add(m[1]);
    for (const m of lua.matchAll(/L\[\s*"([A-Z][A-Z0-9_]*)"\s*\]/g)) keys.add(m[1]);
  }
  return [...keys];
}

function send(res, status, body, type) {
  res.writeHead(status, { 'Content-Type': type || 'application/json; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end(typeof body === 'string' || Buffer.isBuffer(body) ? body : JSON.stringify(body));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    req.on('data', chunk => {
      size += chunk.length;
      if (size > 20 * 1024 * 1024) { reject(new Error('Request too large')); req.destroy(); return; }
      chunks.push(chunk);
    });
    req.on('end', () => resolve(Buffer.concat(chunks).toString('utf8')));
    req.on('error', reject);
  });
}

function serveFile(res, file) {
  fs.readFile(file, (error, content) => {
    if (error) return send(res, 404, { error: 'Not found' });
    send(res, 200, content, TYPES[path.extname(file)] || 'application/octet-stream');
  });
}

async function handle(req, res) {
  const url = new URL(req.url, 'http://localhost');
  const route = decodeURIComponent(url.pathname);

  if (route === '/api/data' && req.method === 'GET') return send(res, 200, generate.readData());

  if (route === '/api/icons' && req.method === 'GET') return send(res, 200, listIcons());

  if (route === '/api/texts/used' && req.method === 'GET') return send(res, 200, usedTexts());

  if (route === '/api/survey' && req.method === 'GET') {
    const result = survey.readSurvey();
    return send(res, result.survey ? 200 : 404, result);
  }

  if (route === '/api/screenshots' && req.method === 'GET') return send(res, 200, survey.listShots());

  const shot = route.match(/^\/screenshots\/([^/\\]+)$/);
  if (shot && req.method === 'GET') {
    const file = survey.shotFile(shot[1]);
    return file ? serveFile(res, file) : send(res, 404, { error: 'Not found' });
  }

  const wItem = route.match(/^\/api\/wowhead\/item\/(\d+)$/);
  if (wItem && req.method === 'GET') {
    try {
      const item = await wowheadItem(Number(wItem[1]));
      return item ? send(res, 200, item) : send(res, 404, { errors: ['Wowhead has no item ' + wItem[1] + ' for WoW Forever.'] });
    } catch (error) {
      return send(res, 502, { errors: ['Wowhead could not be reached: ' + error.message] });
    }
  }

  const wIcon = route.match(/^\/api\/wowhead\/icon\/([a-z0-9_\-]+)\.jpg$/i);
  const wMap = route.match(/^\/api\/wowhead\/map\/(\d+)\.jpg$/);
  if ((wIcon || wMap) && req.method === 'GET') {
    try {
      const body = wIcon ? await wowheadIcon(wIcon[1].toLowerCase()) : await wowheadMap(wMap[1]);
      if (!body) return send(res, 404, { errors: ['Not found on Wowhead.'] });
      res.writeHead(200, { 'Content-Type': 'image/jpeg', 'Cache-Control': 'max-age=86400' });
      return res.end(body);
    } catch (error) {
      return send(res, 502, { errors: ['Wowhead could not be reached: ' + error.message] });
    }
  }

  const icon = route.match(/^\/api\/icons\/([A-Za-z0-9_]+)$/);
  if (icon && req.method === 'PUT') {
    let body;
    try {
      body = JSON.parse(await readBody(req));
    } catch (error) {
      return send(res, 400, { errors: ['The icon sent is not valid JSON.'] });
    }
    const name = icon[1];
    if (!NAME.test(name)) return send(res, 400, { errors: ['Invalid icon name.'] });
    if (typeof body.svg !== 'string' || !/^\s*<svg[\s>]/.test(body.svg) || body.svg.length > 2 * 1024 * 1024) {
      return send(res, 422, { errors: ['The drawing must be an SVG.'] });
    }
    const tga = Buffer.from(String(body.tga || ''), 'base64');
    if (!tgaSize(tga)) return send(res, 422, { errors: ['The game image is not a valid 32-bit TGA.'] });
    fs.mkdirSync(ICONS, { recursive: true });
    fs.writeFileSync(path.join(ICONS, name + '.svg'), body.svg.trim() + '\n');
    fs.writeFileSync(path.join(MEDIA, name + '.tga'), tga);
    return send(res, 200, { errors: [], written: ['data/icons/' + name + '.svg', 'Media/' + name + '.tga'] });
  }

  if (route === '/api/data' && req.method === 'PUT') {
    let data;
    try {
      data = JSON.parse(await readBody(req));
    } catch (error) {
      return send(res, 400, { errors: ['The data sent is not valid JSON.'] });
    }
    const missing = generate.DATA_FILES.filter(name => data[name] === undefined);
    if (missing.length) return send(res, 400, { errors: ['Missing data: ' + missing.join(', ')] });
    const result = generate.save(ROOT, data);
    return send(res, result.errors.length ? 422 : 200, result);
  }

  const media = route.match(/^\/media\/([A-Za-z0-9_]+)\.tga$/);
  if (media && req.method === 'GET') return serveFile(res, path.join(MEDIA, media[1] + '.tga'));

  if (req.method !== 'GET') return send(res, 405, { error: 'Method not allowed' });
  const file = path.normalize(path.join(PUBLIC, route === '/' ? 'index.html' : route));
  if (!file.startsWith(PUBLIC + path.sep)) return send(res, 403, { error: 'Forbidden' });
  return serveFile(res, file);
}

http.createServer((req, res) => {
  handle(req, res).catch(error => send(res, 500, { errors: [error.message] }));
}).listen(PORT, '127.0.0.1', () => {
  console.log('Biome Ahead admin: http://localhost:' + PORT);
  console.log('WoW folder: ' + survey.WOW_DIR);
});
