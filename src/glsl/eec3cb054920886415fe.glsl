// Same warped, tangent-matched quarter circles as channels.ls.
// Evaluate after interpolation to retain valleys even on the coarsest grid.
#ifdef CHANNELS
uniform vec4 ridgeParams; // frequency, bend, paired, residual normal amount
uniform vec3 ridgeBase, ridgeTip, ridgeValley;
float channelHeight(vec2 coord,float seed) {
    vec2 p=(coord-.5)*ridgeParams.x+vec2(.37,.17);
    vec2 cell=p+ridgeParams.y*vec2(.0021*cos(1.71*p.y+sin(p.x)+mod(seed,17.)),
                                   .0025*sin(1.53*p.x+cos(p.y)+mod(seed,13.)));
    vec2 ij=floor(cell)+32.;
    float code=dot(ij,vec2(47.,89.))+23.*ij.x*ij.y+31.*ij.x*ij.x+7.*ij.y*ij.y+mod(seed,353.);
    vec2 q=fract(cell);
    if(mod(code,353.)>=176.)q.y=1.-q.y;
    float d=abs(min(length(q),length(1.-q))-.5);
    float h=.5+.5*cos(min(d/.36,1.)*3.14159265);
    return h*(1.-ridgeParams.z*.56/(1.+pow(19.*d,4.)));
}
#endif
in vec3 rest, world, tissueNormal, pigment;
#ifdef CORAL_V2
uniform vec4 finishParams; // roughness, relief, neutral light, level
#endif
#if defined(SERIATOPORA) || defined(BAKED_CUPS) || defined(CHANNELS)
in vec2 cupUV;
#endif
uniform vec4 limits; // model scale, corallite pitch, fleshy tissue, seed
uniform sampler2DShadow scene_shadow_map;
uniform mat4 scene_shadow_matrix;
uniform float scene_shadow_size, scene_shadow_active;

vec3 random3(vec3 p) {
    p = fract(p * vec3(.1031,.1030,.0973));
    p += dot(p, p.yxz + 33.33);
    return fract((p.xxy+p.yxx)*p.zyx);
}
float field3(vec3 p) {
    vec3 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    vec4 v=fract((dot(i,vec3(1.,157.,113.))+vec4(0.,157.,113.,270.))*.1031);
    vec4 w=fract(v+.1031);
    v*=v+33.33; w*=w+33.33;
    vec4 h=mix(fract(v*(v+v)),fract(w*(w+w)),f.x);
    return mix(mix(h.x,h.y,f.y),mix(h.z,h.w,f.y),f.z);
}
// Find the nearest mouth in a jittered 3D lattice. The tissue intersects
// this volume, so adjacent branches and overhangs have no projection seam.
vec4 calyx(vec3 p) {
    vec3 f=fract(p),i=floor(p),offset=vec3(1.);
    float closest=2.;
    for (int z=-1; z<=1; z++)
    for (int y=-1; y<=1; y++)
    for (int x=-1; x<=1; x++) {
        vec3 cell=vec3(x,y,z);
        vec3 q=f-cell-.13-.74*random3(i+cell);
        float d=dot(q,q);
        if (d<closest) {closest=d;offset=q;}
    }
    return vec4(offset,sqrt(closest));
}
#ifdef MARINE
#define BIAS_UNITS .00017
#else
#define BIAS_UNITS .17
#endif
float shadow(vec3 n) {
    if (scene_shadow_active<.5) return 1.;
    vec4 h=scene_shadow_matrix*vec4(world+n*BIAS_UNITS*limits.x,1.);
    vec3 p=h.xyz/h.w;
    if(any(lessThan(p,vec3(0.))) || any(greaterThan(p,vec3(1.)))) return 1.;
    float s=0.;
    for (int y=-1;y<=1;y++) for (int x=-1;x<=1;x++)
        s+=texture(scene_shadow_map,vec3(p.xy+vec2(x,y)*1.6/scene_shadow_size,p.z-.00027));
    return s/9.;
}
void main() {
    vec3 p=world/limits.x;
#ifdef MARINE
    p*=1000.;
#endif
    vec3 eye=normalize(camera_position-world);
    vec3 n=normalize(tissueNormal);
    if (dot(n,eye)<0.) n=-n;
    vec3 smoothN=n;
    float visibility=shadow(n);
    float soft=limits.z;
    vec3 q=rest+mod(limits.w,97.)*.33;
    float cloud=field3(q*.13)*.58+field3(q*.35)*.27+field3(q*.92)*.15;
    float mottle=field3(q*1.9);
    float grain=field3(q*5.8);
    float dust=field3(q*13.3);
    float tint=clamp(.54+1.67*(cloud-.5)+.23*(mottle-.5),0.,1.);
    vec3 albedo=pigment*mix(vec3(.60,.50,.52),vec3(1.18,1.14,1.06),tint);
    albedo=mix(albedo,vec3(.96,.92,.78),smoothstep(.56,.92,cloud)*.26);
#ifdef VERRUCAE
    // The intervening tissue carries denser brown pigment. New tissue on
    // the tips is pale and sometimes blushes pink in small patches.
    float growth=smoothstep(.10,.50,pigment.b+.075*(mottle-.5));
    albedo*=mix(vec3(.95,.92,.57),vec3(1.03,1.04,1.06),growth);
    albedo=mix(albedo,vec3(.99,.82,.91),growth*(.12+.21*cloud));
#endif
    float amp=(.21*(mottle-.5)+.30*(grain-.5)+.21*(dust-.5))*(1.-.49*soft);
    albedo*=1.+amp;
    float relief=.043*grain+.046*mottle+.012*dust;
#ifdef CHANNELS
    float wall=channelHeight(cupUV,limits.w);
    float ribs=sin(atan(cupUV.y-.5,cupUV.x-.5)*96.+length(cupUV-.5)*285.);
    vec3 hue=mix(ridgeValley,ridgeBase,smoothstep(.02,.42,wall));
    albedo*=mix(hue,ridgeTip,wall)*(.95+.05*ribs);
    relief+=ridgeParams.w*(wall-.5)+.042*ribs*wall;
#elif defined(BAKED_CUPS)
    float footprint=max(length(dFdx(cupUV)),length(dFdy(cupUV)));
    vec2 qCup=fract(cupUV-vec2(.5*mod(floor(cupUV.y),2.),0.))-.5;
    float rad=length(qCup);
    float hole=1.-smoothstep(.05,.22,rad);
    float ring=1.-smoothstep(.015,.11,abs(rad-.24));
    float fade=1.-smoothstep(.23,.86,footprint);
    albedo*=mix(.96,1.+.21*ring-.57*hole,fade);
    relief+=.26*(ring-.87*hole)*fade;
#elif defined(SERIATOPORA)
    // One cell per modelled cup. The narrow lip and radially folded
    // oral disc resolve as the viewer approaches the branch.
    vec2 cell=fract(cupUV)-.5;
    cell+=.028*(vec2(grain,mottle)-.5);
    float radius=length(cell);
    float ribs=.5+.5*cos(12.*atan(cell.y,cell.x)+2.9*radius+.7*mottle);
    float lip=1.-smoothstep(.025,.098,abs(radius-.29));
    float disc=1.-smoothstep(.13,.255,radius);
    float mouth=1.-smoothstep(.015,.067,radius);
    float resolve=1.-smoothstep(.08,.46,length(fwidth(cupUV)));
    float strength=(.68+.32*cloud)*resolve;
    albedo*=1.-strength*(disc*(.48-.24*ribs)+.42*mouth);
    albedo+=strength*(vec3(.14,.16,.20)*lip*(.26+.74*ribs)
                    +vec3(.13,.09,.095)*disc*ribs*(1.-mouth));
    relief+=strength*(.039*lip*(.36+ribs)-.051*disc+.027*ribs*disc-.032*mouth);
#else
    if (limits.y>0.) {
        vec4 c=calyx((q+.12*vec3(grain,mottle,cloud))/limits.y);
        float r=c.w;
        float pit=1.-smoothstep(.24,.38,r);
        float centre=1.-smoothstep(.09,.21,r);
        float lip=smoothstep(.15,.26,r)*(1.-smoothstep(.27,.38,r));
        float fleck=.5+.5*cos(atan(c.y+.65*c.z,c.x-.62*c.z)*12.);
        albedo*=1.-pit*.64+centre*.45+lip*(.015+.065*fleck);
        albedo+=vec3(.13,.088,.042)*centre*fleck;
        albedo=mix(albedo,vec3(.97,.82,.61),lip*(.02+.085*fleck));
        relief+=limits.y*(.033*lip*(.58+fleck)-.061*pit+.028*centre);
    }
#endif
#ifdef CORAL_V2
    relief*=finishParams.y;
#endif
    // Convert height derivatives to a surface gradient in the actual
    // anisotropically scaled frame of each polyp.
    vec3 dx=dFdx(p),dy=dFdy(p),a=cross(dy,n),b=cross(n,dx);
    float det=dot(dx,a);
    vec3 grad=(dFdx(relief)*a+dFdy(relief)*b)*sign(det)/max(abs(det),1e-8);
    n=normalize(n-grad*(1.-.52*soft));
#ifdef MARINE
    vec3 light=normalize(scene_sun),halfway=normalize(light+eye);
#else
    vec3 light=normalize(vec3(-.57,.88,.49)),halfway=normalize(light+eye);
#endif
    float wrap=clamp((dot(n,light)+.29)/1.29,0.,1.);
    float up=.55+.45*n.y;
    float glow=pow(max(dot(n,normalize(vec3(.6,.7,-.7))),0.),2.);
    float edge=pow(1.-abs(dot(n,eye)),3.);
    float key=wrap*(.045+.955*visibility);
    // The crown is exposed to open water. Inside the colony the ambient
    // contribution falls as adjacent arms screen the sky.
    #ifdef REEF
    float sky=mix(.44,1.,smoothstep(10.,105.,rest.y+.42*length(rest.xz)));
#else
    float sky=mix(.44,1.,smoothstep(10.,105.,p.y+.42*length(p.xz)));
#endif
    vec3 rgb=pow(max(albedo,vec3(0.)),vec3(1.09));
    vec3 fill=mix(vec3(.058,.075,.091),vec3(.23,.36,.43),up);
    vec3 lit=rgb*(sky*fill+vec3(1.42,1.35,1.21)*key+vec3(.15,.28,.42)*glow*sky+.10*soft);
    lit+=vec3(.8,.96,1.)*(.019+.034*soft)*visibility*pow(max(dot(n,halfway),0.),28.+48.*soft);
    lit+=rgb*(.05+.23*soft)*edge;
    // A broad blue rim and a narrower image of the sun on inflated tissue.
    vec3 wetN=normalize(mix(smoothN,n,.28));
    float gleam=pow(max(0.,dot(wetN,halfway)),96.);
    vec3 reflected=reflect(-eye,wetN);
    float skyLight=smoothstep(.50,.96,reflected.y+.12*field3(reflected*6.));
    lit+=(.01+.085*soft)*skyLight*vec3(.55,.82,1.)*(.3+.7*edge);
    lit+=vec3(.94,1.,.95)*(.035+.34*soft)*visibility*gleam;
    float facing=max(0.,dot(eye,wetN));
    lit+=rgb*soft*.24*pow(1.-facing,2.)*up;
 #ifndef MARINE
    float beam=field3(p*.039+vec3(21.7,0.,37.8));
    vec2 ripples=p.xz+vec2(.53,.42)*p.y;
    float shimmer=field3(vec3(ripples*.043,2.75))+.22*field3(vec3(ripples*.094,8.1));
    float sunbeam=1.-smoothstep(.0,.125,abs(shimmer-.58));
    lit*=.70+.46*smoothstep(.23,.84,beam)+.26*sunbeam*key;
#endif
#ifdef CORAL_V2
    float smoothness=1.-finishParams.x;
    float transmitting=soft*pow(max(0.,-dot(n,light)),1.3);
    lit+=rgb*vec3(.44,.33,.22)*transmitting;
    lit+=smoothness*smoothness*visibility*pow(max(0.,dot(wetN,halfway)),mix(16.,138.,smoothness));
    if(finishParams.z>.5)lit=albedo*(.29+1.10*key+.18*up)+vec3(smoothness*.29*gleam);
#endif
#if defined(REEF) && !defined(MARINE)
    float fog=smoothstep(4000.,15700.,length(camera_position-world));
    lit=mix(lit,vec3(.012,.116,.16),fog*.7);
#endif
    fragment_color=vec4(lit,1.);
}
