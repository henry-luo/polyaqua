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
        float shade=.67*(1.-smoothstep(.08,.54,length(rest.xz*vec2(.93,1.89))))*opacity;
        if(shade<.012)discard;
        fragment_color=vec4(.014,.01,.004,1.)*shade;
        return;
    }
    float x=rest.x,y=rest.y,z=abs(rest.z),u=chart.x,t=chart.y;
    float grain=mottle3(rest*625.)-.5,fleck=mottle3(rest*166.)-.5;
    float cloud=mottle3(rest*29.+fleck*.27)-.5;
    vec3 c=bone,iris=vec3(.11,.083,.055);
    float gloss=.135,alpha=1.;
#ifdef AXOLOTL
    c=mix(vec3(.98,.716,.558),vec3(.918,.444,.432),.35+.26*cloud-.31*sin(17.*x));
    c+=.169*smoothstep(-.04,.042,y)+.056*fleck;
    if(region==0.){
        c-=vec3(.324,.173,.04)*mask(x-.084,.115,.094)*mask(y+.027,.033,.031);
        c+=vec3(.135,.008,-.075)*mask(y-.004,.015,.016)*mask(x+.207,.172,.129);
        c=mix(c,vec3(.926,.725,.468),.64*smoothstep(.338,.489,x));
        c*=1.-.68*mask(length(vec2(x-.478,z-.048)),.004,.002)*step(-.019,y);
        c*=1.-.22*mask(length(vec2(x-.423,y+.001)),.019,.012);
        c*=1.-.089*mask(fract(42.*x+1.7*y)-.5,.096,.13)*mask(x-.06,.15,.047);
        c*=1.-.63*mask(y+.039-1.9*(x-.46)*(x-.46),.002,.0013)*smoothstep(.395,.45,x);
    }
    if(region==1.){c=vec3(.865,.844,.812);alpha=.195+.113*abs(2.*u-1.);}
    if(region==2.||region==3.)c=mix(vec3(.673,.113,.085),vec3(1.,.493,.358),.53+cloud+.32*grain);
    if(region==3.)alpha=.68;
    if(region==4.||region==5.)c=vec3(.985,.74,.597)*(.92+.17*fleck+.15*cloud);
    iris=vec3(.251,.243,.232);
#elif defined(DWARF_FROG)
    float blotch=mottle3(vec3(x*37.,y*42.,z*41.)+cloud*.86);
    c=mix(vec3(.58,.43,.285),vec3(.083,.045,.023),smoothstep(.56,.83,blotch+.32*fleck));
    c*=.84+.33*cloud+.47*fleck;
    c+=.21*smoothstep(.71,.9,mottle3(rest*185.));
    if(region==0.)c=mix(vec3(.735,.62,.44),c,smoothstep(-.089,-.033,y));
    if(region==0.)c*=1.-.72*mask(y-.016+.071*(x-.41),.002,.001)*smoothstep(.298,.409,x);
    iris=vec3(.82,.763,.415);
#elif defined(RED_CRAYFISH) || defined(AMERICAN_LOBSTER) || defined(SPINY_LOBSTER) || defined(CLEANER_SHRIMP)
    float pattern=mottle3(rest*81.+.53*cloud)+.28*fleck;
    float beads=smoothstep(.695,.847,pattern);
    float legs=step(9.,region);
#ifdef CLEANER_SHRIMP
    c=mix(vec3(1.,.54,.062),vec3(.925,.05,.015),smoothstep(.014,.041,y+.09*x-.021*sin(12.*x)));
    c=mix(c,bone,mask(z,.024,.004)*smoothstep(.023,.052,y+.074*x));
    if(region==5.||region==7.)c=bone;
    if(region==2.)c=mix(vec3(.73,.089,.024),bone,mask(z-.081,.021,.01));
    if(legs>0.)c=mix(vec3(.969,.618,.118),bone,t*t);
    c*=.88+.24*cloud+.16*fleck;
    alpha=region==1.?.81:.94;
#else
#ifdef RED_CRAYFISH
    c=mix(vec3(.092,.019,.026),vec3(.437,.059,.032),.31+.71*cloud+.24*fleck);
    if(region==4.)c=vec3(.132,.024,.032)+vec3(.83,.031,.018)*smoothstep(.58,.707,pattern);
    if(legs>0.)c+=vec3(.163,.084,.041);
#elif defined(AMERICAN_LOBSTER)
    c=mix(vec3(.062,.079,.061),vec3(.427,.195,.054),smoothstep(.36,.97,pattern+.47*cloud));
    c=mix(c,vec3(.851,.183,.035),max(smoothstep(.39,.499,x),.37*legs));
    if(region==6.)c=bone;
#else
    c=mix(vec3(.166,.038,.024),vec3(.633,.147,.043),.45+.58*cloud+.49*fleck);
    if(legs>0.)c+=vec3(.357,.159,.043)*mask(fract(3.*u)-.5,.14,.09);
    if(region==5.)c*=.81+.18*cos(t*360.);
#endif
    c+=vec3(.201,.165,.096)*beads;
    c*=.93+.42*fleck+.24*grain;
#endif
    #ifdef CLEANER_SHRIMP
    if(region==1.)c*=.81+.19*mask(t-.49,.25,.21);
#else
    if(region==1.)c*=.48+.52*mask(t-.49,.25,.21);
#endif
    if(region==2.)c*=.88+.12*cos(73.*u);
    if(region==5.)alpha=.83;
    iris=vec3(.026,.017,.014);gloss=.29;
#elif defined(NAUTILUS)
    c=bone*(.82+.18*cloud+.14*fleck);
    if(region==1.){
        float whorl=32.*t+1.37*cos(6.283*u)+.453*cloud+.175*fleck;
        float streak=mask(fract(whorl)-.5,.22+.11*cos(whorl*2.1),.043);
        c=mix(bone,vec3(.588,.148,.038),streak*smoothstep(.003,.166,y+.184*cloud+.034*fleck));
        c*=.965+.035*sin(1570.*t)+.081*fleck;
        c*=.44+.56*smoothstep(.015,.103,length(rest.xy-vec2(-.129,.068)));
    }
    if(region==2.)c=mix(vec3(.341,.122,.039),bone,smoothstep(.529,.675,mottle3(rest*132.)));
    if(region==0.)c*=1.-.61*mask(x-.176,.001,.005)*mask(y+.027,.021,.012)*smoothstep(.131,.154,z);
    if(region==3.)c*=.65+.37*t;
    iris=vec3(.667,.624,.51);
#elif defined(GIANT_CUCUMBER) || defined(PINEAPPLE_CUCUMBER)
#ifdef PINEAPPLE_CUCUMBER
    c=mix(vec3(.235,.101,.042),vec3(.829,.536,.222),smoothstep(.39,.947,.5+fleck+.61*cloud));
    if(region==1.)c=mix(vec3(.692,.429,.232),vec3(.385,.139,.049),t);
#else
    c=mix(vec3(.39,.061,.034),vec3(.651,.165,.081),.45+.85*cloud+.47*fleck);
    if(region==1.)c=mix(c,vec3(1.,.739,.306),.13+.69*t-.91*y);
#endif
    if(region==2.)c=bone;
    c*=.786+.44*fleck+.28*cloud+.32*smoothstep(-.085,.037,y);
    c+=.24*smoothstep(.279,.453,grain);
#elif defined(DUGONG) || defined(MANATEE)
    vec3 back=vec3(.33,.363,.333);
#ifdef DUGONG
    back=vec3(.453,.372,.289);
#endif
    c=mix(vec3(.679,.62,.518),back,smoothstep(-.104,.01,y+.021*cloud));
    float crease=sin(441.*(x+.57*y+.009*cloud+.003*fleck));
    c*=.94+.21*cloud+.19*fleck-.071*crease*mask(x-.305,.046,.053);
    if(region==4.)c*=.79+.14*cloud+.08*cos(62.*t+5.*sin(6.28*u));
    if(region==2.)c*=.83;
    if(region==5.)c*=.69+.19*cloud+.32*fleck;
    c*=1.-.42*mask(length(vec2(x-.389,y-.034)),.009,.016)*smoothstep(.041,.065,z);
    if(region==1.)c=ink;
    if(region==3.)c*=.61;
#ifdef MANATEE
    float fold=x+.46*y+.007*cloud+.002*fleck;
    c*=1.-.27*mask(fold-.308,.002,.005)-.22*mask(fold-.328,.002,.005);
    c*=1.-.38*mask(y+.019+1.3*(x-.43),.003,.004)*smoothstep(.392,.422,x);
    c*=1.-.46*smoothstep(.483,.508,x);
#endif
    c*=1.-.72*mask(y+.063+.27*(x-.42),.003,.004)*smoothstep(.343,.434,x);
    gloss=.071;
#else
    float hair=mottle3(rest*vec3(114.,1270.,983.)+cloud*1.62)-.5;
#ifdef SEA_LION
    c=mix(vec3(.293,.218,.136),vec3(.097,.069,.044),smoothstep(-.092,.053,y));
    if(region==2.||region==4.)c*=.42+.46*(1.-t);
    gloss=.274;
#elif defined(SEA_OTTER)
    float guard=mottle3(vec3(98.*x,794.*(y+.025*sin(14.*x)),758.*z)+.91*fleck);
    float buff=smoothstep(.304,.488,x+.079*cloud+.041*fleck+.046*hair);
    c=mix(vec3(.078,.042,.022),vec3(.485,.339,.184),buff);
    c+=vec3(.182,.128,.086)*smoothstep(.55,.953,guard+.29*cloud+.16*fleck);
    c*=1.-.68*mask(length(vec2(.89*(x-.437),y-.079)),.019,.022)*smoothstep(.029,.053,z);
    if(region==3.)c+=vec3(.16,.14,.117);
    hair*=1.93;
    gloss=.217;
#else
    float spot=mottle3(rest*71.+1.14*cloud);
    c=mix(vec3(.701,.659,.53),vec3(.32,.331,.304),smoothstep(-.059,.058,y+.027*cloud));
    c=mix(c,vec3(.095,.088,.071),smoothstep(.643,.838,spot+.21*fleck)*(1.-smoothstep(.26,.405,x)));
    c+=.068*mask(spot-.33,.042,.063);
#endif
    c*=.92+.42*hair+.22*cloud+.23*fleck;
    if(region==1.)c=vec3(.025,.019,.016);
    if(region==3.)c*=.96-.56*smoothstep(.69,.813,mottle3(rest*204.));
    if(region==6.)c*=.52;
    if(region==7.){c=bone;alpha=.41;}
    if(region==2.||region==4.)c*=1.-.24*mask(fract(u*10.)-.5,.06,.07)*t;
    c*=1.-.81*mask(y-.017-.11*(x-.43),.002,.002)*smoothstep(.408,.459,x);
#endif
    finishSkin(c,iris,grain,gloss,alpha);
}
