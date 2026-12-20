// +X is forward, +Y dorsal. Use the undeformed coordinates for pigmentation
// and joint weights so both mesh levels follow the same stroke.
uniform vec4 stroke;
out vec3 rest,worldPoint,worldNormal;
out vec2 chart;
flat out float region,opacity;

vec3 turn(vec3 p){return p+2.*cross(heading.xyz,cross(heading.xyz,p)+heading.w*p);}
void joint(inout vec2 p,inout vec2 n,vec2 pivot,float angle){
    float c=cos(angle),s=sin(angle);
    mat2 r=mat2(c,s,-s,c);
    p=pivot+r*(p-pivot);
    n=r*n;
}
// Apply distal joints first. The body and tail share weights along the
// spine, including the overlap where the flukes join the peduncle.
void spine(inout vec2 p,inout vec2 n,float x,float angle,float radius){
    joint(p,n,vec2(x,0.),angle*(1.-smoothstep(x-radius,x+radius,rest.x)));
}
void main(){
    vec3 p=position,n=normal;
    rest=position; region=segment; opacity=motor.w; chart=(uv-.012)/.476;
    float phase=motor.x, side=sign(rest.z);
    float effort=clamp(.28+.72*motor.y,.38,1.25);
    float bend=clamp(motor.z,-2.5,2.5);
    float drive=stroke.x*effort,hip=stroke.y,tail=stroke.z,lag=stroke.w;
    float mid=mix(hip,tail,.43),base=mix(hip,tail,.77);
    float up=sin(phase),down=sin(phase-lag);
    float pitch=cos(phase-lag);

#if defined(SEA_LION)
    // Sweep forward and out, pull down and in, then glide with flippers
    // swept back. The broad flippers rotate about the two shoulder sockets.
    if(segment==4.){
        float cycle=fract(phase/6.2831853);
        float reach=smoothstep(.04,.41,cycle)-smoothstep(.41,.66,cycle);
        float pull=smoothstep(.37,.57,cycle)-smoothstep(.57,.84,cycle);
        float weight=smoothstep(.047,.105,abs(rest.z));
        joint(p.xz,n.xz,vec2(.166,side*.049),
              side*weight*(.28-.98*reach+.25*pull)*effort);
        joint(p.yz,n.yz,vec2(-.027,side*.049),
              side*weight*(.59*reach-.73*pull+.058*side*bend)*effort);
    }
    spine(p.xy,n.xy,hip,.092*drive*up,.16);
    spine(p.xy,n.xy,base,.19*drive*down,.085);
#elif defined(HARBOR_SEAL)
    // True seals flex the pelvis laterally and feather the paired hind feet.
    if(segment==2.){
        float foot=1.-smoothstep(-.42,-.32,rest.x);
        joint(p.yz,n.yz,vec2(.009,side*.028),foot*(side*.72+.52*pitch)*effort);
        joint(p.xz,n.xz,vec2(tail,side*.025),foot*.42*pitch*effort);
    }
    spine(p.xz,n.xz,mid,.33*drive*sin(phase-lag*.64),.11);
    spine(p.xz,n.xz,hip,.17*drive*up,.15);
    joint(p.xz,n.xz,vec2(.13,0.),-.035*up*drive);
#elif defined(SEA_OTTER)
    // The webbed hind feet kick together during submerged swimming.
    if(segment==2.){
        spine(p.xy,n.xy,tail,.36*pitch*drive,.068);
        spine(p.xz,n.xz,tail,-side*.14*down*drive,.08);
    }else if(segment==0.){
        spine(p.xy,n.xy,-.318,.23*drive*down,.09);
    }
    spine(p.xy,n.xy,mid,.25*drive*sin(phase-.83),.082);
    spine(p.xy,n.xy,hip,.149*drive*up,.13);
#else
    // Vertical strokes. The foil changes pitch as the tail stock changes
    // direction. The manatee's broad round paddle flexes over a longer arc.
    if(segment!=4.){
#ifdef MANATEE
        spine(p.xy,n.xy,tail,.23*drive*sin(phase-lag-.92),.128);
#else
        spine(p.xy,n.xy,tail,drive*(.42*pitch-.31*down-.105*up),.052);
#endif
        spine(p.xy,n.xy,base,.205*drive*down,.096);
        spine(p.xy,n.xy,mid,.176*drive*sin(phase-.52*lag),.122);
        spine(p.xy,n.xy,hip,.102*drive*up,.135);
    }
    // The head counter-pitches slightly. Pectorals trim and steer rather
    // than following the tail through its entire excursion.
    joint(p.xy,n.xy,vec2(.10,0.),-.027*up*drive);
    if(segment==4.){
        float weight=smoothstep(.06,.15,abs(rest.z));
        joint(p.yz,n.yz,vec2(-.046,.057*side),
              weight*(side*.108*sin(phase-.53)+.057*bend));
    }
#endif
    // Curve through a horizontal turn and bank toward its inside.
    if(segment!=4.)spine(p.xz,n.xz,-.055,.124*bend,.15);
    joint(p.yz,n.yz,vec2(0.),-.094*bend);
    worldPoint=anchor.xyz+turn(p)*anchor.w;
    worldNormal=turn(n);
    gl_Position=projection_matrix*view_matrix*vec4(worldPoint,1.);
}
