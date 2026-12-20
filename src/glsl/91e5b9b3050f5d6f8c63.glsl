out vec3 rest,worldPoint,worldNormal;
out vec2 chart;
flat out float region,opacity;
vec3 turn(vec3 p){return p+2.*cross(heading.xyz,cross(heading.xyz,p)+heading.w*p);}
void main(){
    vec3 p=position,n=normal;
    rest=p; region=segment; opacity=motor.w; chart=(uv-.012)/.476;
    float phase=motor.x,side=sign(p.z),t=chart.y;
    float tail=max(0.,.19-p.x);
    float wave=phase-5.*tail;
#ifdef URCHIN
    if(segment>=1.&&segment<3.){
        float wavelet=phase*4.+19.*fract(segment);
        p.xz+=t*t*vec2(.008*sin(wavelet),.007*cos(wavelet));
    }
#elif defined(AXOLOTL)
    if(segment==2.||segment==3.)p.z+=side*.018*smoothstep(.02,.17,p.y)*sin(phase*2.+p.x*27.);
    if(segment==4.||segment==5.){
        float stepAngle=phase*3.+side*1.57+segment*3.14;
        float foot=motor.y*smoothstep(.07,.18,abs(p.z));
        p.xy+=foot*vec2(.033*cos(stepAngle),.022*max(0.,sin(stepAngle)));
    }
    p.z+=tail*tail*.19*sin(wave);
#elif defined(DWARF_FROG)
    if(segment==5.){
        float kick=smoothstep(.02,.32,-p.x)*smoothstep(.06,.14,abs(p.z));
        p.x+=kick*.131*(.5+.5*sin(phase*1.8));
        p.z+=kick*side*.077*cos(phase*1.8);
    }
    if(segment==4.)p.y+=.042*sin(phase*1.8)*smoothstep(.12,.24,abs(p.z));
#elif defined(RED_CRAYFISH) || defined(AMERICAN_LOBSTER) || defined(SPINY_LOBSTER) || defined(CLEANER_SHRIMP)
    if(segment>=9.&&segment<10.){
        float stride=phase*4.+(segment-9.)*25.133+side*1.571;
        p.xy+=motor.y*t*t*vec2(.047*cos(stride),.043*max(0.,sin(stride)));
    }
    if(segment==5.)p.yz+=t*t*vec2(.053*cos(phase+side),.071*sin(phase));
    if(segment==7.)p.z+=t*.014*sin(phase*7.+p.x*124.);
    if(segment==3.||segment==4.||segment==6.)p.y+=.013*smoothstep(.11,.38,p.x)*sin(phase+side);
#elif defined(NAUTILUS)
    if(segment==3.)p.yz+=.022*t*t*vec2(sin(phase*3.+22.*p.z),cos(phase+24.*p.y));
#elif defined(GIANT_CUCUMBER) || defined(PINEAPPLE_CUCUMBER)
    if(segment!=8.){
        p.x+=.013*sin(4.*phase+11.*p.x);
        p.y+=.006*smoothstep(-.08,.04,p.y)*cos(4.*phase+11.*p.x);
    }
#endif
    worldPoint=anchor.xyz+turn(p)*anchor.w;
    worldNormal=turn(n);
    gl_Position=projection_matrix*view_matrix*vec4(worldPoint,1.);
}
