import * as T from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';

// Keep a compact sample of the actual surface for camera fitting. Corals
// can repeat the same geometry thousands of times in different orientations.
function surface({object,box,size,center,info}) {
  // Retain one vertex per cell so orbit costs stay bounded even on large reefs.
  const bins=64, points=[], seen=new Uint8Array(bins**3);
  const scale=(bins-1)/Math.max(size.x,size.y,size.z);
  const matrix=new T.Matrix4(), v=new T.Vector3();
  let fill=info.motion ? .88 : .9;
  object.traverse(mesh=>{
    if(!mesh.isMesh) return;
    // The soft coral shader flexes tentacles beyond the stored geometry.
    if(info.kind==='coral' && mesh.material.uniforms?.flow?.value[0]>.4) fill=.84;
    const positions=mesh.geometry.attributes.position;
    for(let i=0;i<(mesh.isInstancedMesh?mesh.count:1);i++) {
      if(mesh.isInstancedMesh) {
        mesh.getMatrixAt(i,matrix);
        matrix.premultiply(mesh.matrixWorld);
      } else matrix.copy(mesh.matrixWorld);
      for(let j=0;j<positions.count;j++) {
        v.fromBufferAttribute(positions,j).applyMatrix4(matrix);
        const cell=Math.round((v.x-box.min.x)*scale)+bins*Math.round((v.y-box.min.y)*scale)
          +bins*bins*Math.round((v.z-box.min.z)*scale);
        if(seen[cell]) continue;
        seen[cell]=1;
        points.push(v.clone().sub(center));
      }
    }
  });
  return {points,fill,center,size};
}

export function stage(canvas,ratio=Math.min(2,devicePixelRatio)) {
  const renderer=new T.WebGLRenderer({canvas,alpha:true,antialias:true,preserveDrawingBuffer:true});
  renderer.setPixelRatio(ratio);
  renderer.setClearAlpha(0);
  const scene=new T.Scene(), camera=new T.PerspectiveCamera(34,1,.001,100);
  const controls=new OrbitControls(camera,canvas);
  controls.enablePan=false;
  controls.enableDamping=true;
  controls.dampingFactor=.12;
  const key=new T.DirectionalLight(0xfff8ee,2.35),rim=new T.DirectionalLight(0x9cdfff,1.5);
  key.position.set(-.6,1,1);
  rim.position.set(1,.5,-1);
  scene.add(new T.HemisphereLight(0xf0faff,0x9ec6cf,1.75),key,rim);
  let current, shape, distance=1, view='default';
  let width=1,height=1,top=0,bottom=0;
  let zoom=1,offsetX=0,offsetY=0;
  const eye=new T.Vector3(),right=new T.Vector3(),up=new T.Vector3();
  const lastEye=new T.Vector3(), fittedEye=new T.Vector3();

  // A motor can move beyond the rest mesh, and a transparent shadow
  // plane can extend well past the animal. Measure the visible union once.
  const side=256, samples=10, pixels=new Uint8Array(side*side*4);
  const probe=new T.WebGLRenderTarget(side,side);
  const lens=camera.clone(), measuredEye=new T.Vector3();
  let bounds;
  function motionBounds() {
    if(bounds && measuredEye.distanceToSquared(eye)<1e-10) return bounds;
    // The pump shaders release bubbles at 0.75 Hz, above the source mesh.
    const cycle=1/(current.clips[current.clipIndex]?.speed||.75);
    lens.position.copy(controls.target).addScaledVector(eye,distance);
    lens.quaternion.copy(camera.quaternion);
    lens.near=camera.near;lens.far=camera.far;
    lens.zoom=current.canSwim ? .92 : .42;
    lens.updateProjectionMatrix();
    const previous=renderer.getRenderTarget(),autoClear=renderer.autoClear;
    try {
      renderer.setRenderTarget(probe);
      renderer.autoClear=false;
      renderer.clear();
      for(let i=0;i<samples;i++) {
        current.pose(cycle*i/samples);
        renderer.clearDepth();
        renderer.render(scene,lens);
      }
      renderer.readRenderTargetPixels(probe,0,0,side,side,pixels);
    } finally {
      renderer.autoClear=autoClear;
      renderer.setRenderTarget(previous);
    }
    let x0=side,y0=side,x1=0,y1=0;
    for(let y=0,i=3;y<side;y++) for(let x=0;x<side;x++,i+=4) {
      if(pixels[i]<12) continue;
      x0=Math.min(x0,x);x1=Math.max(x1,x+1);
      y0=Math.min(y0,y);y1=Math.max(y1,y+1);
    }
    measuredEye.copy(eye);
    bounds=x1>x0&&y1>y0?[x0,x1,y0,y1].map(n=>(2*n/side-1)/lens.zoom):null;
    return bounds;
  }
  function frame(reset) {
    eye.subVectors(camera.position,controls.target).normalize();
    if(!reset && eye.distanceToSquared(lastEye)<1e-10) return;
    lastEye.copy(eye);
    right.crossVectors(camera.up,eye).normalize();
    up.crossVectors(eye,right);
    // Project at the fitted distance so orbiting never cancels a user's zoom.
    const fov=Math.tan(camera.fov*Math.PI/360);
    let minX=Infinity,maxX=-Infinity,minY=Infinity,maxY=-Infinity;
    for(const p of shape.points) {
      const depth=(distance-p.dot(eye))*fov;
      const x=p.dot(right)/depth, y=p.dot(up)/depth;
      minX=Math.min(minX,x);maxX=Math.max(maxX,x);
      minY=Math.min(minY,y);maxY=Math.max(maxY,y);
    }
    if(reset) {
      fittedEye.copy(eye);
      const room=Math.max(.2,1-(top+bottom)/height);
      const measured=(current.canSwim || (current.info.kind==='object' && current.info.motion)) && motionBounds();
      const [x0,x1,y0,y1]=measured||[minX,maxX,minY,maxY];
      // Translate the projection, keeping the original orbit pivot and canvas.
      zoom=2*shape.fill*Math.min(camera.aspect/(x1-x0),room/(y1-y0));
      offsetX=zoom*(x1+x0)/(2*camera.aspect);
      offsetY=zoom*(y1+y0)/2+(top-bottom)/height;
      camera.setViewOffset(width,height,width*offsetX/2,-height*offsetY/2,width,height);
    }
    // As the view turns away from the measured pose, guard the full canvas
    // against long tails and strokes that can extend beyond the rest mesh.
    const edge=current.canSwim ? .8 : .94;
    const limit=Math.max(maxX/camera.aspect/(edge+offsetX),-minX/camera.aspect/(edge-offsetX),
      maxY/(edge+offsetY),-minY/(edge-offsetY));
    const turn=Math.min(1,eye.distanceTo(fittedEye)*3);
    const adjusted=T.MathUtils.lerp(zoom,Math.min(zoom,1/limit),turn);
    if(camera.zoom!==adjusted) {
      camera.zoom=adjusted;
      camera.updateProjectionMatrix();
    }
  }
  function fit(angle='default',keep=false) {
    if (!current) return;
    view=angle;
    const {info}=current;
    const {center,size}=shape;
    const polar=info.polar??(info.flat||info.id.includes('urchin')?.70:
      info.id.includes('clam')||info.id.startsWith('plant2/')||info.kind==='sand'?.92:
      info.kind==='fish'?1.47:1.20);
    const y=angle==='front'?Math.PI/2:angle==='side'?0:angle==='quarter'?.77:info.kind==='fish'?.23:.51;
    const direction=keep?camera.position.clone().sub(controls.target).normalize():
      new T.Vector3().setFromSphericalCoords(1,['side','front'].includes(angle)?Math.PI/2:polar,y);
    const extent=Math.max(...size.toArray());
    const relativeDistance=keep?controls.getDistance()/distance:1;
    // Use a stable viewing distance for all angles. The lens sets the framing.
    distance=size.length()*.5/Math.sin(camera.fov*Math.PI/360);
    controls.target.copy(center);
    camera.position.copy(center).addScaledVector(direction,distance*relativeDistance);
    camera.near=extent*.001; camera.far=distance*16;
    controls.minDistance=distance*.22; controls.maxDistance=distance*4;
    controls.update();
    frame(true);
  }
  function resize(w,h,above=0,below=0) {
    if(w===width && h===height && top===above && bottom===below) return;
    if(w!==width||h!==height) renderer.setSize(w,h,false);
    width=w;height=h;top=above;bottom=below;
    camera.aspect=w/h;
    fit(view,true);
  }
  function show(model) {
    // Preserve the fitted shape, pivot and user zoom across detail switches.
    const keep=current?.info.id===model.info.id;
    if(current) {scene.remove(current.object);current.dispose();}
    current=model;
    scene.add(model.object);
    if(!keep) {
      bounds=null;
      shape=surface(model);
      fit();
    }
  }
  function render(seconds) {
    current?.pose(seconds);
    controls.update();
    if(current) frame(false);
    renderer.render(scene,camera);
  }
  return {renderer,camera,controls,render,show,fit,resize,get model(){return current;}};
}
