in vec3 rest,worldPoint,worldNormal,pigment;
in vec2 chart;
flat in float region;
flat in float opacity;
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
    if(region==8.||region>=11.){
        float d=region==8.?length(rest.xz*vec2(2.5,2.)):length((chart-.25)/.238);
#ifdef NERITE
        d=length(rest.xz*vec2(1.75,3.32));
#endif
        float a=opacity*(region==8.?.57*(1.-smoothstep(.08,.91,d)):.47*exp(-7.8*d*d));
        if(a<.009)discard;
        fragment_color=vec4(.012,.009,.005,1.)*a;
        return;
    }
    vec3 n=normalize(worldNormal),eye=normalize(camera_position-worldPoint);
    if(dot(eye,n)<0.)n=-n;
    vec3 sun=normalize(scene_sun),h=normalize(eye+sun);
    vec3 c=pigment;
    float fine=mottling(rest*359.);
    float spots=mottling(rest*106.);
    float large=mottling(rest*27.);
    float gloss=.125;
#ifdef NERITE
    if(region==9.){
        vec3 d=normalize((rest-vec3(-.082,.066,0.))/vec3(.42,.332,.341));
        vec3 axis=normalize(vec3(-.79,.535,.29));
        vec3 across=normalize(cross(axis,vec3(0,1,0)));
        float phi=atan(dot(d,across),dot(d,cross(axis,across)));
        float v=dot(axis,d);
        float pattern=phi*14.+v*5.5+1.24*sin(5.*phi+v*3.)+.76*large+.36*spots;
        float blur=min(.9,.11+.38*fwidth(pattern));
        float dark=smoothstep(-blur,blur,sin(pattern)+.21);
        c=mix(vec3(.82,.575,.137),vec3(.102,.066,.047),dark);
        float whorl=phi+4.7*log(max(.004,1.-v));
        c=mix(c,vec3(.83,.78,.57)*(.86+.11*cos(whorl)),smoothstep(.94,.97,v+.015*spots));
        float ridge=355.*v+2.3*sin(3.*phi)+1.9*large;
        float etch=cos(ridge)*(1.-smoothstep(.65,3.,fwidth(ridge)));
        c*=(1.06+.23*(fine-.5)+.22*(large-.5)+.159*etch)*(.43+.57*smoothstep(-.12,.26,rest.y));
        c+=vec3(.18,.165,.09)*smoothstep(.71,.92,spots)*smoothstep(.28,.95,v);
        gloss=.54;
    }else if(region!=7.){
        c*=.59+.62*large+.33*fine;
        c+=vec3(.29,.27,.14)*smoothstep(.72,.89,spots);
    }
#else
    if(region<5.5){
        float stain=smoothstep(.62,.85,spots*.76+.38*large);
        c=mix(c,vec3(.83,.76,.57),region<.5?.28:.44);
        c*=mix(vec3(1.07,1.1,1.09),vec3(.334,.275,.233),stain);
        c*=.686+.58*fine+.16*large;
        c+=vec3(.21,.18,.12)*smoothstep(.68,.91,fine);
        c*=.62+.38*smoothstep(-.14,.048,rest.y);
    }
#endif
    if(region==7.)gloss=1.4;
    vec3 lit=c*(.57+.24*n.y+.72*max(0.,dot(sun,n)))+gloss*pow(max(0.,dot(h,n)),64.);
    fragment_color=vec4(lit*opacity,opacity);
}
