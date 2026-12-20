// Aqua supplies the shader bodies. Provide the scene and instance inputs of
// the single-specimen view here, in the same space as the original streams.
const common = `
precision highp float;
precision highp int;
precision highp sampler2DShadow;
uniform mat4 viewMatrix, projectionMatrix, modelMatrix;
uniform vec3 cameraPosition;
#define camera_position cameraPosition
#define view_matrix viewMatrix
#define projection_matrix projectionMatrix
const vec3 scene_sun = vec3(-.36,.77,.61);
`;

export function vertex(body, custom, instanced = false) {
  return common + `
in vec3 position,normal;
in vec2 uv;
in vec4 color;
` + Object.entries(custom).map(([id,size]) => 'in '+(size===1?'float':'vec'+size)+' '+id+';\n').join('') +
    (instanced ? 'in mat4 instanceMatrix;\n#define instance_matrix instanceMatrix\n' :
      'const mat4 instance_matrix = mat4(1.);\n') +
    (body.includes('anchor.w') ? 'const mat4 model_matrix = mat4(1.);\n' : '#define model_matrix modelMatrix\n') + `
uniform vec4 anchor, motor;
const vec4 heading = vec4(0.,0.,0.,1.);
const vec4 lowerStem=vec4(8390656.),upperStem=vec4(8390656.),crown=vec4(8390656.,.47,0.,0.);
` + body;
}

export function fragment(body, bake = false) {
  // Projected squid and kelp coordinates are computed in the shader,
  // outside of the glTF UV streams. Sample their maps top-down too.
  if (body.includes('topSkin') || body.includes('kelpTissue')) {
    body='vec4 projectedMap(sampler2D t,vec2 st){return texture(t,vec2(st.x,1.-st.y));}\n'+
      body.replace(/texture\((topSkin|bottomSkin|sideSkin|kelpTissue),/g,'projectedMap($1,');
  }
  // The identifier 'patch' is reserved in GLSL ES.
  body = body.replace(/\bpatch\b/g,'skinPatch');
  // The library has no shadow pass. Remove the unused comparison sampler.
  body = body.replace(/float shadow\(vec3 n\)\s*\{[\s\S]*?\n\}/, 'float shadow(vec3 n){return 1.;}');
  const skin = body.replace(/void main\s*\(\s*\)/, 'void shade()');
  return common + `
vec4 fragment_color;
out vec4 pixel;
` + skin + `
void main(){
    shade();
    float alpha=clamp(fragment_color.a,0.,1.);
    vec3 c=fragment_color.rgb/max(.001,alpha);
` + (bake ? 'pixel=vec4(c,alpha);' : `
    c=max(c,vec3(0.));
    c=mix(c*12.92,1.055*pow(c,vec3(1./2.4))-.055,step(vec3(.0031308),c));
    pixel=vec4(c,alpha);`) + '\n}';
}
