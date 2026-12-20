in vec3 aquaNormal,aquaWorld,aquaTint;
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
    vec3 n=normalize(aquaNormal),v=normalize(camera_position-aquaWorld);
    if(dot(v,n)<0.)n=-n;
    vec3 p=aquaTint;
    float large=mottling(p*12.),grain=mottling(p*236.);
    float pores=mottling(p*46.+large*.57);
    vec3 c=mix(vec3(.924,.181,.014),vec3(1.088,.512,.057),large);
    c*=1.-.766*smoothstep(.757,.936,pores+.091*grain);
#ifdef TUBE
    float ridge=mottling(vec3(p.z*16.,p.y*21.,p.x*14.));
    c=mix(vec3(.841,.481,.024),vec3(1.162,.853,.041),smoothstep(.24,.741,ridge+.23*grain));
    c*=.24+.76*smoothstep(.366,.545,p.x);
#endif
    c*=.84+.29*grain;
    vec3 sun=normalize(scene_sun);
    c=c*(.701+.193*n.y+.53*max(0.,dot(n,sun)))+.165*pow(max(dot(n,normalize(sun+v)),0.),29.);
    fragment_color=vec4(c,1.);
}
