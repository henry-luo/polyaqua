import assert from 'node:assert/strict';
import {aliases} from '../src/aliases.js';
import {readFileSync,existsSync,readdirSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {read} from '../src/glb.js';
import {textureBytes} from '../tools/texture.mjs';

const all=process.argv.includes('--all');
const validator=all ? await import('gltf-validator') : null;
const catalog=JSON.parse(readFileSync('data/models.json'));
const sync=JSON.parse(readFileSync('sync.json'));
assert.equal(catalog.length,sync.models);
assert.equal(new Set(catalog.map(m=>m.id)).size,catalog.length);
const ids=new Set(catalog.map(m=>m.id));
assert.deepEqual(new Set(Object.keys(sync.revisions)),ids);
for(const [old,id] of Object.entries(aliases)) {
  assert(!ids.has(old) && ids.has(id),old);
  assert(readFileSync('docs/wiki/'+old+'.html','utf8').includes('../'+id+'.html'),old);
}
assert.equal(readdirSync('models',{recursive:true}).filter(f=>f.endsWith('.glb')).length,sync.files);
const errors=new Map(), warnings=new Set();
let files=0,bytes=0;
for(const m of catalog) {
  assert(m.name && m.family && m.credit && sync.revisions[m.id],m.id);
  assert.equal(m.levels.length,3);
  for (const dir of ['cards','views']) assert(existsSync('docs/'+dir+'/'+m.id+'.webp'),m.id);
  for (const url of m.references||[]) assert.equal(new URL(url).protocol,'https:');
  let last=Infinity;
  for(const [level,l] of m.levels.entries()) {
    assert.equal(l.path,'models/'+m.id+'.lod'+level+'.glb');
    assert(l.triangles>0 && l.triangles<last && l.triangles<=[Infinity,16500,7500][level],m.id);
    last=l.triangles;
    const b=readFileSync(l.path);
    assert.equal(b.length,l.bytes);
    assert.equal(createHash('sha256').update(b).digest('hex'),l.sha256,l.path);
    const {doc:d,data}=read(b.buffer.slice(b.byteOffset,b.byteOffset+b.length));
    assert.equal(textureBytes(d,data),l.textureBytes,l.path);
    assert.equal(d.extras.id,m.id);
    assert.equal(d.extras.level,level);
    if(m.id==='habitat-fauna/barramundi' || m.id.startsWith('habitat/')) {
      assert(m.scientific && m.references?.length,m.id);
      assert.equal(d.extras.scientificName,m.scientific);
      const attrs=d.meshes[0].primitives[0].attributes;
      if(m.kind==='plant') assert(attrs._FLEX!=null && m.motion==='Current',m.id);
      if(m.kind==='fish') {
        assert(attrs._FISHMOTION!=null && attrs._FISHDIRECTION!=null,m.id);
        assert.equal(m.alternateMotion,'Glide');
        assert.equal(d.nodes[0].scale[0],.6);
      }
    }
    assert.equal(d.extras.commonName,m.name);
    assert(!JSON.stringify(d).match(/file:\/\/|\/Users\/|\/private\/|\.\.\//),m.id);
    for(const resource of [...(d.images||[]),...d.buffers]) assert(!resource.uri);
    let triangles=0;
    for(const node of d.nodes) {
      const x=node.extensions?.EXT_mesh_gpu_instancing?.attributes;
      const count=x?d.accessors[x.TRANSLATION].count:1;
      for(const p of d.meshes[node.mesh].primitives) {
        triangles+=count*d.accessors[p.indices].count/3;
        const shader=d.materials[p.material].extras?.aqua;
        if(shader) {
          for(const [file] of [shader.vertex,shader.fragment]) assert(existsSync('src/glsl/'+file),file);
          for(const k of Object.keys(shader.custom)) assert(p.attributes['_'+k.toUpperCase()]!=null);
        }
      }
    }
    assert.equal(triangles,l.triangles);
    if(all) {
      const result=await validator.validateBytes(new Uint8Array(b),{maxIssues:2000});
      for(const issue of result.issues.messages) {
        if(issue.severity===0 && !errors.has(issue.code)) errors.set(issue.code,[l.path,issue]);
        if(issue.severity===1) warnings.add(issue.code);
      }
      if(result.issues.numErrors && errors.size===0) throw Error(l.path+' has errors');
    }
    files++;
    bytes+=b.length;
  }
}
assert.equal(files,sync.files);
console.log({models:catalog.length,files,bytes,warnings:[...warnings],errors:Object.fromEntries(errors)});
assert.equal(errors.size,0);
// Catch vertically mirrored texture atlases. These vertices are known from
// the original glTF inputs before conversion to the renderer convention.
for(const [id,u,v] of [
  ['habitat-fauna/barramundi',.06152437627315521,.232471227645874],
  ['nachat-fish/kakurekumanomi',.0003937007859349251,.625],
  ['world-fish/pterois-volitans',.0005268703680485487,.625],
  ['aqua-sea/sea-turtle',.6693522334098816,.19511711597442627]
]) {
  const b=readFileSync('models/'+id+'.lod0.glb');
  const {doc,data}=read(b.buffer.slice(b.byteOffset,b.byteOffset+b.length));
  const index=doc.meshes[0].primitives[0].attributes.TEXCOORD_0;
  const a=doc.accessors[index];
  const offset=doc.bufferViews[a.bufferView].byteOffset+(a.byteOffset||0);
  const pair=new Float32Array(data.buffer,data.byteOffset+offset,2);
  assert(Math.abs(pair[0]-u)<1e-6 && Math.abs(pair[1]-v)<1e-6,id);
}
