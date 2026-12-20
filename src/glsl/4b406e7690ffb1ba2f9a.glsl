uniform vec3 albedo;
#ifdef SKIN_MAP
uniform sampler2D skinMap;
#endif
#ifdef SKIN_NORMAL
uniform sampler2D normalMap;
#endif
in vec3 aquaNormal, aquaWorld, aquaTint;
in vec2 aquaUV;
in float aquaAlpha;
void main(){
    vec4 base=vec4(albedo*aquaTint,aquaAlpha);
#ifdef SKIN_MAP
    base*=texture(skinMap,aquaUV);
#endif
    if(base.a<.045) discard;
    vec3 eye=normalize(camera_position-aquaWorld),n=normalize(aquaNormal);
    if(dot(n,eye)<0.) n=-n;
#ifdef SKIN_NORMAL
    vec3 dx=dFdx(aquaWorld),dy=dFdy(aquaWorld);
    vec2 u=dFdx(aquaUV),v=dFdy(aquaUV);
    vec3 t=cross(dy,n)*u.x+cross(n,dx)*v.x;
    vec3 b=cross(dy,n)*u.y+cross(n,dx)*v.y;
    float s=inversesqrt(max(max(dot(t,t),dot(b,b)),1.e-16));
    n=normalize(mat3(s*t,s*b,n)*(texture(normalMap,aquaUV).xyz*2.-1.));
#endif
    vec3 sun=normalize(scene_sun);
#ifdef FISH_SKIN
    // Wet dielectric skin, GGX distribution and Schlick masking/Fresnel.
    vec3 h=normalize(sun+eye);
    float nl=max(dot(n,sun),0.), nv=max(dot(n,eye),.001), nh=max(dot(n,h),0.);
    float a2=.0256, k=.245;
    float d=1.+nh*nh*(a2-1.);
    float fresnel=.025+.975*pow(1.-clamp(dot(h,eye),0.,1.),5.);
    float spec=a2*fresnel/(12.56637*d*d*mix(nv,1.,k)*mix(nl,1.,k));
    vec3 light=base.rgb*(.74+.14*n.y+.65*nl*(1.-fresnel))+spec*nl;
#else
    float gloss=pow(max(dot(n,normalize(sun+eye)),0.),42.);
    vec3 light=base.rgb*(.80+.14*n.y+.61*max(dot(n,sun),0.))+.15*gloss;
#endif
    fragment_color=vec4(light*base.a,base.a);
}
