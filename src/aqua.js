import * as T from 'three';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {vertex,fragment} from './shaders.js';
import {sample} from './sample.js';
import {Binary,read} from './glb.js';

const programs=new Map();
async function source([file,prefix]) {
  if (!programs.has(file)) programs.set(file,fetch(new URL('glsl/'+file,import.meta.url)).then(r=>{
    if(!r.ok) throw Error('Could not load '+file);
    return r.text();
  }).catch(e=>{programs.delete(file); throw e;}));
  return prefix+await programs.get(file);
}
export const catalogURL=new URL('../data/models.json',import.meta.url);
export const address=level=>new URL('../'+level.path,import.meta.url).href;
export async function catalog() {
  const response=await fetch(catalogURL);
  if (!response.ok) throw Error('Model catalog unavailable');
  return response.json();
}

// tools/motions.mjs checks whether the motor responds to stride or stroke
// effort at every level. Gliding uses 70% pace and half thrust.
function motorClips(info,speed) {
  const clips=[{name:info.motion,speed,effort:1}];
  if(info.alternateMotion==='Idle') clips.push({name:'Idle',speed,effort:0});
  if(info.alternateMotion==='Glide') clips.push({name:'Glide',speed:speed*.7,effort:.7*.5});
  return clips;
}

export async function loadModel(info,level=0,signal) {
  const response=await fetch(address(info.levels[level]),{signal});
  if (!response.ok) throw Error('Could not download '+info.name);
  const buffer=await response.arrayBuffer();
  const {scene:object,parser,animations}=await new GLTFLoader().parseAsync(buffer,'');
  const mixer=animations.length?new T.AnimationMixer(object):null;
  const parts=[],textures=new Set(), speed=info.frequency || (info.family==='Marine mammals'?.64:info.motion==='Crawl'?.82:1.15);
  object.updateMatrixWorld();
  const box=new T.Box3().setFromObject(object), size=box.getSize(new T.Vector3());
  const center=box.getCenter(new T.Vector3());
  object.traverse(mesh=>{
    if (!mesh.isMesh) return;
    const standard=mesh.material, config=standard.userData.aqua;
    for (const prop of Object.values(standard)) if (prop?.isTexture) textures.add(prop);
    parts.push({mesh,standard,config});
  });
  function dispose() {
    mixer?.stopAllAction();
    mixer?.uncacheRoot(object);
    for (const {mesh,standard,live} of parts) {
      mesh.geometry.dispose();
      standard.dispose();
      live?.dispose();
      mesh.dispose?.();
    }
    for (const t of textures) {t.dispose();t.image?.close?.();}
  }
  try {
    await Promise.all(parts.map(async part=>{
      const {mesh,standard,config}=part;
      if(!config) {
        if(info.kind==='plant') {
          const clock=part.clock={value:0};
          const {min,max}=mesh.geometry.boundingBox;
          const height=Math.max(.0001,max.y-min.y);
          standard.onBeforeCompile=shader=>{
            shader.uniforms.currentTime=clock;
            shader.vertexShader='uniform float currentTime;\n'+shader.vertexShader.replace('#include <begin_vertex>',`
              #include <begin_vertex>
              float h=clamp((position.y-(${min.y.toExponential(7)}))/${height.toExponential(7)},0.,1.);
              transformed.x+=${height.toExponential(7)}*.044*h*h*sin(1.75*currentTime+2.*h+position.z);
            `);
          };
          standard.customProgramCacheKey=()=>info.id+'-'+level+'-'+mesh.id;
        }
        return;
      }
      const [vs,fs]=await Promise.all([source(config.vertex),source(config.fragment)]);
      const geo=mesh.geometry;
      if(geo.attributes._pigment_rgb) geo.setAttribute('color',geo.attributes._pigment_rgb);
      for(const key in config.custom) geo.setAttribute(key,geo.attributes['_'+key.toLowerCase()]);
      const values=config.values;
      const length=values.bodyInfo?.[1]||mesh.scale.x;
      const uniforms={anchor:{value:[0,0,0,length]},motor:{value:[0,1,0,1]}};
      for(const [k,v] of Object.entries(values)) uniforms[k]={value:v};
      for(const [key,index] of Object.entries(config.maps)) {
        const texture=await parser.getDependency('texture',index);
        if(!texture) throw Error('Missing texture '+key);
        texture.colorSpace=['normalMap','kelpTissue'].includes(key)?T.NoColorSpace:T.SRGBColorSpace;
        texture.flipY=false;
        textures.add(texture);
        uniforms[key]={value:texture};
      }
      part.body=vs;
      part.live=new T.RawShaderMaterial({glslVersion:T.GLSL3,
        vertexShader:vertex(vs,config.custom,!!mesh.isInstancedMesh),
        fragmentShader:fragment(fs),uniforms,side:T.DoubleSide,
        transparent:config.transparent,depthWrite:config.depthWrite});
      mesh.material=part.live;
    }));
  } catch(e) {dispose(); throw e;}
  const canSwim=!mixer && info.kind==='fish' && !!info.motion && parts.length===1 && !!parts[0].live;
  const clips=mixer ? animations.map((clip,i)=>({name:clip.name || 'Animation '+(i+1)}))
    : canSwim ? motorClips(info,speed) : info.motion ? [{name:info.motion}] : [];
  let clipIndex=0;
  function selectClip(index) {
    if(!clips[index]) throw new RangeError('Unknown animation');
    clipIndex=index;
    if(mixer) {
      mixer.stopAllAction();
      mixer.clipAction(animations[index]).reset().play();
    }
  }
  if(mixer) selectClip(0);
  function pose(seconds) {
    if(mixer) mixer.setTime(seconds);
    const clip=clips[clipIndex];
    for(const p of parts) {
      if(p.clock) p.clock.value=seconds;
      if(!p.live) continue;
      const u=p.live.uniforms;
      u.motor.value[0]=seconds*(clip?.speed??speed)*2*Math.PI;
      u.motor.value[1]=clip?.effort??1;
      if(u.seconds) u.seconds.value=seconds;
      if(u.phase) u.phase.value=seconds*Math.PI/12;
    }
  }
  function mode(kind) {
    for(const p of parts) {
      p.mesh.material=kind==='live'&&p.live?p.live:p.standard;
      p.standard.wireframe=kind==='wire';
    }
  }
  function sampleCycle(phases) {
    if(!canSwim) throw Error('No animal motor');
    const clip=clips[clipIndex];
    const {mesh,body,config}=parts[0];
    const attrs=mesh.geometry.attributes;
    const streams={};
    for(const key of ['position','normal','uv',...Object.keys(config.custom)])
      if(attrs[key]) streams[key]=attrs[key].array;
    const scale=config.values.bodyInfo?.[1]||1;
    return sample({streams,widths:config.custom,shader:{vertex:body},
      phases,effort:clip.effort,values:{...config.values,anchor:[0,0,0,scale]}});
  }
  // Convert the selected cycle into a conventional, self-contained morph animation.
  async function animated() {
    const clip=clips[clipIndex];
    const phases=Array.from({length:12},(_,i)=>2*Math.PI*i/12);
    const frames=await sampleCycle(phases);
    const {mesh}=parts[0],position=mesh.geometry.attributes.position.array;
    const b=new Binary(read(buffer)), d=b.doc, primitive=d.meshes[0].primitives[0];
    const inverse=mesh.quaternion.clone().invert(), p=new T.Vector3();
    primitive.targets=frames.map(frame=>{
      const delta=new Float32Array(position.length);
      for(let i=0;i<delta.length/3;i++) {
        p.fromArray(frame,4*i).applyQuaternion(inverse);
        delta[3*i]=p.x-position[3*i];
        delta[3*i+1]=p.y-position[3*i+1];
        delta[3*i+2]=p.z-position[3*i+2];
      }
      return {POSITION:b.attribute(delta,3,true)};
    });
    const n=phases.length;
    const times=Float32Array.from({length:n+1},(_,i)=>i/(n*clip.speed));
    const weights=new Float32Array((n+1)*n);
    for(let i=0;i<=n;i++) weights[i*n+i%n]=1;
    d.animations=[{name:clip.name,samplers:[{input:b.attribute(times,1,true,0),
      output:b.attribute(weights,1,false,0),interpolation:'LINEAR'}],
      channels:[{sampler:0,target:{node:0,path:'weights'}}]}];
    return b.bytes();
  }
  return {object,box,size,center,info,level,pose,mode,animated,sampleCycle,canSwim,dispose,clips,selectClip,
    get clipIndex(){return clipIndex;}};
}
