// Coordinates are in the undeformed mesh so features survive both animation
// and switches between the two tessellations.
in vec3 rest,worldPoint,worldNormal;
in vec2 chart;
flat in float region,opacity;
const vec3 ink=vec3(.014,.009,.008),bone=vec3(.94,.885,.72);
float hash3(vec3 p){
    vec3 q=fract(p*vec3(.1031,.11369,.13787));
    q+=dot(q,q.yxz+19.19);
    return fract((q.x+q.y)*q.z);
}
float mottle3(vec3 p){
    vec3 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    vec3 x=vec3(1,0,0),y=x.zxy,z=x.yzx;
    return mix(mix(mix(hash3(i),hash3(i+x),f.x),mix(hash3(i+y),hash3(i+x+y),f.x),f.y),
        mix(mix(hash3(i+z),hash3(i+x+z),f.x),mix(hash3(i+y+z),hash3(i+1.),f.x),f.y),f.z);
}
float mask(float d,float radius,float blur){
    float w=max(blur,.47*fwidth(d));
    return 1.-smoothstep(radius-w,radius+w,abs(d));
}
// Nearest and second-nearest pigment centres. Their difference gives
// irregular reticulation without a UV seam on the back or belly.
vec2 cells(vec2 q){
    vec2 id=floor(q),f=fract(q);
    float a=4.,b=4.;
    for(int i=-1;i<=1;++i)for(int j=-1;j<=1;++j){
        vec2 ij=vec2(i,j);
        vec2 o=vec2(hash3(vec3(id+ij,3.)),hash3(vec3(id+ij,61.)));
        vec2 v=ij+.135+.73*o-f;
        float d=dot(v,v);
        b=min(b,max(a,d));a=min(a,d);
    }
    return sqrt(vec2(a,b));
}
void finishSkin(vec3 c,vec3 iris,float grain,float gloss,float alpha){
    vec3 n=normalize(worldNormal),v=normalize(camera_position-worldPoint);
    if(dot(n,v)<0.)n=-n;
    vec3 l=normalize(scene_sun),h=normalize(l+v);
    if(region==10.)c=iris*(.78+.32*mottle3(rest*725.));
    if(region==11.){c=vec3(.006,.009,.013);gloss=.68;}
    float edge=pow(clamp(1.-dot(n,v),0.,1.),3.);
    float ndl=max(0.,dot(n,l));
    vec3 light=mix(vec3(.185,.231,.27),vec3(.879,.903,.928),.5+.5*n.y)+.53*ndl;
    // Ripples of light move across the back as the swimmer passes through
    // the tank. Use world coordinates for the light and rest space for skin.
    vec3 water=worldPoint*37.;
    float wave=mottle3(water+2.7*mottle3(water*.71))-.5;
    float focus=mask(wave,.029,.086)*smoothstep(.09,.92,n.y);
    vec3 skin=c*(1.+.28*grain)*light*(.974+.139*focus);
    float wet=pow(max(0.,dot(n,h)),61.)+.16*pow(max(0.,dot(n,h)),12.);
    skin+=vec3(.76,.89,1.)*(gloss*(.7+.54*grain)*wet+.152*edge);
    if(region>=10.)skin+=.73*pow(max(0.,dot(n,normalize(v+vec3(-.32,.42,0.)))),96.);
    fragment_color=vec4(skin,1.)*(alpha*opacity);
}
uniform vec4 proportions;
void main(){
    if(opacity<.01)discard;
    float t=.5-rest.x,head=t/proportions.x,y=rest.y/proportions.y,z=abs(rest.z)/proportions.z;
    float face=1.-smoothstep(.2,1.17,head);
    float flank=atan(y,max(.02,z));
    float fine=mottle3(rest*690.)-.5,grain=mottle3(rest*327.)-.5;
    float m=mottle3(rest*102.)-.5,cloud=mottle3(rest*34.)-.5;
    vec2 q=vec2(t,flank*proportions.y)+.0045*vec2(m,grain*.6+cloud);
    vec3 brown=vec3(.076,.034,.014),gold=vec3(1.,.624,.035);
    vec3 iris=vec3(.79,.407,.138);
    vec3 c=brown;
#ifdef SNOWFLAKE
    float patchDist=length(vec2(fract(q.x*10.8+.13*m+.5*step(0.,flank))-.5,(abs(flank)-.81)*.41));
    float black=mask(patchDist+.207*m+.098*grain,.272,.029);
    c=mix(bone,ink,max(black,smoothstep(.642,.76,mottle3(rest*231.)+.25*grain)));
    c=mix(c,gold,black*max(mask(patchDist,.059,.022),smoothstep(.19,.34,grain+.31*fine)));
    if(region==3.)c=gold;
    iris=gold;
#elif defined(ZEBRA_MORAY)
    float lines=fract(32.*q.x+.073*cos(flank*4.+32.*t)+.051*m);
    float stripe=mask(lines-.5,.104,.036);
    float breaks=mask(fract(lines)-.06,.072,.031)*smoothstep(.52,.67,mottle3(rest*43.));
    c=mix(vec3(.097,.035,.02),bone,max(stripe,breaks));
    iris=vec3(.45,.16,.054);
#elif defined(RIBBON_EEL)
    float crest=smoothstep(.93,1.09,y+.1*m);
    float jaw=region==1.?1.-smoothstep(.4,.86,head):0.;
    c=mix(vec3(.015,.135,.87),vec3(.039,.41,1.),.5+.32*sin(31.*flank+3.*m));
    c=mix(c,gold,max(crest,max(jaw,1.-smoothstep(.27,.55,head))));
    if(region==3.||region==4.)c=vec3(.78,.653,.074);
    iris=gold;
#elif defined(DRAGON_MORAY)
    vec2 d=cells(q*60.);
    float spot=d.x+.05*grain;
    c=mix(vec3(.207,.047,.012),vec3(1.,.305,.012),clamp(face*1.08+cloud+.18,0.,1.));
    c=mix(c,brown,mask(spot,.442,.047));
    c=mix(c,bone,mask(spot,.348,.039));
    iris=vec3(.139,.224,.365);
#elif defined(HONEYCOMB)
    vec2 d=cells(vec2(q.x*28.+2.3*smoothstep(0.,.12,t),q.y*32.)+.09*m);
    float web=.44*d.x+.56*(1.+d.x-d.y);
    c=mix(mix(bone,gold,.36*smoothstep(.04,.25,t)),ink,mask(web+.043*grain,.682,.038));
    iris=vec3(.31,.224,.127);
#elif defined(GREEN_MORAY)
    c=mix(vec3(.062,.199,.103),vec3(.505,.516,.074),face*.72+.18+.089*cloud+.097*m);
    c*=1.+.092*sin(92.*flank+6.*m+52.*t);
    iris=vec3(.22,.147,.048);
#elif defined(SPOTTED_MORAY)
    float spots=mottle3(rest*123.)+.39*grain+.17*cloud;
    c=mix(bone,vec3(.088,.031,.018),smoothstep(.391,.511,spots-.156*face));
#elif defined(GIANT_MORAY)
    c=mix(vec3(.129,.051,.023),vec3(.473,.209,.066),.55+.34*m+.57*cloud);
    c*=1.-.71*smoothstep(.048,.221,.66*m+.82*grain+.18*cloud)*smoothstep(.15,.77,head);
    iris=vec3(.387,.124,.067);
#elif defined(WHITEMOUTH)
    float dotDist=cells(q*89.).x+.065*grain;
    c=mix(brown,bone,mask(dotDist,.235,.038));
#elif defined(YELLOWMARGIN)
    c=mix(vec3(.115,.041,.023),vec3(.876,.426,.054),smoothstep(.11,.38,grain+.36*m+.28*fine)*(1.-face));
    c=mix(c,gold,smoothstep(.32,.68,t)*smoothstep(1.18,1.45,abs(flank)));
    iris=vec3(.92,.231,.014);
#elif defined(FIMBRIATED)
    c=mix(vec3(.68,.552,.337),vec3(.88,.741,.062),face);
    c=mix(c,brown,smoothstep(.14,.232,mottle3(rest*49.)-.5+.32*m+.15*grain-.13*face));
    iris=vec3(.34,.344,.406);
#elif defined(GOLDENTAIL)
    c=mix(vec3(.174,.067,.021),gold,max(mask(cells(q*172.).x,.245,.059),smoothstep(.82,.996,t)));
    c=mix(c,vec3(.764,.323,.107),.62*mask(head,.091,.059));
#elif defined(FANGTOOTH)
    float mark=mottle3(rest*vec3(61.,32.,34.))-.5;
    c=mix(vec3(.104,.024,.027),vec3(.817,.351,.029),face);
    c=mix(c,gold,smoothstep(.122,.238,mix(mark+.29*m,m+.32*grain,face)));
    iris=gold;
#elif defined(CHAIN_MORAY)
    vec2 d=cells(q*vec2(15.,14.)+.11*m);
    c=mix(vec3(.051,.029,.031),gold,mask(d.y-d.x+.104*grain,.075+.117*face,.054));
    c=mix(c,gold,mask(head,.143,.079)*(.82+.44*grain));
#elif defined(UNDULATED)
    c=mix(vec3(.066,.031,.014),mix(bone,vec3(.792,.634,.04),face),smoothstep(-.045,.146,m+.95*grain+.39*cloud));
    c=mix(c,vec3(.386,.245,.017),mask(head,.14,.13));
    iris=vec3(.225,.267,.351);
#elif defined(GREYFACE)
    c=mix(mix(brown,vec3(.623,.387,.135),smoothstep(-.063,.171,grain+.47*m)),vec3(.076,.047,.055),smoothstep(.13,.68,face));
    c=mix(c,bone,.83*mask(head,.059,.069));
    iris=vec3(.97,.991,1.);
#elif defined(GOLDEN_DWARF)
    c=mix(vec3(.98,.707,.498),vec3(1.,.301,.018),smoothstep(-.83,.28,y+.27*m+.41*cloud));
    iris=vec3(.52,.63,.943);
#elif defined(GEOMETRIC)
    float arc=head-.557+.207*y*y;
    float points=mask(fract(y*4.7)-.5,.157,.08)*mask(arc,.015,.007);
    float pores=mask(fract(head*9.)-.5,.132,.05)*mask(y+.116-.029*sin(14.*head),.036,.015);
    c=mix(vec3(.673,.594,.536),ink,max(points,pores)*mask(head,.939,.068));
    iris=bone;
#elif defined(BARRED_MORAY)
    c=mix(brown,vec3(.854,.659,.353),smoothstep(.021,.43,cos(83.*q.x)+.81*m+.75*grain));
    iris=vec3(.261,.171,.093);
#elif defined(MEDITERRANEAN)
    c=mix(vec3(.064,.052,.081),vec3(.749,.456,.143),smoothstep(.165,.341,m+.78*grain+.27*cloud)*(1.-.83*face));
    iris=vec3(.628,.474,.217);
#endif
    if(region<2.){
        float gill=length(vec2((head-.992-.026*y)*26.,(y+.239)*7.9));
        c*=1.+.078*cloud+.244*m+.125*grain;
        c*=.87+.13*smoothstep(-.86,.28,y);
        c*=1.+.064*sin(125.*y+4.*m+8.*head)*mask(head-.71,.287,.18)*smoothstep(.24,.61,-y);
        c*=1.-.91*mask(gill,.97,.33);
        float throat=smoothstep(.074,.27,head)*(1.-smoothstep(.44,.59,head));
        float rim=region==1.?y+.99*head-.063+max(0.,1.-2.*head)*proportions.w/proportions.y:.124-1.11*head-y;
        float inner=throat*smoothstep(-.108,.068,rim);
#ifdef WHITEMOUTH
        c=mix(c,bone,inner);
#else
        c=mix(c,vec3(.032,.009,.011),inner);
#endif
    }
    if(region==5.||region==6.)c=bone;
    float vent=mask(head-.99,.04,.02)*mask(y+.22,.106,.08);
    c*=1.+.16*fine;
    finishSkin(c,iris,fine,.33-.28*vent,1.);
}
