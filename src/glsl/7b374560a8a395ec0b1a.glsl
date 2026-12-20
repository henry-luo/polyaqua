in vec3 aquaWorld,aquaTint,aquaNormal;
in vec2 aquaUV;
float speck(vec2 x){
    vec3 p=fract(x.xyx*vec3(.1031,.1030,.0973));
    p+=dot(p,p.yzx+33.33);
    return fract((p.x+p.y)*p.z);
}
#ifdef LOTUS
float noise2d(vec2 p){
    vec2 d=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(speck(d),speck(d+vec2(1.,0.)),f.x),
        mix(speck(d+vec2(0.,1.)),speck(d+1.),f.x),f.y);
}
#endif
void main(){
    vec3 n=normalize(aquaNormal),eye=normalize(camera_position-aquaWorld);
    if(dot(n,eye)<0.)n=-n;
    vec3 c=aquaTint;
    float x=abs((aquaUV.x-.75)/.238),t=(aquaUV.y-.012)/.476;
    if(aquaUV.x>.5){
#ifdef LOTUS
        float u=(aquaUV.x-.75)/.476;
        vec2 polar=vec2(u,t);
        vec2 p=t*vec2(sin(u*5.7),cos(u*5.7));
        float grain=noise2d(p*178.);
        float fleck=noise2d(p*59.);
        float mark=noise2d(polar*vec2(83.,6.7)+.33*fleck+4.*c.g);
        float patchiness=.6*mark+.23*noise2d(p*13.)+.17*fleck;
        float stain=smoothstep(.555,.63,patchiness)*smoothstep(.045,.24,t);
        c=mix(c,vec3(.235,.081,.147),stain*.88);
        float vein=abs(fract(11.*u+.088*sin(9.*u-4.*t)+.5)-.5);
        float mid=1.-smoothstep(.003,.023,abs(u)*t*5.7);
        c+=vec3(.058,.053,.018)*(mid+.67*(1.-smoothstep(.003,.018,vein*t)));
        c*=.8+.24*grain+.15*fleck;
        c*=1.-.24*smoothstep(.972,1.,t);
        c*=.84+.16*smoothstep(.0,.5,t);
#elif defined(LACE)
        // Discard the open cells so the water and other leaves are visible.
        float channel=x*4.+.07*sin(19.*t+7.*x)+.044*sin(13.*x-9.*t);
        float crossbar=67.*t-.68*x+.24*sin(8.*x+13.*t)+.073*cos(t*89.+18.*x);
        vec2 cell=fract(vec2(channel,crossbar))-.5;
        float rib=1.-smoothstep(.012,.047,x);
        float irregular=speck(floor(vec2(channel,crossbar)))-.5;
        vec2 d=abs(cell)-vec2(.407,.352)-.062*irregular;
        float hole=length(max(d+.136,0.))+min(max(d.x,d.y)+.136,0.)-.136;
        if(hole<0. && x>.032 && x<.965 && t>.023 && t<.983)discard;
        c*=.89+.16*speck(floor(vec2(x*42.,t*233.)));
        c+=vec3(.192,.189,.031)*(rib+.58*smoothstep(.346,.5,abs(cell.x)));
#else
        float rib=(1.-smoothstep(.012,.095,x))*(1.-smoothstep(.72,1.,t));
        float cell=speck(floor(vec2(x*39.,t*223.)));
        float stria=cos(72.*x-12.*t);
        float fade=1.-smoothstep(.034,.12,fwidth(x));
        c*=.96+.08*stria*fade+.12*(cell-.5);
        c+=vec3(.21,.27,.055)*(rib+.35*smoothstep(.85,1.,x));
        c+=vec3(.17,.18,.15)*smoothstep(.97,1.,cell)*fade;
#endif
    }
    vec3 sun=normalize(scene_sun);
    float light=dot(n,sun);
    vec3 lit=c*(.79+.53*max(light,0.)+.42*max(-light,0.));
    lit+=vec3(.085,.105,.061)*pow(max(0.,dot(n,normalize(eye+sun))),42.);
    fragment_color=vec4(lit,1.);
}
