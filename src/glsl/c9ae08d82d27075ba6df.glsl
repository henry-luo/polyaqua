uniform vec4 proportions;
out vec3 rest,worldPoint,worldNormal;
out vec2 chart;
flat out float region,opacity;
vec3 turn(vec3 p){return p+2.*cross(heading.xyz,cross(heading.xyz,p)+heading.w*p);}
// Integrate a travelling tangent angle instead of displacing the skin.
// Adjacent sections stay a fixed distance apart even at full tail stroke.
vec2 tangentAt(float t){
    float drive=.60+.37*clamp(motor.y,0.,1.5);
    float wave=motor.x-t*9.3;
#ifdef RIBBON_EEL
    wave-=t*2.4;
    drive*=1.19;
#endif
    float a=(.12+.84*smoothstep(.04,.91,t))*sin(wave)*drive+.62*motor.z*t;
    return vec2(cos(a),sin(a));
}
void main(){
    rest=position;region=segment;opacity=motor.w;chart=(uv-.012)/.476;
    float t=.5-position.x;
    vec2 axis=tangentAt(t), perp=vec2(-axis.y,axis.x);
    vec2 offset=vec2(0.);
    for(int i=0;i<12;++i)offset+=tangentAt(.5+(t-.5)*(float(i)+.5)/12.);
    vec3 p=position,n=normal;
    p.xz=offset*((.5-t)/12.)+perp*p.z;
    n.xz=axis*n.x+perp*n.z;
#if defined(DRAGON_MORAY) || defined(FANGTOOTH)
    float jaw=(segment==1.||segment==6.)?-1.:1.;
    float arch=clamp((.5-position.x)*36.,0.,3.14159);
    p.y+=jaw*.006*sin(arch);
    n.x+=jaw*.216*n.y*cos(arch)*step(t,.087);
#endif
    if(segment==1.||segment==4.||segment==6.){
        float open=.26*proportions.w*sin(motor.x+.46);
        p.y-=open*clamp(1.-t/(.51*proportions.x),0.,1.);
    }
    float lift=.028*sin(motor.x-5.3*t)+.034*exp(-t*9.);
    p.y+=lift;
    n.x-=n.y*(.148*cos(motor.x-5.3*t)+.306*exp(-t*9.));
    worldPoint=anchor.xyz+turn(p)*anchor.w;
    worldNormal=turn(n);
    gl_Position=projection_matrix*view_matrix*vec4(worldPoint,1.);
}
