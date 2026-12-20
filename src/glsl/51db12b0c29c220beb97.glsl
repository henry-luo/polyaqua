out vec3 aquaNormal,aquaWorld,aquaTint;
out vec2 aquaUV;
out float aquaAlpha;
vec3 turn(vec3 p){return p+2.*cross(heading.xyz,cross(heading.xyz,p)+heading.w*p);}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
void main(){
    vec3 p=position,n=normal;
    float side=sign(p.z),phase=motor.x-.91*abs(p.z);
    float front=max(segment,0.),rear=max(-segment,0.);
    float drive=sin(phase)+.21*sin(phase*2.);
    // Broad downstroke, feathered recovery and smaller steering kicks.
    vec3 joint=vec3(front>0.?.198:-.283,-.038,side*.086);
    mat2 sweep=rot(side*(front*(.46-.41*cos(phase))+.18*rear*cos(phase+.72)));
    mat2 flap=rot(side*(front*(.14+.76*drive)+.29*rear*sin(phase+.72)));
    p-=joint;
    p.xz=sweep*p.xz;n.xz=sweep*n.xz;
    p.yz=flap*p.yz;n.yz=flap*n.yz;
    p+=joint;
    aquaNormal=turn(n);aquaTint=mix(vec3(1.),vec3(.63,.93,1.07),max(front,rear));aquaUV=uv;aquaAlpha=motor.w;
    aquaWorld=anchor.xyz+turn(p)*anchor.w;
    gl_Position=projection_matrix*view_matrix*vec4(aquaWorld,1.);
}
