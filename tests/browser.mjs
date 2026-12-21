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
      const stage=rect('#stage');
      for(const el of document.querySelectorAll('.controls button')) {
        const r=el.getBoundingClientRect();
        if(r.width && (r.left<stage.left || r.right>stage.right || r.bottom>stage.bottom))
          failures.push('Clipped control '+(el.id||el.textContent));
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
  // Measure the rendered silhouette, including instancing and live shaders.
  async function framing() {
    return page.evaluate(async()=>{
      await new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)));
      const canvas=document.querySelector('canvas'),box=canvas.getBoundingClientRect();
      const top=document.querySelector('.top').getBoundingClientRect().bottom-box.top;
      const bottom=document.querySelector('.controls').getBoundingClientRect().top-box.top;
      const image=document.createElement('canvas');
      const w=image.width=Math.round(box.width),h=image.height=Math.round(box.height);
      const ctx=image.getContext('2d');
      ctx.drawImage(canvas,0,0,w,h);
      const rgba=ctx.getImageData(0,0,w,h).data;
      let left=w,right=0,low=h,high=0;
      for(let y=0,i=3;y<h;y++) for(let x=0;x<w;x++,i+=4) {
        if(rgba[i]<12) continue;
        left=Math.min(left,x);right=Math.max(right,x+1);
        low=Math.min(low,y);high=Math.max(high,y+1);
      }
      return {width:right-left,fill:Math.max((right-left)/w,(high-low)/(bottom-top)),
        margins:[left,w-right,low-top,bottom-high]};
    });
  }
  async function checkFit() {
    const f=await framing();
    assert(f.fill>.78 && f.fill<.96 && Math.min(...f.margins)>3,
      'Unexpected model framing at '+page.url()+' '+JSON.stringify(f));
    return f;
  }
  async function checkClips(names,selected=0) {
    const state=await page.evaluate(()=>({
      hidden:document.querySelector('#motion').hidden,
      picker:!document.querySelector('#clips').hidden,
      clips:[...document.querySelectorAll('#clips button')].map(b=>[b.textContent,b.getAttribute('aria-pressed')])
    }));
    assert.deepEqual(state,{hidden:!names.length,picker:names.length>1,
      clips:names.length>1?names.map((name,i)=>[name,String(i===selected)]):[]});
  }
  await ready('aqua-sea/flame-angel',0);
  assert.equal(await page.$eval('#wiki-link',a=>a.href),url+'docs/wiki/aqua-sea/flame-angel.html');
  await checkClips(['Swim','Glide']);
  await page.click('#clips button:last-child');
  await checkClips(['Swim','Glide'],1);
  await checkOverlays();
  assert.equal(await page.$$eval('.item',els=>els.length),626);
  assert.equal(await page.$eval('#group',el=>el.textContent),'Saltwater Fish');
  assert.equal(await page.$('#family option[value="Fish"]'),null);
  const selectCategory=async(name,count)=>{
    await page.select('#family',name);
    assert.equal(await page.$eval('#family',el=>el.selectedOptions[0].textContent),name+' ('+count+')');
    const ids=await page.$$eval('.item',items=>items.map(el=>el.dataset.id));
    assert.equal(ids.length,count);
    assert.equal(new Set(ids).size,count);
    return new Set(ids);
  };
  const fresh=await selectCategory('Freshwater Fish',190);
  assert(fresh.has('nachat-fish/guppy') && !fresh.has('aqua-life/axolotl'));
  await page.type('#query','guppy');
  assert.equal(await page.$$eval('.item',items=>items.length),1);
  await page.select('#family','Saltwater Fish');
  assert.equal(await page.$$eval('.item',items=>items.length),0);
  await page.$eval('#query',q=>{q.value='';q.dispatchEvent(new Event('input'));});
  const salt=await selectCategory('Saltwater Fish',256);
  assert(salt.has('aqua-sea/flame-angel') && salt.has('kelp-fish/garibaldi') && !salt.has('aqua-sea/bottlenose'));
  assert.equal([...fresh].filter(id=>salt.has(id)).length,9);
  assert(fresh.has('habitat-fauna/barramundi') && salt.has('habitat-fauna/barramundi'));
  assert(fresh.has('world-fish/salmo-salar') && salt.has('world-fish/salmo-salar'));
  assert((await selectCategory('Decorations',6)).has('nachat-fish/taiyaki'));
  await page.select('#family','');
  await page.type('#query','Ambystoma mexicanum');
  assert.equal(await page.$$eval('.item',els=>els.length),1);
  await page.click('.item');
  await ready('aqua-life/axolotl',0);
  await checkClips(['Crawl','Idle']);
  await page.click('#play');
  await page.click('#clips button:last-child');
  await checkClips(['Crawl','Idle'],1);
  assert.equal(await page.$eval('#play',el=>el.title),'Play motion');
  for(const level of [2,1,0]) {
    await page.click('[data-level="'+level+'"]');
    await ready('aqua-life/axolotl',level);
    assert.equal(await page.$eval('#wiki-link',a=>a.href),url+'docs/wiki/aqua-life/axolotl.html'+(level?'#lod='+level:''));
    await checkClips(['Crawl','Idle'],1);
  }
  await page.click('#wire');
  assert(await page.$eval('#motion',el=>el.hidden));
  await page.click('#wire');
  await checkClips(['Crawl','Idle'],1);
  for (const b of ['#spin','#spin','[data-angle=quarter]','#home','#info','dialog button']) await page.click(b);
  await page.goto(url+'#homer-coral/star');
  await ready('homer-coral/star',0);
  const initial=await checkFit();
  await page.hover('canvas');
  await page.mouse.wheel({deltaY:-250});
  assert((await framing()).width>initial.width*1.05);
  await page.click('#home');
  assert(Math.abs((await checkFit()).width-initial.width)<5);
  await page.setViewport({width:1210,height:620});
  await checkFit();
  await page.goto(url+'#aqua-sea/seahorse');
  await ready('aqua-sea/seahorse',0);
  await checkFit();
  await page.setViewport({width:861,height:740});
  await page.goto(url+'#aqua-life/bamboo-shrimp');
  await ready('aqua-life/bamboo-shrimp',0);
  await checkOverlays();
  await page.goto(url+'#aqua-life/dwarf-frog');
  await ready('aqua-life/dwarf-frog',0);
  await checkClips(['Swim']);
  await checkFit();
  await page.click('#full');
  await checkOverlays();
  await page.click('#full');
  await page.setViewport({width:390,height:820,isMobile:true,hasTouch:true});
  await page.goto(url+'#homer-coral/star');
  await ready('homer-coral/star',0);
  await checkFit();
  for(const level of [1,2]) {
    await page.click('[data-level="'+level+'"]');
    await ready('homer-coral/star',level);
    await checkFit();
  }
  await page.goto(url+'#aqua-life/bamboo-shrimp');
  await ready('aqua-life/bamboo-shrimp',0);
  await page.tap('#clips button:last-child');
  await checkClips(['Filter feeding · fan sweeps','Idle'],1);
  await checkOverlays();
  await page.goto(url+'#aquaria/java-fern&lod=1');
  await ready('nachat-plant/fern',1);
  await page.goto(url+'#habitat-fauna/barramundi');
  await ready('habitat-fauna/barramundi',0);
  await checkClips(['Swim','Glide']);
  await page.goto(url+'#aquaria/acropora&lod=2');
  await ready('habitat/acropora',2);
  await checkClips([]);
  await checkOverlays();
  for(const level of [0,1,2]) {
    await page.click('[data-level="'+level+'"]');
    await ready('habitat/acropora',level);
  }
  await page.goto(url+'#aqua-sea/sea-turtle&lod=1');
  await ready('aqua-sea/sea-turtle',1);
  await checkClips(['Swimming · flipper strokes and glides']);
  await page.click('#browse');
  await page.$eval('#query',q=>{q.value='';q.dispatchEvent(new Event('input'));});
  await selectCategory('Freshwater Fish',190);
  await selectCategory('Saltwater Fish',256);
  await page.select('#family','Marine mammals');
  assert.equal(await page.$$eval('.item',els=>els.length),12);
  await page.click('.item[data-id="aqua-sea/bottlenose"]');
  await ready('aqua-sea/bottlenose',1);
  assert(await page.evaluate(()=>document.body.scrollWidth<=innerWidth && document.body.scrollHeight<=innerHeight));
  // The embedded viewer hides the editor chrome and links out with the same model and level.
  await page.goto(url+'?embed#aqua-life/axolotl&lod=1');
  await ready('aqua-life/axolotl',1);
  assert(await page.evaluate(()=>getComputedStyle(document.querySelector('header')).display==='none' &&
    getComputedStyle(document.querySelector('aside')).display==='none' && getComputedStyle(document.querySelector('#open-full')).display!=='none'));
  assert.equal(await page.$eval('#open-full',a=>a.href),url+'#aqua-life/axolotl&lod=1');
  await page.goto(url+'docs/wiki/aquaria/sea-lettuce.html#lod=2');
  await page.waitForFunction(()=>location.pathname.endsWith('/habitat/sea-lettuce.html'));
  assert.equal(page.url(),url+'docs/wiki/habitat/sea-lettuce.html#lod=2');
  // Older wiki links name the model in the hash and redirect to its static page.
  await page.goto(url+'docs/wiki/#aqua-life/axolotl&lod=2');
  await page.waitForFunction(()=>location.pathname.endsWith('/axolotl.html'));
  await page.waitForSelector('h1');
  assert.equal(page.url(),url+'docs/wiki/aqua-life/axolotl.html#lod=2');
  assert.equal(await page.$eval('h1',el=>el.textContent),'Axolotl');
  assert.deepEqual(await page.$$eval('.editor-link',links=>[...new Set(links.map(a=>a.href))]),[url+'#aqua-life/axolotl&lod=2']);
  assert.equal(await page.$eval('section.model iframe',f=>f.src),url+'?embed#aqua-life/axolotl&lod=2');
  assert(await page.$eval('section.views img',img=>fetch(img.src).then(r=>r.ok)));
  assert(await page.$eval('.text',el=>el.textContent.length>300));
  await page.click('header .brand');
  await page.waitForSelector('#filter',{visible:true});
  assert.equal(await page.$$eval('#cards .item',cards=>cards.length),626);
  await page.type('#filter','Centropyge loricula');
  await Promise.all([page.waitForNavigation(),page.click('#cards .item:not([hidden])')]);
  assert.equal(page.url(),url+'docs/wiki/aqua-sea/flame-angel.html');
  assert.equal(await page.$eval('header .editor-link',a=>a.href),url+'#aqua-sea/flame-angel');
  assert.deepEqual(failures,[]);
  console.log('Desktop and mobile controls and wiki links passed');
  await page.goto(url+'tools/bake.html');
  const ids=await page.evaluate(async()=>{
    const lib=await import('/src/aqua.js');
    const {read,Binary}=await import('/src/glb.js');
    // Verify embedded glTF clips independently of Aqua's procedural motors.
    const b=new Binary();
    const position=b.attribute(new Float32Array([0,0,0,1,0,0,0,1,0]),3,true);
    b.doc.meshes=[{primitives:[{attributes:{POSITION:position}}]}];
    b.doc.nodes=[{mesh:0,name:'subject'}];
    b.doc.scenes[0].nodes=[0];
    const input=b.attribute(new Float32Array([0,1]),1,true,0);
    b.doc.animations=['Left','Right'].map((name,i)=>({name,
      samplers:[{input,output:b.attribute(new Float32Array([0,0,0,i?1:-1,0,0]),3,false,0)}],
      channels:[{sampler:0,target:{node:0,path:'translation'}}]}));
    const fetchAsset=window.fetch;
    window.fetch=async()=>new Response(b.bytes());
    try {
      const model=await lib.loadModel({levels:[{path:'animation-test.glb'}]});
      if(model.clips.map(c=>c.name).join()!=='Left,Right') throw Error('Missing glTF clips');
      for(const i of [0,1,0]) {
        model.selectClip(i);
        model.pose(.25);
        if(model.object.children[0].position.x!==(i?.25:-.25)) throw Error('Wrong glTF clip pose');
      }
      model.dispose();
    } finally {window.fetch=fetchAsset;}
    const rows=await lib.catalog();
    window.check=async(id,l,copy)=>{
      const model=await lib.loadModel(rows.find(r=>r.id===id),l);
      try {
        if(!model.canSwim) throw Error(id+' missing motor');
        let first;
        const exports=[];
        let motor;
        model.object.traverse(n=>{if(n.isMesh) motor=n.material.uniforms.motor.value;});
        for(const [index,clip] of model.clips.entries()) {
          model.selectClip(index);
          model.pose(.25);
          if(motor[1]!==clip.effort || Math.abs(motor[0]-clip.speed*Math.PI/2)>1e-6) throw Error(id+' wrong live motion');
          const bytes=await model.animated();
          const {doc:d,data}=read(bytes.buffer);
          if(d.animations?.length!==1 || d.animations[0].name!==clip.name || d.meshes[0].primitives[0].targets.length!==12) throw Error(id+' animation');
          const targets=d.meshes[0].primitives[0].targets.map(t=>{
            const a=d.accessors[t.POSITION],v=d.bufferViews[a.bufferView];
            return new Float32Array(data.buffer,data.byteOffset+v.byteOffset,v.byteLength/4);
          });
          if(!targets.some(t=>t.some((x,i)=>Math.abs(x-targets[0][i])>1e-7))) throw Error(id+' static animation');
          if(first && !targets.some((t,j)=>t.some((x,i)=>Math.abs(x-first[j][i])>1e-7))) throw Error(id+' identical animations');
          first=targets;
          if(copy) {
            let text='';
            for(let i=0;i<bytes.length;i+=8192) text+=String.fromCharCode(...bytes.subarray(i,i+8192));
            exports.push(btoa(text));
          }
        }
        return {count:model.clips.length,exports};
      } finally {model.dispose();}
    };
    return rows.filter(r=>r.kind==='fish' && r.motion).map(r=>r.id);
  });
  const focus=['habitat-fauna/barramundi','aqua-sea/flame-angel','aqua-sea/sea-turtle','nachat-fish/akaei','world-fish/pterois-volitans',
    'aqua-sea/bottlenose','aqua-life/axolotl','kelp-fish/garibaldi','aqua-sea/bigfin-squid'];
  let n=0;
  for(const id of process.argv.includes('--all')?ids:focus) {
    for (const l of [0,1,2]) {
      const result=await page.evaluate((...args)=>window.check(...args),id,l,focus.includes(id));
      for(const file of result.exports) {
        const report=await validateBytes(new Uint8Array(Buffer.from(file,'base64')));
        assert.equal(report.issues.numErrors,0,id+' '+JSON.stringify(report.issues.messages.filter(m=>m.severity===0).slice(0,2)));
      }
      n+=result.count;
      if(n%100===0) console.log('Checked',n,'animated exports');
    }
  }
  assert.deepEqual(failures,[]);
  console.log('Animated exports passed',n);
});
