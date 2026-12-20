out vec3 rest,worldPoint,worldNormal;
out vec2 chart;
flat out float region,opacity;
vec3 turn(vec3 p){return p+2.*cross(heading.xyz,cross(heading.xyz,p)+heading.w*p);}
void main(){
    vec3 p=position,n=normal;
    rest=p;region=segment;opacity=motor.w;chart=(uv-.012)/.476;
    float ph=motor.x,side=sign(p.z),t=chart.y;
#ifdef RED_SEA_STAR
    if(segment==6.)p.y-=.049;
    if(segment!=8.){
        float radius=length(p.xz);
        float angle=atan(p.z,p.x);
        float axis=1.256637*floor(angle/1.256637+.5);
        vec2 crossArm=vec2(-sin(axis),cos(axis));
        p.xz+=crossArm*dot(p.xz,crossArm)*smoothstep(.138,.459,radius)*1.21;
        rest.xz=p.xz;
        float flex=.5+.5*sin(3.*ph+8.*radius+atan(p.z,p.x));
        p.y+=.052*smoothstep(.235,.496,radius)*flex;
        p.xz*=1.+.023*flex;
    }
#else
    if(segment==5.)p.yz+=t*t*vec2(.032*cos(ph+side),.047*sin(2.*ph));
    if(segment>=3.&&segment<4.){
        float stride=4.*ph+fract(segment)*16.+side*1.57;
        float weight=motor.y*smoothstep(.112,.32,abs(p.z));
#ifdef EMERALD_CRAB
        p.z+=weight*.048*cos(stride);
#else
        p.x+=weight*.046*cos(stride);
#endif
        p.y+=weight*.041*max(0.,sin(stride));
    }
    if(segment==2.)p.y+=.032*smoothstep(.129,.318,p.x)*sin(2.*ph+side);
#if defined(MYSTERY_SNAIL) || defined(TRUMPET_SNAIL)
    if(segment==0.)p.x+=.016*sin(6.*ph+17.*p.x);
#endif
#endif
    worldPoint=anchor.xyz+turn(p)*anchor.w;
    worldNormal=turn(n);
    gl_Position=projection_matrix*view_matrix*vec4(worldPoint,1.);
}
