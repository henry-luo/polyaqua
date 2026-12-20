out vec3 rest,worldPoint,worldNormal;
out vec2 chart;
flat out float region,opacity;
vec3 turn(vec3 p){return p+2.*cross(heading.xyz,cross(heading.xyz,p)+heading.w*p);}
void main(){
    vec3 p=position,n=normal;
    rest=p;region=segment;opacity=motor.w;chart=(uv-.012)/.476;
    float t=max(0.,.49-p.x),a=motor.x-5.*t;
    float beat=.084*(.44+.56*motor.y),bend=.12*motor.z;
#if defined(MANTA) || defined(BLUE_RAY)
    beat=0.;
    float wing=abs(p.z),stroke=motor.x-3.5*wing+2.*p.x;
    p.y+=.62*wing*wing*sin(stroke);
    n.z-=sign(p.z)*n.y*.62*wing*(2.*sin(stroke)-3.5*wing*cos(stroke));
#endif
#ifdef MOON_JELLY
    beat=0.;bend=0.;
    if(segment==1.){
        p.xz*=1.+.11*chart.y*sin(motor.x);
        p.y+=.075*chart.y*cos(motor.x);
    }else p.xz+=.053*chart.y*vec2(sin(motor.x-4.*chart.y),cos(motor.x));
#endif
#ifdef SEAHORSE
    beat=0.;bend=0.;
    p.z+=.042*smoothstep(.19,.47,-p.y)*sin(motor.x+8.*p.x);
    if(segment==4.)p.z+=.024*chart.y*sin(7.*motor.x+9.*chart.x);
#endif
#ifdef BIGFIN_SQUID
    beat=0.;bend=0.;
    if(segment==4.){
        float wave=12.*chart.y-2.6*motor.x;
        float flex=.025*chart.x*sin(3.14159*chart.y);
        p.y+=flex*sin(wave);
        n.x+=n.y*20.*flex*cos(wave);
    }
    if(segment==2.||segment==3.){
        p.z+=.028*chart.y*chart.y*sin(motor.x+9.*p.x);
        p.y+=.024*chart.y*chart.y*cos(motor.x+11.*p.x);
    }
#endif
#ifdef CUTTLEFISH
    beat=0.;
    if(segment==4.)p.y+=.038*chart.y*sin(19.*chart.x-3.1*motor.x);
    if(segment==2.)p.z+=.033*chart.y*sin(motor.x+7.*p.x);
#endif
#ifdef WILLANI
    beat=0.;bend=0.;
    if(segment>1. && segment<4.)p.xz+=.019*chart.y*vec2(cos(motor.x),sin(motor.x-5.*p.x));
#endif
#if defined(OCTOPUS)
    beat=0.;bend=0.;
    float stretch=smoothstep(.135,.481,length(p.xz));
    p.xz+=.026*stretch*vec2(cos(motor.x+9.*p.z),sin(motor.x+14.*p.x));
    p.y+=.021*stretch*(.5+.5*sin(motor.x+13.*p.z));
#endif
    p.z+=t*t*(beat*sin(a)+bend);
    n.x+=n.z*t*(2.*(beat*sin(a)+bend)-5.*t*beat*cos(a));
    worldPoint=anchor.xyz+turn(p)*anchor.w;
    worldNormal=turn(n);
    gl_Position=projection_matrix*view_matrix*vec4(worldPoint,1.);
}
