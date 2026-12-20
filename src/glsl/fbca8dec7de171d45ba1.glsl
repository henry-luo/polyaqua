in vec3 rest,worldPoint,worldNormal;
in vec2 chart;
flat in float region;
flat in float opacity;
float randomCell(vec2 p){return fract(sin(dot(p,vec2(13.12,73.68)))*4172.491);}
void main(){
    if(opacity<.01)discard;
    vec3 n=normalize(worldNormal),eye=normalize(camera_position-worldPoint);
    if(dot(n,eye)<0.)n=-n;
    vec3 sun=normalize(scene_sun),h=normalize(sun+eye);
    float x=rest.x,y=rest.y;
    float t=chart.y,u=chart.x;
    float alpha=1.,shine=.15,power=62.;
    vec3 c=vec3(1.,.295,.029);
    if(region==0.){
        float side=sin(u*6.283185);
        vec2 lattice=vec2(x*53.+.71*side*side,y*49.+.39*sin(11.*x)+.31*side);
#ifdef TETRA
        float lid=t-.215+.018*side;
        lattice*=1.27;
        float stripe=y-.013-.017*cos(6.*x+1.5);
        float head=1.-smoothstep(.148,.249,t+.017*side*side+.005*cos(17.*side)+.013*sin(x*118.+y*151.));
        c=mix(vec3(.763,.716,.561),vec3(.491,.327,.085),smoothstep(-.61,.91,side));
        c+=vec3(.072,.147,.16)*exp(-38.*abs(stripe+.052));
        c+=vec3(.209,.13,.03)*smoothstep(.35,.86,side);
        c*=.975+.048*cos(65.*u+47.*x);
        c*=1.-.61*exp(-89.*abs(stripe));
        float spangle=randomCell(floor(rest.xy*225.));
        c=mix(c,vec3(.811,.029,.013)*(.93+.102*spangle),head*smoothstep(-.81,-.12,side+.23*(spangle-.5)));
        c+=vec3(.171,.162,.14)*smoothstep(.69,.95,spangle)*head*(1.-smoothstep(-.56,.23,side));
        c=mix(c,vec3(.022,.018,.016),smoothstep(.91,1.,t)*(1.-smoothstep(.008,.021,abs(y))));
#else
        lattice=vec2(x*57.+.45*side*side+.077*sin(86.*y+23.*x)+.05*cos(71.*x-117.*y),y*44.+.24*sin(9.*x)+.47*side+.063*cos(55.*x+36.*y)+.042*sin(155.*x-25.*y));
        float belly=1.-smoothstep(-.92,-.17,side);
        float lid=t-.295+.047*side*side+.018*side;
        c=mix(vec3(.92,.133,.014),vec3(1.25,.579,.095),1.-smoothstep(-.26,.95,side));
        c=mix(c,vec3(1.23,1.04,.713),belly);
#endif
        float fade=(1.-smoothstep(.26,.65,length(fwidth(lattice))))*smoothstep(.0,.045,lid);
        lattice.x+=.5*mod(floor(lattice.y),2.);
        vec2 f=fract(lattice)-.5;
        float j=randomCell(floor(lattice));
        float arc=fract(f.x+.44-1.11*f.y*f.y);
        float ridge=smoothstep(.68,.94,arc)-smoothstep(.94,.999,arc);
        #ifdef TETRA
        c*=1.+fade*(.128*(j-.5)+.021*ridge-.063*(1.-smoothstep(.0,.28,arc)));
        c+=fade*ridge*vec3(.086,.068,.046)*(.095+j);
        n=normalize(n+fade*(f.y*.19*vec3(0,1,0)+(.21*(arc-.5)+.089*(j-.5))*vec3(1,0,0)));
        #else
        // The curved edge of a scale overlaps the one behind it. Keep
        // the edge highlights continuous at the end of each staggered row.
        float a=fract(f.x+.48-1.72*f.y*f.y+.022*sin(612.*y)+.021*cos(381.*x-157.*y));
        float soft=1.-smoothstep(.22,.50,abs(f.y));
        float pearl=exp(-29.*(a-.78)*(a-.78))*soft;
        float edge=exp(-45.*(a-.16)*(a-.16))*soft;
        j=randomCell(vec2(floor(lattice.x-.02-1.72*f.y*f.y),floor(lattice.y)));
        c*=1.+fade*(.079*(j-.5)*soft+.018*pearl-.115*edge);
        c+=fade*pearl*vec3(.221,.216,.138)*(.14+.95*j);
        c+=fade*vec3(.08,.133,.17)*exp(-140.*abs(y+.011+.006*sin(12.*x)));
        n=normalize(n+fade*soft*(f.y*.4*vec3(0,1,0)+(.49*(a-.5)+.17*(j-.5))*vec3(1,0,0)));
        vec2 g=vec2((x-.342)*21.,(y+.012)*11.);
        float cheek=1.-smoothstep(.35,1.,length(g));
        float nacre=.5+.21*cos(x*111.+50.*y)+.103*cos(63.*x-241.*y)+.079*sin(475.*x+125.*y)+.09*randomCell(floor(rest.xy*522.));
        c=mix(c,vec3(.82,.53,.171)+vec3(.25,.209,.227)*nacre,cheek*.78);
        c+=vec3(.22,.212,.18)*cheek*pow(max(nacre,0.),5.)*smoothstep(-.8,.19,-g.y);
        c+=vec3(.14,.129,.112)*smoothstep(.32,.45,x)*(1.-smoothstep(-.081,-.024,y));
        c*=1.-.24*exp(-19.*abs(length(g)-.9))*(1.-smoothstep(-.39,.23,g.x));
        c+=vec3(.18,.126,.083)*exp(-7.*abs(length(g)-.8))*smoothstep(-.58,.24,-g.y);
        c+=vec3(.094,.08,.059)*pow(max(0.,dot(n,h)),9.);
        c*=1.-.69*(1.-smoothstep(.001,.004,length(rest.xy-vec2(.459,.019))));
        c+=vec3(.097,.073,.049)*smoothstep(.55,.96,j)*fade*soft;
        c=mix(c,vec3(1.,.335,.055),.76*smoothstep(.884,1.,t));
#endif
        c*=1.-.43*exp(-abs(lid)*128.);
        c+=vec3(.16,.16,.09)*exp(-abs(lid+.022)*57.);
        shine=.24+.38*j*fade;
    }else if(region<9.){
        #ifdef TETRA
        float count=region==1.?19.:region==2.?9.:8.;
#else
        float count=region==1.?22.:region==2.?18.:11.;
#endif
        float rayPhase=u*count*6.283185;
        float ray=.5+.5*cos(rayPhase)*(1.-smoothstep(1.,3.,fwidth(rayPhase)));
        float rib=pow(ray,5.);
        c=mix(vec3(1.,.292,.029),vec3(1.,.666,.344),t);
        c*=.91+.18*rib+.064*sin(u*347.);
        alpha=(.93-.55*t+.14*rib)*(1.-smoothstep(.91,1.,t-.023*ray));
#ifndef TETRA
        c+=vec3(.21,.24,.19)*t+vec3(.18,.19,.126)*rib;
        alpha+=.18*t*(1.-smoothstep(.8,1.,t));
#endif
        if(region==1.)alpha=mix(1.,alpha,smoothstep(.06,.24,t));
#ifdef TETRA
        c=vec3(.97,.876,.734)*(.75+.34*ray);
        alpha=(.46+.24*rib-.14*t)*(1.-smoothstep(.91,1.,t));
        if(region==1.){
            float d=abs(y-.006*t)+.041*t*smoothstep(.011,.057,abs(y));
            float bar=cos(89.*d+1.05*t+.07*sin(32.*u));
            float ink=smoothstep(-.24,.31,bar+.12*randomCell(floor(rest.xy*380.)));
            c=mix(vec3(.918,.914,.814),vec3(.013,.012,.011),ink);
            alpha=(.64+.29*ink+.06*rib)*(1.-smoothstep(.90,1.,t));
        }
#endif
        shine=.12;
    }else if(region==10.)c=vec3(.42,.124,.026);
    else if(region==11.){
        float angle=atan(y-.024,x-.407);
        c=mix(vec3(.99,.84,.5),vec3(.53,.19,.019),smoothstep(.011,.042,y));
        c*=.92+.09*cos(47.*angle)+.081*cos(73.*angle);
    }
    else if(region==12.){c=vec3(.008,.006,.005);shine=1.25;power=110.;}
    else c=vec3(.98,.45,.184);
#ifdef TETRA
    if(region==11.)c=mix(vec3(.89,.84,.69),vec3(.815,.029,.014),smoothstep(-.012,.016,y))*(.92+.08*cos(59.*atan(y-.005,x-.409)));
    if(region==10.||region==13.)c=vec3(.72,.034,.016);
#endif
    float mottled=randomCell(floor(rest.xy*vec2(793.,847.)))-.5;
    c*=1.+.105*mottled*(1.-smoothstep(.001,.006,length(fwidth(rest))));
    vec3 lit=c*(.68+.15*n.y+.56*max(0.,dot(n,sun)))+shine*pow(max(0.,dot(n,h)),power);
    if(region==12.)lit+=.75*pow(max(0.,dot(n,normalize(eye+vec3(-.39,.38,.0)))),69.);
    alpha*=opacity;
    if(alpha<.018)discard;
    fragment_color=vec4(lit*alpha,alpha);
}
