// Convert the audited Aqua geometry in a scratch directory to independent
// glTF assets. Only the fields selected below are public.
import {readFileSync,writeFileSync,mkdirSync,realpathSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {basename,join,resolve,extname} from 'node:path';
import {fileURLToPath} from 'node:url';
import {execFileSync} from 'node:child_process';
import {Matrix4,Vector3,Quaternion,Color} from 'three';
import {Binary,read as decode} from '../src/glb.js';
import {aliases} from '../src/aliases.js';
import {textureBytes} from './texture.mjs';

const source=realpathSync(process.argv[2]), raw=resolve(process.argv[3]);
const root=fileURLToPath(new URL('../',import.meta.url));
const hash=b=>createHash('sha256').update(b).digest('hex');
// The authoring checkout prefixes its coral namespace with its own folder name
// and versions its plant namespace. PolyAqua publishes them as coral/ and plant/.
const checkout=new RegExp('^'+basename(source).toLowerCase()+'-');
const publicId=id=>id.replace(checkout,'').replace(/^plant\d+\//,'plant/');
const read=p=>JSON.parse(readFileSync(join(source,p)));
const inventory=readFileSync(join(source,'aqua/LOD.tsv'),'utf8').trim().split(/\r?\n/);
const header=inventory.shift().split('\t');
const tankOnly=process.argv.includes('--tank');
const rows=inventory.map(line=>Object.fromEntries(line.split('\t').map((v,i)=>[header[i],v])));
const registry=read('asset/models.json').models;
const world=read('asset/models/world-fish/index.json');
const sources=read('asset/aquarium/manifest.json');
const gallery=read('asset/models/nachat/index.json');
// Population models are registered in World HD separately from the tank library.
const barra='habitat-fauna/barramundi';
const specimen=read('world/catalog/models.json').models['aqua:'+barra];
const original=read('aqua/assets/models/source-fish/metadata.json').barramundi;
if(specimen?.kind!=='fish' || !specimen.scientific) throw Error('Missing World HD entry for '+barra);
// Check the separate population profile against the measurements in SHORELIFE.md.
rows.push({...specimen,id:barra,catalog_id:barra,shared_texture_bytes:20971528,
  L0_triangles:15456,L1_triangles:1854,L2_triangles:430});
const tank=id=>id.startsWith('habitat/') || id===barra;
const prior=file=>JSON.parse(readFileSync(join(root,file)));
const keep=id=>!Object.hasOwn(aliases,id) && !tank(id);
const previous=tankOnly?prior('sync.json'):null;
const publicSources=tankOnly?Object.fromEntries(Object.entries(prior('data/sources.json')).filter(([id])=>keep(id))):{};
const shaders=new Set();
const catalog=tankOnly?prior('data/models.json').filter(m=>keep(m.id)):[];
const revisions=Object.fromEntries(catalog.map(m=>[m.id,previous.revisions[m.id]]));
const base='https://github.com/henry-luo/polyaqua/blob/main/NOTICE.md';
const turtle='Sea Turtle by Eloi (https://sketchfab.com/Eloiart), https://sketchfab.com/3d-models/sea-turtle-23dcb315dea44f5082b020b04710bd31, CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ · adapted mesh, pose, maps and levels';
function credit(id,key) {
  if (id==='aqua-sea/sea-turtle') return turtle;
  if (key.startsWith('world-fish/')) return 'World Fish GLB · codepawl · CC0 1.0';
  if (id.startsWith('nachat-') || /^aquascaping\/[kr]\d$/.test(id)) return 'Aquarium gallery · Nachat · CC0 1.0';
  if (id==='aqua-sea/bigfin-squid') return 'Aqua · MIT · measurements and maps from Nachat · CC0 1.0';
  if (id==='habitat/acropora') return 'Aqua · Henry Luo · MIT';
  if (id===barra) return 'Aqua · Henry Luo · MIT · Barramundi Fish by Microsoft · CC0 1.0';
  if (id.startsWith('habitat/')) return 'Aqua · Henry Luo · MIT · source dimensions and pigments by nispa and contributors · CC0 1.0';
  if (id.startsWith('aquascaping/seiryu')) return 'Aquaria · MIT · object assets CC0 1.0';
  if (id.startsWith('aquascaping/')) return 'Rock · MIT · Poly Haven textures CC0 1.0';
  if (/^(kelp-fish|serenity)\//.test(id) && !id.endsWith('/vent')) return 'Kelp · mrdoob · MIT';
  if (/^(treegen-shell|coral|plant)\//.test(id)) return 'Aqua · MIT · includes ProcThreeTree adaptations';
  return 'Aqua · Henry Luo · MIT';
}
const references=new Map([['habitat/acropora',[
  'https://www.coralsoftheworld.org/species_factsheets/species_factsheet_summary/acropora-tenuis/',
  'https://www.coralsoftheworld.org/image/0074_C04_04/',
  'https://waltsmith.com/PhotoGallery/CulturedCorals/S_Farm_A_tenuis.jpg'
]]]);
for(const doc of ['AQUATIC','COMMUNITY','SWIMMERS','NEW-ANIMALS','ORNAMENTALS',
    'TROPICALS','SEAWATER','SCENERY','SHORELIFE','WORLD_FISH_REVIEW']) {
  for(const line of readFileSync(join(source,'aqua',doc+'.md'),'utf8').split('\n')) {
    if(!line.startsWith('|')) continue;
    if (doc==='SCENERY') {
      const id=line.match(/`([a-z0-9-]+\/[a-z0-9-]+)`/)?.[1];
      const urls=Array.from(line.matchAll(/\]\(<(https:\/\/[^>]+)>\)/g),m=>m[1]);
      if(id && urls.length) references.set(id,urls);
      continue;
    }
    const preview=line.match(/\((?:previews|review)\/(?:aquatic|scenery|shorelife|world-fish)\/([a-z0-9-]+)\.webp\)/);
    if(!preview) continue;
    const links=[...line.matchAll(/\]\((https:\/\/[^)\s]+)\)/g)].map(match=>match[1])
      .filter(url=>!/[?&](token|key|sig|signature|expires|auth)=/i.test(url));
    if(links.length) {
      const key=doc==='SHORELIFE'?(preview[1]==='barramundi'?barra:'habitat/'+preview[1]):preview[1];
      references.set(key,links);
    }
  }
}
function recordSource(id,key) {
  if(id===barra) {
    publicSources[id]=[{url:original.manifest.credit.source,sha256:original.source_sha256}];
    return;
  }
  const fish=world.models.find(m=>m.id===key);
  if (fish) {
    const {original,sha256,skinHash}=fish;
    publicSources[id]=[{url:world.source+'/resolve/'+world.commit+'/'+original,sha256,skinHash}];
    return;
  }
  const entry=gallery.models.find(m=>m.id===id);
  const files=new Set(entry?.levels.map(l=>l.source));
  const refs=sources.assets.filter(a=>files.has(a.file) ||
    (id==='aqua-sea/bigfin-squid' && a.file.includes('/aori')) ||
    (/^aquascaping\/[kr]\d$/.test(id) && a.file.endsWith('/'+id.split('/')[1]+'.glb')));
  if (refs.length) publicSources[id]=refs.map(a=>({url:a.source_url,sha256:a.sha256}));
}
function program(body) {
  const defs=body.match(/^(?:#define [^\n]+\n)*/)[0];
  const code=body.slice(defs.length);
  const file=hash(code).slice(0,20)+'.glsl';
  if (!shaders.has(file)) {
    writeFileSync(join(root,'src/glsl',file),code);
    shaders.add(file);
  }
  return [file,defs];
}
const clamp=x=>Math.min(1,Math.max(0,x));
function normalized(a) {
  const v=new Float32Array(a);
  for(let i=0;i<v.length;i+=3) {
    const l=Math.hypot(v[i],v[i+1],v[i+2]);
    if (!Number.isFinite(l)) throw Error('Invalid normal');
    if (l<1e-10) v[i+1]=1;
    else for (let j=i;j<i+3;j++) v[j]/=l;
  }
  return v;
}
function colorArray(colors,n) {
  const width=colors.length/n;
  if(width!==3 && width!==4) throw Error('Color stream width '+width);
  const out=new Uint8Array(4*n);
  for (let i=0;i<out.length;i++) {
    const j=i%4;
    out[i]=j===3 && width===3?255:Math.round(255*clamp(colors[(i>>2)*width+j]));
  }
  return out;
}
function instances(binary,matrices) {
  const t=[],q=[],s=[];
  for(const a of matrices) {
    const p=new Vector3(),r=new Quaternion(),scale=new Vector3();
    new Matrix4().fromArray(a).decompose(p,r,scale);
    t.push(...p.toArray()); q.push(...r.normalize().toArray()); s.push(...scale.toArray());
  }
  const attr=(v,k)=>binary.attribute(new Float32Array(v),k);
  return {attributes:{TRANSLATION:attr(t,3),ROTATION:attr(q,4),SCALE:attr(s,3)}};
}
function pack(info,r,start,count,level,file) {
  const bin=new Binary(), d=bin.doc;
  const extensions=new Set(), images=new Map();
  d.asset.copyright=info.credit+' · '+base;
  d.extras={id:info.id,commonName:info.name,scientificName:info.scientific,level,source:info.catalogId};
  function texture(id) {
    if(images.has(id)) return images.get(id);
    const t=r.textures.find(t=>t.id===id);
    if(!t) throw Error('Missing texture '+id);
    const path=realpathSync(t.src.startsWith('file:')?fileURLToPath(t.src):resolve(source,'aqua',t.src));
    const rel=path.slice(source.length+1);
    const tissue=info.id==='habitat/acropora' && rel==='aqua/assets/acropora/tissue.png';
    if(!path.startsWith(source+'/') || (!tissue && !/^(asset\/(models\/(nachat|world-fish)|creature\/squid)|rock\/assets\/(rockery|aquascaping)|aqua\/assets\/models\/textures|serenity\/assets\/kelp)\/[\w./-]+\.(png|webp|jpg)$/.test(rel))) throw Error('Unexpected image '+rel);
    let data=readFileSync(path),ext=extname(path).slice(1);
    if (level && rel.startsWith('rock/assets/rockery/')) {
      data=execFileSync('cwebp',['-quiet','-q','93','-resize',level===1?'1024':'512','0',path,'-o','-'],{maxBuffer:10000000});
      ext='webp';
    }
    const mimeType='image/'+(ext==='jpg'?'jpeg':ext);
    const ix=(d.images??=[]).push({mimeType,bufferView:bin.append(data)})-1;
    const sampler=(d.samplers??=[]).push({wrapS:t['wrap-s']||10497,wrapT:t['wrap-t']||10497})-1;
    const tex={sampler,source:ix};
    if(ext==='webp') {
      extensions.add('EXT_texture_webp');
      tex.extensions={EXT_texture_webp:{source:ix}};
      delete tex.source;
    }
    const index=(d.textures??=[]).push(tex)-1;
    images.set(id,index);
    return index;
  }
  let triangles=0;
  for(let j=0;j<count;j++) {
    const index=start+j, g=r.geometry[index];
    const m=r.materials.length===r.geometry.length?r.materials[index]:r.materials[j];
    const u=m.uniforms||{}, n=g.positions.length/3;
    const attr=(a,w,range)=>bin.attribute(new Float32Array(a),w,range);
    const attrs={POSITION:attr(g.positions,3,true),NORMAL:bin.attribute(normalized(g.normals),3)};
    // Radiant stores image UVs bottom-up. Restore glTF top-down V only
    // for mapped surfaces. Procedural charts are shader parameters.
    if(g.uvs) {
      const mapped=m.texture || u.skinMap || m['normal-texture'] || u.normalMap;
      attrs.TEXCOORD_0=attr(mapped?g.uvs.map((x,i)=>i%2?1-x:x):g.uvs,2);
    }
    const custom={};
    for(const [k,a] of Object.entries(g.attributes||{})) {
      custom[k]=a.length/n;
      attrs['_'+k.toUpperCase()]=attr(a,custom[k]);
    }
    const rgba=(m.color?.startsWith?.('#')?new Color(m.color).toArray():u.albedo||[1,1,1]).map(clamp);
    const pbr={baseColorFactor:[...rgba,clamp(m.opacity??1)],metallicFactor:m.metalness??0,
      roughnessFactor:m.roughness??(r.length ? .42 : .72)};
    const mat={pbrMetallicRoughness:pbr,doubleSided:true};
    const color=m.texture||u.skinMap, normal=m['normal-texture']||u.normalMap;
    if(color) pbr.baseColorTexture={index:texture(color)};
    if(normal) mat.normalTexture={index:texture(normal),scale:m['normal-scale']??1};
    if(m['metal-rough-texture']) {
      pbr.metallicRoughnessTexture={index:texture(m['metal-rough-texture'])};
      mat.occlusionTexture={index:pbr.metallicRoughnessTexture.index};
    }
    if(m.transparent||m['alpha-mode']==='blend') mat.alphaMode='BLEND';
    if(m['alpha-mode']==='mask') mat.alphaMode='MASK';
    if(m.vertex) {
      const values={},maps={};
      for(const [key,v] of Object.entries(u)) {
        if(typeof v!=='string') values[key]=v;
        else maps[key]=texture(v);
      }
      mat.extras={aqua:{vertex:program(m.vertex),fragment:program(m.fragment),custom,values,maps,
        transparent:!!m.transparent,depthWrite:m['depth-write']!==false}};
    }
    const baked=m.vertex && !u.skinMap && /^(aqua-(sea|life|shell)|kelp-fish|treegen-shell|serenity)\//.test(info.id);
    if (baked) {
      const colors=readFileSync(join(raw,'colors',file+'.'+index));
      if(colors.length!==4*n) throw Error('Color size mismatch');
      attrs.COLOR_0=bin.attribute(colors,4);
      if (g.colors && /\bcolor\b/.test(m.vertex)) attrs._PIGMENT_RGB=attr(g.colors,g.colors.length/n);
    } else if(g.colors) attrs.COLOR_0=bin.attribute(colorArray(g.colors,n),4);
    const indices=bin.attribute(n>65535?new Uint32Array(g.indices):new Uint16Array(g.indices),1,false,34963);
    const material=d.materials.push(mat)-1;
    const mesh=d.meshes.push({primitives:[{attributes:attrs,indices,material}]})-1;
    const node={mesh,name:info.name+(count>1?' '+(j+1):'')};
    let scale=1;
    if(info.kind==='fish' && !u.bodyInfo) scale=r.length;
    if (r.flat) node.rotation=[Math.SQRT1_2,0,0,Math.SQRT1_2];
    if (m.vertex?.includes('#define INVERTED')) node.rotation=[1,0,0,0];
    if (g.instances) {
      extensions.add('EXT_mesh_gpu_instancing');
      node.extensions={EXT_mesh_gpu_instancing:instances(bin,g.instances)};
      scale=.001;
    }
    if (info.id.startsWith('habitat/')) {
      scale=r.height||1;
      if(g.transform) {
        node.matrix=new Matrix4().makeScale(scale,scale,scale).multiply(new Matrix4().fromArray(g.transform)).toArray();
        scale=1;
      }
    }
    if (info.kind==='vent') {node.scale=[.014,.009,.014];node.translation=[0,.001,0];}
    if(scale!==1) node.scale=[scale,scale,scale];
    d.scenes[0].nodes.push(d.nodes.push(node)-1);
    triangles+=g.indices.length/3*(g.instances?.length||1);
  }
  if(extensions.size) d.extensionsUsed=d.extensionsRequired=[...extensions];
  const bytes=bin.bytes(), path='models/'+info.id+'.lod'+level+'.glb';
  writeFileSync(join(root,path),bytes);
  return {path,triangles,bytes:bytes.length,sha256:hash(bytes),
    textureBytes:textureBytes(d,decode(bytes.buffer).data)};
}
mkdirSync(join(root,'src/glsl'),{recursive:true});
for(const row of rows) {
  if(tankOnly && !tank(row.id)) continue;
  const id=publicId(row.id), key=row.catalog_id, file=row.id.replace('/','--')+'.json';
  if(!/^[a-z0-9_-]+\/[a-zA-Z0-9_-]+$/.test(id)) throw Error(id);
  const r=JSON.parse(readFileSync(join(raw,file)));
  if(row.id!==r.id || (row.id!==barra && !registry[key])) throw Error(id);
  const info={id,catalogId:publicId(key),name:row.label,scientific:row.scientific||registry[key].scientific||undefined,
    kind:row.kind,family:r.family,habitat:r.habitat||undefined,credit:credit(id,key),
    variant:r.variant,sourceTextureBytes:+row.shared_texture_bytes,
    references:references.get(row.id) || (/^(aqua-life|aqua-sea|aqua-plant|aqua-shell|treegen-shell|world-fish)\//.test(key)
      ? references.get(key.split('/')[1]) : undefined),
    flat:r.flat||undefined,polar:r.polar||undefined,frequency:r.frequency||undefined,
    motion:r.rigid?undefined:r.clip||(row.kind==='fish'?(r.crawler?'Crawl':'Swim'):
      row.kind==='plant' || id==='serenity/urchin' ||
      (row.kind==='coral' && !['blue-tube-sponge','coral-rubble','giant-barrel-sponge'].includes(id.split('/')[1])) ||
      (row.kind==='object' && id.startsWith('aqua-sea/')) ? 'Current' : undefined),
    levels:[]};
  // Texture names contain content digests. Exclude the authoring checkout path.
  revisions[id]=id===barra?'sha256:'+hash(JSON.stringify({...r,
    textures:r.textures.map(t=>({...t,src:t.src.split('/').at(-1)}))})):registry[key].revision;
  recordSource(id,key);
  mkdirSync(join(root,'models',id.split('/')[0]),{recursive:true});
  const counts=r.parts?.length?r.parts:Array(3).fill(r.geometry.length/3);
  let start=0;
  for(const [level,count] of counts.entries()) {
    const item=pack(info,r,start,count,level,file);
    const expected=+row['L'+level+'_triangles'];
    if(item.triangles!==expected) throw Error('Unexpected triangles '+id);
    info.levels.push(item);
    start+=count;
  }
  catalog.push(info);
  if(catalog.length%50===0) console.log('Packed',catalog.length);
}
const json=(file,data)=>writeFileSync(join(root,file),JSON.stringify(data,null,2)+'\n');
catalog.sort((a,b)=>a.id<b.id?-1:a.id>b.id?1:0);
json('data/models.json',catalog);
json('data/sources.json',publicSources);
json('sync.json',{schema:1,
  inventory:tankOnly?previous.inventory:hash(readFileSync(join(source,'aqua/LOD.tsv'))),
  ...(tankOnly?{tankInventory:hash(JSON.stringify(rows.filter(row=>tank(row.id))))}:{}),
  models:catalog.length,files:catalog.length*3,worldFish:tankOnly?previous.worldFish:world.commit,
  revisions:Object.fromEntries(catalog.map(m=>[m.id,revisions[m.id]]))});
console.log('GLBs',catalog.length*3,'shaders written',shaders.size);
