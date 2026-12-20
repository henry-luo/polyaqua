#ifdef GIANT
uniform sampler2D kelpTissue;
#endif
in vec3 aquaNormal, aquaWorld;
in vec4 paint, fibre, blade;
in float tone;
void main(){
    vec3 v=normalize(camera_position-aquaWorld),n=normalize(aquaNormal);
    if(dot(n,v)<0.)n=-n;
    vec3 sun=normalize(scene_sun);
    float thin=.42;
    vec3 pigment=paint.rgb*mix(vec3(.94,.96,.92),vec3(1.1,1.02,.96),tone);
#ifdef GIANT
    // Serenity tissue-data.js uses metric coordinates and an inverted V.
    vec2 at=(vec2(blade.w,fibre.z)+vec2(.157,.211)*fibre.w)/vec2(.8,-.4);
    vec4 t=texture(kelpTissue,at);
    float sheet=smoothstep(.7,.95,fibre.y)*smoothstep(.02,.12,blade.w);
    float station=blade.w/.026+sign(blade.y)*.37+fibre.w;
    float resolved=smoothstep(1.4,3.,.0044/max(fwidth(blade.w),.000001));
    float edge=(1.-abs(blade.y))*abs(fibre.z)/max(abs(blade.y),.05);
    if(edge<.007*sheet*resolved*(.5+.5*cos(station*6.283)))discard;
    vec3 tangent=normalize(cross(n,abs(n.y)<.92?vec3(0.,1.,0.):vec3(1.,0.,0.)));
    vec3 slope=mat3(tangent,cross(n,tangent),n)*vec3((t.xy*2.-1.)*1.25,0.);
    n=normalize(n+slope*sheet*.58);
    pigment*=mix(1.,clamp(1.48-t.w*1.32,.52,1.28),sheet);
    thin=sheet*paint.w;
#else
#ifdef URCHIN
    thin=.04;
    pigment*=.85+.24*blade.y+.08*cos(42.*blade.y);
#else
    pigment*=.86+.19*blade.y+.14*blade.z;
#endif
#endif
    float rim=pow(1.-abs(dot(n,v)),3.);
    float gloss=pow(max(0.,dot(n,normalize(v+sun))),38.);
    vec3 radiance=pigment*(.54+.21*n.y+.78*max(0.,dot(n,sun))+
                   thin*(1.18*max(0.,dot(-n,sun))+.45*rim));
    fragment_color=vec4(radiance+vec3(.2,.23,.18)*gloss+.042*rim,1.);
}
