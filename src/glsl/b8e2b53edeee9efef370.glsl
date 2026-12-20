out vec3 rest,worldPoint,worldNormal;
out vec2 chart;
flat out float region;
flat out float opacity;
vec3 rotateBody(vec3 p){return p+2.*cross(heading.xyz,cross(heading.xyz,p)+heading.w*p);}
void main(){
    rest=position;region=segment;opacity=motor.w;
    chart=(uv-.012)/.476;
    vec3 p=position,n=normal;
    float t=max(.0,.49-p.x);
    float a=motor.x-t*5.6;
    float beat=.13*(.38+.62*clamp(motor.y,.0,1.6));
    float bend=.12*clamp(motor.z,-1.,1.);
    if(segment==4.)p.z+=sign(p.z)*chart.y*.033*sin(motor.x*1.42);
    if(segment==15.)p.yz+=.031*chart.y*chart.y*vec2(sin(a*1.1),cos(a*1.3+sign(p.z)));
    if(segment==13.)p.y+=sign(p.y+.004)*.0019*sin(2.5*motor.x);
#ifdef RIBBON
    if(segment==3.){
        float wave=2.1*motor.x-16.*chart.x;
        p.z+=.023*chart.y*sin(wave);
        n.x-=.52*n.z*chart.y*cos(wave);
    }
    beat*=.15;
#endif
#ifdef LOACH
    float wave=motor.x-t*9.6;
    p.z+=.072*t*sin(wave);
    n.x+=n.z*.072*(sin(wave)-9.6*t*cos(wave));
#endif
    // Give the tail its own travel while the skull holds its heading.
    // Fin tips trail the body wave, with zero offset at the attachment.
    float spine=max(0.,t-.16)/.84;
    float fin=(segment==3. || segment==4.)?clamp(chart.y,0.,1.):0.;
    a-=.32*fin*fin;
    p.z+=spine*spine*(beat*sin(a)+bend);
    n.x+=n.z*spine*((2./.84)*(beat*sin(a)+bend)-spine*5.6*beat*cos(a));
#ifdef INVERTED
    // Rotate around the long axis, keeping the mouth facing forward.
    p.yz=-p.yz;n.yz=-n.yz;
#endif
    worldNormal=normalize(rotateBody(n));
    worldPoint=anchor.xyz+rotateBody(p)*anchor.w;
    gl_Position=projection_matrix*view_matrix*vec4(worldPoint,1.);
}
