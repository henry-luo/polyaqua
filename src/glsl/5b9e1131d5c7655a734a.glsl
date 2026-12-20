uniform vec3 plantFlow;
uniform vec2 plantRange;
uniform float seconds;
out vec3 aquaNormal, aquaWorld, aquaTint;
out vec2 aquaUV;
out float aquaAlpha;
void main(){
    mat4 transform=model_matrix*instance_matrix;
    vec4 p=transform*vec4(position,1.);
#ifdef SPONGE
    // Slow, shallow contractions. Leave the attachment surface fixed.
    float tissue=smoothstep(.17,.95,position.y/plantRange.y);
    float pulse=sin(seconds*.785398163+dot(position.xz,vec2(5.,3.))/plantRange.y);
    p.xyz+=mat3(transform)*vec3(position.x,0.,position.z)*(.019*tissue*pulse);
#endif
#ifdef SWAY
    float height=clamp((position.y-plantRange.x)/plantRange.y,0.,1.);
    float angle=seconds*1.832595715+dot(transform[3].xz,vec2(13.,8.));
#ifdef LEAF
    angle+=leafa.w*3.14;
#endif
#ifdef STEM
    angle+=dot(stema,vec3(5.,2.,4.));
#endif
    float offset=height*clamp(sway,0.,1.)*plantRange.y*length(transform[1].xyz);
    p.xz+=plantFlow.xz*offset*(3.2+2.6*sin(angle+height*2.));
#endif
    aquaWorld=p.xyz;
    aquaNormal=normalize(transpose(inverse(mat3(transform)))*normal);
#ifdef TINT
    aquaTint=color.rgb;
#else
    aquaTint=vec3(1.);
#endif
    aquaUV=uv;
    aquaAlpha=1.;
    gl_Position=projection_matrix*view_matrix*p;
}
