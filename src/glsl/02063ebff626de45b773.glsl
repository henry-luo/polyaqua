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
void main(){
    float u=chart.x,t=chart.y;
    float grit=mottle3(rest*173.)-.5;
    float salt=mottle3(rest*48.+.42*grit)-.5;
    float cloud=mottle3(rest*7.+.54*salt)-.5;
    float gloss=.092;
    vec3 c=bone;
#if defined(MAXIMA_CLAM) || defined(FLUTED_CLAM)
    if(region==0.){
        float terrace=fract(t*13.+salt*.105+.08*sin(35.*u));
        c=mix(vec3(.258,.167,.119),bone,.52+.71*cloud+.78*salt+.34*grit);
        c*=.68+.36*terrace+.17*mask(terrace-.76,.094,.05);
        c*=.85+.27*salt+.14*grit;
        c=mix(c,bone,smoothstep(.885,.979,t));
    }else{
        vec2 grid=vec2(65.*u,9.*t)+vec2(salt*.65,1.57*cloud+.51*sin(84.*u));
        vec2 spots=cells(grid);
#ifdef MAXIMA_CLAM
        c=mix(vec3(.012,.011,.078),vec3(.046,.154,.571),.58+.48*cloud+.59*salt);
        c+=vec3(.046,.229,.432)*mask(spots.x,.229,.075);
        c+=vec3(.453,.282,.104)*mask(spots.x,.16,.043)*smoothstep(.03,.29,salt+.52*cloud);
        c+=vec3(.059,.168,.279)*mask(fract(grid.y*1.33)-.5,.064,.072)*smoothstep(.17,.6,spots.x);
#else
        float stripes=mask(fract(grid.y*1.64+.37*sin(94.*u))-.5,.22,.106);
        c=mix(vec3(.044,.076,.071),vec3(.924,.603,.151),stripes*(.63+.51*cloud));
        c+=vec3(.24,.33,.316)*mask(spots.x,.17,.078);
#endif
        c*=.79+.41*sin(3.14159*t);
        c=mix(c,bone,mask(t,.084,.016));
        float siphon=max(mask(u-.33,.098,.021),mask(u-.688,.043,.016));
        c+=vec3(.31,.215,.082)*siphon*mask(t-.87,.051,.027)*smoothstep(-.21,.22,salt);
        c=mix(c,ink,smoothstep(.74,1.,t)*(.69+.31*siphon));
        gloss=.36;
    }
#else
    float ridge=fract(t*43.+.32*salt+.74*cloud);
#ifdef GREAT_SCALLOP
    c=mix(bone,vec3(.584,.164,.034),.85+.45*cloud+.32*salt);
    if(region==2.)c=mix(c,bone,.65);
    if(region==1.)c=mix(vec3(.262,.129,.072),bone,t*.43+.58*salt);
    if(region==3.)c=mix(vec3(.89,.46,.172),bone,t);
    if(region==4.){c=vec3(.027,.312,.371);gloss=.84;}
#elif defined(EASTERN_OYSTER)
    c=mix(vec3(.144,.109,.047),bone,.36+.64*cloud+.64*salt+.44*grit);
    c*=.79+.19*cos(83.*t+1.2*sin(27.*u)+salt+.52*grit);
    if(region==1.)c=vec3(.223,.183,.066);
#else
    c=mix(vec3(.012,.018,.029),vec3(.079,.146,.194),.49+.81*cloud);
    c+=vec3(.219,.187,.107)*smoothstep(.253,.45,cloud+.33*salt);
    c=mix(c,vec3(.733,.455,.176),smoothstep(.989,1.,t));
    if(region==1.)c=vec3(.871,.433,.066);
    gloss=.34;
#endif
    if(region==0.||region==2.)c*=.927+.17*ridge+.13*salt;
#endif
    finishSkin(max(c,vec3(.006)),bone,grit,gloss,1.);
}
