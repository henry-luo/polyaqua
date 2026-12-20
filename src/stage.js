import * as T from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';

export function stage(canvas,ratio=Math.min(2,devicePixelRatio)) {
  const renderer=new T.WebGLRenderer({canvas,alpha:true,antialias:true,preserveDrawingBuffer:true});
  renderer.setPixelRatio(ratio);
  const scene=new T.Scene(), camera=new T.PerspectiveCamera(34,1,.001,100);
  const controls=new OrbitControls(camera,canvas);
  controls.enablePan=false;
  controls.enableDamping=true;
  controls.dampingFactor=.12;
  const key=new T.DirectionalLight(0xfff8ee,2.35),rim=new T.DirectionalLight(0x9cdfff,1.5);
  key.position.set(-.6,1,1);
  rim.position.set(1,.5,-1);
  scene.add(new T.HemisphereLight(0xf0faff,0x9ec6cf,1.75),key,rim);
  let current, distance=1, view='default';
  function fit(angle='default',keep=false) {
    if (!current) return;
    view=angle;
    const {box,center,info,size}=current;
    const polar=info.polar??(info.flat||info.id.includes('urchin')?.70:
      info.id.includes('clam')||info.id.startsWith('plant2/')||info.kind==='sand'?.92:
      info.kind==='fish'?1.47:1.20);
    const y=angle==='front'?Math.PI/2:angle==='side'?0:angle==='quarter'?.77:info.kind==='fish'?.23:.51;
    const eye=keep?camera.position.clone().sub(controls.target).normalize():
      new T.Vector3().setFromSphericalCoords(1,['side','front'].includes(angle)?Math.PI/2:polar,y);
    const right=new T.Vector3().crossVectors(camera.up,eye).normalize();
    const up=new T.Vector3().crossVectors(eye,right);
    const extent=Math.max(...size.toArray());
    const fov=Math.tan(camera.fov*Math.PI/360);
    let fit=0;
    for(const x of [box.min.x,box.max.x]) for(const y of [box.min.y,box.max.y]) for(const z of [box.min.z,box.max.z]) {
      const v=new T.Vector3(x,y,z).sub(center);
      fit=Math.max(fit,v.dot(eye)+Math.max(Math.abs(v.dot(right))/(.84*camera.aspect),Math.abs(v.dot(up))/.77)/fov);
    }
    const zoom=keep?controls.getDistance()/distance:1;
    // Reserve room for the farthest corner to rotate into the vertical axis.
    const orbitDistance=size.length()*.5/Math.sin(Math.atan(.94*fov));
    distance=Math.max(orbitDistance,fit);
    controls.target.copy(center);
    camera.position.copy(center).addScaledVector(eye,distance*zoom);
    camera.near=extent*.001; camera.far=distance*16;
    controls.minDistance=distance*.22; controls.maxDistance=distance*4;
    camera.updateProjectionMatrix();
    controls.update();
  }
  function resize(width,height) {
    renderer.setSize(width,height,false);
    camera.aspect=width/Math.max(1,height);
    camera.updateProjectionMatrix();
    fit(view,true);
  }
  function show(model) {
    const keep=current?.info.id===model.info.id;
    if(current) {scene.remove(current.object);current.dispose();}
    current=model;
    scene.add(model.object);
    if(!keep) fit();
  }
  function render(seconds) {
    current?.pose(seconds);
    controls.update();
    renderer.render(scene,camera);
  }
  return {renderer,camera,controls,render,show,fit,resize,get model(){return current;}};
}
