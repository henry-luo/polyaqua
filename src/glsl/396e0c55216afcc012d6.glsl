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
    if(opacity<.01)discard;
    if(region==8.){
        float shade=.73*(1.-smoothstep(.025,.49,length(rest.xz)))*opacity;
        if(shade<.012)discard;
        fragment_color=vec4(.014,.009,.005,1.)*shade;
        return;
    }
    float t=chart.y,u=chart.x,h=fract(region),angle=atan(rest.z,rest.x);
    float grain=mottle3(rest*483.)-.5;
    float salt=mottle3(rest*97.)-.5;
    float field=cos(angle*5.);
    float gloss=.17;
    vec3 c=vec3(.045,.019,.017);
    bool spine=region>=1.&&region<2.;
#ifdef LONG_SPINED_URCHIN
    c=vec3(.012,.009,.024)+.023*h;
    if(region==3.)c=mix(vec3(.039,.018,.096),vec3(1.,.205,.024),mask(length(rest.xz)-.013,.005,.002));
    if(region==0.)c+=vec3(.31,.692,.97)*mask(field-.997,.003,.006)*mask(rest.y-.055,.019,.005);
#elif defined(FIRE_URCHIN)
    c=mix(vec3(.226,.049,.021),vec3(.803,.076,.022),smoothstep(.198,.779,field));
    if(spine)c=mix(vec3(.916,.512,.263),vec3(.104,.014,.057),smoothstep(.01,.49,t+.27*h));
    if(region>=2.&&region<3.)c=mix(bone,vec3(.287,.109,.043),h);
    if(region==4.)c=vec3(.031,.285,1.39);
    if(region==3.)c=vec3(.142,.027,.054);
#elif defined(BANDED_URCHIN)
    c=vec3(.054,.032,.061);
    if(spine){
        c=mix(vec3(.121,.053,.109),vec3(.715,.669,.738),smoothstep(-.66,.68,sin(18.1*t-2.6+.37*h)));
        c*=.91+.09*cos(69.*u);
    }
    if(region==3.)c=mix(vec3(.256,.123,.128),bone,mask(cells(chart*vec2(17.,9.)).x,.156,.058));
#elif defined(COLLECTOR_URCHIN)
    c=mix(vec3(.041,.016,.019),vec3(.309,.056,.016),.41+salt);
    if(spine)c=mix(c,bone,smoothstep(.28,.57,h+.21*t));
#elif defined(TUXEDO_URCHIN)
    c=mix(vec3(.235,.116,.049),vec3(.021,.137,.258),smoothstep(.24,.59,cos(10.*angle)));
    if(spine)c=mix(vec3(.135,.059,.036),vec3(.787,.578,.375),.35*h+.49*t+.44*salt);
#elif defined(SLATE_PENCIL_URCHIN)
    c=vec3(.132,.019,.009);
    if(spine){
        c=mix(vec3(.343,.063,.026),vec3(.988,.311,.131),.47*h+.31*t+.06*salt);
        c=mix(c,bone,mask(t-.052,.038,.022));
    }
#elif defined(CARIBBEAN_PENCIL_URCHIN)
    c=vec3(.517,.326,.196);
    if(spine){
        c=mix(vec3(.378,.222,.078),vec3(.722,.564,.302),.52+salt+.19*grain);
        c=mix(c,vec3(.804,.119,.113),smoothstep(.65,.87,t+.38*salt+.23*grain)*smoothstep(.26,.67,h));
        c=mix(c,bone,mask(t-.103,.031,.019));
        c*=.95+.16*cos(63.*u)+.72*grain;
    }
#elif defined(GREEN_URCHIN)
    c=vec3(.125,.081,.031);
    if(spine){
        c=mix(c,vec3(.786,.761,.263),.58*h+.29*t+.29*salt);
        c+=vec3(.36,.31,.23)*smoothstep(.679,1.,t)*h;
    }
#elif defined(RED_URCHIN)
    c=vec3(.093,.011,.027);
    if(spine){
        c=mix(c,vec3(.472,.023,.042),.35*h+.61*t);
        c+=vec3(.32,.139,.117)*mask(t-.079,.016,.024);
        c+=vec3(.141,.061,.057)*h*smoothstep(.64,.96,t);
    }
#elif defined(FLOWER_URCHIN)
    c=vec3(.597,.261,.149);
    if(spine){
        c=mix(vec3(.486,.037,.192),vec3(.933,.744,.561),smoothstep(.56,.745,t));
        if(t<.49)c=vec3(.658,.473,.297);
        c=mix(c,vec3(1.,.963,.944),smoothstep(.889,.979,t));
    }
#endif
    c*=.83+.22*salt+.19*grain;
    if(spine)c*=.58+.53*smoothstep(.01,.6,t);
    finishSkin(c,bone,grain,gloss,1.);
}
