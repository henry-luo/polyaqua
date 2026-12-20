uniform float seconds,shellHeight;
out vec3 rest,worldPoint,worldNormal;
out vec2 chart;
flat out float region,opacity;
void main(){
    mat4 model=model_matrix*instance_matrix;
    rest=position/shellHeight;
    region=segment;opacity=1.;chart=(uv-.012)/.476;
    float time=seconds*.261799388+dot(model[3].xz,vec2(13.,8.));
    float pulse=.5+.5*cos(time*3.);
    vec3 p=rest;
#if defined(MAXIMA_CLAM) || defined(FLUTED_CLAM)
    p.z*=1.-.11*pulse*p.y;
    if(segment==1.)p.y+=.019*sin(3.14159*chart.y)*sin(time*4.+p.x*11.);
#else
#ifdef GREAT_SCALLOP
    float arm=clamp(.5+.235*p.z,0.,1.);
#else
    float arm=clamp(.5-.29*p.x,0.,1.);
#endif
    float weight=segment==2.?0.:segment==1.?chart.y:segment==0.?1.:.76;
    p.y-=arm*pulse*.098*weight;
    if(segment==3.)p.x+=.034*chart.y*sin(8.*time+23.*p.z);
#endif
    worldPoint=(model*vec4(p*shellHeight,1.)).xyz;
    worldNormal=normalize(transpose(inverse(mat3(model)))*normal);
    gl_Position=projection_matrix*view_matrix*vec4(worldPoint,1.);
}
