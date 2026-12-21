import {aliases} from './aliases.js';
import {catalog,loadModel,address} from './aqua.js';
import {stage} from './stage.js';
import {icon,number,bytes,categories,showDetails} from './ui.js';

const $=selector=>document.querySelector(selector);
const $$=selector=>document.querySelectorAll(selector);
const first=['aqua-sea/flame-angel','aqua-sea/sea-turtle','nachat-fish/kakurekumanomi','aqua-life/axolotl',
  'aqua-sea/blueface-angel','aqua-sea/bottlenose','aqua-sea/seahorse','aqua-sea/cleaner-shrimp',
  'homer-coral/hammer','aqua-sea/whale-shark','plant2/white-lily','aqua-sea/octopus',
  'aqua-sea/copperband-butterflyfish','aqua-sea/moon-jelly','world-fish/pterois-volitans','aquascaping/rock-arch'];
const canvas=$('canvas');
// A wiki page frames the viewer with ?embed: no library, header or downloads.
const embed=document.documentElement.classList.contains('embed');
let viewer;
try {viewer=stage(canvas);} catch {canvas.hidden=true;}
let selected,level=0,rows=[],filtered=[],active,request,wire=false,alpha=false,playing=!matchMedia('(prefers-reduced-motion: reduce)').matches;
let time=0,rate=1,previous=performance.now(),timer;
function tell(text) {
  clearTimeout(timer);
  $('#toast').textContent=text;
  $('#toast').hidden=false;
  timer=setTimeout(()=>$('#toast').hidden=true,2500);
}
function updatePlay() {
  const label=playing?'Pause motion':'Play motion';
  $('#play').title=label;
  $('#play').setAttribute('aria-label',label);
  icon($('#play'),playing?'pause':'play');
}
function showMotion(model) {
  const group=$('#clips');
  const clips=model?.clips||[];
  $('#motion').hidden=wire || !clips.length;
  group.hidden=clips.length<2;
  group.replaceChildren();
  if(group.hidden) return;
  for(const [index,clip] of clips.entries()) {
    const button=document.createElement('button');
    button.textContent=button.title=clip.name;
    button.setAttribute('aria-pressed',index===model.clipIndex);
    button.onclick=()=>{
      if(index===model.clipIndex) return;
      model.selectClip(index);
      time=0;
      for(const b of group.children) b.setAttribute('aria-pressed',b===button);
      viewer.render(time);
    };
    group.append(button);
  }
}
function loop(now) {
  if(viewer?.model) {
    if(playing && !wire) time+=Math.min(.1,(now-previous)/1000)*rate;
    viewer.render(time);
  }
  previous=now;
  requestAnimationFrame(loop);
}
function toggleLibrary(open) {
  document.body.classList.toggle('open',open);
  $('#shade').hidden=!open;
}
function reveal() {
  active?.removeAttribute('aria-current');
  active=Array.from($('#list').children).find(el=>el.dataset.id===selected?.id);
  if(active) {
    active.setAttribute('aria-current','true');
    active.scrollIntoView({block:'nearest'});
  }
}
function filter() {
  const key=$('#query').value.toLowerCase().trim(),family=$('#family').value;
  filtered=rows.filter(r=>(!family||r.categories.includes(family))&&
    [r.name,r.scientific,r.id,r.catalogId,r.habitat,...r.categories].join(' ').toLowerCase().includes(key));
  if(alpha) filtered.sort((a,b)=>a.name.localeCompare(b.name));
  $('#total').textContent=number(filtered.length);
  const fragment=document.createDocumentFragment();
  for(const r of filtered) {
    const item=document.createElement('button');
    item.className='item';
    item.dataset.id=r.id;
    item.innerHTML='<img width="74" height="54" alt="" loading="lazy"><span><strong></strong><i></i></span>';
    item.firstChild.src='docs/cards/'+r.id+'.webp';
    item.querySelector('strong').textContent=r.name;
    item.querySelector('i').textContent=r.scientific||r.categories.join(' / ');
    item.title=r.name+' · '+(r.scientific||r.id);
    item.onclick=()=>{toggleLibrary(false);choose(r,level);};
    fragment.append(item);
  }
  $('#list').replaceChildren(fragment);
  if(!filtered.length) $('#list').innerHTML='<p class="empty">No matches. Try another name or category.</p>';
  $('#list').scrollTop=0;
  if (!key) reveal();
  else {
    active=$('.item[data-id="'+selected?.id+'"]');
    active?.setAttribute('aria-current','true');
  }
}
function download(url,name) {
  const a=document.createElement('a');
  a.href=url;
  a.download=name;
  a.click();
  if(url.startsWith('blob:')) setTimeout(()=>URL.revokeObjectURL(url),30000);
}
async function choose(row,l,write=true) {
  if (!row) return;
  const same=selected===row;
  if(same && l===level && viewer?.model?.info===row && viewer.model.level===l) return;
  selected=row;level=l;
  if(!same) time=0;
  const hash='#'+row.id+(l?'&lod='+l:'');
  if(!location.hash && !write) history.replaceState(null,'','#'+row.id);
  // A framed viewer must not add entries to the wiki page's history.
  if(write) history[embed?'replaceState':'pushState'](null,'',hash);
  $('#open-full').href='./'+hash;
  reveal();
  const asset=row.levels[l];
  document.title=row.name+' · PolyAqua';
  $('#title').textContent=row.name;
  $('#latin').textContent=row.scientific||'';
  const group=row.family==='Fish'?row.categories:[row.family,row.habitat];
  $('#group').textContent=group.filter(Boolean).join('  /  ');
  $('#triangles').textContent=number(asset.triangles)+' triangles';
  $('#size').textContent=bytes(asset.bytes);
  for(const button of $$('[data-level]')) button.setAttribute('aria-pressed',+button.dataset.level===l);
  for(const el of [$('#download'),$('#still')]) {
    el.href=address(asset);
    el.download=asset.path.split('/').at(-1);
  }
  $('#wiki-link').href='docs/wiki/'+row.id+'.html'+(l?'#lod='+l:'');
  $('#sheet').href='docs/views/'+row.id+'.webp';
  $('#animate').disabled=$('#photo').disabled=true;
  if(!same) showMotion(null);
  $('#fallback').hidden=true;
  $('#loading').hidden=false;
  $('#loading').textContent='Loading model…';
  if(!same) canvas.style.visibility='hidden';
  request?.abort();
  const task=request=new AbortController();
  try {
    if(!viewer) throw Error('WebGL 2 unavailable');
    const model=await loadModel(row,l,task.signal);
    if(task.signal.aborted){model.dispose();return;}
    const prior=viewer.model;
    if(same && prior?.info===row && prior.clips.length) {
      const name=prior.clips[prior.clipIndex]?.name;
      const index=model.clips[prior.clipIndex]?.name===name ? prior.clipIndex
        : model.clips.findIndex(clip=>clip.name===name);
      if(index>0) model.selectClip(index);
    }
    model.mode(wire?'wire':'live');
    viewer.show(model);
    viewer.render(time);
    showMotion(model);
    canvas.style.visibility='visible';
    $('#loading').hidden=true;
    $('#animate').disabled=!model.canSwim;
    $('#photo').disabled=false;
  }catch(e) {
    if(task.signal.aborted) return;
    $('#loading').hidden=true;
    canvas.style.visibility='hidden';
    showMotion(null);
    $('#fallback').src=$('#sheet').href;
    $('#fallback').hidden=false;
    tell('Showing still views. The GLB is available for download.');
    console.warn(e);
  }
}
function navigate() {
  const [key,...options]=location.hash.slice(1).split('&');
  const l=Number(new URLSearchParams(options.join('&')).get('lod'));
  const row=rows.find(r=>r.id===(aliases[key]??key))||rows.find(r=>r.id.split('/')[1]===key)||rows[0];
  choose(row,[0,1,2].includes(l)?l:0,false);
}
function menu(show) {
  $('#menu').hidden=!show;
  $('#more').setAttribute('aria-expanded',show);
}
$('#more').onclick=()=>menu($('#menu').hidden);
document.addEventListener('click',e=>{if(!e.target.closest('#more')) menu(false);});
$('#browse').onclick=()=>toggleLibrary(!document.body.classList.contains('open'));
$('#shade').onclick=$('#close').onclick=()=>toggleLibrary(false);
$('#query').oninput=$('#family').onchange=filter;
$('#sort').onclick=()=>{
  alpha=!alpha;
  $('#sort').setAttribute('aria-pressed',alpha);
  $('#sort').title=alpha?'Featured first':'Sort alphabetically';
  filter();
};
for(const b of $$('[data-level]')) b.onclick=()=>choose(selected,+b.dataset.level);
for(const b of $$('[data-angle]')) b.onclick=()=>viewer?.fit(b.dataset.angle);
$('#play').onclick=()=>{playing=!playing;updatePlay();};
$('#rate').onclick=()=>{rate=rate===1?1.5:rate===1.5?.5:1;$('#rate').textContent=rate+'×';};
$('#home').onclick=()=>viewer?.fit();
$('#spin').onclick=()=>{
  if(!viewer) return;
  viewer.controls.autoRotate=!viewer.controls.autoRotate;
  $('#spin').setAttribute('aria-pressed',viewer.controls.autoRotate);
};
$('#wire').onclick=()=>{
  wire=!wire;
  viewer?.model?.mode(wire?'wire':'live');
  $('#wire').setAttribute('aria-pressed',wire);
  $('#motion').hidden=wire||!$('#loading').hidden||!$('#fallback').hidden||!viewer?.model?.clips.length;
};
$('#full').onclick=()=>{
  if(!embed) return $('#full').setAttribute('aria-pressed',document.body.classList.toggle('wide'));
  if(document.fullscreenElement) document.exitFullscreen();
  else $('#stage').requestFullscreen?.().catch(()=>tell('Full screen is unavailable here.'));
};
if(embed) document.addEventListener('fullscreenchange',()=>$('#full').setAttribute('aria-pressed',!!document.fullscreenElement));
$('#share').onclick=async()=>{
  try{await navigator.clipboard.writeText(location.href);tell('Model link copied');}
  catch{window.prompt('Copy model link',location.href);}
};
$('#photo').onclick=()=>{
  viewer.render(time);
  const name=selected.id.split('/')[1]+'.png';
  canvas.toBlob(blob=>download(URL.createObjectURL(blob),name),'image/png');
};
$('#animate').onclick=async()=>{
  const model=viewer.model;
  $('#animate').disabled=true;
  try {
    const file=await model.animated();
    download(URL.createObjectURL(new Blob([file],{type:'model/gltf-binary'})),model.info.id.split('/')[1]+'.lod'+model.level+'.animated.glb');
  } catch(e) {tell('Animated export unavailable on this device.');console.warn(e);}
  finally {if(viewer.model===model) $('#animate').disabled=false;}
};
$('#info').onclick=()=>{
  const r=selected;
  if(!r) return;
  const motion=viewer?.model?.info===r ? viewer.model.clips.map(c=>c.name).join(' · ') : r.motion;
  showDetails(r,level,motion);
  $('dialog').showModal();
};
$('dialog button').onclick=()=>$('dialog').close();
document.addEventListener('keydown',e=>{
  if($('dialog').open) return;
  if(e.key==='Escape') {
    toggleLibrary(false);menu(false);
    if(document.body.classList.contains('wide')) $('#full').click();
  }
  if(embed || e.altKey || e.ctrlKey || e.metaKey || e.target.matches('input,select')) return;
  if(e.key==='/') {
    e.preventDefault();
    if(matchMedia('(max-width:860px)').matches) toggleLibrary(true);
    $('#query').focus();
  }
  if(e.key==='ArrowUp'||e.key==='ArrowDown') {
    e.preventDefault();
    const i=filtered.indexOf(selected);
    choose(filtered[(i+(e.key==='ArrowUp'?-1:1)+filtered.length)%filtered.length],level);
  }
});
// Fit between the overlays, including wrapped titles and two-row toolbars.
// The canvas itself still covers the entire stage for orbiting and zooming.
const layout=new ResizeObserver(()=>{
  const bounds=$('#viewport').getBoundingClientRect();
  if(!bounds.width||!bounds.height||!viewer) return;
  viewer.resize(bounds.width,bounds.height,$('.top').getBoundingClientRect().bottom-bounds.top,
    bounds.bottom-$('.controls').getBoundingClientRect().top);
  if(viewer.model) viewer.render(time);
});
for(const element of $$('#viewport,.top,.controls,footer')) layout.observe(element);
try {
  rows=(await catalog()).map(r=>({...r,categories:categories(r)}));
  const rank=id=>first.includes(id)?first.indexOf(id):first.length;
  rows.sort((a,b)=>rank(a.id)-rank(b.id)||a.name.localeCompare(b.name));
  for (const family of [...new Set(rows.flatMap(r=>r.categories))].sort()) {
    const n=rows.filter(r=>r.categories.includes(family)).length;
    $('#family').add(new Option(family+' ('+n+')',family));
  }
  updatePlay();filter();navigate();
  addEventListener('hashchange',navigate);
  requestAnimationFrame(loop);
}catch(error) {$('#loading').textContent='Could not load the model library.';console.error(error);}
