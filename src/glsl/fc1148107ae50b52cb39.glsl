in vec3 rest,worldPoint,worldNormal;
in vec2 chart;
flat in float region,opacity;
float hash(vec2 p){
    vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float mottle(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float band(float d,float r,float w){return 1.-smoothstep(max(0.,r-w),r+w,abs(d));}
float shellHash(vec3 p){
    vec3 q=fract(floor(p)*vec3(.1031,.11369,.13787));
    q+=dot(q,q.yxz+19.19);
    return fract((q.x+q.y)*q.z);
}
float mottling(vec3 p){
    vec3 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    vec3 x=vec3(1,0,0),y=x.zxy,z=x.yzx;
    return mix(mix(mix(shellHash(i),shellHash(i+x),f.x),mix(shellHash(i+y),shellHash(i+x+y),f.x),f.y),
        mix(mix(shellHash(i+z),shellHash(i+x+z),f.x),mix(shellHash(i+y+z),shellHash(i+1.),f.x),f.y),f.z);
}
void main(){
    if(opacity<.01)discard;
    if(region==8.){
        float shadow=.71*(1.-smoothstep(.041,.426,length(rest.xz)))*opacity;
        if(shadow<.012)discard;
        fragment_color=vec4(.012,.008,.005,1.)*shadow;
        return;
    }
    vec3 n=normalize(worldNormal),v=normalize(camera_position-worldPoint);
    if(dot(n,v)<0.)n=-n;
    vec3 light=normalize(scene_sun),h=normalize(light+v);
    float x=rest.x,y=rest.y,z=abs(rest.z),u=chart.x,t=chart.y;
    float grain=mottle(rest.xy*433.+rest.z*137.)-.5;
    float cloud=mottle(rest.xy*74.+rest.z*35.)-.5;
    float gloss=.28,alpha=opacity;
    vec3 c=vec3(.391,.414,.427),dark=vec3(.039,.038,.051),ivory=vec3(.931,.896,.812);
#ifdef BLACKTIP
    c=mix(ivory,vec3(.364,.397,.364),smoothstep(-.027,.014,y-.012*sin(14.*x)+.007*cloud));
    if(region==0.){
        float gill=(x-.277-.35*y+8.*y*y)*70.;
        c*=1.-.61*band(fract(gill)-.5,.098,.087)*band(gill-2.5,2.5,.15)*band(y+.014,.021,.009);
        c*=1.-.83*band(y+.023-2.8*(x-.421)*(x-.421),.0016,.001)*band(x-.429,.039,.008);
    }else{
        c=mix(c,vec3(.433,.421,.357),.783);
        c=mix(c,ivory,band(t-.599,.065,.044));
        c=mix(c,dark,smoothstep(.617,.697,t));
    }
#elif defined(BOTTLENOSE)
    c=mix(vec3(.816,.824,.802),vec3(.171,.246,.302),smoothstep(-.065,.024,y+.023*sin(9.*x)+.004*cloud));
    if(region==4.)c=vec3(.194,.231,.277);
    if(region==0.){
        c*=1.-.73*band(y+.029-1.27*(x-.456)*(x-.456),.0018,.0013)*smoothstep(.324,.431,x);
        c*=1.-.52*band(y+.008-.16*(x-.342),.009,.008)*band(x-.313,.032,.028);
    }
    gloss=.51;
#elif defined(HUMPBACK)
    float pleats=cos(217.*atan(z,-y-.009)*.27);
    c=mix(vec3(.085,.119,.151),vec3(.243,.32,.37),.203+.29*cloud+.18*grain);
    if(region==4.)c=mix(c,ivory,smoothstep(.06,.412,t+.53*cloud+.19*grain));
    if(region==0.){
        float throat=smoothstep(.12,.36,x)*smoothstep(.011,.067,-y);
        c+=vec3(.32,.31,.297)*throat*(.71+.37*pleats);
        c*=1.-.91*band(y-.007+.79*(x-.451)*(x-.451),.003,.002)*smoothstep(.281,.333,x);
    }
    if(region==5.)c+=.09;
#elif defined(OCTOPUS)
    float cells=mottling(rest*24.);
    cloud=mottling(rest*89.)-.5;
    grain=mottling(rest*257.)-.5;
    c=mix(vec3(.239,.157,.118),vec3(.613,.531,.434),smoothstep(.27,.806,cells+.81*cloud+.48*grain));
    c*=.78+.27*smoothstep(-.101,.042,y);
    if(region==3.)c=vec3(.917,.77,.654);
    if(region==6.)c=mix(vec3(.654,.369,.158),dark,band(y-.098,.004,.002));
    gloss=.176;
#elif defined(SEAHORSE)
    float ring=region==1.?15.:region==3.?22.:0.;
    float plate=band(fract(t*ring+.018*grain)-.5,.063,.047);
    c=mix(vec3(.819,.413,.023),vec3(1.,.842,.181),mottling(rest*43.));
    c*=1.-.317*plate-.462*smoothstep(.682,.924,mottling(rest*143.));
    if(region==4.)alpha*=.291+.24*cos(91.*u);
    if(region==1.)c+=vec3(.297,.202,.131)*band(fract(u*7.)-.5,.077,.073)*(.49+plate);
    if(x>.219)c*=.62;
#elif defined(MANTA)
    c=mix(ivory,vec3(.036,.061,.089),smoothstep(-.024,.006,y));
    float shoulder=length(vec2((x-.161+z*.578)*41.,(z-.063)*22.));
    c+=vec3(.457,.592,.593)*band(shoulder+.52*cloud,1.,.69)*smoothstep(.012,.046,y);
    if(region==2.)c=mix(ivory,dark,smoothstep(-.044,.012,y));
    if(x>.167&&z<.063)c=mix(c,dark,band(y+.01,.009,.004));
    if(region==4.)c=dark;
    gloss=.14;
#elif defined(MOON_JELLY)
    c=vec3(.737,.771,1.027);
    if(region==1.){
        vec2 d=abs(rest.xz);
        float radius=length(d-vec2(.094));
        float rings=band(radius-.074,.009,.014)*smoothstep(.121,.159,d.x+d.y);
        float spoke=band(fract(64.*u+.143*sin(14.*t+u*113.097)+.095*cloud)-.5,.032,.094);
        alpha*=.113+.663*rings+.697*pow(t,27.)+.133*spoke*smoothstep(.146,.493,t);
        c+=vec3(.32,.26,.119)*rings;
    }else alpha*=.174+.326*abs(u-.5);
    gloss=.074;
#elif defined(WILLANI)
    c=vec3(.564,.724,.921);
    float stripe=band(z-.081-.011*sin(25.*x)+.005*cloud,.014,.006)*band(x,.321,.035);
    c=mix(c,vec3(.022,.024,.089),max(stripe,band(z,.012,.005)*band(x-.04,.321,.049)));
    if(region==1.){
        c=mix(c,dark,band(length(vec2(x-.407,z)),.022,.005));
        c=mix(c,ivory,smoothstep(.717,.834,t));
    }
    if(region==2.||region==3.)c=mix(vec3(.263,.184,.164),c,region==2.?.08:.73)*(.789+.27*cos(84.*t));
    c+=vec3(.491,.524,.536)*smoothstep(.181,.403,mottling(rest*269.)-.5);
    gloss=.184;
#elif defined(CUTTLEFISH)
    c=mix(vec3(.449,.31,.176),ivory,smoothstep(.008,.137,-y));
    float stripes=band(fract(29.*x+6.3*y+.29*sin(52.*x+25.*z)+.138*cloud)-.5,.129,.083);
    if(region==1.)c=mix(c,mix(vec3(.113,.079,.074),ivory,stripes),smoothstep(-.031,.017,y));
    if(region==4.){c=mix(vec3(.631,.52,.263),ivory,t);alpha*=.739;}
    if(region==6.)c=mix(vec3(.46,.534,.435),dark,band(y-.091+.003*cos(268.*x),.004,.003));
    if(region==2.)c=vec3(.45,.305,.142)+.385*smoothstep(.529,.843,mottling(rest*137.));
    if(region==0.)c*=.81+.291*stripes;
#elif defined(WHALE_SHARK)
    float a=atan(y,z);
    vec2 grid=region==0.?vec2(x*36.,a*3.78):vec2(x*56.,(region==4.?z:y)*47.);
    grid.x+=.123*sin(16.*y)+.256*cloud;
    float j=hash(floor(grid));
    float spot=band(length(fract(grid)-.5+.121*cloud),.077+.103*j,.068);
    c=mix(vec3(.066,.149,.194),ivory,spot*(.61+.352*j));
    if(region==0.){
        c+=.079*band(fract(18.*x+.032*grain)-.5,.048,.071);
        c=mix(c,ivory,smoothstep(.681,.97,-a));
        c*=1.-.76*band(fract(x*52.+y*6.)-.5,.084,.098)*band(x-.264,.046,.005)*band(y,.042,.011);
    }
#elif defined(BLUE_RAY)
    c=vec3(.57,.438,.213);
    vec2 tile=rest.xz*19.63;
    float j=hash(floor(tile));
    vec2 center=vec2(j,hash(floor(tile)+11.));
    float d=length(fract(tile)-.251-.5*center);
    float spot=band(d,.082+.091*j,.027)*smoothstep(.137,.389,j)*band(z,.197,.029)*band(x-.196,.216,.041);
    if(region==2.)spot=band(y-.005,.006,.003)*smoothstep(.052,.175,-x);
    c=mix(c,vec3(.023,.32,.945),spot);
    c+=.12*smoothstep(.195,.264,z);
    if(region==5.)c*=.841;
#endif
    if(region==10.)c=vec3(.291,.254,.148);
    if(region==11.){c=vec3(.016,.017,.022);gloss=.81;}
    c*=1.+.119*grain+.068*cloud;
    c=c*(.695+.171*n.y+.51*max(dot(n,light),0.))+gloss*pow(max(0.,dot(n,h)),47.);
    c+=vec3(.084,.101,.129)*pow(1.-max(0.,dot(n,v)),3.);
    if(region==11.)c+=.75*pow(max(0.,dot(n,normalize(v+vec3(-.38,.43,0)))),58.);
    fragment_color=vec4(c*alpha,alpha);
}
