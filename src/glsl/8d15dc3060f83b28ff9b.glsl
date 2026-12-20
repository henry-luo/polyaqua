// Use growth coordinates on each shell, independent of the tank transform.
in vec3 aquaNormal, aquaWorld, aquaTint;
in vec2 aquaUV;
float hash(vec2 p){
    vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float grain(vec2 p){
    vec2 f=fract(p),i=floor(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float wave(float a){return cos(a)*(1.-smoothstep(1.,3.2,fwidth(a)));}
void main(){
    vec2 q=(aquaUV-.512)/.476;
    float u=q.x,t=q.y;
    vec3 eye=normalize(camera_position-aquaWorld),n=normalize(aquaNormal);
    if(dot(n,eye)<0.)n=-n;
    vec3 sun=normalize(scene_sun),h=normalize(sun+eye);
    float fine=grain(q*vec2(203.,280.))-.5;
    float form=grain(q*vec2(19.,11.))-.5;
    float accretion=t*415.+2.7*grain(q*vec2(8.,3.));
    float layers=wave(accretion)+.45*wave(accretion*1.83);
    float gloss=.14,ao=1.;
    vec3 c=aquaTint;
#ifdef SCALLOP
    float groove=wave(u*94.248+.27*sin(7.*u));
    float hair=wave(u*850.+3.*form);
    float ring=t*27.+grain(q*vec2(4.,5.));
    c=mix(c,vec3(.94,.54,.27),.115+.10*form);
    c*=vec3(1.12,1.45,1.23)*(.99+.21*form+.16*fine+.065*hair+.075*layers+.12*wave(ring));
    c*=1.-.30*smoothstep(.64,.95,t);
    c=mix(c,vec3(.9,.61,.39),.19*smoothstep(.69,.99,grain(q*vec2(46.,91.))));
    ao=.85+.11*groove+.04*hair;
    gloss=.072;
#elif defined(COCKLE)
    float rib=wave(131.947*u);
    float line=t*(139.+7.*form)+.5*wave(u*132.);
    float stria=wave(line);
    float stain=smoothstep(.28,.36,t+.018*form+.07*wave(11.*u));
    c=mix(vec3(.24,.22,.19)+.22*c,vec3(.42,.362,.268)+.78*c,stain);
    c*=1.22+.25*form+.19*fine+.16*stria+.07*layers;
    c*=1.-.26*smoothstep(.87,1.,t);
    ao=.90+.09*rib+.04*stria;
    gloss=.064;
#elif defined(MUSSEL)
    float edge=abs(sin(6.283185*u));
    float band=t+.086*cos(6.283185*u)*sin(t*3.14)+.004*form;
    float growth=.15*wave(62.*band)+.11*wave(254.*band)+.07*wave(511.*band);
    c*=1.21+growth+.21*form+.20*fine;
    float seam=smoothstep(.006,.058,edge);
    c*=.20+.80*seam;
    c+=vec3(.14,.14,.16)*exp(-85.*abs(edge-.083));
    c+=vec3(.24,.22,.20)*smoothstep(.79,.98,grain(q*vec2(43.,52.))+.29*form+.12*fine);
    c+=vec3(.062,.078,.102)*(.8+.32*form+growth);
    c+=vec3(.042,.06,.10)*pow(max(0.,reflect(-eye,n).y),3.);
    gloss=.37;
    ao=.35+.65*smoothstep(.05,.77,t);
#elif defined(TURRET)
    float whorl=cos(6.28318*u);
    float stria=wave(u*138.23)+.32*wave(u*364.4);
    c=mix(c,vec3(.946,.629,.442),.33*smoothstep(.08,.35,c.r));
    c*=1.12+.15*form+.16*fine+.087*stria+.046*wave(1380.*t+u*5.+7.*form);
    c*=vec3(1.0,.93,.93);
    c+=vec3(.137,.103,.081)*(1.-smoothstep(.0,.141,abs(whorl-.65)))*smoothstep(.11,.29,c.r);
    ao=.84+.16*whorl;
    gloss=.09;
#elif defined(COWRIE)
    if(aquaUV.x>.5 && aquaTint.r>.5){
        vec2 p=vec2((u-.5)*28.*(.66+.34*sin(t*3.14159)),t*16.);
        p+=vec2(.24*form,.048*fine)+.45*grain(p*.62);
        float mark=0.;
        for(int i=-1;i<=1;i++) for(int j=-1;j<=1;j++){
            vec2 cell=floor(p)+vec2(float(i),float(j));
            vec2 site=-.09+1.18*vec2(hash(cell),hash(cell+17.));
            float r=.235+.312*hash(cell-11.);
            float d=length((p-cell-site)*vec2(1.06,.94));
            mark=max(mark,1.-smoothstep(r*.37,r*1.61,d));
        }
        float back=1.-smoothstep(.236,.392,abs(u-.5)+.041*form);
        float tips=smoothstep(.014,.09,min(t,1.-t));
        float freckle=mark*back*tips;
        c*=1.+.086*form+.04*fine;
        c*=mix(vec3(1.),vec3(.99,.73,.456),back*tips*(.79+.32*form));
        c=mix(c,vec3(.629,.277,.087),smoothstep(.01,.61,freckle));
        c=mix(c,vec3(.183,.047,.041),smoothstep(.27,1.03,freckle-.31*form+.119*fine));
        float line=abs(u-.488-.006*sin(t*9.));
        c+=vec3(.095,.041,.016)*exp(-370.*line);
        c+=vec3(.13,.153,.178)*pow(max(0.,reflect(-eye,n).y),6.);
        ao=(.56+.44*smoothstep(.0,.104,min(u,1.-u)))*(.71+.29*smoothstep(-.82,.07,n.y));
        gloss=.87;
    }else gloss=.07;
#elif defined(SNAIL)
    float stria=t*1650.+6.*sin(6.283185*u)+.9*form;
    float band=wave(6.283185*u+.25);
    float nacre=grain(q*vec2(7.,32.));
    c*=vec3(1.036,1.005,.986)*(.988+.014*layers+.015*wave(stria)+.08*form+.081*fine);
    c+=vec3(.093,.098,.116)*nacre*smoothstep(.15,.47,c.r);
    c+=vec3(.15,.135,.126)*exp(-21.*abs(band-.545+.013*form));
    c+=vec3(.16,.21,.27)*smoothstep(.08,.37,c.r);
    c+=vec3(.045,.04,.03)*smoothstep(.65,.94,grain(q*vec2(91.,201.)));
    ao=.953+.058*band;
    gloss=.34;
#endif
    float sheen=pow(max(dot(n,h),0.),72.);
    float rim=pow(1.-max(dot(n,eye),0.),4.);
    vec3 light=vec3(.43,.47,.51)+.15*n.y+.85*max(0.,dot(n,sun));
    fragment_color=vec4(ao*(c*light+gloss*(.92+fine)*sheen+.048*rim),1.);
}
