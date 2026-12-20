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
    float x=rest.x,y=rest.y,z=abs(rest.z),u=chart.x,t=chart.y;
    float grain=mottle3(rest*529.)-.5,fleck=mottle3(rest*119.)-.5;
    float cloud=mottle3(rest*27.+fleck*.43)-.5;
    vec3 c=bone,iris=vec3(.346,.26,.092);
    float gloss=.133,alpha=1.;
#ifdef LONGHORN_COWFISH
    vec2 v=cells(vec2(x+z*.41,y+.29*z)*17.+.126*fleck);
    c=mix(vec3(.362,.259,.009),vec3(.938,.81,.008),smoothstep(-.43,.28,cloud+.32*fleck));
    c*=1.-.257*mask(v.y-v.x,.014,.049);
    c=mix(c,vec3(.216,.907,1.49),mask(v.x,.092,.043));
    if(region==5.)c=mix(c,bone,t);
    if(region==6.)c=bone*(1.-.86*mask(y+.09,.003,.002));
    if(region>=1.&&region<=4.){
        c=mix(c,bone,.65);
        alpha=.46-.32*t+.16*pow(.5+.5*cos(u*87.),4.);
    }
    iris=vec3(.874,.624,.055);
#elif defined(OCEAN_SUNFISH)
    float wrinkle=sin(228.*y+4.*cloud+2.*sin(27.*x)+.83*fleck);
    c=mix(vec3(.56,.637,.587),vec3(.077,.108,.127),smoothstep(-.29,.27,y+.13*cloud));
    c*=.946+.41*cloud+.31*fleck+.057*wrinkle;
    c+=.173*bone*smoothstep(.19,.42,cloud+.34*grain);
    float fold=x+.206+.56*y*y+.014*cloud;
    c*=1.-.28*mask(fold,.011,.019)-.29*mask(length(vec2(x-.401,y-.017)),.036,.017);
    c*=mix(1.,.718+.134*sin(71.*y+cloud),1.-smoothstep(-.071,.029,fold));
    if(region==2.||region==3.)c*=.64+.17*sin(139.*u+.74*cloud);
    if(region==4.)c=ink;
    if(region==5.)c*=1.-.94*mask(y+.042,.004,.003);
    gloss=.094;
#elif defined(EAGLE_RAY)
    vec2 q=cells(rest.xz*28.+.067*fleck);
    float whiteSpot=mask(q.x,.144+.029*cloud,.022)*(1.-smoothstep(.276,.315,x));
    float back=smoothstep(-.011,.006,y-.046*z*z);
    if(region==5.)back=smoothstep(-.028,-.019,y);
    if(region==0.)back=smoothstep(-.023,-.012,y);
    c=mix(bone,vec3(.058,.071,.081)*(.94+.27*cloud),back);
    c=mix(c,bone,whiteSpot*back);
    if(region==3.||region==4.)c=vec3(.015,.019,.024);
    c*=1.-.92*mask(y+.029,.002,.002)*mask(x-.317,.018,.006);
    gloss=.089;
#elif defined(WEEDY_SEADRAGON)
    vec2 q=cells(rest.xy*95.+.14*fleck);
    float bars=mask(fract(x*26.+y*12.+.054*fleck)-.5,.16,.039);
    c=mix(vec3(.287,.053,.024),vec3(.838,.326,.009),smoothstep(-.25,.52,cloud+fleck*.27+.7*z));
    c=mix(c,vec3(.039,.157,.436),bars*smoothstep(.008,.12,x)*(1.-smoothstep(.244,.291,x)));
    c=mix(c,vec3(1.16,.729,.029),mask(q.x,.16,.037));
    c=mix(c,vec3(.059,.018,.024),smoothstep(.173,.431,-x));
    if(region==1.)c=mix(vec3(.161,.052,.032),bone,mask(t-.91,.026,.009));
    if(region==2.||region==3.){c=bone;alpha=.18+.078*sin(127.*u);}
    if(region==4.)c=mix(vec3(.191,.038,.026),vec3(.749,.452,.223),.24+.56*t+.42*cloud);
    iris=vec3(.941,.491,.037);
#elif defined(SEA_NETTLE)
    if(region==1.){
        float channel=mask(sin(u*75.398+cloud*.164),.105,.054);
        c=mix(vec3(1.21,.528,.016),vec3(1.32,.819,.162),.45+.43*cloud+.26*channel);
        alpha=.49+.136*channel+.193*pow(t,5.)+.059*fleck;
        gloss=.27;
    }else if(region==2.){
        c=mix(vec3(1.,.904,.815),vec3(.816,.607,.45),cloud+.42);
        alpha=.56+.237*abs(2.*u-1.)+.13*fleck;
    }else if(region==3.){c=vec3(.517,.084,.014);alpha=.76-.26*t;}
    else{c=vec3(1.31,.721,.01);alpha=.78;}
#endif
    finishSkin(c,iris,grain+.52*fleck,gloss,alpha);
}
