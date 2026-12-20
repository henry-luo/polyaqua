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
// Signed distance to the curved mouth line, with fading corners.
float mouth(vec2 p,float x,float y,float slope,float curve,float width){
    vec2 q=p-vec2(x,y);
    return mask(q.y-slope*q.x-curve*q.x*q.x,.00172,.00097)*mask(q.x,width,.009);
}
void main(){
    if(opacity<.01)discard;
    float x=rest.x,y=rest.y,z=abs(rest.z),u=chart.x,t=chart.y;
    float fine=mottle3(rest*563.)-.5,grain=mottle3(rest*218.)-.5;
    float m=mottle3(rest*89.)-.5,cloud=mottle3(rest*28.)-.5;
    float gloss=.31;
    vec3 iris=vec3(.086,.068,.044),c=vec3(.181,.231,.266);
    vec3 white=vec3(.907,.911,.875),black=vec3(.018,.024,.033);
#if defined(GREAT_WHITE) || defined(HAMMERHEAD) || defined(TIGER_SHARK) || defined(BLUE_SHARK) || defined(ZEBRA_SHARK)
    vec3 top=vec3(.174,.211,.222);
    float line=-.012,lip=0.,gill=.302,span=.064,depth=.037;
#ifdef GREAT_WHITE
    line=-.018-.012*sin(22.*x)-.016*cloud-.007*m+.011*smoothstep(.372,.499,x);
    top=mix(vec3(.077,.109,.133),vec3(.322,.362,.384),smoothstep(.011,.089,-y+.046));
    lip=mouth(rest.xy,.421,-.019,.05,2.27,.06);
    if(region==4.)top=mix(top,black,smoothstep(.203,.249,z));
    gill=.31;span=.069;depth=.051;
#elif defined(HAMMERHEAD)
    line=-.018+.011*smoothstep(.31,.49,x)+.004*cloud;
    top=vec3(.217,.193,.166);
    lip=mouth(rest.xy,.413,-.026,-.08,3.6,.029);
    gill=.34;span=.059;depth=.032;
#elif defined(TIGER_SHARK)
    line=-.011+.007*sin(17.*x)+.007*cloud;
    top=mix(vec3(.152,.187,.193),vec3(.346,.347,.313),smoothstep(-.056,.033,-y));
    lip=mouth(rest.xy,.414,-.031,-.09,2.81,.059);
    gill=.325;span=.061;depth=.041;
    float bars=19.*x+2.3*y+.11*m+.27*cloud+1.12*sin(7.*x);
    float marks=mask(fract(bars)-.5,.134+.066*cloud,.086);
    float stripes=smoothstep(.011,.063,y+.051*cloud+.012*m)*mask(x+.018,.268,.052);
    if(region==0.)top*=1.-stripes*(.45*marks+.17*m);
#elif defined(BLUE_SHARK)
    top=mix(vec3(.023,.062,.131),vec3(.114,.296,.419),smoothstep(-.043,.01,-y));
    line=-.007+.004*cloud;
    gill=.285;span=.047;depth=.029;
    lip=mouth(rest.xy,.394,-.019,-.01,2.2,.044);
    gloss=.43;
#elif defined(ZEBRA_SHARK)
    vec2 q=rest.xy;
    if(region==4.||region==3.)q=rest.xz;
    if(region==0.)q.y=.061*atan(y,max(z,.0001));
    float d=cells(q*63.+.21*m).x;
    top=mix(vec3(.539,.452,.308),vec3(.063,.036,.025),mask(d+.037*grain,.201+.067*cloud,.041));
    if(region==0.)top*=1.-.18*mask(fract(3.3*atan(y,z)+.16*cloud)-.5,.21,.17);
    lip=mouth(rest.xy,.458,-.023,.027,1.51,.03);
    gill=.379;span=.039;depth=.021;line=-.031;
#endif
    // The five slits slope back towards the pectoral insertion.
    if(region==0.||region==7.){
        c=mix(white,top,smoothstep(line-.004,line+.003,y+.003*grain));
        float cuts=(x-gill-.2*y+3.17*y*y)*5./span+2.5;
        float opening=mask(y+.004,depth*(.84+.032*cuts),.011);
        float slash=mask(fract(cuts)-.5,.081*opening,.078)*mask(cuts-2.5,2.5,.079);
        c*=1.-.62*slash*opening;
        c=mix(c,ink,lip);
    }else{
        c=top;
        // Use the section angle. Mirroring a foil reverses its winding.
        if(region==4.||region==3.){
            float underside=1.-smoothstep(-.18,.12,sin(6.283185*u));
            c=mix(c,white,.75*underside);
            c*=.83+.136*t+.036*sin(97.*t+6.*u);
        }
        if(region==2.)c*=.85+.19*t;
    }
#elif defined(ORCA)
    c=vec3(.014,.019,.026);
    if(region==0.){
        float cheek=length(vec2((x-.282)/.084,(y-.024+.14*(x-.282))/.024));
        float saddle=length(vec2((x+.143+.41*y)/.086,(y-.072)/.059));
        float chin=smoothstep(.21,.32,x)*smoothstep(.027,.033,-y+.012*smoothstep(.39,.5,x));
        float side=mask(length(vec2((x+.059)/.127,(y+.081-.18*(x+.127))/.029)),1.,.112);
        float flank=mask(length(vec2((x+.149)/.117,(y+.052+.163*(x+.149))/.023)),1.,.122);
        c=mix(c,vec3(.319,.342,.366),.68*mask(saddle,.97,.167));
        c=mix(c,white,max(max(chin,mask(cheek,1.+.058*m,.063)),max(flank,side)));
        c*=1.-.83*mouth(rest.xy,.424,-.029,.098,1.27,.077);
    }
    gloss=.39;
#elif defined(BELUGA)
    c=vec3(.789,.786,.754)*(.99+.067*cloud+.029*m);
    float neck=(x-.277)*138.+9.*y+2.*cloud;
    if(region==0.){
        c*=1.-.72*mouth(rest.xy,.434,-.033,-.173,2.76,.064);
        c*=1.-.064*mask(x-.273,.041,.021)*(.53+.47*sin(neck));
        c*=1.-.24*mask(length(rest.xy-vec2(.352,-.009)),.012,.009);
    }
    gloss=.247;
#elif defined(SPERM_WHALE)
    float fold=sin(327.*x+5.*m+1.3*sin(65.*y));
    c=vec3(.164,.153,.148)*(.914+.38*cloud+.213*m+.109*fold*smoothstep(.0,.21,.16-x));
    if(region==5.)c=mix(c,bone,.28+.26*grain);
    if(region==0.){
        c*=1.-.84*mouth(rest.xy,.323,-.046,.073,.24,.138);
        c+=.17*mask(x-.415,.061,.053)*smoothstep(.31,.47,grain+.51*cloud);
    }
#elif defined(BLUE_WHALE)
    c=mix(vec3(.103,.166,.212),vec3(.238,.334,.391),smoothstep(-.341,.526,cloud+.5*m+.19*grain));
    if(region==0.){
        float throat=smoothstep(.024,.112,x)*smoothstep(.003,.041,-y);
        float folds=cos(94.*atan(z,-y+.013)+.32*m);
        c=mix(c,vec3(.461,.521,.567)*(.95+.113*folds),throat);
        c*=1.-.81*mouth(rest.xy,.389,.002,.128,.14,.108);
    }
    if(region==4.)c+=.146*smoothstep(.045,.149,z);
#elif defined(NARWHAL)
    float spot=mottle3(rest*96.)+.44*grain+.37*cloud;
    c=mix(vec3(.731,.713,.652),vec3(.057,.059,.072),smoothstep(.316,.649,spot+.23*smoothstep(.0,.048,y)-.34*smoothstep(.0,.039,-y)));
    if(region==0.)c=mix(c,black,max(.8*smoothstep(.104,.192,x),mouth(rest.xy,.143,-.013,.03,1.6,.043)));
    if(region==2.||region==4.)c*=.133;
    if(region==8.)c=bone*(.958+.146*sin(x*475.+atan(rest.z-.008,y-.058*x+.011)*3.));
#endif
    c*=1.+.112*m+.136*grain+.11*cloud;
    finishSkin(c,iris,fine*.37,gloss,1.);
}
