uniform vec4 bodyInfo;
uniform vec3 envelope;
out vec3 aquaNormal, aquaWorld, aquaTint;
out vec2 aquaUV;
out float aquaAlpha;
vec3 rotateBody(vec3 v){
    return v+2.*cross(heading.xyz,cross(heading.xyz,v)+heading.w*v);
}
void main(){
    vec3 p=position,n=normal;
    float size=bodyInfo.y, along=clamp((bodyInfo.x-p.x)/size,0.,1.);
    float k=6.283185/max(.1,bodyInfo.z);
    float phase=motor.x-along*k;
    float strength=bodyInfo.w*(.37+.63*clamp(motor.y,0.,1.6));
    // Keep the skull stable. Blend into the species envelope behind the gills.
    float u=clamp((along-.14)/.32,0.,1.);
    float weight=u*u*(3.-2.*u);
    float env=max(0.,dot(envelope,vec3(1.,along,along*along)));
    float amp=env*weight;
    float gradient=(env>0.?weight*(envelope.y+2.*envelope.z*along):0.)+env*(6./.32)*u*(1.-u);
    float bend=clamp(motor.z,-1.,1.);
    // Pectorals have a local hinge. The packed pivot stores the side before height.
    if(abs(FIN.x-4.)<.5){
        vec3 v=p-PIV.xzy;
        float a=-sign(p.z)*FIN.y*(.14+.21*sin(motor.x*1.4));
        mat2 paddle=mat2(cos(a),sin(a),-sin(a),cos(a));
        p.xz=paddle*v.xz+PIV.xy;
        n.xz=paddle*n.xz;
    }
    // The turn is independent of tailbeat phase. Follow the displaced
    // tangent with the normal, including through the head/body transition.
    float spine=max(0.,along-.18);
    float slope=strength*(gradient*sin(phase)-amp*k*cos(phase));
    p.z+=size*strength*amp*sin(phase);
    n.x+=n.z*slope;
#ifdef FLAT_BODY
    // The gallery stores these dorsal views in XY with the eyes on -Z.
    // Wave the wings or fin fringe before laying the animal horizontally.
    float span=abs(p.y)/size;
#ifdef RAY_DISC
    float stroke=motor.x-7.*along-3.*span;
    p.z+=size*.53*span*span*sin(stroke);
    n.y-=sign(p.y)*n.z*.53*span*(2.*sin(stroke)-3.*span*cos(stroke));
    n.x-=n.z*3.71*span*span*cos(stroke);
#else
    float edge=smoothstep(.17,.265,span);
    p.z+=size*.016*edge*sin(2.*motor.x-13.*along);
#endif
    p=vec3(p.x,-p.z,p.y);
    n=vec3(n.x,-n.z,n.y);
#endif
#ifdef DORSAL_FLUTTER
    // FLUTTER.xy runs from root to edge and from crown to tail.
    float wave=motor.x*7.-FLUTTER.y*11.;
    p.z+=size*.029*FLUTTER.x*sin(wave);
    n.x+=n.z*.4*FLUTTER.x*sin(wave);
    p.z+=size*.037*smoothstep(.1,.48,-p.y/size)*sin(motor.x+5.*p.y/size);
#endif
    // Apply yaw in tank coordinates even for dorsal-view meshes.
    p.z+=size*.16*bend*spine*spine;
    n.x+=n.z*.32*bend*spine;
    vec4 w=vec4(anchor.xyz+rotateBody(p)*(anchor.w/size),1.);
    aquaWorld=w.xyz;
    aquaNormal=normalize(rotateBody(n));
    aquaTint=vec3(1.);
    aquaUV=uv;
    aquaAlpha=motor.w;
    gl_Position=projection_matrix*view_matrix*w;
}
