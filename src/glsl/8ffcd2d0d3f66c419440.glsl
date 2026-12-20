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
        float shade=.50*(1.-smoothstep(.09,.53,length(rest.xz*vec2(1.1,2.4))))*opacity;
        if(shade<.014)discard;
        fragment_color=vec4(.014,.01,.004,1.)*shade;return;
    }
    float x=rest.x,y=rest.y,z=abs(rest.z),u=chart.x,t=chart.y;
    float grain=mottle3(rest*524.)-.5,fleck=mottle3(rest*179.)-.5;
    float cloud=mottle3(rest*28.+fleck*.36)-.5;
    float pigment=cloud+.49*fleck+.217*grain;
    vec3 c=bone;
    float alpha=1.;
    bool leg=region>=9.&&region<10.;
#ifdef RED_CHERRY_SHRIMP
    c=mix(vec3(.248,.003,.001),vec3(1.35,.036,.004),smoothstep(-.54,.34,pigment));
    c+=vec3(.2,.021,.009)*mask(z,.018,.014)*smoothstep(.027,.086,y);
    if(leg||region==7.)c=mix(c,bone,.41+.54*fleck);
    alpha=clamp(.913+.39*pigment,.56,1.);
#elif defined(AMANO)
    c=mix(vec3(.137,.126,.057),vec3(.676,.713,.53),.49+pigment);
    float line=y-.031+.63*pow(abs(x+.056),2.);
    vec2 d=vec2(fract(x*22.+.129*cloud)-.5,fract(line*37.+.119*fleck)-.5);
    float spots=mask(length(d*vec2(1.,1.32)),.192,.065)*mask(line,.051,.009);
    c=mix(c,vec3(.217,.071,.017),spots);
    c*=1.-.36*mask(line-.039,.006,.005);
    c+=vec3(.393,.248,.046)*smoothstep(.196,.54,pigment);
    alpha=.43+.39*spots+.243*pigment;
    if(z<.018&&y>.048){c=bone;alpha=.79;}
#elif defined(BAMBOO_SHRIMP)
    c=mix(vec3(.157,.043,.018),vec3(.712,.268,.087),.5+pigment);
    c*=.85+.23*sin(y*291.+cloud*4.+x*41.);
    c=mix(c,bone,.71*mask(z,.013,.005)*smoothstep(.013,.094,y));
    if(region==4.){c=bone;alpha=.79-.33*t;}
#elif defined(FIRE_SHRIMP)
    c=vec3(.728,.003,.006)*(.94+.42*pigment);
    if(leg)c=mix(c,bone,smoothstep(.414,.46,t));
    if(region==0.||region==1.){
        float dot1=length(vec2(x-.209,y-.043));
        float dot2=length(vec3(x-.135,y-.086,z-.019));
        float dot3=length(vec2(x-.074,y-.019));
        c=mix(c,bone,mask(min(dot1,min(dot2,dot3)),.016,.004));
    }
#elif defined(CORAL_SHRIMP)
    float band=region==3.?x*9.+z*2.:x*5.81+y*2.91;
    c=mix(bone,vec3(1.07,.025,.012),smoothstep(-.17,.17,sin(6.283*band)+.47*fleck));
    if(leg||region==7.||x>.467)c=bone;
    if(region<3.)alpha=.69+.23*pigment;
    if(region==3.)c*=.82+.61*fleck;
#elif defined(ANEMONE_SHRIMP)
    c=vec3(.301,.078,.009)*(.91+.66*pigment);
    float d=min(length(vec2(x-.173,y-.036)*vec2(.88,1.)),length(vec2(x+.027,y-.007)));
    d=min(d,min(length(vec2(x+.205,y-.146)),length(vec2(x+.307,y-.306))));
    d+=.019*cloud+.004*fleck;
    d=min(d,length(vec2(x-.078,y-.096))*1.14);
    c=mix(c,vec3(.071,.059,.152),mask(d,.069,.004));
    c=mix(c,bone*(.94+.21*fleck),mask(d,.059,.004));
    if(leg||region==5.)c=mix(c,bone,mask(t-.652,.141,.034));
#endif
    if(region==1.)c*=.72+.28*smoothstep(.0,.11,t)+.16*mask(t-.947,.018,.012);
    if(region==2.)alpha*=.65+.21*pow(.5+.5*sin(u*69.),2.);
    if(region==5.){
        c=bone;alpha=.89;
#ifdef FIRE_SHRIMP
        c=mix(vec3(.63,.004,.005),bone,smoothstep(.31,.36,t));
#endif
    }
    if(leg||region==7.)alpha*=.79;
    if(region>=10.)alpha=1.;
    finishSkin(c,vec3(.036,.021,.013),grain+.42*fleck,.21,alpha);
}
