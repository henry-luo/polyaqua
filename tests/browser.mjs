import assert from 'node:assert/strict';
import {validateBytes} from 'gltf-validator';
import {chrome} from '../tools/chrome.mjs';

await chrome(async(page,url)=>{
  const failures=[];
  page.on('pageerror',e=>failures.push(e.message));
  page.on('console',e=>{if(e.type()==='error')failures.push(e.text().slice(0,220));});
  await page.setViewport({width:1280,height:820});
  await page.goto(url);
  const ready=async(id,l)=>page.waitForFunction((id,l)=>document.querySelector('#download').href.endsWith(id+'.lod'+l+'.glb')&&
    !document.querySelector('#photo').disabled && document.querySelector('#fallback').hidden,{},id,l);
  // The title and controls overlay the same canvas, including while zoomed.
  async function checkOverlays(){
    const issues=await page.evaluate(()=>{
      const failures=[];
      const canvas=document.querySelector('canvas');
      const rect=selector=>document.querySelector(selector).getBoundingClientRect();
      if(['top','bottom','left','right'].some(k=>rect('canvas')[k]!==rect('#stage')[k]))
        failures.push('Canvas does not cover the viewer');
      for(const el of document.querySelectorAll('.top,.controls,footer,.segmented,#stage button')) {
        const css=getComputedStyle(el);
        if(css.backgroundColor!=='rgba(0, 0, 0, 0)' || css.backgroundImage!=='none')
          failures.push('Opaque overlay '+(el.id||el.className));
      }
      for(const selector of ['#title','.controls']) {
        const r=rect(selector);
        if(document.elementFromPoint(r.left+1,r.top+1)!==canvas)
          failures.push(selector+' blocks orbit gestures');
      }
      return failures;
    });
    assert.deepEqual(issues,[]);
  }
  await ready('aqua-sea/flame-angel',0);
  await checkOverlays();
  assert.equal(await page.$$eval('.item',els=>els.length),650);
  await page.type('#query','Ambystoma mexicanum');
  assert.equal(await page.$$eval('.item',els=>els.length),1);
  await page.click('.item');
  await ready('aqua-life/axolotl',0);
  await page.click('#play');
  for(const level of [2,1,0]) {
    await page.click('[data-level="'+level+'"]');
    await ready('aqua-life/axolotl',level);
  }
  for (const b of ['#wire','#wire','#spin','#spin','[data-angle=quarter]','#home','#info','dialog button']) await page.click(b);
  await page.goto(url+'#aqua-life/dwarf-frog');
  await ready('aqua-life/dwarf-frog',0);
  await page.click('#full');
  await checkOverlays();
  await page.click('#full');
  await page.setViewport({width:390,height:820,isMobile:true,hasTouch:true});
  await page.goto(url+'#aquaria/acropora&lod=2');
  await ready('aquaria/acropora',2);
  await checkOverlays();
  for(const level of [0,1,2]) {
    await page.click('[data-level="'+level+'"]');
    await ready('aquaria/acropora',level);
  }
  await page.goto(url+'#aqua-sea/sea-turtle&lod=1');
  await ready('aqua-sea/sea-turtle',1);
  await page.click('#browse');
  await page.$eval('#query',q=>{q.value='';q.dispatchEvent(new Event('input'));});
  await page.select('#family','Marine mammals');
  assert.equal(await page.$$eval('.item',els=>els.length),12);
  await page.click('.item[data-id="aqua-sea/bottlenose"]');
  await ready('aqua-sea/bottlenose',1);
  assert(await page.evaluate(()=>document.body.scrollWidth<=innerWidth && document.body.scrollHeight<=innerHeight));
  assert.deepEqual(failures,[]);
  console.log('Desktop and mobile controls passed');
  await page.goto(url+'tools/bake.html');
  const ids=await page.evaluate(async()=>{
    const lib=await import('/src/aqua.js');
    const {read}=await import('/src/glb.js');
    const rows=await lib.catalog();
    window.check=async(id,l,copy)=>{
      const model=await lib.loadModel(rows.find(r=>r.id===id),l);
      try {
        if(!model.canSwim) throw Error(id+' missing motor');
        const bytes=await model.animated();
        const {doc:d,data}=read(bytes.buffer);
        if(d.animations?.length!==1 || d.meshes[0].primitives[0].targets.length!==12) throw Error(id+' animation');
        const targets=d.meshes[0].primitives[0].targets.map(t=>{
          const a=d.accessors[t.POSITION],v=d.bufferViews[a.bufferView];
          return new Float32Array(data.buffer,data.byteOffset+v.byteOffset,v.byteLength/4);
        });
        if(!targets.some(t=>t.some((x,i)=>Math.abs(x-targets[0][i])>1e-7))) throw Error(id+' static animation');
        if(copy) {
          let text='';
          for(let i=0;i<bytes.length;i+=8192) text+=String.fromCharCode(...bytes.subarray(i,i+8192));
          return btoa(text);
        }
        return true;
      } finally {model.dispose();}
    };
    return rows.filter(r=>r.kind==='fish' && r.motion).map(r=>r.id);
  });
  const focus=['aqua-sea/flame-angel','aqua-sea/sea-turtle','nachat-fish/akaei','world-fish/pterois-volitans',
    'aqua-sea/bottlenose','aqua-life/axolotl','kelp-fish/garibaldi','aqua-sea/bigfin-squid'];
  let n=0;
  for(const id of process.argv.includes('--all')?ids:focus) {
    for (const l of [0,1,2]) {
      const result=await page.evaluate((...args)=>window.check(...args),id,l,focus.includes(id));
      if(result!==true) {
        const report=await validateBytes(new Uint8Array(Buffer.from(result,'base64')));
        assert.equal(report.issues.numErrors,0,id+' '+JSON.stringify(report.issues.messages.filter(m=>m.severity===0).slice(0,2)));
      }
      if(++n%100===0) console.log('Checked',n,'animated exports');
    }
  }
  assert.deepEqual(failures,[]);
  console.log('Animated exports passed',n);
});
