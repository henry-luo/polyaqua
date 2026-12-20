in vec3 scWorld, scNormal, scColor, scLocal;
in vec2 scUV;
in float scFinish, scFade;
uniform float habit;
float grain(vec3 p){
    p=fract(p*.1031);
    p+=dot(p,p.zyx+31.32);
    return fract((p.x+p.y)*p.z);
}
float materialNoise(vec3 p){
    vec3 a=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    vec3 x=vec3(1.,0.,0.),y=x.yxz,z=x.zyx;
    return mix(mix(mix(grain(a),grain(a+x),f.x),mix(grain(a+y),grain(a+x+y),f.x),f.y),
        mix(mix(grain(a+z),grain(a+z+x),f.x),mix(grain(a+y+z),grain(a+1.),f.x),f.y),f.z);
}
void main(){
    vec3 n=normalize(scNormal), v=normalize(camera_position-scWorld);
    if(dot(n,v)<0.) n=-n;
    float rim=pow(1.-max(0.,dot(v,n)),3.);
    vec3 p=scLocal, c=scColor;
    vec2 uv=scUV;
    float patina=materialNoise(p*6.)*.61+materialNoise(p*24.)*.39;
    float fine=materialNoise(p*153.);
    float relief=0., rough=.74, metal=0.;
    int k=int(scFinish+.5);
    if(habit>0. || k==2){
        // Central rib, oblique secondary veins and tiny mottled cells.
        float u=abs(2.*(uv.x-(uv.x>1.?1.05042:0.))-1.);
        float rib=1.-smoothstep(.009,.044,u);
        float branch=abs(fract(10.*uv.y-u*(1.65+.36*u)+.5)-.5);
        float veins=rib+.48*(1.-smoothstep(.008,.058,branch))*(1.-u);
        c*=.81+.19*patina+.16*fine;
        if(uv.x>1. && uv.y<1.){
            c+=vec3(.108,.104,.036)*veins;
            relief=.28*veins;
        }
        if(k==2){
            if(patina>.748 && fine>.49)discard;
            c*=mix(vec3(.45,.22,.12),vec3(1.18),smoothstep(.23,.62,patina));
        }
    } else if(k==1 || k==3){
        float rings=uv.x*38.+.73*sin(uv.y*7.+p.x*1.8)+.46*patina;
        float streak=materialNoise(vec3(rings,uv.y*6.,.31));
        float crack=smoothstep(.55,.78,streak);
        relief=.43*streak+.22*fine-.55*crack;
        float fibre=materialNoise(vec3(rings*7.,uv.y*24.,.72));
        float fissure=1.-smoothstep(.019,.092,abs(fract(rings*1.9+.22*fibre)-.5));
        float edge=smoothstep(.63,.84,fibre)*(.35+.65*streak);
        relief+=.31*fibre-.51*fissure;
        c*=.36+.37*streak+.65*fibre+.45*fine+.21*patina-.73*crack-.34*fissure;
        c+=vec3(.017,.009,.005)*edge;
        c=mix(c,c*vec3(.57,1.13,.54),smoothstep(.58,.76,patina));
    } else if(k==4 || k==5){
        float pit=smoothstep(.36,.65,fine);
        relief=k==4?.22*pit:pit;
        c*=k==4?.77+.23*pit+.16*patina:.43+.77*pit+.27*patina;
    } else if(k==7){
        metal=.76; rough=.28; c*=.84+.24*fine;
    } else if(k==9 || k==10 || k==11){
        float stain=smoothstep(.44,.73,patina+.18*(fine-.5));
        relief=.52*fine+.44*patina;
        c*=.8+.32*fine;
        if(k==11){
            vec2 wall=vec2(7.7*(p.x+p.z),17.*p.y);
            wall.x+=.5*mod(floor(wall.y),2.);
            vec2 seam=abs(fract(wall)-.5);
            float mortar=smoothstep(.414,.49,max(seam.x,seam.y));
            c*=1.-.58*mortar; relief-=.43*mortar;
        }
        float coat=k==9?smoothstep(.024,.145,c.r):1.;
        c=mix(c,k==10?vec3(.241,.076,.03):vec3(.06,.079,.032),.61*stain*coat);
        if(k==9)c*=vec3(.84,1.18,1.35);
        if(k==10)metal=.54*(1.-stain);
    } else {
        rough=.41;
        if(k==0 && habit==0.)c=mix(c*2.4,c,smoothstep(.06,.2,max(c.r,max(c.g,c.b))));
    }
    // Screen-space height gradient in the local tangent plane.
    vec3 dx=dFdx(scLocal),dy=dFdy(scLocal);
    vec3 r=cross(dy,n),s=cross(n,dx);
    float det=dot(dx,r);
    vec3 g=sign(det)*(dFdx(relief)*r+dFdy(relief)*s);
    n=normalize(n-.0028*g/max(abs(det),1.e-8));
    vec3 l=normalize(scene_sun),h=normalize(l+v);
    float nl=max(0.,dot(n,l)),nh=max(0.,dot(n,h)),nv=max(.001,dot(n,v));
    float a=rough*rough;
    float f=nh*nh*(a*a-1.)+1.;
    float D=a*a/(3.14159*f*f);
    float b=(rough+1.)*(rough+1.)/8.;
    vec3 F=mix(vec3(.039),c,metal);
    F+=(1.-F)*pow(1.-max(0.,dot(v,h)),5.);
    vec3 spec=D*F*.25/((nl*(1.-b)+b)*(nv*(1.-b)+b));
    float fill=.55+.18*n.y+.19*patina;
    if(k==1)c*=vec3(1.59,2.29,2.78);
    vec3 lit=c*(fill+.74*nl)*(1.-metal*.5)+nl*spec+rim*(.04+.12*metal);
    if(habit>0.)lit+=.37*c*(1.-nl);
    if(k==8)lit=c*1.75;
    float opacity=1.;
    if(k==6 || k==12 || k==13){
        vec3 refl=reflect(-v,n);
        float strip=pow(abs(refl.x),25.)+.65*pow(abs(refl.y),38.);
        lit=mix(vec3(.012,.043,.068),vec3(.68,.85,.918),.043+rim)+vec3(strip+.58*pow(nh,67.));
        opacity=scFade*clamp((k==6?.067:.26)+.85*rim+.52*strip+.53*pow(nh,40.),0.,1.);
    }
    fragment_color=vec4(lit,opacity);
}
