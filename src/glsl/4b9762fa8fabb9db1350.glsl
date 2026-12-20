// Coordinates are in the undeformed mesh so features survive both animation
// and switches between the two tessellations.
in vec3 rest,worldPoint,worldNormal;
in vec2 chart;
flat in float region,opacity;
const vec3 ink=vec3(.014,.009,.008),bone=vec3(.94,.885,.72);
float hash3(vec3 p){
    vec3 q=fract(p*vec3(.1031,.11369,.13787));
    q+=dot(q,q.yxz+19.19);
    return fract((q.x+q.y)*q.z);
}
float mottle3(vec3 p){
    vec3 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    vec3 x=vec3(1,0,0),y=x.zxy,z=x.yzx;
    return mix(mix(mix(hash3(i),hash3(i+x),f.x),mix(hash3(i+y),hash3(i+x+y),f.x),f.y),
        mix(mix(hash3(i+z),hash3(i+x+z),f.x),mix(hash3(i+y+z),hash3(i+1.),f.x),f.y),f.z);
}
float mask(float d,float radius,float blur){
    float w=max(blur,.47*fwidth(d));
    return 1.-smoothstep(radius-w,radius+w,abs(d));
}
// Nearest and second-nearest pigment centres. Their difference gives
// irregular reticulation without a UV seam on the back or belly.
vec2 cells(vec2 q){
    vec2 id=floor(q),f=fract(q);
    float a=4.,b=4.;
    for(int i=-1;i<=1;++i)for(int j=-1;j<=1;++j){
        vec2 ij=vec2(i,j);
        vec2 o=vec2(hash3(vec3(id+ij,3.)),hash3(vec3(id+ij,61.)));
        vec2 v=ij+.135+.73*o-f;
        float d=dot(v,v);
        b=min(b,max(a,d));a=min(a,d);
    }
    return sqrt(vec2(a,b));
}
void finishSkin(vec3 c,vec3 iris,float grain,float gloss,float alpha){
    vec3 n=normalize(worldNormal),v=normalize(camera_position-worldPoint);
    if(dot(n,v)<0.)n=-n;
    vec3 l=normalize(scene_sun),h=normalize(l+v);
    if(region==10.)c=iris*(.78+.32*mottle3(rest*725.));
    if(region==11.){c=vec3(.006,.009,.013);gloss=.68;}
    float edge=pow(clamp(1.-dot(n,v),0.,1.),3.);
    float ndl=max(0.,dot(n,l));
    vec3 light=mix(vec3(.185,.231,.27),vec3(.879,.903,.928),.5+.5*n.y)+.53*ndl;
    // Ripples of light move across the back as the swimmer passes through
    // the tank. Use world coordinates for the light and rest space for skin.
    vec3 water=worldPoint*37.;
    float wave=mottle3(water+2.7*mottle3(water*.71))-.5;
    float focus=mask(wave,.029,.086)*smoothstep(.09,.92,n.y);
    vec3 skin=c*(1.+.28*grain)*light*(.974+.139*focus);
    float wet=pow(max(0.,dot(n,h)),61.)+.16*pow(max(0.,dot(n,h)),12.);
    skin+=vec3(.76,.89,1.)*(gloss*(.7+.54*grain)*wet+.152*edge);
    if(region>=10.)skin+=.73*pow(max(0.,dot(n,normalize(v+vec3(-.32,.42,0.)))),96.);
    fragment_color=vec4(skin,1.)*(alpha*opacity);
}
uniform sampler2D topSkin,bottomSkin,sideSkin;
uniform vec4 planView,sideView;
uniform vec2 calibration;
void main(){
    if(opacity<.01)discard;
    float x=calibration.x-rest.x*calibration.y;
    vec2 plan=planView.xy+planView.zw*vec2(x,rest.z*calibration.y);
    vec2 side=sideView.xy+sideView.zw*vec2(x,rest.y*calibration.y);
    vec3 dorsal=texture(topSkin,plan).rgb,ventral=texture(bottomSkin,plan).rgb;
    vec3 lateral=texture(sideSkin,side).rgb;
    float grain=mottle3(rest*732.)-.5;
    float pigment=mottle3(rest*337.);
    float ratio=abs(rest.y)/(abs(rest.z)+.001);
    vec3 c=mix(lateral,rest.y>0.?dorsal:ventral,smoothstep(.28,.91,ratio));
    float alpha=1.;
    if(region==4.){
        c=mix(dorsal,ventral,.32)+vec3(.062,.141,.168);
        alpha=.83-.44*chart.x;
    }else if(region==2.||region==3.){
        // Follow one tapering arm in the side photograph along each sweep.
        // Projecting the whole bundle onto individual tips smears the edge pixels.
        float t=chart.y,v=cos(6.283*chart.x);
        float stripe=region==3.?mix(480.,474.,t):mix(411.,453.,t);
        vec2 arm=vec2(455.-388.*t,stripe+v*(14.-11.*t));
        c=texture(sideSkin,vec2(arm.x/1672.,1.-arm.y/941.)).rgb;
        c+=vec3(.098,.151,.205)*smoothstep(.28,.91,t);
        if(region==3.)c+=.23*mask(fract(35.*t)-.5,.12,.063)*smoothstep(.51,.66,t);
    }else if(region==5.){
        c=vec3(.248,.259,.257)*(.74+.54*pigment)*(1.-.65*smoothstep(.87,1.,chart.y));
    }else if(region==6.){
        c=lateral;
    }else{
        c+=vec3(.041,.126,.179)*mask(abs(rest.z)-.098,.015,.028);
        c=mix(c,vec3(.72,.879,1.),smoothstep(.735,.914,pigment)*.58);
    }
    finishSkin(c,bone,grain,.37,alpha);
}
