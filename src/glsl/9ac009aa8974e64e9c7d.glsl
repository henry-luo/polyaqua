out vec3 rest,worldPoint,worldNormal,pigment;
out vec2 chart;
flat out float region;
flat out float opacity;
vec3 rotateBody(vec3 p){return p+2.*cross(heading.xyz,cross(heading.xyz,p)+heading.w*p);}
void main(){
    vec3 p=position;
    rest=p;
    chart=uv;
    pigment=color.rgb;
    opacity=motor.w;
    region=abs(segment);
    if(region>=11.){
        float phase=motor.x*2.+(region-10.)*3.14159;
        p.z+=motor.y*.04*sin(phase);
    }
    if(region>.5 && region<4.5){
        float phase=motor.x*2.+region*3.14159;
        float stride=smoothstep(.145,.46,abs(p.z))*motor.y;
        p.z+=stride*.04*sin(phase);
        p.y+=stride*.036*max(0.,cos(phase)*sign(segment));
    }
#ifdef NERITE
    if(region==6.)p.yz+=smoothstep(.39,.69,p.x)*.036*vec2(sin(motor.x+5.*p.x),cos(motor.x+sign(p.z)));
    if(region==0.)p.x+=.006*sin(motor.x+25.*p.x);
#else
    if(region==6.)p.z+=.004*sin(motor.x*1.9+10.*p.x);
#endif
    worldPoint=anchor.xyz+rotateBody(p)*anchor.w;
    worldNormal=rotateBody(normal);
    gl_Position=projection_matrix*view_matrix*vec4(worldPoint,1.);
}
