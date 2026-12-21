in vec4 specimenLeaf;
 in vec2 plant_uv;
 in vec3 plant_world,plant_normal,painted;
 void main(){
   vec3 v=normalize(camera_position-plant_world);
   vec3 n=normalize(plant_normal)*(gl_FrontFacing?1.:-1.);
   float plant_tone=.5;
   vec3 base=painted*mix(.48,1.15,clamp(specimenLeaf.y,0.,1.)),plant_diffuse;
 float reach=clamp(specimenLeaf.w,0.,1.);
float rim=1.-abs(dot(n,v));
float u=plant_uv.x,t=plant_uv.y;
vec2 grainUV=plant_uv*vec2(31.,73.)+plant_tone;
float grain=fract(sin(dot(floor(grainUV),vec2(19.19,71.13)))*21637.);
float coverage=1.-smoothstep(.5,1.7,length(fwidth(grainUV)));
#ifdef ANEMONE
// Chromatophores and longitudinal streaks follow the tentacle as it bends.
float line=6.2831853*(u*9.+.12*sin(t*10.+plant_tone*23.));
float fleck=coverage*smoothstep(.89,.99,grain);
base*=.89+.14*reach+.059*cos(line)*(1.-smoothstep(.5,2.,fwidth(line)))+.23*fleck;
base=mix(base,painted,.34);
float bulb=smoothstep(.60,.96,reach);
float lobe=pow(max(dot(n,normalize(v+normalize(scene_sun))),0.),41.);
base+=base*(.26*rim*rim+.19*bulb)+vec3(.28,.32,.29)*lobe*(.21+.79*reach);
#else
base=mix(base,painted,.57);
float axis=u-.5+.007*sin(t*26.);
float line=axis*122.+sin(t*17.)*.26;
float veins=cos(line)*.42+.28*cos(line*2.+.7)+.30*sin(line*3.);
float midrib=1.-smoothstep(.004,.031,abs(axis));
#ifdef KELP
base*=mix(vec3(.94,.82,.56),vec3(1.45,1.28,.87),midrib);
#elif defined(GRASS)
base*=1.+.17*midrib-.28*smoothstep(.93,1.,grain)*coverage;
#else
base*=1.+.13*sin(line*.13+13.*t)*sin(line*.17-9.*t);
#endif
base*=1.+.14*veins*(1.-smoothstep(.55,2.1,fwidth(line)))+.09*coverage*(grain-.5);
base+=base*vec3(.34,.41,.13)*rim*rim*(.3+reach);
#endif
plant_diffuse=base;

   float nl=dot(n,normalize(scene_sun));
   vec3 light=base*(.68+.59*max(0.,nl)+.32*max(0.,-nl)+.11*n.y);
   fragment_color=vec4(light,1.);
 }