in vec3 specimenRest,specimenEye;in float specimenFin;
 const float rowCount=53.;
 const vec3 sheen=vec3(.20,.22,.21);
 vec3 fish_diffuse;
 void silver(inout vec3 base,inout vec3 n,vec3 v_world){
 vec4 detail=vec4(0.);
 // Scale rows are in undeformed fish space. Fade the grooves before a
// scale spans less than two pixels, leaving the original body markings.
vec3 viewDir=normalize(camera_position-v_world);
vec2 lattice=specimenRest.xy*vec2(1.,1.32)*rowCount;
float coverage=1.-smoothstep(.18,.57,length(fwidth(lattice)));
lattice.x+=.5*mod(floor(lattice.y),2.);
vec2 cell=fract(lattice)-.5;
float lip=cell.x+.86*cell.y*cell.y;
float ridge=smoothstep(.08,.42,lip)*(1.-smoothstep(.42,.51,lip));
float rim=1.-abs(dot(n,viewDir));
#ifdef CARAPACE
base=pow(max(base,vec3(.00001)),vec3(.58));
detail.a*=.12;
#ifdef SHRIMP
vec3 dotSeed=floor(specimenRest*190.);
float pigment=fract(sin(dot(dotSeed,vec3(11.3,89.2,177.7)))*14279.);
float band=cos(specimenRest.x*79.+2.5*sin(specimenRest.y*25.));
base*=mix(vec3(.60,.19,.07),vec3(1.1,.78,.39),.4+.3*pigment+.3*band);
base+=vec3(.15,.07,.025)*smoothstep(.84,1.,pigment)*coverage;
#else
#ifdef RIVER_CRAB
base*=vec3(1.07,.61,.33);
#else
base*=vec3(.85,.73,.62);
#endif
#endif
float joint=sin(170.*specimenRest.y+24.*specimenRest.z);
float spots=smoothstep(.42,.49,length(cell));
base*=1.+coverage*(.16*spots+.045*joint);
detail.b=mix(detail.b,.32,coverage*.6);
#else
float trunk=(1.-smoothstep(.17,.34,specimenRest.x))*smoothstep(-.41,-.19,specimenRest.x);
float fin=max(specimenFin,(1.-smoothstep(-.4,-.23,specimenRest.x)));
float sheet=coverage*trunk*(1.-fin);
float speck=fract(sin(dot(floor(lattice),vec2(13.17,7.19)))*14375.2);
base*=1.+sheet*(speck-.5)*.13;
// Silver flank fading into the darker olive back. Keep the photograph's
// operculum, mouth and eye highlights visible under the scale pattern.
float x=specimenRest.x,y=specimenRest.y;
float dorsal=smoothstep(.012,.14,y+.17*x*x);
float belly=1.-smoothstep(-.11,-.024,y);
float body=(1.-fin)*(1.-smoothstep(.06,.6,specimenEye.z));
float luminance=dot(base,vec3(.2126,.7152,.0722));
float shine=pow(max(.0001,luminance),.61);
vec3 silver=mix(vec3(.82,.93,1.),vec3(.96,.97,.91),belly);
silver=mix(silver,vec3(.47,.54,.43),dorsal);
base=mix(pow(max(base,vec3(.0001)),vec3(.73)),silver*shine,.66*body);
float groove=y-.018-.044*x+.24*x*x;
float lateral=1.-smoothstep(.001,.0035+fwidth(groove),abs(groove));
base*=1.-.29*sheet*lateral*(.6+.4*cos(320.*x));
float lid=x-.242-3.*y*y;
float cheek=body*(1.-smoothstep(.045,.092,abs(y)));
base*=1.-.34*cheek*(1.-smoothstep(.001,.007+fwidth(lid),abs(lid)));
base+=vec3(.06,.07,.075)*cheek*(1.-smoothstep(.0,.013,abs(lid-.011)));
base+=vec3(.11,.14,.16)*sheet*ridge*speck*(.4+rim);
detail.a*=.18;
vec3 sideDir=normalize(dFdx(v_world)+vec3(1e-8));
n=normalize(n+sideDir*(ridge-.32)*.115*sheet);
base*=1.+sheet*(ridge*.14-.115*smoothstep(.4,.51,lip));
base+=sheen*rim*rim*(.28+ridge*.5)*trunk*sqrt(max(base,vec3(0.)));
float radial=atan(specimenRest.y,-specimenRest.x-.13)*66.;
float rays=cos(radial)*(1.-smoothstep(.7,2.5,fwidth(radial)));
float filament=pow(max(0.,rays),4.);
base*=1.+fin*coverage*(.28*rays+.07*rim);
base+=vec3(.25,.18,.11)*fin*filament*coverage;
float eyeMask=smoothstep(.3,.95,specimenEye.z);
float iris=length(specimenEye.xy);
float glint=length(specimenEye.xy-vec2(.005,.007));
float ring=smoothstep(.012,.018,iris)*(1.-smoothstep(.018,.027,iris));
float fleck=.55+.32*cos(atan(specimenEye.y,specimenEye.x)*30.);
base+=eyeMask*(vec3(.52,.42,.24)*fleck*ring+vec3(.97,1.,1.)*exp(-glint*glint*68000.));
detail.b=mix(detail.b,.27,ridge*sheet*.6);
#endif
fish_diffuse=base;
}
uniform vec3 albedo;
#ifdef SKIN_MAP
uniform sampler2D skinMap;
#endif
#ifdef SKIN_NORMAL
uniform sampler2D normalMap;
#endif
in vec3 aquaNormal, aquaWorld, aquaTint;
in vec2 aquaUV;
in float aquaAlpha;
void main(){
    vec4 base=vec4(albedo*aquaTint,aquaAlpha);
#ifdef SKIN_MAP
    base*=texture(skinMap,aquaUV);
#endif
    if(base.a<.045) discard;
    vec3 eye=normalize(camera_position-aquaWorld),n=normalize(aquaNormal);
    if(dot(n,eye)<0.) n=-n;
#ifdef SKIN_NORMAL
    vec3 dx=dFdx(aquaWorld),dy=dFdy(aquaWorld);
    vec2 u=dFdx(aquaUV),v=dFdy(aquaUV);
    vec3 t=cross(dy,n)*u.x+cross(n,dx)*v.x;
    vec3 b=cross(dy,n)*u.y+cross(n,dx)*v.y;
    float s=inversesqrt(max(max(dot(t,t),dot(b,b)),1.e-16));
    n=normalize(mat3(s*t,s*b,n)*(texture(normalMap,aquaUV).xyz*2.-1.));
#endif
    silver(base.rgb,n,aquaWorld);vec3 sun=normalize(scene_sun);
#ifdef FISH_SKIN
    // Wet dielectric skin, GGX distribution and Schlick masking/Fresnel.
    vec3 h=normalize(sun+eye);
    float nl=max(dot(n,sun),0.), nv=max(dot(n,eye),.001), nh=max(dot(n,h),0.);
    float a2=.0256, k=.245;
    float d=1.+nh*nh*(a2-1.);
    float fresnel=.025+.975*pow(1.-clamp(dot(h,eye),0.,1.),5.);
    float spec=a2*fresnel/(12.56637*d*d*mix(nv,1.,k)*mix(nl,1.,k));
    vec3 light=base.rgb*(.74+.14*n.y+.65*nl*(1.-fresnel))+spec*nl;
#else
    float gloss=pow(max(dot(n,normalize(sun+eye)),0.),42.);
    vec3 light=base.rgb*(.80+.14*n.y+.61*max(dot(n,sun),0.))+.15*gloss;
#endif
    fragment_color=vec4(light*base.a,base.a);
}
