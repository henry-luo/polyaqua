import {catalog,loadModel,address} from './aqua.js';
import {stage} from './stage.js';

const $=selector=>document.querySelector(selector);
const $$=selector=>document.querySelectorAll(selector);
const icons={
  search:'M18 10a8 8 0 1 1-16 0 8 8 0 1 1 16 0m-2 6 6 6',
  down:'m6 9 6 6 6-6',library:'M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z',
  link:'m10 13 4-4m-5 1 5-5a4.2 4.2 0 1 1 6 6l-3 3m-2 0-5 5a4.2 4.2 0 1 1-6-6l3-3',
  github:'M9 22v-3c-3 1-4-1-5-2m11 5v-4c0-1-.3-1.5-.8-2C20 15 21 12 21 9c0-1.5-.5-2.6-1.4-3.6.2-1.1.2-2.2-.2-3.4-1.7.1-3 1-4 1.7a14 14 0 0 0-6.8 0C7.6 3 6.3 2.1 4.6 2c-.4 1.2-.4 2.3-.2 3.4C3.5 6.4 3 7.5 3 9c0 3 1 6 6.8 7-.5.5-.8 1-.8 2v1',
  download:'M12 3v12m-5-5 5 5 5-5M4 15v5h16v-5',
  cube:'m12 2 9 5v10l-9 5-9-5V7zm0 20V12L3 7m9 5 9-5',
  camera:'M3 6h5l2-3h4l2 3h5v14H3zM16 13a4 4 0 1 1-8 0 4 4 0 1 1 8 0',
  close:'m6 6 12 12M6 18 18 6',sort:'M7 3v18m-4-4 4 4 4-4M12 5h9m-9 5h6m-6 5h3',
  info:'M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0M12 11v6m0-10v.4',
  play:'M6 4v16l13-8z',pause:'M8 5v14m8-14v14',
  reset:'M3 11a9 9 0 1 1 2 7M3 4v7h7',
  orbit:'M7 7c-3 1-5 2.7-5 5 0 3 5 5 10 5s10-2 10-5c0-2.5-3.5-4.5-8-5m3-3-3 3 3 3M13 12h-2',
  wire:'m12 2 9 5v10l-9 5-9-5V7zm0 20V12L3 7m9 5 9-5m-9-5L3 17h18z',
  expand:'M3 9V3h6M3 15v6h6M15 3h6v6m0 6v6h-6'
};
function icon(el,name) {
  el.querySelector('svg')?.remove();
  el.insertAdjacentHTML('afterbegin','<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="'+
    (name==='pause'?3:1.8)+'" stroke-linejoin="round" stroke-linecap="round"><path d="'+icons[name]+'"/></svg>');
}
for(const el of $$('[data-icon]')) icon(el,el.dataset.icon);
const number=n=>n.toLocaleString('en-US');
const bytes=n=>n>=1e6?(n/1e6).toFixed(2)+' MB':number(Math.round(n/1e3))+' KB';
const first=['aqua-sea/flame-angel','aqua-sea/sea-turtle','nachat-fish/kakurekumanomi','aqua-life/axolotl',
  'aqua-sea/blueface-angel','aqua-sea/bottlenose','aqua-sea/seahorse','aqua-sea/cleaner-shrimp',
  'homer-coral/hammer','aqua-sea/whale-shark','plant2/white-lily','aqua-sea/octopus',
  'aqua-sea/copperband-butterflyfish','aqua-sea/moon-jelly','world-fish/pterois-volitans','aquascaping/rock-arch'];
const canvas=$('canvas');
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
// Aqua tags freshwater tanks as Planted and marine tanks as Reef.
// A fish can belong to both filters while retaining a single catalog entry.
function categories({family,habitat,id}) {
  if(family!=='Fish') return [family];
  const fresh='Freshwater Fish',salt='Saltwater Fish';
  if(habitat==='Both') return [fresh,salt];
  if(habitat==='Freshwater'||habitat==='Planted') return [fresh];
  if(habitat==='Marine'||habitat==='Reef'||id.startsWith('kelp-fish/')) return [salt];
  if(id==='nachat-fish/taiyaki') return ['Decorations'];
  return [family];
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
  if(!location.hash && !write) history.replaceState(null,'','#'+row.id);
  if(write) history.pushState(null,'','#'+row.id+(l?'&lod='+l:''));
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
  const row=rows.find(r=>r.id===key)||rows.find(r=>r.id.split('/')[1]===key)||rows[0];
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
$('#full').onclick=()=>$('#full').setAttribute('aria-pressed',document.body.classList.toggle('wide'));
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
  $('#detailName').textContent=r.name;
  $('#credit').textContent=r.credit;
  $('#views').src=$('#sheet').href;
  const motion=viewer?.model?.info===r ? viewer.model.clips.map(c=>c.name).join(' · ') : r.motion;
  const stats=[['Model ID',r.id],['Motion',motion||'Static'],
    ...r.levels.map((m,i)=>['L'+i,number(m.triangles)+' triangles · '+bytes(m.bytes)])];
  stats.push(['Texture memory · L'+level,bytes(r.levels[level].textureBytes)]);
  $('#metrics').replaceChildren(...stats.map(([name,value])=>{
    const row=document.createElement('div');
    row.innerHTML='<span></span><span></span>';
    row.firstChild.textContent=name;
    row.lastChild.textContent=value;
    return row;
  }));
  $('#photos').replaceChildren(...(r.references||[]).map((url,i)=>{
    const link=document.createElement('a');
    link.textContent='Photo '+(i+1)+' ↗';
    link.href=url;
    link.rel='noreferrer';
    link.target='_blank';
    return link;
  }));
  $('dialog').showModal();
};
$('dialog button').onclick=()=>$('dialog').close();
document.addEventListener('keydown',e=>{
  if($('dialog').open) return;
  if(e.key==='Escape') {
    toggleLibrary(false);menu(false);
    if(document.body.classList.contains('wide')) $('#full').click();
  }
  if(e.altKey || e.ctrlKey || e.metaKey || e.target.matches('input,select')) return;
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
