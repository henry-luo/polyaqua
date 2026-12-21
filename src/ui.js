// Shared by the editor, the wiki pages and the wiki builder (tools/wiki.mjs),
// which imports it in Node. No WebGL context needed for model details.
const $=selector=>document.querySelector(selector);
const $$=selector=>document.querySelectorAll(selector);
const icons={
  book:'M12 6C9 4 6 4 2 4v15c4 0 7 0 10 2 3-2 6-2 10-2V4c-4 0-7 0-10 2Zm0 0v15',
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
export const svg=name=>'<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="'+
  (name==='pause'?3:1.8)+'" stroke-linejoin="round" stroke-linecap="round"><path d="'+icons[name]+'"/></svg>';
export function icon(el,name) {
  el.querySelector('svg')?.remove();
  el.insertAdjacentHTML('afterbegin',svg(name));
}
if(typeof document!=='undefined') for(const el of $$('[data-icon]')) icon(el,el.dataset.icon);
export const number=n=>n.toLocaleString('en-US');
export const bytes=n=>n>=1e6?(n/1e6).toFixed(2)+' MB':number(Math.round(n/1e3))+' KB';

// Aqua tags freshwater tanks as Planted and marine tanks as Reef.
// A fish can belong to both filters while retaining a single catalog entry.
export function categories({family,habitat,id}) {
  if(family!=='Fish') return [family];
  const fresh='Freshwater Fish',salt='Saltwater Fish';
  if(habitat==='Both') return [fresh,salt];
  if(habitat==='Freshwater'||habitat==='Planted') return [fresh];
  if(habitat==='Marine'||habitat==='Reef'||id.startsWith('kelp-fish/')) return [salt];
  if(id==='nachat-fish/taiyaki') return ['Decorations'];
  return [family];
}

export function showDetails(r,level,motion) {
  $('#detailName').textContent=r.name;
  $('#credit').textContent=r.credit;
  $('#views').src=new URL('../docs/views/'+r.id+'.webp',import.meta.url).href;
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
}
