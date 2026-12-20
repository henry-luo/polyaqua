// Eight flexible links with a fixed joint at the holdfast. Each link
// receives a packed XZ deflection from the fish contact solve.
uniform float seconds;
uniform vec3 plantFlow;
uniform vec2 rangeY;
out vec3 aquaNormal, aquaWorld;
out vec4 paint, fibre, blade;
out float tone;
vec2 deflection(int j){
    float a=j<4?lowerStem[j]:j<8?upperStem[j-4]:crown.x;
    return (vec2(mod(a,4096.),floor(a/4096.))-2048.)/2048.;
}
vec2 joint(int j,float phase){
    float u=float(j)*.125;
    float drag=min(1.,length(plantFlow.xz)*45.);
    return u*u*(plantFlow.xz*2.6+drag*.042*vec2(sin(phase+u*2.),cos(phase+u*1.5)))+
           deflection(j)*smoothstep(0.,.21,u);
}
void main(){
    tone=fract(crown.y);
    vec3 local=position;
    vec3 n=normalize(mat3(model_matrix)*normal);
    float h=clamp((local.y-rangeY.x)/rangeY.y,0.,1.);
    float size=rangeY.y*length(model_matrix[1].xyz);
    float phase=seconds*1.832595715+tone*6.283185;
    float u=h*8.;
    int j=min(int(floor(u)),7);
    vec2 a=joint(j,phase),b=joint(j+1,phase);
    vec2 drift=mix(a,b,u-float(j));
    vec3 at=(model_matrix*vec4(local,1.)).xyz;
#ifdef GIANT
    paint=pigment; fibre=tissue; blade=bladeUV;
    // The nine blade sections carry an additional width-preserving twist
    // around the midrib. Both levels use the original arc coordinate.
    if(blade.z>.5){
        float travel=clamp(blade.x,0.,1.)*8.;
        float i=min(floor(travel),7.);
        float pulse=phase+fibre.w*.9+h*3.;
        float curl=mix(sin(pulse-i*.38),sin(pulse-(i+1.)*.38),travel-i);
        float bend=clamp(length(plantFlow.xz)*42.+length(drift)*4.,0.,1.);
        float twist=bend*curl*blade.x*.55;
        vec2 side=normalize(vec2(n.z,-n.x)+vec2(.0001));
        at+=size*(fibre.z/rangeY.y)*(n*sin(twist)+vec3(side.x,0.,side.y)*(cos(twist)-1.));
        n=normalize(n*cos(twist)-vec3(side.x,0.,side.y)*sin(twist));
        at.y+=size*blade.x*blade.x*curl*bend*.014;
    }
#else
#ifdef DISTANT
    vec4 info=vec4(.62,seabed.y,seabed.zw);
#else
    vec4 info=detail;
#endif
    blade=info;
    fibre=vec4(0.);
#ifdef URCHIN
    paint=vec4(mix(vec3(.028,.007,.035),vec3(.26,.075,.215),info.x*.63+info.y*.37),1.);
    // Keep the rigid test in place and wave just the outer spine tips.
    float tip=smoothstep(.024,.052,length(local));
    float sweep=phase+dot(local.xz,vec2(63.,47.));
    drift=.013*tip*vec2(sin(sweep),cos(sweep));
#else
    paint=vec4(mix(vec3(.094,.008,.025),vec3(.64,.068,.115),info.x*(.42+.58*h)),1.);
    drift*=.6;
#endif
#endif
    at.xz+=drift*size;
    at.y-=size*dot(drift,drift)*.46;
    aquaWorld=at;
    aquaNormal=normalize(n-vec3(0.,dot(n.xz,b-a)*8.,0.));
    gl_Position=projection_matrix*view_matrix*vec4(at,1.);
}
