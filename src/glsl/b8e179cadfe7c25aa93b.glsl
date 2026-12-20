out vec3 rest,worldPoint,worldNormal;
out vec2 chart;
flat out float region,opacity;
vec3 turn(vec3 p){return p+2.*cross(heading.xyz,cross(heading.xyz,p)+heading.w*p);}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
void main(){
    vec3 p=position,n=normal;
    rest=p;region=segment;opacity=motor.w;chart=(uv-.012)/.476;
    float ph=motor.x,side=sign(p.z),span=abs(p.z),t=chart.y;
#ifdef LONGHORN_COWFISH
    if(segment==4.){
        float scull=.51*sin(2.*ph+side);
        mat2 flap=rot(side*scull);
        vec2 joint=vec2(.167,.113*side);
        p.xz=joint+flap*(p.xz-joint);n.xz=flap*n.xz;
    }
    if(segment==2.||segment==3.)p.z+=.04*t*sin(2.*ph+14.*p.x);
    p.z+=.06*smoothstep(.16,.51,-p.x)*sin(ph);
#elif defined(OCEAN_SUNFISH)
    if(segment==2.){
        float power=smoothstep(.267,.608,abs(p.y));
        float angle=.39*power*sin(ph+1.7*p.x);
        p.yz=rot(angle)*p.yz;
        n.yz=rot(angle)*n.yz;
    }
    if(segment==1.)p.z+=.031*smoothstep(.23,.48,-p.x)*cos(ph);
    if(segment==3.)p.y+=.046*t*sin(ph*1.5);
#elif defined(EAGLE_RAY)
    float angle=ph-3.9*span+3.4*p.x;
    float amp=.91*span*span;
    p.y+=amp*sin(angle);
    n.z-=side*n.y*(1.82*span*sin(angle)-3.9*amp*cos(angle));
    n.x-=3.4*n.y*amp*cos(angle);
    if(segment==3.)p.z+=.068*t*t*sin(ph-4.*t);
#elif defined(WEEDY_SEADRAGON)
    if(segment==2.)p.z+=.021*t*sin(12.*ph-9.*chart.x);
    if(segment==3.)p.y+=.01*t*sin(9.*ph+side);
    if(segment==4.)p.z+=.014*t*t*sin(2.*ph+p.x*17.);
    p.z+=.037*smoothstep(.05,.51,-p.x)*sin(ph+7.*p.x);
#elif defined(SEA_NETTLE)
    float pulse=sin(ph)+.29*sin(2.*ph);
    if(segment==1.){
        p.yz*=1.+.124*t*t*pulse;
        p.x+=.035*t*t*cos(ph);
    }else if(segment==2.||segment==3.){
        float wave=ph-5.3*t;
        if(segment==3.){
            p.yz*=1.+.124*pow(1.-t,4.)*pulse;
            p.x+=.035*pow(1.-t,4.)*cos(ph);
        }
        p.yz+=t*vec2(.069*sin(wave+rest.z*9.),.042*cos(wave+rest.y*9.));
    }
    p.x+=.017*sin(ph);
#endif
    worldPoint=anchor.xyz+turn(p)*anchor.w;
    worldNormal=normalize(turn(n));
    gl_Position=projection_matrix*view_matrix*vec4(worldPoint,1.);
}
