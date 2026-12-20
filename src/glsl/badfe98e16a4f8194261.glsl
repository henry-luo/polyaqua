out vec3 rest,worldPoint,worldNormal;
out vec2 chart;
flat out float region,opacity;
vec3 turn(vec3 p){return p+2.*cross(heading.xyz,cross(heading.xyz,p)+heading.w*p);}
void main(){
    vec3 p=position,n=normal;
    rest=p; region=segment; opacity=motor.w; chart=(uv-.012)/.476;
    float ph=motor.x,side=sign(p.z),t=chart.y;
    if(segment>=9.&&segment<10.){
        float stride=ph*4.+(segment-9.)*25.133+side*1.571;
        p.xy+=motor.y*t*t*vec2(.042*cos(stride),.039*max(0.,sin(stride)));
    }
    if(segment==5.)p.yz+=t*t*vec2(.063*cos(ph+side),.053*sin(ph*2.+p.y*17.));
    if(segment==7.)p.z+=t*.012*sin(ph*7.+p.x*55.);
#ifdef BAMBOO_SHRIMP
    if(segment==3.||segment==4.){
        float reach=segment==4.?1.:t*t;
        float a=reach*(.32+.38*sin(ph*3.+side*1.57));
        p.xy=vec2(.231,-.047)+mat2(cos(a),sin(a),-sin(a),cos(a))*(p.xy-vec2(.231,-.047));
    }
#elif defined(CORAL_SHRIMP)
    if(segment==3.)p.y+=.033*smoothstep(.108,.317,abs(p.z))*sin(ph+side);
#elif defined(ANEMONE_SHRIMP)
    if(segment==1.||segment==2.||segment==7.){
        float a=.35*smoothstep(.021,.344,p.y)*sin(3.*ph);
        p.yz=mat2(cos(a),sin(a),-sin(a),cos(a))*p.yz;
    }
#endif
    worldPoint=anchor.xyz+turn(p)*anchor.w;
    worldNormal=turn(n);
    gl_Position=projection_matrix*view_matrix*vec4(worldPoint,1.);
}
