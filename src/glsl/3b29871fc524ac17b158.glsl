uniform vec4 limits;
uniform vec2 flow;
uniform float phase;
#ifdef MARINE
uniform vec2 tankFlow;
#define PHASE_UNITS 1000.
vec3 tankWave(vec3 v) {
    vec2 axis=normalize((transpose(mat3(model_matrix))*vec3(tankFlow.x,0.,tankFlow.y)).xz);
    return vec3(axis.x*v.x-axis.y*v.z,v.y,axis.y*v.x+axis.x*v.z);
}
#else
#define PHASE_UNITS 1.
#define tankWave(v) (v)
#endif
out vec3 rest, world, tissueNormal, pigment;
#if defined(SERIATOPORA) || defined(BAKED_CUPS) || defined(CHANNELS)
out vec2 cupUV;
#endif
#ifdef TENTACLES
uniform vec2 socket; // local radius and elevation of the tentacle roots

// Integrate a turning tangent along a circular arc. The cross section and
// normal turn through the full angle, the centreline through half of it.
void flexArc(vec3 turn, vec3 along, inout vec3 delta, inout vec3 n) {
    float angle=max(length(turn),.0001);
    vec3 k=turn/angle;
    float s=sin(angle), c=1.-cos(angle);
    vec3 side=delta-along;
    vec3 v=cross(k,along);
    delta+=v*(c/angle)+cross(k,v)*(1.-s/angle);
    delta+=cross(k,s*side+c*cross(k,side));
    n+=cross(k,s*n+c*cross(k,n));
}

vec3 water(float clock, float offset) {
    vec3 wave=sin(vec3(4.,7.,5.)*clock+vec3(-offset,.78*offset,.7-offset));
    return tankWave(vec3(.76*wave.x+.22*wave.y,.13*wave.y,.47*wave.z-.18*wave.x));
}

vec3 polyp(mat3 frame, vec3 origin, inout vec3 n) {
    vec3 axis=normalize(frame[1]);
    vec3 base=origin/limits.x;
    // One tide shared by neighbours. Small eddies vary per polyp, even
    // when two instances use the same mesh. All periods divide 24 seconds.
    float offset=dot(base,vec3(.026,.012,.019))+.17*mod(limits.w,37.);
    float seed=dot(base,vec3(.47,.19,-.31));
#ifdef REEF
    offset+=dot(model_matrix[3].xz,vec2(.0011,.0007))*PHASE_UNITS;
#endif
    float h=uv.x>=0. ? 1. : clamp(position.y/socket.y,0.,1.);
    float delay=phase-.07*sin(seed)-.09*h;
    vec3 tide=water(delay,offset)+.21*sin(phase*vec3(6.,5.,8.)+seed+vec3(.2,1.7,3.1));
    vec3 delta=frame*position;
    if (uv.x>=0.) {
        // The bend travels out from each socket. Radial curl and lateral
        // flutter have different phases on adjacent arms of the same cup.
        float t=uv.x, a=uv.y;
        vec3 radial=frame*vec3(cos(a),0.,sin(a));
        vec3 root=radial*socket.x+frame[1]*socket.y;
        radial=normalize(radial);
        float lag=t*(.10+.035*sin(5.*a+seed));
        vec3 ripple=sin(vec3(8.,11.,13.)*(delay-lag)+
                        vec3(3.,7.,-5.)*a+vec3(seed,-seed,offset));
        vec3 drag=.65*water(delay-lag,offset)+radial*(.34*ripple.x+.19*ripple.y)
                  +cross(axis,radial)*(.22*ripple.z);
        vec3 arm=delta-root;
#ifdef PULSING
        float pulse=smoothstep(-.2,.97,sin(phase*12.+1.3*sin(seed)+offset*.14));
        flexArc(cross(radial,axis)*(pulse*2.25*t),arm,arm,n);
#endif
        flexArc(cross(axis,drag)*(flow.x*t),arm,arm,n);
        delta=root+arm;
    }
    // The mouth, rim and all sockets ride the same end of the curved stalk.
    flexArc(cross(axis,tide)*(flow.y*h),frame[1]*(h*socket.y),delta,n);
    return origin+delta;
}
#endif
void main() {
#if defined(SERIATOPORA) || defined(BAKED_CUPS) || defined(CHANNELS)
    cupUV=uv;
#endif
#ifdef REEF
    mat4 transform=instance_matrix;
    float currentOffset=dot(model_matrix[3].xz,vec2(.0011,.0007))*PHASE_UNITS;
#else
    mat4 transform = model_matrix * instance_matrix;
#endif
    vec4 p = transform * vec4(position,1.);
    mat3 frame = mat3(transform);
    vec3 scale2 = vec3(dot(frame[0],frame[0]),dot(frame[1],frame[1]),dot(frame[2],frame[2]));
    #ifdef CORAL_V2
    // The growth envelope may include shear, so use the full cofactor.
    vec3 n=normalize(mat3(cross(frame[1],frame[2]),cross(frame[2],frame[0]),cross(frame[0],frame[1]))*normal);
#else
    vec3 n=normalize(frame*(normal/max(scale2,vec3(1e-10))));
#endif
    rest=p.xyz/limits.x;
#ifdef TENTACLES
#ifndef PULSING
    if (flow.x>0.)
#endif
        p.xyz=polyp(frame,transform[3].xyz,n);
#else
    // Smooth travelling surge, with a cross-current at a different period.
    // Integer harmonics return to exactly the same pose at the clip seam.
    float offset=dot(rest,vec3(.013,.008,.007))+.17*mod(limits.w,37.);
#ifdef REEF
    offset+=currentOffset;
#endif
    vec3 wave=vec3(4.,7.,5.)*phase+vec3(-offset,offset*.78,.7-offset);
    vec3 swell=sin(wave);
    vec3 drift=tankWave(vec3(.81*swell.x+.24*swell.y,0.,.40*swell.z-.18*swell.x));
    float height=max(0.,rest.y-5.);
    float amount=flow.x*height*height/(height+22.);
    vec3 shift=drift*amount;
    // Transform normals by the inverse transpose of the vertical shear.
    float slope=flow.x*(1.-484./((height+22.)*(height+22.)));
    n.y-=slope*dot(drift,n);
    if (limits.z>.5) {
        // Soft tissue bends from the attachment point in each polyp's
        // own frame. Side-facing polyps flex across their growth axis.
        float h=max(0.,position.y);
        float span=sqrt(scale2.y)/limits.x;
        vec3 axis=normalize(frame[1]);
        vec3 pulse=drift+vec3(.19,0.,.14)*sin(9.*phase-offset*2.4-.61*h);
        vec3 bend=pulse-axis*dot(axis,pulse);
        float flex=flow.y*h/(h+.86);
        shift+=span*h*flex*bend;
        n-=axis*(flex*(1.+.86/(h+.86))*dot(n,bend));
    }
    p.xyz+=shift*limits.x;
#endif
#ifdef REEF
    p=model_matrix*p;
    n=mat3(model_matrix)*n;
#endif
    tissueNormal=normalize(n);
    world = p.xyz;
    pigment = color.rgb;
    gl_Position = projection_matrix * view_matrix * p;
}
