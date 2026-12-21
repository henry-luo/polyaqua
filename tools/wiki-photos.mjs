// Finds a reference photo on Wikimedia Commons for each wiki page and
// records it, with its credit, in docs/wiki/photos.json. The pages link to
// the photo on Wikimedia; no image is copied into the repository.
//
//   node tools/wiki-photos.mjs                        look up pages without a photo
//   node tools/wiki-photos.mjs --refresh              look up every page again
//   node tools/wiki-photos.mjs aqua-sea/flame-angel   look up these pages again (comma-separated)
//
// It tries English Wikipedia articles in turn and takes the first lead image
// hosted on Commons, so the image is freely licensed: the "article" fact if
// the text gives one, then the scientific name, the common name and the
// binomial. A genus is tried only for a model named at genus level. Objects
// without a scientific name are looked up only through an "article" fact.
// Maps, plates and drawings are passed over while another candidate has a
// photo. To choose a photo by hand, add "photo: File:Name.jpg" to the
// text's facts; "photo: none" keeps a page without one.
import {readFileSync, writeFileSync, existsSync} from 'node:fs';
import {join} from 'node:path';
import {WIKI, catalog, texts, pageKey} from './wiki-text.mjs';

const OUT = join(WIKI, 'photos.json');
const WIDTH = 500;
const HEADERS = {'User-Agent': 'wiki-photo-lookup/1.0 (static site build script)', 'Api-User-Agent': 'wiki-photo-lookup/1.0'};

const arg = process.argv.slice(2).find(a => !a.startsWith('--'));
const refresh = process.argv.includes('--refresh');
const photos = existsSync(OUT) ? JSON.parse(readFileSync(OUT, 'utf8')) : {};

// One entry per page: a text shared by several models is looked up once.
const rows = catalog(), byModel = texts(rows);
const pages = new Map();
for (const row of rows) {
  const key = pageKey(row, byModel);
  if (!pages.has(key)) pages.set(key, {key, row: rows.find(r => r.id === key) ?? row, facts: byModel.get(row.id)?.facts ?? {}});
}
for (const key of Object.keys(photos)) if (!pages.has(key)) delete photos[key];

const override = p => (/^(File:.+|none)$/.test(p.facts.photo ?? '') ? p.facts.photo : null);
const wanted = [...pages.values()].filter(p => {
  if (arg) return arg.split(',').includes(p.key);
  const o = override(p);
  if (o === 'none') return Boolean(photos[p.key]);
  // A changed "article", scientific name or caption looks the page up again.
  return refresh || !photos[p.key] || (photos[p.key].caption ?? null) !== (p.facts.caption ?? null) ||
    (o ? photos[p.key].file !== o : photos[p.key].query !== candidates(p).join('|'));
});

function candidates(p) {
  const list = (p.facts.article ?? '').split('|').map(s => s.trim()).filter(Boolean);
  const scientific = (p.facts.scientific ?? p.row.scientific ?? '').split(' • ')[0].trim();
  const living = scientific || p.facts.kingdom;
  if (!living) return list;
  const words = scientific.split(' ');
  const genusLevel = words.length === 1 || /^spp?\.$/.test(words[1] ?? '');
  list.push(scientific.replace(/ spp?\.$/, ''), p.row.name.split(' · ')[0], words.slice(0, 2).join(' '));
  if (genusLevel) list.push(words[0]);
  return [...new Set(list.filter(s => s && !/^spp?\.$/.test(s)))];
}

const DRAWING = /\.(svg|gif|tiff?|png)$|map|range|distribution|illustrat|plate|drawing|sketch|lithograph|engraving|tafel|watercolou?r|diagram|skeleton|specimen|museum|preserved|stamp|bloch|fmib|NOAA_FISHES|poster|logo/i;

// Wikimedia allows a client that sends no contact details 10 requests a
// minute: one request at a time, at least PACE ms apart, and a 429 waits
// for its Retry-After (or backs off from 5 s).
const PACE = 7000;
const sleep = ms => new Promise(res => setTimeout(res, ms));
let last = 0;
async function api(host, params) {
  const url = `https://${host}/w/api.php?` + new URLSearchParams({format: 'json', formatversion: '2', ...params});
  for (let attempt = 0; ; attempt++) {
    await sleep(Math.max(0, last + PACE - Date.now()));
    last = Date.now();
    // A dropped connection is retried like a 429.
    const r = await fetch(url, {headers: HEADERS}).catch(e => ({error: e}));
    if (r.ok) return r.json();
    if ((r.error ? false : r.status !== 429) || attempt >= 5) throw r.error ?? Error(`${host}: HTTP ${r.status}`);
    const wait = 1000 * (+r.headers?.get('retry-after') || 5 * 2 ** attempt);
    console.log(`${host}: ${r.error ? 'no connection' : 'busy'}, waiting ${Math.round(wait / 1000)} s`);
    await sleep(wait);
  }
}
const chunks = (xs, n) => Array.from({length: Math.ceil(xs.length / n)}, (_, i) => xs.slice(i * n, i * n + n));

// Wikipedia: lead image of each candidate article.
const titles = [...new Set(wanted.flatMap(p => (override(p) ? [] : candidates(p))))];
const leadImage = new Map();
for (const group of chunks(titles, 50)) {
  const q = (await api('en.wikipedia.org', {action: 'query', prop: 'pageimages', piprop: 'name', redirects: '1', titles: group.join('|')})).query;
  const to = new Map();
  for (const n of q.normalized ?? []) to.set(n.from, n.to);
  for (const r of q.redirects ?? []) to.set(r.from, r.to);
  const image = new Map((q.pages ?? []).filter(pg => pg.pageimage).map(pg => [pg.title, pg.pageimage]));
  for (const t of group) {
    let u = t;
    for (let i = 0; i < 3 && to.has(u); i++) u = to.get(u);
    if (image.has(u)) leadImage.set(t, {file: `File:${image.get(u)}`, article: u});
  }
}

// Commons: the files, with their license and author. A file that is not on
// Commons (a non-free image kept on Wikipedia itself) is not used.
const files = [...new Set([...leadImage.values()].map(v => v.file).concat(wanted.map(override).filter(o => o && o !== 'none')))];
const info = new Map();
// Commons fills in "No machine-readable author provided. User:X assumed
// (based on copyright claims)." when a file names no author: keep X.
function cleanArtist(a) {
  const m = /No machine-readable author provided\.\s*(?:User:)?([^\s(]+)/.exec(a);
  if (m) a = m[1];
  a = a.replace(/^User:/, '').replace(/\s*\(talk\)\s*$/i, '').replace(/\s*\(\s*https?:\S+\s*\)/g, '').replace(/\s*https?:\S+/g, '').trim();
  return a.length > 90 ? a.slice(0, 87).replace(/\s+\S*$/, '') + '…' : a;
}
const strip = html => String(html ?? '').replace(/<[^>]*>/g, ' ').replace(/&amp;/g, '&').replace(/&quot;/g, '"').replace(/&#0?39;/g, "'")
  .replace(/&nbsp;/g, ' ').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/\s+/g, ' ').trim();
for (const group of chunks(files, 50)) {
  const q = (await api('commons.wikimedia.org', {action: 'query', prop: 'imageinfo', iiprop: 'url|size|mime|extmetadata', iiurlwidth: String(WIDTH), titles: group.join('|')})).query;
  const to = new Map((q.normalized ?? []).map(n => [n.to, n.from]));
  for (const pg of q.pages ?? []) {
    const ii = pg.imageinfo?.[0];
    if (!ii || pg.missing) continue;
    const m = ii.extmetadata ?? {};
    info.set(to.get(pg.title) ?? pg.title, {
      file: pg.title, page: ii.descriptionurl, thumb: ii.thumburl ?? ii.url, width: ii.thumbwidth ?? ii.width, height: ii.thumbheight ?? ii.height,
      mime: ii.mime, artist: cleanArtist(strip(m.Artist?.value)) || null, license: strip(m.LicenseShortName?.value) || null, licenseUrl: m.LicenseUrl?.value ?? null,
    });
  }
}

const doubtful = [], none = [], kept = [];
for (const p of wanted) {
  const o = override(p);
  if (o === 'none') { kept.push(p.key); delete photos[p.key]; continue; }
  let pick = null, pickQuery;
  if (o) pick = info.get(o) && {...info.get(o), source: 'chosen by hand'};
  else {
    pickQuery = candidates(p).join('|');
    const found = candidates(p).map(t => leadImage.get(t) && info.get(leadImage.get(t).file) && {...info.get(leadImage.get(t).file), source: leadImage.get(t).article}).filter(Boolean);
    pick = found.find(f => !DRAWING.test(f.file) && f.mime === 'image/jpeg') ?? found.find(f => !DRAWING.test(f.file)) ?? found[0] ?? null;
    if (pick && (DRAWING.test(pick.file) || pick.mime !== 'image/jpeg')) doubtful.push(`${p.key}: ${pick.file}`);
  }
  if (!pick) { none.push(p.key); delete photos[p.key]; continue; }
  if (p.facts.caption) pick.caption = p.facts.caption;
  if (pickQuery) pick.query = pickQuery;
  delete pick.mime;
  photos[p.key] = pick;
}
const sorted = Object.fromEntries(Object.keys(photos).sort().map(k => [k, photos[k]]));
writeFileSync(OUT, JSON.stringify(sorted, null, 1) + '\n');
console.log(`${wanted.length} looked up: ${wanted.length - none.length - kept.length} found, ${none.length + kept.length} without a photo.`);
if (kept.length) console.log(`Kept without a photo (photo: none): ${kept.join(', ')}`);
if (none.length) console.log(`No photo: ${none.join(', ')}`);
if (doubtful.length) console.log(`Check these (drawing, map or not a JPEG):\n  ${doubtful.join('\n  ')}`);
