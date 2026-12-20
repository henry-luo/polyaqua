uniform float seconds, extent, datum, habit;
uniform vec3 localZero, flow;
out vec3 scWorld, scNormal, scColor, scLocal;
out vec2 scUV;
out float scFinish, scFade;
void main(){
    vec3 p=position, n=normal;
    scFade=1.;
    float phase=seconds*1.570796327;
    if(coating>13.5) {
        // Pump rotor spins around its bearing, independently of the cage.
        float a=phase*9.;
        mat2 spin=mat2(cos(a),sin(a),-sin(a),cos(a));
        p.xy=localZero.xy+spin*(p.xy-localZero.xy);
        n.xy=spin*n.xy;
    } else if(coating>11.5){
        float age=fract(seconds*.75+delay);
        float side=.019*sin(age*10.+delay*45.);
        p+=extent*(coating>12.5?vec3(side,.15*age,.48*age):vec3(side,.59*age,.013*sin(age*9.+delay*33.)));
        scFade=smoothstep(.0,.11,age)*(1.-smoothstep(.55,1.,age));
    }
    // For a rooted lily the placement scales the stems to the bottom.
    // Restore uniform scale above the waterline to protect the bloom.
    if(habit>2.5 && p.y>datum){
        float s=length(model_matrix[0].xyz)/length(model_matrix[1].xyz);
        p.y=datum+(p.y-datum)*s;
        n.y/=s;
    }
    vec4 world=model_matrix*vec4(p,1.);
    if(habit>0.){
        float h=(position.y-datum)/extent;
        float angle=phase+dot(model_matrix[3].xz,vec2(12.,19.));
        float wave=sin(phase*.5+position.z/extent*2.);
        float sway=habit==2.?pow(max(0.,position.y/extent),2.):max(.12,abs(h));
        float size=extent*length(model_matrix[0].xyz);
        world.xz+=size*sway*(vec2(.047*sin(angle+h*3.),.025*wave)+flow.xz*(1.2+.65*wave));
        if(habit!=2.)world.y+=.014*size*wave*smoothstep(-.76,-.07,h);
    }
    scWorld=world.xyz;
    scLocal=position/extent;
    scNormal=normalize(transpose(inverse(mat3(model_matrix)))*n);
    scColor=color.rgb;
    scUV=(uv-.012)/.476;
    scFinish=coating;
    gl_Position=projection_matrix*view_matrix*world;
}
