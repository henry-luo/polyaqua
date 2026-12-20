// Render one point per vertex, in index order. Use float targets to read
// positions for morphs, or an RGBA8 target for the portable material.
import {vertex, fragment} from './shaders.js';

let gl;
const unit = new Float32Array([1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1]);
export async function sample({streams, widths, shader, values, textures={}, phases, effort=1}) {
  const n=streams.position.length/3, w=Math.min(n,1024), h=Math.ceil(n/w);
  if (!gl || gl.isContextLost()) gl=document.createElement('canvas').getContext('webgl2');
  if (!gl || (phases && !gl.getExtension('EXT_color_buffer_float'))) throw Error('WebGL 2 sampling unavailable');
  const prog=gl.createProgram(), vao=gl.createVertexArray(), frame=gl.createFramebuffer();
  const buffers=[], maps=[];
  function compile(type,code) {
    const s=gl.createShader(type);
    gl.shaderSource(s,'#version 300 es\n'+code);
    gl.compileShader(s);
    if (!gl.getShaderParameter(s,gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(s));
    gl.attachShader(prog,s);
    gl.deleteShader(s);
  }
  function texture() {
    const t=gl.createTexture();
    gl.activeTexture(gl.TEXTURE0+maps.length);
    maps.push(t);
    gl.bindTexture(gl.TEXTURE_2D,t);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.NEAREST);
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.NEAREST);
    return t;
  }
  try {
    compile(gl.VERTEX_SHADER,vertex(shader.vertex,widths).replace(/void main\s*\(\s*\)/,'void pose()')+`
out vec3 pointPosition;
void main(){
    pose();
    pointPosition=gl_Position.xyz;
    gl_PointSize=1.;
    vec2 xy=vec2(gl_VertexID% ${w},gl_VertexID/ ${w});
    gl_Position=vec4(2.*(xy+.5)/vec2(${w}.,${h}.)-1.,0.,1.);
}`);
    compile(gl.FRAGMENT_SHADER,phases?'precision highp float; in vec3 pointPosition; out vec4 pixel; void main(){ pixel=vec4(pointPosition,1.); }':fragment(shader.fragment,true));
    gl.linkProgram(prog);
    if (!gl.getProgramParameter(prog,gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(prog));
    gl.useProgram(prog);
    gl.bindVertexArray(vao);
    for (const [id,data] of Object.entries(streams)) {
      const i=gl.getAttribLocation(prog,id);
      if (i<0) continue;
      const buffer=gl.createBuffer();
      buffers.push(buffer);
      gl.bindBuffer(gl.ARRAY_BUFFER,buffer);
      gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(data),gl.STATIC_DRAW);
      gl.vertexAttribPointer(i,data.length/n,gl.FLOAT,false,0,0);
      gl.enableVertexAttribArray(i);
    }
    const locate=k=>gl.getUniformLocation(prog,k);
    for(const k of ['projectionMatrix','viewMatrix','modelMatrix']) gl.uniformMatrix4fv(locate(k),false,unit);
    for(const [k,v] of Object.entries({cameraPosition:[0,0,3],anchor:[0,0,0,1],...values})) {
      const u=locate(k);
      if(u===null) continue;
      if(typeof v==='number') gl.uniform1f(u,v);
      else if(typeof v==='string') {
        const image=await createImageBitmap(await (await fetch(textures[v])).blob(),{colorSpaceConversion:'none'});
        gl.uniform1i(u,maps.length);
        texture();
        gl.texImage2D(gl.TEXTURE_2D,0,gl.SRGB8_ALPHA8,gl.RGBA,gl.UNSIGNED_BYTE,image);
        image.close();
      } else gl['uniform'+(v.length>4?1:v.length)+'fv'](u,v);
    }
    const target=texture(), type=phases?gl.FLOAT:gl.UNSIGNED_BYTE;
    gl.texImage2D(gl.TEXTURE_2D,0,phases?gl.RGBA32F:gl.RGBA8,w,h,0,gl.RGBA,type,null);
    gl.bindFramebuffer(gl.FRAMEBUFFER,frame);
    gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,target,0);
    if (gl.checkFramebufferStatus(gl.FRAMEBUFFER)!==gl.FRAMEBUFFER_COMPLETE) throw Error('Incomplete sample target');
    gl.viewport(0,0,w,h);
    gl.disable(gl.DITHER);
    return (phases||[0]).map(phase=>{
      gl.uniform4f(locate('motor'),phase,effort,0,1);
      gl.clear(gl.COLOR_BUFFER_BIT);
      gl.drawArrays(gl.POINTS,0,n);
      const out=phases?new Float32Array(w*h*4):new Uint8Array(w*h*4);
      gl.readPixels(0,0,w,h,gl.RGBA,type,out);
      const code=gl.getError();
      if(code) throw Error('WebGL sample error '+code);
      return out.subarray(0,n*4);
    });
  } finally {
    gl.bindVertexArray(null);
    gl.bindFramebuffer(gl.FRAMEBUFFER,null);
    gl.deleteVertexArray(vao);
    gl.deleteFramebuffer(frame);
    buffers.forEach(t=>gl.deleteBuffer(t));
    maps.forEach(t=>gl.deleteTexture(t));
    gl.useProgram(null);
    gl.deleteProgram(prog);
  }
}
