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
    float grain=mottle3(rest*335.)-.5;
    float fleck=mottle3(rest*157.)-.5;
    float m=mottle3(rest*56.)-.5;
    float cloud=mottle3(rest*16.)-.5;
    float plate=region==3.?chart.y*27.:region==1.?chart.y*17.:rest.y*21.+rest.x*9.;
    float edge=mask(fract(plate+.036*m)-.5,.094,.065);
    float bump=mask(fract(plate-.5)-.5,.13,.11);
    float ray=mask(fract(6.*chart.x+.042*fleck)-.5,.081,.075);
    vec3 ochre=vec3(.774,.311,.017),cream=vec3(1.,.806,.478),umber=vec3(.169,.069,.018);
    vec3 iris=vec3(.936,.553,.145),c=ochre;
    float alpha=1.;
    float spots=cells(rest.xy*46.+.23*m).x;
    float dotMask=mask(spots,.104+.065*cloud,.029);
#ifdef BARGIBANT
    c=mix(vec3(.964,.807,.781),vec3(.823,.162,.106),smoothstep(.01,.297,m+.87*fleck));
    if(region==7.)c=vec3(.889,.047,.027)*(.94+.4*m);
    iris=vec3(.67,.022,.017);
#elif defined(DENISE)
    c=mix(vec3(.873,.149,.047),cream,clamp(.37+.46*m+.25*cloud+.35*fleck,0.,1.));
    if(region==7.)c=vec3(.986,.496,.172);
    iris=vec3(.8,.269,.062);
#elif defined(THORNY)
    c=mix(umber,ochre,smoothstep(-.39,.32,cloud+.74*m+.17*fleck));
    c=mix(c,cream,max(dotMask,.41*bump));
    if(region==0.||region==5.)c=mix(c,bone,chart.y);
#elif defined(POTBELLY)
    float size=mask(cells(rest.xy*19.+.094*fleck).x,.173,.043);
    float back=1.-smoothstep(-.064,.054,rest.x-.4*max(rest.y,0.));
    c=mix(vec3(.969,.686,.182),cream,clamp(back+.73*m,0.,1.));
    c=mix(c,umber,size*max(back,smoothstep(.17,.29,rest.y)));
    c=mix(c,umber,.6*dotMask);
#elif defined(TIGERTAIL)
    float stripe=region==3.?smoothstep(-.28,.27,cos(2.66*plate+.021*plate*plate+.41*m)):0.;
    c=mix(vec3(.089,.057,.043),vec3(.989,.638,.042),max(stripe,.15*dotMask+.106*bump));
    c=mix(c,cream,.6*dotMask);
#elif defined(LINED_HORSE)
    float lines=mask(fract(plate+.05*fleck+.194*cloud)-.5,.058,.029);
    c=mix(vec3(.087,.051,.029),vec3(.43,.263,.119),.38+.74*m+.43*cloud);
    c=mix(c,bone,max(.62*lines,.77*dotMask));
    if(region==0.)c=mix(c,bone,smoothstep(.4,.87,chart.y));
#elif defined(SHORTSNOUT)
    c=mix(umber,cream,smoothstep(-.09,.37,m+.47*fleck+.23*grain+.91*cloud));
    c=mix(c,bone,.7*dotMask);
#elif defined(SPINY_HORSE)
    c=mix(vec3(.126,.068,.026),vec3(.639,.391,.056),.44+m+.41*cloud);
    c=mix(c,bone,mask(spots,.166,.043));
    if(region==8.)c*=.54+.56*chart.y;
#elif defined(KUDA)
    c=mix(ochre,vec3(1.,.855,.021),.65+.63*cloud+.27*m);
    c=mix(c,umber,smoothstep(.244,.39,fleck+.48*cloud+.21*m));
#elif defined(WHITES_HORSE)
    c=mix(umber,vec3(.819,.529,.204),smoothstep(-.29,.21,cloud+.44*m));
    c=mix(c,cream,max(.73*dotMask,.51*ray+.29*bump));
#endif
    if(region==1.||region==3.)c*=1.+.165*bump-.19*edge+.078*ray;
    if(region==4.){
        float rays=mask(fract(24.*chart.x)-.5,.121,.082);
        c=mix(c,cream,.62);
        alpha=.184+.427*rays+.21*smoothstep(.85,1.,chart.y);
    }
    if(region==9.)c=mix(ink,c,smoothstep(.558,.777,chart.y));
    if(region==2.){
        float eyeDist=length(rest.xy-vec2(.064,.303));
        c*=1.-.24*mask(eyeDist-.024,.004,.003);
        c*=1.+.12*cos(eyeDist*531.+2.*fleck);
    }
    c*=1.+.34*m+.34*fleck+.19*cloud;
    finishSkin(c,iris,grain,.138,alpha);
}
