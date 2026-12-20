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
        float shade=.56*(1.-smoothstep(.063,.448,length(rest.xz)))*opacity;
        if(shade<.012)discard;
        fragment_color=vec4(.014,.01,.004,1.)*shade;return;
    }
    float x=rest.x,y=rest.y,z=abs(rest.z),u=chart.x,t=chart.y;
    float grain=mottle3(rest*718.)-.5,fleck=mottle3(rest*158.)-.5;
    float cloud=mottle3(rest*26.+fleck*.5)-.5;
    float pigment=cloud+.49*fleck+.24*grain;
    vec3 c=bone;
    float gloss=.138;
#ifdef RED_SEA_STAR
    vec2 q=cells(rest.xz*78.+.44*fleck);
    c=mix(vec3(.134,.008,.003),vec3(.831,.052,.014),.55+.79*cloud+.42*fleck);
    c*=1.-.85*mask(q.x,.129,.047);
    c+=vec3(.154,.041,.013)*mask(q.y-q.x,.053,.066);
    gloss=.049;
#elif defined(EMERALD_CRAB)
    vec2 q=cells(rest.xz*63.+.29*fleck);
    c=mix(vec3(.017,.062,.009),vec3(.053,.217,.031),smoothstep(-.45,.59,pigment));
    if(region==0.)c*=1.-.31*mask(q.y-q.x,.042,.073);
    if(region>=3.&&region<4.)c=mix(c,vec3(.55,.441,.184),.33+.27*cloud+.32*grain);
    if(region==2.)c=mix(c,ink,.7*smoothstep(.28,.343,x));
    c*=.96+.32*fleck;
#elif defined(HERMIT_CRAB)
    c=vec3(.096,.041,.023);
    if(region>=3.&&region<4.){
        c=mix(vec3(.013,.147,.622),ink,mask(fract(t*4.)-.49,.109,.049));
        c*=1.-.85*mask(cells(rest.xy*61.).x,.139,.043);
        c=mix(c,vec3(.966,.284,.034),mask(t-.822,.076,.022));
    }
    if(region==2.)c=mix(vec3(.058,.023,.004),bone,smoothstep(.24,.46,pigment));
    if(region==1.){
        c=mix(vec3(.042,.021,.019),vec3(.367,.294,.251),smoothstep(-.39,.51,pigment));
        c*=.84+.196*sin(113.*u)+.13*cos(241.*t)+.22*sin(41.*t+1.5*cloud);
    }
#else
    c=mix(vec3(.031,.019,.012),vec3(.281,.203,.108),.52+pigment);
#ifdef MYSTERY_SNAIL
    c=mix(vec3(.641,.231,.024),vec3(1.,.738,.124),.4+.67*pigment);
#endif
    if(region==1.){
        float rib=cos(6.283*(347.*t+.22*sin(8.*u)));
#ifdef MYSTERY_SNAIL
        c=mix(vec3(.479,.211,.018),vec3(1.041,.699,.096),.73+.45*cloud+.096*cos(16.*u));
        c+=.113*bone*mask(t,.006,.002);
#else
        float mark=sin(77.*u+3.*cloud+12.*t)*.42+.42*fleck+.56*sin(148.*t+5.*u+cloud);
        c=mix(vec3(.773,.659,.488),vec3(.236,.046,.011),smoothstep(.648,.89,mark));
#endif
        c*=.92+.092*rib+.17*fleck-.21*t;
        gloss=.217;
    }
#endif
    finishSkin(c,vec3(.086,.037,.012),grain+.62*fleck,gloss,1.);
}
