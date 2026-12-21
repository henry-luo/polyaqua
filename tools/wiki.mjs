// Builds the PolyAqua wiki in docs/wiki: one page per model and an index.
//
//   node tools/wiki.mjs           write docs/wiki/index.html and <id>.html
//   node tools/wiki.mjs --check   report models without a text or photo
//
// Each page joins three sources:
// - the model catalog, data/models.json (names, category, levels, credit);
// - docs/wiki/text/<id>.md (see tools/wiki-text.mjs). The article is light
//   Markdown: a lead paragraph, "## " headings, *italic*, **bold**,
//   [text](url), and [[id]] or [[id|words]] for a link to another page;
// - docs/wiki/photos.json: a photo on Wikimedia Commons and its credit,
//   found by tools/wiki-photos.mjs.
// The page ends with the live viewer in a frame (../../../?embed#id).
import {writeFileSync, mkdirSync, readFileSync, existsSync, readdirSync, unlinkSync, rmdirSync} from 'node:fs';
import {join, dirname} from 'node:path';
import {WIKI, catalog, texts, pageKey} from './wiki-text.mjs';
import {aliases} from '../src/aliases.js';
import {categories, svg, number, bytes} from '../src/ui.js';

const check = process.argv.includes('--check');
const rows = catalog();
const byId = new Map(rows.map(r => [r.id, r]));
const byModel = texts(rows);
const photos = existsSync(join(WIKI, 'photos.json')) ? JSON.parse(readFileSync(join(WIKI, 'photos.json'), 'utf8')) : {};
const photoOf = row => photos[pageKey(row, byModel)];

// Facts shown in the infobox, in order, with their labels.
const TAXA = [['kingdom', 'Kingdom'], ['phylum', 'Phylum'], ['class', 'Class'], ['order', 'Order'], ['family', 'Family']];
const FACTS = [['native', 'Native range'], ['habitat', 'Habitat'], ['size', 'Size'], ['diet', 'Diet'],
  ['type', 'Type'], ['material', 'Material'], ['origin', 'Origin'], ['use', 'In the aquarium'], ['also', 'Also called']];
const KINGDOM = {'Water plants': 'Plantae', Fish: 'Animalia', Invertebrates: 'Animalia', 'Corals & sponges': 'Animalia',
  'Marine mammals': 'Animalia', Amphibians: 'Animalia', Reptiles: 'Animalia'};

const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const href = id => `../${id}.html`;
const common = name => name.split(' · ')[0];

// Inline Markdown on escaped text.
function inline(s) {
  return esc(s)
    .replace(/\[\[([a-z0-9_-]+\/[a-zA-Z0-9_-]+)(?:\|([^\]]+))?\]\]/g, (all, id, words) => {
      const r = byId.get(id);
      if (!r) throw Error(`link to unknown model ${id}`);
      return `<a href="${href(id)}">${words ?? esc(r.name)}</a>`;
    })
    .replace(/\[([^\]]+)\]\((https?:[^)\s]+)\)/g, '<a href="$2">$1</a>')
    .replace(/\*\*([^*]+)\*\*/g, '<b>$1</b>')
    .replace(/\*([^*]+)\*/g, '<i>$1</i>');
}
function article(body) {
  const out = [];
  for (const block of body.split(/\n\s*\n/)) {
    let rest = block.trim();
    if (rest.startsWith('## ')) {
      const nl = rest.indexOf('\n');
      out.push(`<h2>${inline(nl < 0 ? rest.slice(3) : rest.slice(3, nl))}</h2>`);
      rest = nl < 0 ? '' : rest.slice(nl + 1).trim();
    }
    if (rest) out.push(`<p>${inline(rest.replace(/\s*\n\s*/g, ' '))}</p>`);
  }
  return out.join('\n');
}
const plain = s => s.replace(/\[\[([^\]|]+)(?:\|([^\]]+))?\]\]/g, (a, id, words) => words ?? byId.get(id)?.name ?? id)
  .replace(/\[([^\]]+)\]\([^)]+\)/g, '$1').replace(/\*+/g, '');

// Genus and species in italics; ranks above genus, "sp." and descriptors after "•" upright.
function latin(name) {
  const [taxon, ...rest] = name.split(' • ');
  const words = esc(taxon).split(' ').map(w => /^(spp?\.|var\.|×)$/.test(w) || /(idae|inae|aria|allia)$/.test(w) ? w : `<i>${w}</i>`);
  return [words.join(' ').replace(/<\/i> <i>/g, ' '), ...rest.map(esc)].join(' • ');
}
const binomial = s => /^([A-Z][a-z]+) (?:[a-z]+|spp?\.)(?: [a-z]+)?$/.exec(s ?? '');

const header = (root, editor) => `<header>
  <a class="brand" href="${root}docs/wiki/"><img src="${root}mark.svg" width="38" height="38" alt=""><span>Poly<span class="aqua">Aqua</span></span> <small>Wiki</small></a>
  <div class="grow"></div>
  <a class="editor-link" href="${editor}">${svg('cube')}3D editor</a>
  <a href="https://github.com/henry-luo/polyaqua" target="_blank" rel="noopener" aria-label="GitHub repository">${svg('github')}<span>GitHub</span></a>
</header>`;
const head = (root, title, description) => `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="theme-color" content="#081b25">
<title>${esc(title)}</title>
<meta name="description" content="${esc(description)}">
<link rel="icon" href="${root}mark.svg">
<link rel="stylesheet" href="${root}style.css">
<link rel="stylesheet" href="${root}docs/wiki/wiki.css">
</head>`;

function photoFigure(row, photo) {
  if (!photo) return '';
  const license = photo.license && (photo.licenseUrl ? `<a href="${esc(photo.licenseUrl)}">${esc(photo.license)}</a>` : esc(photo.license));
  const commons = `<a href="${esc(photo.page)}">Wikimedia Commons</a>`;
  const credit = photo.artist ? `Photo: ${esc(photo.artist)}${license ? `, ${license}` : ''}, via ${commons}.`
    : `Photo from ${commons}${license ? ` (${license})` : ''}; the author is named on its file page.`;
  const subject = photo.caption ? esc(photo.caption) : esc(common(row.name));
  return `<figure class="photo">
<a href="${esc(photo.page)}"><img src="${esc(photo.thumb)}" width="${photo.width}" height="${photo.height}" alt="${subject}"></a>
<figcaption>${subject}. ${credit}</figcaption>
</figure>`;
}

function infobox(row, facts, scientific) {
  const tr = (label, value) => `<tr><th>${label}</th><td>${value}</td></tr>`;
  const section = name => `<tr><th colspan="2" class="section">${name}</th></tr>`;
  const kingdom = facts.kingdom ?? KINGDOM[row.family];
  const taxa = TAXA.map(([k, label]) => [k, label, k === 'kingdom' ? kingdom : facts[k]]).filter(([, , v]) => v && v !== 'none')
    .map(([, label, v]) => tr(label, esc(v)));
  const b = binomial(scientific);
  const genus = facts.genus ?? b?.[1];
  if (genus && genus !== 'none') taxa.push(tr('Genus', `<i>${esc(genus)}</i>`));
  if (scientific) taxa.push(tr(b && !/spp?\.$/.test(scientific) ? 'Species' : 'Scientific name', latin(scientific)));
  const natural = FACTS.filter(([k]) => facts[k]).map(([k, label]) => tr(label, inline(facts[k])));
  const motion = [row.motion, row.alternateMotion].filter(Boolean).join(' · ') || 'Static';
  const levels = row.levels.map((m, i) => tr(`L${i} · ${['full', 'game', 'mobile'][i]}`, `${number(m.triangles)} triangles · ${bytes(m.bytes)}`));
  const texture = row.levels[0].textureBytes ? [tr('Texture memory', row.levels.map((m, i) => `L${i} ${bytes(m.textureBytes)}`).join(' · '))] : [];
  return `<table class="infobox">
<tr><th colspan="2" class="title">${esc(row.name)}</th></tr>
${[...(taxa.length ? [section(kingdom ? 'Scientific classification' : 'Classification'), ...taxa] : []),
    ...(natural.length ? [section(kingdom ? 'Natural history' : 'About'), ...natural] : []),
    section('PolyAqua model'), tr('Model ID', `<code>${esc(row.id)}</code>`), tr('Category', esc(categories(row).join(', '))),
    ...(row.habitat && row.habitat !== 'Unknown' ? [tr('Tank', esc(row.habitat))] : []), tr('Motion', esc(motion)),
    ...levels, ...texture, tr('Credit', esc(row.credit))].join('\n')}
</table>`;
}

function page(row, i) {
  const text = byModel.get(row.id);
  const facts = text?.facts ?? {};
  const scientific = facts.scientific ?? row.scientific ?? '';
  const prev = rows[(i + rows.length - 1) % rows.length], next = rows[(i + 1) % rows.length];
  const root = '../'.repeat(row.id.split('/').length + 1);
  const lead = text ? plain(text.body.split(/\n\s*\n/)[0]) : `${row.name}${scientific ? ` (${scientific})` : ''}, a PolyAqua model.`;
  const sentence = lead.match(/^.*?[.!?](\s|$)/)?.[0].trim() ?? lead;
  const group = categories(row).join(' / ');
  const refs = (row.references ?? []).map((url, n) => `<a href="${esc(url)}" rel="noreferrer">photo ${n + 1} ↗</a>`);
  const shared = text && text.models.length > 1 ? text.models.filter(id => id !== row.id).map(id => `<a href="${href(id)}">${esc(byId.get(id).name)}</a>`) : [];
  return `${head(root, `${row.name}${scientific ? ` (${scientific.split(' • ')[0]})` : ''} · PolyAqua Wiki`, sentence)}
<body class="wiki">
${header(root, `${root}#${esc(row.id)}`)}
<main>
<article class="species">
<a class="back" href="../">← All models</a>
<div class="eyebrow">${esc(group)}</div>
<h1>${esc(row.name)}</h1>
${scientific ? `<p class="latin">${latin(scientific)}${facts.family ? ` · ${esc(facts.family.split(' (')[0])}` : ''}</p>` : ''}
${infobox(row, facts, scientific)}
${photoFigure(row, photoOf(row))}
<div class="text">
${text ? article(text.body) : '<p class="missing">No description yet.</p>'}
${shared.length ? `<p class="shared">The same notes describe ${shared.join(', ')}.</p>` : ''}
</div>
<section class="views">
<h2>Front, side and three-quarter views</h2>
<img src="${root}docs/views/${esc(row.id)}.webp" width="960" height="200" alt="Front, side and three-quarter views of the ${esc(common(row.name))} model" loading="lazy">
</section>
<section class="model">
<h2>3D model</h2>
<iframe data-src="${root}?embed#${esc(row.id)}" title="PolyAqua 3D model of the ${esc(common(row.name))}" loading="lazy" allow="fullscreen"></iframe>
<p class="hint">Drag to orbit and scroll to zoom. Switch between L0, L1 and L2 or play the motion with the controls. <a class="editor-link" href="${root}#${esc(row.id)}">Open the model in the 3D editor</a> to download a GLB.</p>
<p class="hint">Model credit: ${esc(row.credit)}.${refs.length ? ` Modeling references: ${refs.join(', ')}.` : ''} <a href="https://github.com/henry-luo/polyaqua/blob/main/NOTICE.md">Sources and licenses ↗</a></p>
</section>
</article>
</main>
<footer class="pager">
<a href="${href(prev.id)}">← ${esc(prev.name)}</a>
<a href="../">All ${number(rows.length)} models</a>
<a href="${href(next.id)}">${esc(next.name)} →</a>
<p>Text written for PolyAqua (MIT license). Photo credits are given under each photo.</p>
</footer>
<script>
// #lod=1 or #lod=2 carries the editor's detail level into the frame and links.
const level=/(?:^#|&)lod=([12])(?:&|$)/.exec(location.hash)?.[1], frame=document.querySelector('iframe');
frame.src=frame.dataset.src+(level?'&lod='+level:'');
if(level) for(const a of document.querySelectorAll('a.editor-link')) a.href+='&lod='+level;
</script>
</body>
</html>
`;
}

function index() {
  const cards = rows.map(r => {
    const scientific = byModel.get(r.id)?.facts.scientific ?? r.scientific;
    const keys = [r.name, scientific, r.id, r.habitat, ...categories(r)].filter(Boolean).join(' ').toLowerCase();
    const groups = '|' + categories(r).join('|').toLowerCase() + '|';
    return `<a class="item" href="${esc(r.id)}.html" data-k="${esc(keys)}" data-c="${esc(groups)}"><img src="../cards/${esc(r.id)}.webp" alt="" loading="lazy" width="74" height="54"><span><strong>${esc(r.name)}</strong><i>${esc(scientific || categories(r).join(' / '))}</i></span></a>`;
  });
  const families = [...new Set(rows.flatMap(categories))].sort()
    .map(f => `<option value="${esc(f.toLowerCase())}">${esc(f)} (${rows.filter(r => categories(r).includes(f)).length})</option>`);
  const written = rows.filter(r => byModel.has(r.id)).length, pictured = rows.filter(photoOf).length;
  return `${head('../../', `PolyAqua Wiki · ${rows.length} aquatic models`, 'Notes, reference photos and live 3D models for every fish, invertebrate, coral, water plant and aquarium object in PolyAqua.')}
<body class="wiki">
${header('../../', '../../')}
<main class="index">
<div class="row"><h1>Aquatic models</h1><span id="total">${number(rows.length)}</span></div>
<p class="intro">One page for each model in <a href="../../">PolyAqua</a>: notes on the animal, plant or object, ${pictured === rows.length ? 'a reference photo' : `a reference photo on ${number(pictured)} pages`}, the model’s facts and the live 3D model.${written < rows.length ? ` ${number(written)} pages have notes so far.` : ''}</p>
<div class="filters">
<label class="search">${svg('search')}<input id="filter" type="search" placeholder="Search names, categories or IDs" aria-label="Search models"></label>
<label class="select"><select id="family" aria-label="Category"><option value="">All categories</option>${families.join('')}</select></label>
</div>
<div id="cards">
${cards.join('\n')}
</div>
<p id="empty" hidden>No matching models.</p>
</main>
<script>
// Older links named the model in the hash: docs/wiki/#aqua-life/axolotl&lod=2.
const [key,option]=location.hash.slice(1).split('&');
const id=${JSON.stringify(aliases)}[key]??key;
if(id && document.querySelector('#cards a[href="'+CSS.escape(id)+'.html"]'))
  location.replace(id+'.html'+(/^lod=[12]$/.test(option||'')?'#'+option:''));
const filter=document.getElementById('filter'), family=document.getElementById('family');
const cards=[...document.querySelectorAll('#cards .item')];
function update() {
  const query=filter.value.trim().toLowerCase(), group=family.value;
  let count=0;
  for(const card of cards) {
    card.hidden=!card.dataset.k.includes(query) || (group && !card.dataset.c.includes('|'+group+'|'));
    if(!card.hidden) count++;
  }
  document.getElementById('total').textContent=count.toLocaleString('en-US');
  document.getElementById('empty').hidden=count!==0;
}
filter.oninput=family.onchange=update;
update();
</script>
</body>
</html>
`;
}

const missing = [];
rows.forEach((row, i) => {
  if (!byModel.has(row.id)) missing.push(`${row.id}: no text`);
  if (!photoOf(row) && byModel.get(row.id)?.facts.photo !== 'none') missing.push(`${row.id}: no photo`);
  if (check) return;
  const file = join(WIKI, row.id + '.html');
  mkdirSync(dirname(file), {recursive: true});
  writeFileSync(file, page(row, i));
});
if (!check) {
  // Preserve bookmarks to the former tank pages, including their LOD.
  for(const [old,id] of Object.entries(aliases)) {
    if(!byId.has(id) || byId.has(old)) throw Error('Invalid alias '+old);
    const file=join(WIKI,old+'.html');
    mkdirSync(dirname(file),{recursive:true});
    writeFileSync(file,`<!doctype html>
<meta charset="utf-8">
<title>${esc(byId.get(id).name)} · PolyAqua</title>
<a href="${href(id)}">${esc(byId.get(id).name)}</a>
<script>location.replace('${href(id)}'+location.hash)</script>
`);
  }
  for (const group of readdirSync(WIKI, {withFileTypes: true}).filter(d => d.isDirectory() && d.name !== 'text')) {
    const dir = join(WIKI, group.name);
    for (const f of readdirSync(dir)) {
      const id=group.name+'/'+f.slice(0,-5);
      if (f.endsWith('.html') && !byId.has(id) && !aliases[id]) unlinkSync(join(dir,f));
    }
    if (!readdirSync(dir).length) rmdirSync(dir);
  }
  writeFileSync(join(WIKI, 'index.html'), index());
}
if (check && missing.length) console.log(missing.join('\n'));
const written = rows.filter(r => byModel.has(r.id)).length;
console.log(`${rows.length} models: ${written} with text, ${rows.filter(photoOf).length} with a photo${check ? '' : '; pages written to docs/wiki'}.`);
