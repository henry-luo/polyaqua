in vec3 rest,worldPoint,worldNormal;
in vec2 chart;
flat in float region,opacity;
uniform vec3 eyeSpec;
float hash2(vec2 p){
    vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float skinGrain(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);
}
float band(float d,float r,float blur){
    return 1.-smoothstep(max(0.,r-blur),r+blur,abs(d));
}
void main(){
    if(opacity<.01)discard;
    vec3 n=normalize(worldNormal),eye=normalize(camera_position-worldPoint);
    if(dot(n,eye)<0.)n=-n;
    vec3 sun=normalize(scene_sun),h=normalize(sun+eye);
    float x=rest.x,y=rest.y,u=chart.x,t=chart.y;
    bool body=region==0.,tail=region==1.,dorsal=region==2.,anal=region==3.;
    bool fin=region>0. && region<9.;
    float side=sin(6.283185*u);
    float fine=skinGrain(rest.xy*388.)-.5;
    float cloud=skinGrain(rest.xy*vec2(37.,57.))-.5;
    float fleck=fine*.46+cloud;
    float phase=u*6.283185*(tail?21.:anal?17.:dorsal?12.:8.);
    float ray=.5+.5*cos(phase+.24*sin(4.*t))*(1.-smoothstep(1.,3.4,fwidth(phase)));
    float skin=1.;
    float alpha=.41-.19*t+.207*pow(ray,4.);
    float glint=.225,scales=48.,metal=.64;
    vec3 c=vec3(.8,.74,.66),iris=vec3(.867,.699,.345),lip=vec3(.52,.363,.21);
    float ey=(y-eyeSpec.y)/eyeSpec.z;
#if defined(RIVER) || defined(REEF) || defined(ORNAMENTAL)
    // Broken reflected light on the operculum, eye and scales.
    float glaze=skinGrain(rest.xy*vec2(91.,138.)+cloud*.39);
    float mottling=.51*skinGrain(rest.xy*vec2(12.,19.))+.49*glaze;
#endif
#ifdef REEF
    vec3 ink=vec3(.025,.031,.061),snow=vec3(.956,.955,.903);
    vec3 yellow=vec3(1.137,.803,.025),azure=vec3(.096,.597,1.097),navy=vec3(.037,.091,.316);
    scales=62.;metal=.42;
    if(region==4.)alpha*=.51;
#endif
#ifdef ORNAMENTAL
    // Pigment follows the rest mesh across both tessellations. On the trunk
// t runs nose to tail. On each independently charted fin it runs root to rim.
    vec3 black=vec3(.008,.006,.01),ivory=vec3(.95,.914,.837);
    vec3 silver=vec3(.55,.641,.66),gold=vec3(1.19,.594,.019),red=vec3(.98,.026,.006);
    vec3 amber=vec3(1.17,.217,.009),ice=vec3(.066,.887,1.35);
    float back=smoothstep(-.76,.91,side);
    float lat=y-.014*sin(3.1416*t)+.003*fleck;
    float rim=band(t-.873,.041,.031);
    float angle=atan(y-eyeSpec.y,x-eyeSpec.x);
    float shine=.76+.33*glaze+.27*fine;
    c=mix(silver,vec3(.18,.132,.075),back);
    if(fin){c=ivory;alpha*=.76;}
    lip=vec3(.51,.343,.215);
#ifdef NEON_TETRA
    iris=mix(silver,ice,smoothstep(.01,.42,ey));
    if(fin){c=vec3(.28,.41,.398);alpha*=.72;}
    if(body){
        c=mix(vec3(.341,.425,.385),vec3(.031,.05,.044),back);
        float line=lat-.012-.014*sin(4.2*t);
        float pigment=smoothstep(.51,.61,t+.094*side+.024*cloud);
        c=mix(c,red*shine,pigment*(1.-smoothstep(-.012,.007,line)));
        c=mix(c,vec3(.006,.046,.114),band(line,.019,.006));
        c=mix(c,mix(vec3(.004,.19,1.42),ice,.44+.42*glaze+.13*n.y)*shine,
              band(line,.006+.004*sin(3.2*t),.003)*smoothstep(.012,.079,t)*(1.-smoothstep(.69,.907,t)));
        c+=ice*.33*band(line-.007,.004,.004);
    }else if(tail)c=mix(red,ivory,smoothstep(.015,.32,t));
#elif defined(HARLEQUIN_RASBORA)
    if(body){
        c=mix(vec3(.924,.553,.342),vec3(.246,.093,.051),back);
        c+=.22*amber*glaze;
        float wedge=max(.508+.089*(.5-t)-t+.076*y,max(y-.055+.09*(t-.55),-y-.096+.245*(t-.55)));
        c=mix(c,vec3(.012,.008,.022)+vec3(.024,.03,.061)*glaze,1.-smoothstep(-.005,.002,wedge+.003*cloud));
        c+=.27*gold*band(wedge-.009,.004,.004)*smoothstep(.44,.52,t);
    }else if(fin){c=mix(vec3(.344,.078,.024),red,u);alpha+=dorsal||tail?.117:.02;}
    iris=amber;
#elif defined(PLATY)
    iris=amber;
    if(body){
        c=mix(vec3(1.,.62,.201),red,smoothstep(-.94,.63,side+.61*t));
        c+=.237*gold*glaze;
        float pepper=skinGrain(rest.xy*vec2(129.,92.));
        float base=smoothstep(.702,.804,t+.037*side+.095*fleck);
        c=mix(c,black,max(base,smoothstep(.628,.72,pepper+.14*cloud)*smoothstep(.23,.641,t)));
        c+=.17*red*band(t-.214,.139,.041);
    }else if(fin){c=mix(gold,black,smoothstep(.6,.77,mottling));
        alpha+=.12;if(tail)c=mix(black,vec3(.676,.424,.141),smoothstep(.11,.48,t));}
#elif defined(PURPLE_TANG)
    vec3 violet=vec3(.041,.037,.495);
    iris=vec3(.218,.188,.541);lip=violet;scales=81.;metal=.31;
    if(body){
        c=violet*(.82+.58*back);
        vec2 cell=vec2(t*38.,y*55.)+.36*cloud;
        cell.x+=.5*mod(floor(cell.y),2.);
        float dots=band(length(fract(cell)-.5),.202,.102);
        float lines=band(fract(y*63.+.54*sin(7.*x)+.152*fleck)-.5,.126,.144);
        c=mix(c,black,mix(dots,lines,smoothstep(.27,.51,t)*(1.-smoothstep(.29,.51,abs(side)))));
        c+=vec3(.031,.053,.148)*glaze;
    }else if(fin){c=tail?gold:mix(violet,gold,region==4.?smoothstep(.66,.77,t):.0);alpha+=.6;}
#elif defined(COPPERBAND_BUTTERFLYFISH)
    vec3 copper=vec3(1.058,.358,.021);iris=copper;lip=ivory;metal=.38;
    if(body||fin){
        float along=.49-x+.127*y+.09*y*y+.003*fleck;
        float bar=min(min(abs(along-.219)-.016,abs(along-.359)-.028),
                      min(abs(along-.536)-.032,abs(along-.72)-.042));
        c=mix(ivory,black,1.-smoothstep(.001,.009,bar));
        c=mix(c,copper*shine,1.-smoothstep(-.007,.001,bar));
        c=mix(c,black,band(along-.81,.013,.006));
        float ocellus=length(vec2((x+.202)*.89,y-.225));
        c=mix(c,ivory,band(ocellus,.049,.004));
        c=mix(c,black,band(ocellus,.039,.004));
        if(fin){if(tail||region==4.)c=silver;else {c=mix(c,copper,rim);alpha+=.63;}}
    }
#elif defined(THREE_BAR_DAMSEL)
    iris=vec3(.041,.021,.012);lip=black;metal=.19;
    if(body||fin){
        float d=.49-x+.19*y+.27*y*y+.002*fleck;
        float stripe=min(abs(d-.152)-.072,min(abs(d-.424)-.063,abs(d-.661)-.062));
        c=mix(ivory,vec3(.013,.011,.018)*shine,1.-smoothstep(-.005,.007,stripe));
        if(anal||dorsal||region==5.)c=mix(c,black,smoothstep(.03,.53,t));
        if(tail||region==4.)c=vec3(.28,.337,.34);else if(fin)alpha+=.59;
    }
#elif defined(SILVERTIP)
    if(body){
        c=mix(vec3(.648,.286,.038),vec3(.275,.109,.019),back);
        c+=.39*gold*glaze*glaze;
        c=mix(c,black,band(lat,.014,.006)*smoothstep(.47,.91,t));
    }else if(fin){
        float tip=tail?abs(u-.5)*2.:1.-u;
        float cap=smoothstep(.797,.92,t)*smoothstep(.61,.88,tip);
        c=mix(vec3(.451,.145,.017),ivory*1.36,cap);
        if(tail){c=mix(c,black,band(u-.5,.114,.061));alpha+=.38*band(u-.5,.107,.052);}
        alpha+=.19+.53*cap;
    }
#elif defined(CORAL_PENCILFISH)
    iris=red;lip=black;metal=.24;
    if(body){
        c=mix(ivory,red,smoothstep(-1.,-.41,side));
        float bar=max(band(lat+.004,.009+.007*t,.004),band(side-.69,.118,.061));
        c=mix(c,black,max(bar,band(side+.813,.158,.09)));
        c+=.183*amber*glaze;
    }else if(fin){c=mix(red,amber,t);if(dorsal)c=mix(mix(black,ivory,ray*ray),amber,smoothstep(.47,.91,t));alpha+=.29;}
#elif defined(PICTUS) || defined(UPSIDE_DOWN)
    vec2 cell=rest.xy*vec2(15.,16.)+.195*cloud;
    cell.x+=.5*mod(floor(cell.y),2.);
    vec2 seed=floor(cell);
    vec2 offset=vec2(hash2(seed),hash2(seed+9.))-.5;
    float spot=length(fract(cell)-.5-.54*offset);
    metal=.057;iris=silver;lip=silver;
#ifdef PICTUS
    c=mix(vec3(.673,.69,.654),vec3(.084,.122,.116),back)*shine;
    c+=.155*silver*band(lat-.009,.014,.011);
    c*=1.-.38*band(lat-.027,.007,.006);
    c=mix(c,black,band(spot,.165+.116*offset.x,.053)*(fin?1.:smoothstep(-.83,-.21,side)));
    if(fin)alpha+=.17;
#else
    c=mix(vec3(.039,.015,.008),vec3(.363,.19,.073),back);
    float blotch=skinGrain(rest.xy*32.+.61*cloud)+.37*cloud+.16*fine;
    c=mix(c,vec3(.038,.019,.008),smoothstep(.314,.528,blotch));
    c+=.36*ivory*band(blotch-.18,.043,.057);iris=vec3(.165,.081,.028);lip=vec3(.37,.186,.061);
    if(fin){alpha+=.314;c*=.64+.62*band(sin(t*12.),.72,.11);}
#endif
#elif defined(NASO_TANG)
    iris=gold;lip=amber;
    if(body){
        c=mix(vec3(.524,.543,.566),vec3(.119,.152,.226),back);
        float face=t-.139-.759*y+.061*cos(27.*y)+.002*cloud;
        c=mix(c,vec3(.021,.029,.061),1.-smoothstep(-.018,.021,face));
        c=mix(c,gold,band(face,.018,.016)*smoothstep(-.03,.056,y));
        c=mix(c,amber,band(length(vec2(.78*min(abs(t-.865),abs(t-.952)),y)),.028,.005));
    }else if(fin){c=anal?amber:dorsal?black:tail?mix(silver,gold,band(t-.821,.049,.032)):silver;c+=.69*ivory*rim;alpha+=.472;}
#elif defined(SAILFIN_TANG)
    iris=vec3(.052,.06,.074);lip=silver;metal=.25;
    if(body||fin){
        float stripe=(.49-x+.164*y-.16*y*y+.003*fleck)*7.45-.225;
        float d=fract(stripe)-.5;
        c=mix(vec3(.046,.052,.044),ivory,band(d,.134,.024));
        c+=.112*gold*band(fract(3.*stripe)-.5,.062,.051);
        c=mix(c,ivory*shine,1.-smoothstep(.123,.169,.49-x));
        c=mix(c,black,smoothstep(.672,.786,.49-x));
        if(fin){
            if(tail||region==4.)c=mix(vec3(.454,.427,.036),silver,rim);
            else c=vec3(.013,.019,.024)+.104*silver*band(fract(t*8.+.31*sin(u*14.))-.5,.081,.059);
            alpha+=.52;
        }
    }
#elif defined(YELLOW_WRASSE)
    iris=ivory;lip=gold;metal=.21;
    c=mix(vec3(1.14,.836,.012),vec3(1.09,.514,.002),back);
    if(body)c+=.17*gold*glaze;
    if(fin){
        alpha+=region==4.?.02:.351;
        if(tail)alpha*=1.-.72*smoothstep(.24,.84,t);
        if(dorsal){
            float spot=length(vec2(x-.163,y-.132))*19.;
            c=mix(c,ivory,band(spot,.363,.05));
            c=mix(c,black,band(spot,.284,.044));
        }
    }
#endif
    if(region==4.)alpha*=.63;
    if(body){
        c*=.964+.107*fleck;
        c*=1.-.235*band(t-.272+.047*side*side,.003,.005)*band(side+.159,.46,.3);
        c+=.166*silver*glaze*band(t-.183,.049,.044);
    }

#elif defined(BLACK_NEON)
    iris=mix(vec3(.784,.81,.743),vec3(1.,.057,.009),smoothstep(.05,.38,ey));
    if(body){
        c=mix(vec3(.632,.615,.564),vec3(.293,.182,.123),smoothstep(-1.,.64,side));
        float line=y-.005-.036*sin(3.04*t);
        float onset=smoothstep(.19,.258,t+fleck*.04);
        c=mix(c,vec3(.046,.037,.079),onset*band(line+.069-.036*t,.065-.031*t,.035));
        c=mix(c,vec3(.83,1.08,1.16),onset*band(line,.008,.005)*(.97+.15*fleck));
        c+=vec3(.142,.144,.146)*band(x-.35,.035,.023)*(.66+fleck);
    }else if(tail)c*=1.-.86*band(y,.018,.022)*(1.-t);
#elif defined(PEARL_DANIO)
    iris=vec3(.455,.545,.586);
    lip=vec3(.931,.525,.031);
    vec3 flame=vec3(1.19,.36,.019);
    if(body){
        c=mix(vec3(.062,.135,.321),vec3(.162,.329,.605),smoothstep(-.47,.72,side));
        c=mix(c,vec3(.434,.159,.184),1.-smoothstep(.11,.25,t));
        c=mix(c,flame,(1.-smoothstep(-.96,-.69,side+.19*fleck))*(1.-smoothstep(.52,.81,t)));
        c+=vec3(.425,.394,.25)*smoothstep(.69,.99,side);
        vec2 p=rest.xy*vec2(38.,44.)+vec2(.51*side*side,.36*sin(11.*x));
        p.x+=floor(p.y)*.5;
        float j=hash2(floor(p));
        float d=length(fract(p)-.5+vec2(j-.5,hash2(floor(p)+7.)-.5)*.45);
        c=mix(c,vec3(.998,.887,.635),band(d,.147+.13*j,.084)*smoothstep(.159,.27,t)*band(side,.69,.17));
    }else if(fin && region!=4.){
        float z=tail?abs(y)/(.045+.104*t):t;
        c=mix(vec3(.076,.109,.122),flame,band(z-.545+.061*sin(6.*u),.138,.073)+.86*band(z-.885,.083,.042));
        alpha+=.47*(tail?smoothstep(.07,.51,z):1.);
    }
#elif defined(DENISON)
    iris=mix(vec3(.918,.583,.163),vec3(.81,.111,.016),smoothstep(.2,.76,ey));
    lip=vec3(.096,.084,.068);
    if(body){
        scales=36.;metal=1.12;
        float line=y+.005-.011*t+.003*sin(6.*t)+.002*fine;
        c=mix(vec3(.985,.788,.436),vec3(.405,.402,.121),smoothstep(-.61,.91,side));
        c+=vec3(.259,.245,.081)*band(line-.037,.018,.022);
        c=mix(c,vec3(.888,.084,.01),band(line-.021,.013,.007)*(1.-smoothstep(.302,.49,t+.087*cloud)));
        c=mix(c,vec3(.02,.018,.026),band(line,.014+.005*t,.004));
    }else if(tail){
        float z=abs(y)+t*.027;
        c=mix(vec3(.051,.052,.039),vec3(1.22,1.04,.025),band(z-.104,.018,.006));
        alpha+=.59*smoothstep(.042,.098,z)+.09;
    }else if(dorsal){
        c=mix(vec3(.738,.656,.323),vec3(1.,.072,.011),band(u-.172,.108,.08));
        c*=.21+.79*smoothstep(.01,.07,u);
        alpha+=.45*(1.-smoothstep(.14,.52,u));
    }
#elif defined(RED_TAIL_SHARK)
    lip=vec3(.109,.099,.093);iris=vec3(.161,.161,.123);
    metal=.36;
    vec3 carbon=vec3(.058,.083,.123);
    if(body){
        c=mix(carbon,vec3(.162,.228,.261),smoothstep(-.1,.95,side));
        c+=vec3(.051,.035,.027)*smoothstep(.59,.91,-side);
        c=mix(c,vec3(.8,.171,.052),smoothstep(.945,.997,t+.008*fleck));
    }else if(fin){
        c=tail?mix(vec3(.82,.063,.013),vec3(1.15,.362,.058),t):carbon*1.3;
        if(region==4.)c=vec3(.315,.314,.272);
        alpha+=region==4.?.18:.575;
    }
#elif defined(BOESEMANI)
    iris=vec3(.794,.88,.678);lip=vec3(.271,.343,.323);
    if(body){
        scales=41.;metal=1.14;
        float rear=smoothstep(.523,.583,t+fleck*.052+.016*side);
        c=mix(mix(vec3(.705,.694,.617),vec3(.036,.292,.498),smoothstep(-.75,.94,side)),
            mix(vec3(1.17,.738,.109),vec3(.962,.278,.021),smoothstep(-.39,.8,side)),rear);
        c+=vec3(.04,.235,.253)*band(t-.357,.181,.115)*band(side-.245,.276,.36);
        c*=.912+.098*sin(67.*t+side)*band(t-.51,.14,.121);
        c+=vec3(.004,.231,.331)*band(y-.019,.009,.006)*(1.-smoothstep(.0,.32,t));
    }else if(fin&&region!=4.){
        c=mix(vec3(1.,.387,.056),vec3(.181,.48,.486),smoothstep(.31,.93,t));
        alpha+=tail?.31:.45;
    }
#elif defined(BLACK_SKIRT)
    iris=vec3(.808,.736,.508);lip=vec3(.343,.255,.186);
    vec3 black=vec3(.077,.069,.07);
    if(body){
        float stripe=t-.044*side+.014*fleck;
        float bars=band(stripe-.366,.032,.018)+band(stripe-.52,.035,.027);
        float shade=smoothstep(.48,.724,stripe-.046*side);
        c=mix(vec3(.775,.738,.666),vec3(.441,.361,.227),smoothstep(-.31,.896,side));
        c=mix(c,black,max(shade,bars*smoothstep(-.87,-.15,side)));
        c+=vec3(.217,.223,.229)*band(y+.034,.019,.025)*band(t-.19,.095,.079);
        metal=.85-.69*shade;
    }else if(anal||dorsal||region==6.){
        c=black*(.58+.81*t);alpha+=.635;
    }else if(tail)c=mix(black,c,smoothstep(.037,.29,t));
#elif defined(EMBER_TETRA)
    iris=vec3(.88,.485,.186);lip=vec3(.89,.432,.061);
    if(body){
        c=mix(vec3(.623,.145,.018),vec3(1.03,.472,.043),band(side-.29,.35,.53));
        float gut=length(vec2((x-.226)*7.9,(y+.038)*13.2));
        c=mix(c,vec3(.62,.149,.051),band(gut,.79,.246));
        c*=1.-.29*band(y-.012+.009*sin(7.*x),.0028,.0032)*smoothstep(.26,.51,t);
        c+=vec3(.33,.236,.188)*smoothstep(.84,1.,abs(side));
        c*=1.+fleck*.28;
        c+=vec3(.194,.109,.041)*band(y-.018,.014,.012);
        skin=.99-.18*smoothstep(.49,.83,t);
    }else if(fin){
        c=mix(vec3(.91,.256,.024),vec3(.379,.323,.267),smoothstep(.43,.92,t));
        alpha+=.43*(1.-smoothstep(.28,.87,t));
    }
#elif defined(PANDA_CORY)
    iris=vec3(.282,.222,.151);lip=vec3(.828,.671,.479);
    metal=.17;
    vec3 ink=vec3(.056,.098,.11);
    if(body){
        c=mix(vec3(.978,.845,.671),vec3(.738,.636,.547),smoothstep(-.5,.74,side));
        float plate=fract(25.*t+.92*abs(y+.016)*9.+.068*fleck);
        c*=1.-.175*band(plate-.33,.037,.079)*smoothstep(.283,.389,t);
        float mask=band(x-.388+.365*y,.051,.021)*(smoothstep(-.062,.012,y));
        float patch=band(length(vec2((t-.871)*12.8,(y+.005)*12.4))+.12*fleck,.905,.151);
        c=mix(c,ink*(1.+.65*fleck),max(mask,patch));
        c+=vec3(.056,.102,.081)*band(x-.317,.031,.024)*band(y,.016,.025);
    }else if(fin){
        if(dorsal||region==6.)c=mix(c,ink,band(t-.631,.337,.131)*band(u-.28,.28,.147));
        alpha+=.168;
    }
#elif defined(CLOWN_KILLIFISH)
    iris=vec3(.389,.843,.963);lip=vec3(.342,.389,.353);
    vec3 ice=vec3(.593,.842,.87),ink=vec3(.107,.129,.158),red=vec3(1.,.315,.069);
    if(body){
        float d=t-.014*side+.016*fleck;
        c=mix(ink,vec3(1.06,.943,.735),band(d-.252,.044,.024)+band(d-.498,.054,.022)+band(d-.792,.051,.017));
        c+=vec3(.095,.129,.143)*(1.-smoothstep(.0,.194,t));
    }else if(fin&&region!=4.){
        float z=abs(y)/(.051+.065*t);
        c=tail?mix(mix(ice,ink,band(z-.389,.129,.061)),red,band(z,.218,.061)+.63*band(z-.617,.113,.064)):
            mix(ink,ice,.62*t);
        if(anal)c=mix(c,red,.62*t*t);
        alpha+=tail?.53:.425;
    }
#elif defined(FIREMOUTH)
    iris=vec3(.671,.962,.925);lip=vec3(.751,.249,.161);
    vec3 scarlet=vec3(.895,.119,.046);
    if(body){
        scales=43.;metal=1.18;
        c=mix(vec3(.854,.83,.764),vec3(.525,.499,.373),smoothstep(-.31,.92,side));
        c*=.899+.143*sin(55.*t)*smoothstep(.11,.85,t);
        c=mix(c,scarlet,(1.-smoothstep(-.89,-.36,side+.193*fleck-.24*(1.-smoothstep(.12,.38,t))))*(1.-smoothstep(.42,.88,t)));
        float blot=length(vec2((x-.015)*26.,(y-.051)*22.))+.375*fleck;
        float cheek=length(vec2((x-.271)*38.,(y+.071+x-.267)*42.));
        c+=vec3(.087,.42,.47)*band(cheek,1.18,.257);
        c=mix(c,vec3(.056,.066,.055),max(band(blot,1.,.34),band(cheek,.856,.16)));
    }else if(fin){
        c=mix(vec3(.62,.368,.244),scarlet,anal?.41:.09);
        vec2 p=vec2(u*18.,t*7.);
        c+=vec3(.42,.81,.935)*band(length(fract(p+.071*fleck)-.5),.192,.092)*(.5+.5*hash2(floor(p)));
        if(dorsal)c=mix(c,scarlet,smoothstep(.869,.968,t));
        alpha+=region==4.?.163:.449;
    }
#elif defined(KRIBENSIS)
    iris=vec3(.455,.34,.102);lip=vec3(.34,.302,.152);
    vec3 dark=vec3(.059,.048,.041),gold=vec3(1.,.64,.036);
    if(body){
        c=mix(vec3(.52,.59,.56),vec3(.251,.227,.077),smoothstep(-.74,.75,side));
        c=mix(c,gold,.73*band(side-.537,.162,.146));
        c+=vec3(.447,.302,-.319)*band(x-.298,.049,.032)*band(side+.51,.264,.183);
        c=mix(c,vec3(.718,.048,.174),band(length(vec2((t-.5)*6.1,(y+.103)*8.9))+.17*fleck,.747,.45));
        c=mix(c,dark,band(y-.011-.011*sin(8.*t)+.003*fleck,.022,.013));
    }else if(tail||dorsal){
        float d=tail?length(vec2((x+.409)*27.,(y-.059)*48.)):
            length(vec2((u-.765)*8.5,(t-.499)*3.1));
        c=mix(dark,gold,tail?smoothstep(.01,.079,y):smoothstep(.597,.93,t));
        c=mix(c,gold,band(d,1.231,.19));
        c=mix(c,dark,band(d,.927,.17));
        alpha+=tail?.296:.497;
    }else if(region==5.)c=vec3(.337,.085,.286);
#elif defined(PENCILFISH)
    iris=vec3(.486,.454,.529);lip=vec3(.244,.143,.175);
    vec3 navy=vec3(.039,.042,.129);
    if(body){
        float line=y+.001-.009*sin(x*7.)+.004*fine;
        c=mix(vec3(.64,.659,.755),vec3(.458,.431,.495),smoothstep(-.64,.81,side));
        c+=vec3(.421,.239,.155)*band(line-.029,.011,.006);
        c=mix(c,vec3(.738,.157,.146),band(line+.029,.013,.009)*smoothstep(.23,.91,t));
        c=mix(c,navy,band(line,.012+.013*sin(2.53*t),.006));
    }else if(tail){
        c=mix(vec3(.825,.19,.162),vec3(.528,.588,.486),smoothstep(.061,.48,t));
        c=mix(c,navy,band(y,.024,.022)*(1.-smoothstep(.0,.47,t)));
        alpha+=.21;
    }else if(anal){c=vec3(.71,.063,.132);alpha+=.296;}
    else if(region==5.){c=mix(vec3(.211,.206,.278),vec3(.944,1.,1.),smoothstep(.57,.82,t));alpha+=.413;}
#elif defined(LEMON_TETRA)
    iris=mix(vec3(.895,.81,.556),vec3(.978,.062,.007),smoothstep(-.139,.113,ey));
    lip=vec3(.829,.724,.18);
    vec3 citron=vec3(1.12,1.12,.087);
    if(body){
        c=mix(vec3(.861,.726,.181),vec3(.512,.618,.122),smoothstep(-.68,.81,side));
        c+=vec3(.29,.28,.011)*band(y-.024,.017,.041);
        c*=1.+.29*fleck;
        skin=1.-.245*smoothstep(.074,.446,t);
    }else if(anal||dorsal){
        c=mix(citron,vec3(.036,.028,.019),max(band(u-(dorsal?.171:.36)-.04*fleck,.082,.067),smoothstep(.37,.83,t)*smoothstep(.3,.57,u)));
        alpha+=.523-.225*u;
    }else if(fin)c=mix(citron,vec3(.75,.76,.79),smoothstep(.26,.82,t));
#elif defined(SCISSORTAIL)
    iris=vec3(.764,.82,.787);lip=vec3(.399,.414,.306);
    vec3 ink=vec3(.036,.04,.052);
    if(body){
        metal=1.2;scales=39.;
        c=mix(vec3(.295,.359,.296),vec3(.356,.501,.578),smoothstep(-.47,.68,side));
        float d=y+.003-.009*sin(8.*t);
        c+=vec3(.413,.34,.202)*band(d-.011,.005,.007);
        c=mix(c,ink,band(d,.004+.006*t,.004)*smoothstep(.147,.29,t));
        c+=vec3(.491,.45,.27)*band(y+.043+.012*sin(17.*x),.007,.01)*band(t-.37,.117,.081);
        c*=1.-.48*band(side+.91,.037,.069);
    }else if(tail){
        float spot=band(length(vec2((x+.418)*37.,(abs(y)-.089)*51.))+.08*fleck,1.,.15);
        c=mix(mix(vec3(.647,.731,.314),vec3(.749,.877,.956),t),ink,spot);
        alpha+=.195+.634*spot;
    }
#elif defined(FORKTAIL)
    iris=vec3(.137,.848,1.152);lip=vec3(.352,.312,.146);
    vec3 lemon=vec3(1.24,.872,.017);
    if(body){
        c=mix(vec3(.352,.352,.21),vec3(.167,.201,.212),smoothstep(-.17,.93,side));
        c=mix(c,lemon,(1.-smoothstep(-.761,.043,side+.227*fleck))*band(t-.394,.142,.193));
        c+=vec3(.33,.055,.01)*band(t-.238,.157,.103)*smoothstep(.4,1.,-side);
    }else if(fin){
        float gold=tail?band(abs(y)/(.053+.181*t)-.748,.206,.091):smoothstep(.763,.948,t);
        if(region==5.)gold=.772;
        if(region==2.)gold+=.41*ray;
        c=mix(vec3(.138,.161,.156),lemon,gold);
        alpha+=.52*gold+.123;
    }
#elif defined(ODESSA)
    iris=vec3(.752,.177,.078);lip=vec3(.511,.453,.296);
    if(body){
        metal=1.343;scales=33.;
        c=mix(vec3(.612,.692,.709),vec3(.565,.546,.318),smoothstep(-.7,.612,side));
        float d=y-.008-.018*sin(5.*t)+.015*fleck;
        c=mix(c,vec3(1.1,.238,.056),band(d,.033,.021)*smoothstep(.039,.27,t));
        c*=1.-.71*max(band(t-.309,.022,.013)*band(y-.05,.061,.041),band(t-.857,.013,.013)*band(y,.018,.018));
        float row=36.*y+.16*side+.13*cloud;
        float tile=22.*t+.4*side*side+.12*fleck+.5*floor(row)+1.14*pow(abs(fract(row)-.5),2.);
        c*=1.-.292*band(fract(tile)-.5,.051,.133)*smoothstep(.14,.33,t);
        c+=vec3(.218,.224,.235)*smoothstep(.16,.43,cloud)*band(fract(tile)-.73,.083,.141);
    }else if(tail){
        c=mix(vec3(1.,.298,.076),vec3(.763,.765,.623),t);
        alpha+=.31;
    }else if(fin){
        c=(region==4.||region==5.)?vec3(.626,.793,.829):vec3(.678,.728,.297);
        float spots=band(fract(6.*u+.16*t+.052*fleck)-.5,.108,.044)*band(t-.58,.28,.142);
        c*=1.-.882*spots;
        alpha+=region==4.?.14:.366;
    }
#elif defined(HONEY_GOURAMI)
    iris=vec3(.957,.859,.136);lip=vec3(.582,.425,.128);
    vec3 honey=vec3(1.057,.696,.064);
    if(body){
        c=mix(honey,vec3(1.,.415,.046),smoothstep(.54,.894,t));
        c+=vec3(.158,.182,.018)*band(side-.23,.278,.542);
        float throat=smoothstep(-.15,.86,-side+.291*fleck)*(1.-smoothstep(.159,.459,t));
        c=mix(c,vec3(.171,.149,.126),throat);
        c+=vec3(.136,.128,.096)*band(t-.19,.066,.073)*smoothstep(.01,.31,fleck);
        metal=.544;
    }else if(fin){
        c=dorsal?honey:mix(vec3(.911,.379,.026),vec3(.974,.814,.121),t);
        if(anal)c=mix(c,vec3(.149,.175,.117),1.-smoothstep(.1,.57,u));
        alpha+=region==4.?.06:.414;
    }
#elif defined(BOLIVIAN_RAM)
    iris=vec3(.659,.612,.371);lip=vec3(.686,.592,.368);
    vec3 ink=vec3(.047,.048,.064),verm=vec3(.94,.197,.095);
    if(body){
        float cheek=band(x-.366-.22*y,.075,.13);
        c=mix(vec3(.814,.698,.619),vec3(.398,.458,.493),smoothstep(-.18,.86,side));
        c=mix(c,vec3(.934,.512,.073),cheek*smoothstep(.0,.83,-side));
        float stripe=band(x-.407+.58*y+.011*fleck,.012,.009)*smoothstep(-.074,-.03,y);
        float spot=band(length(vec2((t-.515)*24.,(y-.053)*23.))+.31*fleck,1.,.27);
        c=mix(c,ink,max(stripe,.652*spot));
        c+=vec3(.13,.29,.31)*cheek*smoothstep(.21,.46,cloud);
    }else if(fin&&region!=4.){
        c=mix(vec3(.434,.529,.696),verm,tail?smoothstep(.794,.937,abs(2.*u-1.)):smoothstep(.76,.943,t));
        if(dorsal)c=mix(ink,c,smoothstep(.072,.134,u));
        if(region==5.)c=mix(verm,c,u);
        c+=vec3(.096,.177,.263)*smoothstep(.658,.86,glaze);
        alpha+=.217+.105*ray;
    }
#elif defined(CHILI_RASBORA)
    iris=vec3(.739,.406,.126);lip=vec3(.619,.099,.044);
    vec3 ruby=vec3(.836,.071,.018);
    if(body){
        float d=y-.012-.013*sin(5.1*t)+.005*fleck;
        float mark=band(d,.009+.029*band(t-.39,.08,.171),.007)*smoothstep(.237,.311,t)*(1.-smoothstep(.772,.931,t));
        c=mix(ruby,vec3(.106,.17,.199),mark);
        c+=vec3(.21,.271,.31)*band(d-.027,.006,.014)*band(t-.399,.17,.135);
        c*=1.-.71*band(t-.98,.023,.023)*band(y,.019,.011);
        c*=.88+.4*fleck+.15*side;
        c+=vec3(.13,.176,.166)*band(d,.034,.016)*smoothstep(.46,.93,glaze)*band(t-.43,.12,.14);
        c+=vec3(.123,.074,.012)*smoothstep(.48,.91,side);
        metal=1.16;scales=32.;skin=1.-.18*smoothstep(.38,.8,t);
    }else if(region==4.){c=ruby*.73;alpha*=.51;
    }else if(fin&&region!=4.){
        float seam=tail?abs(2.*u-1.):1.-u;
        c=mix(vec3(.113,.094,.079),ruby,smoothstep(.698,.9,seam)*(.57+.43*cos(14.*t)));
        alpha+=.37*smoothstep(.56,.85,seam);
    }
#elif defined(KUHLI)
    iris=vec3(.299,.261,.175);lip=vec3(.813,.546,.411);
    vec3 saddle=vec3(.166,.067,.093);
    if(body){
        float p=12.3*t+.13*sin(52.*t+1.9*side)+.075*fleck;
        float h=hash2(vec2(floor(p),3.));
        float edge=band(fract(p)-.5,.245+.071*h+.089*side,.055);
        float hem=smoothstep(-.91,-.55,side+.28*h+.18*fleck);
        float gap=band(side-.28-.23*sin(84.*t),.169,.14)*smoothstep(.49,.78,h);
        c=mix(vec3(.975,.724,.32),saddle*(.96+.41*mottling),hem*edge*(1.-gap));
        c+=vec3(.09,.049,.14)*smoothstep(.61,.94,side);
        c=mix(c,vec3(.946,.796,.722),smoothstep(.62,.97,-side));
        metal=.034;
    }else if(fin){
        c=mix(saddle,vec3(.86,.747,.589),.77*t);if(tail||dorsal)alpha+=.26;
        alpha+=.18;
    }
#elif defined(FRONTOSA)
    iris=vec3(.13,.119,.194);lip=vec3(.583,.583,.742);
    vec3 charcoal=vec3(.063,.053,.098),ice=vec3(.649,.701,.951);
    if(body){
        float d=t+.035*side*side+.016*fleck;
        float b=band(x-.367+.287*y+.012*smoothstep(.07,.14,y),.031,.013)*smoothstep(-.089,-.034,y);
        b=max(b,band(d-.381,.064,.015)+band(d-.582,.069,.013)+band(d-.773,.057,.014)+band(d-.908,.039,.012)+band(d-.995,.023,.013));
        c=mix(ice+vec3(.162,.17,.087)*smoothstep(.041,.7,-side),charcoal,b);
        c+=vec3(.021,.007,.133)*band(t-.139,.118,.117);
        c*=.73+.3*smoothstep(.2,.87,-side);
        scales=43.;
    }else if(fin){
        c=mix(charcoal,ice,region==5.?.91:dorsal?.42:.12);
        if(anal)c=mix(ice,charcoal,u);
        alpha+=region==4.?.111:.506;
    }
#elif defined(PRISTELLA)
    iris=vec3(.77,.81,.821);lip=vec3(.366,.36,.302);
    if(body){
        c=mix(vec3(.391,.479,.612),vec3(.515,.521,.373),smoothstep(-.478,.7,side));
        c+=vec3(.194,.189,.181)*band(y+.017,.041,.021)*band(t-.219,.151,.094);
        c*=1.-.389*band(y-.012,.009,.009);
        c*=1.-.93*band(length(vec2((x-.261)*49.,(y-.033)*32.)),.89,.27);
        c+=vec3(.062,.116,.147)*band(side-.19,.15,.15)*smoothstep(.28,.51,glaze);
        metal=.94;skin=1.-.509*smoothstep(.53,.799,t);
    }else if(dorsal||anal){
        float bar=band(t-.585,.219,.05);
        c=mix(mix(vec3(.989,.918,.071),vec3(.99,1.06,1.15),smoothstep(.726,.855,t)),vec3(.019,.014,.027),bar);
        float tip=1.-smoothstep(anal?.078:.344,anal?.273:.72,u);
        c=mix(vec3(.416,.422,.244),c,tip);
        alpha=alpha*.79+.78*tip;
    }else if(tail){c=vec3(1.,.431,.102);alpha+=.246;}
#elif defined(PARADISE)
    iris=vec3(.854,.18,.066);lip=vec3(.106,.107,.153);
    vec3 indigo=vec3(.053,.096,.213),rust=vec3(.827,.168,.043),blue=vec3(.115,.529,.775);
    if(body){
        float bars=fract(8.24*t+.14*sin(35.*y+16.*t)+.21*fleck);
        c=mix(rust,blue,band(bars-.32,.138,.105));
        c=mix(c,indigo,smoothstep(.33,.953,side));
        c=mix(c,mix(vec3(.638,.581,.807),indigo,smoothstep(-.52,.28,side)),1.-smoothstep(.175,.331,t));
        float d=length(vec2((x-.304)*36.,y*38.));
        c=mix(c,rust,band(d,1.26,.38));c=mix(c,indigo,band(d,.82,.23));
        c=mix(c,indigo,.73*smoothstep(.52,1.,-side));
        metal=.95;scales=51.;
    }else if(fin&&region!=4.){
        c=tail?rust:mix(indigo,blue,.44*t);
        if(tail)c*=1.-.72*band(fract(t*13.+.09*fleck)-.5,.153,.118)*band(u-.5,.261,.191)*smoothstep(.15,.5,t)*smoothstep(.34,.98,ray);
        alpha+=.54;
    }
#elif defined(ROSY_BARB)
    iris=vec3(1.,.886,.181);lip=vec3(.987,.433,.102);
    vec3 persimmon=vec3(.968,.259,.083);
    if(body){
        float d=length(vec2((x+.145)*42.,(y-.024)*47.))+.21*fleck;
        c=mix(persimmon,vec3(.778,.637,.098),smoothstep(.11,.93,side-.32*x));
        c+=vec3(.163,.23,.178)*band(t-.333,.195,.134)*smoothstep(.05,.96,-side);
        c=mix(c,vec3(.14,.072,.033),band(d,.846,.219));
        scales=35.;metal=.78;
        vec2 rows=vec2(45.*x,26.*y+.12*cloud);
        rows.x+=.5*floor(rows.y)+.84*side*side;
        float flash=length((fract(rows)-.5)*vec2(1.68,1.));
        c+=vec3(.314,.362,.29)*band(flash,.183,.142)*smoothstep(.21,.36,t)*(.51+mottling);
    }else if(fin){
        c=persimmon;
        if(dorsal)c*=1.-.84*smoothstep(.471,.766,t);
        alpha+=region==4.?.05:.326;
    }
#elif defined(PEACOCK_GUDGEON)
    iris=vec3(.68,.613,.369);lip=vec3(.591,.448,.406);
    vec3 red=vec3(.875,.215,.104),gold=vec3(1.,.93,.045),slate=vec3(.436,.642,.733);
    if(body){
        float mark=fract(t*15.6+.067*sin(141.*y+55.*x)+.321*fleck);
        c=mix(vec3(.762,.614,.521),vec3(.451,.288,.22),1.-smoothstep(.19,.39,t));
        c=mix(c,red,band(mark-.5,.122,.094)*band(side,.62,.19)*smoothstep(.272,.416,t));
        c+=vec3(.22,.163,-.071)*smoothstep(.31,.91,-side)*band(t-.404,.134,.14);
        c=mix(c,gold,smoothstep(.94,.986,t));
        c=mix(c,red,.54*band(t-.194,.044,.102)*band(fract(39.*y+.033*sin(81.*x)+.15*fleck)-.5,.122,.099));
    }else if(fin&&region!=4.){
        float rays=region==7.?cos(104.*u):ray*2.-1.;
        c=mix(slate,red,smoothstep(.23,.85,rays+.37*fleck)*band(t-.292,.278,.113));
        c=mix(c,gold,(tail?.44:1.)*smoothstep(.541,.83,t));
        c*=1.-.825*smoothstep(.824,.968,t);
        alpha+=.507;
    }
    if(body||tail)c=mix(c,vec3(.074,.047,.056),band(length(vec2((x+.303)*33.,y*33.))+.141*fleck,1.,.14));
#elif defined(THREADFIN)
    iris=vec3(.466,.862,.833);lip=vec3(.09,.068,.042);
    if(body){
        c=mix(vec3(.794,.691,.483),vec3(.511,.648,.871),smoothstep(-.68,.799,side));
        c+=vec3(.156,.189,.206)*smoothstep(.744,.993,side);
        c*=.956+.049*sin(129.*t);
        metal=.864;scales=53.;skin=.91;
        c+=vec3(.06,.088,.014)*band(t-.224,.088,.112);
    }else if(fin&&region!=4.){
        c=mix(vec3(.999,.872,.091),lip,.09+.58*t);
        if(tail)c=mix(vec3(.818,.712,.196),vec3(.658,.768,.924),t);
        if(region==5.)c=lip;
        alpha+=.259+.172*ray;
    }
#elif defined(BLACK_GHOST)
    iris=vec3(.199,.173,.163);lip=vec3(.081,.072,.098);
    c=mix(vec3(.044,.038,.069),vec3(.083,.079,.124),glaze);
    metal=.018;
    if(body){
        float white=band(t-.889,.018,.006)+smoothstep(.962,.978,t);
        c=mix(c,vec3(.883,.855,.832),max(white,smoothstep(.844,.989,side+.082*fleck)*(1.-smoothstep(.04,.252,t))));
        c+=vec3(.044,.034,.057)*side;
    }else if(fin){
        ray=.5+.44*sin(449.*u)*band(fwidth(u),.005,.002);
        alpha=.37-.09*t+.114*ray;
        alpha+=anal?.493:.352;
    }
#elif defined(DEMASONI)
    iris=vec3(.217,.162,.104);lip=vec3(.132,.211,.32);
    vec3 cyan=vec3(.287,.711,1.129),navy=vec3(.048,.065,.141);
    if(body){
        float d=t-.032*side+.026*side*side+.024*fleck;
        c=mix(navy,cyan,band(fract(d*5.96)-.713,.168,.069)*smoothstep(-.936,-.32,side));
        c=mix(c,vec3(.137,.281,.577),1.-smoothstep(.034,.212,t));
        c+=vec3(.058,.207,.332)*band(y+.006,.013,.012)*(1.-smoothstep(.227,.279,t));
        c+=vec3(.14,.213,.264)*smoothstep(.584,.853,glaze)*band(t-.233,.045,.059);
    }else if(fin){
        float rim=tail?band(fract(u*9.+.126*fleck)-.38,.131,.068)*smoothstep(.05,.51,t):smoothstep(.821,.981,t);
        c=mix(navy,cyan,rim);alpha+=region==4.?.16:.582;
    }
#elif defined(GARDNERI)
    iris=vec3(.932,.805,.573);lip=vec3(.497,.491,.65);
    vec3 aqua=vec3(.126,.633,.807),ruby=vec3(.768,.046,.108);
    vec2 p=rest.xy*vec2(27.,31.)+vec2(.28*sin(67.*y),.44*sin(26.*x))+.36*fleck;
    p.x+=.35*floor(p.y);
    float d=length((fract(p)-.5)*vec2(1.07,.879))+.18*cloud;
    float spots=band(d,.183+.179*hash2(floor(p)),.059);
    if(body){
        c=mix(aqua,vec3(.954,.788,.653),smoothstep(.12,.84,-side)*(1.-smoothstep(.32,.718,t)));
        c=mix(c,vec3(.91,.728,.391),.78*smoothstep(.54,.96,side));
        c=mix(c,ruby,spots);
        c*=.88+.35*cloud+.18*glaze;
    }else if(fin&&region!=4.){
        float z=tail?abs(2.*u-1.):t;
        c=mix(mix(aqua,ruby,spots),ruby,smoothstep(.36,.617,z));
        c=mix(c,vec3(1.12,.911,.041),smoothstep(.649,.787,z));
        alpha+=.582;
    }
#elif defined(GREEN_KUBOTAI)
    iris=vec3(.73,.868,.176);lip=vec3(.793,.818,.436);
    if(body){
        float d=y-.022+.022*t+.004*fleck;
        float gut=length(vec2((t-.366)*4.58,(y+.032)*15.));
        float sac=band(gut,.882,.223);
        c=mix(vec3(.395,.409,.181),vec3(.479,.61,.231),smoothstep(-.28,.872,side));
        c=mix(c,vec3(.132,.322,.185)+vec3(.477,.597,.384)*glaze,sac);
        c+=vec3(.236,.245,.126)*band(gut-.826+.16*cloud,.034,.117);
        c=mix(c,vec3(.594,1.19,.043)*(.94+.691*fleck),band(d,.009,.008)*smoothstep(.124,.39,t));
        c+=vec3(.131,.174,.414)*band(t-.181,.063,.052)*band(side+.44,.187,.21);
        skin=.98-.452*smoothstep(.19,.62,t)*(1.-sac)*(1.-band(d,.013,.007));
    }else if(fin){
        c=vec3(.559,.671,.623);alpha*=.724;
    }
#elif defined(BLEEDING_HEART)
    iris=vec3(1.,.282,.254);lip=vec3(.857,.483,.391);
    vec3 blood=vec3(.858,.032,.038);
    if(body){
        c=mix(vec3(.831,.408,.181),vec3(.774,.587,.476),smoothstep(-.61,.73,side));
        float spot=length(vec2((x-.193)*32.,(y-.027)*38.))+.107*fleck;
        c=mix(c,blood,band(spot,.974,.147));
        c=mix(c,vec3(1.,.312,.164),band(y-.058+.067*t,.011,.016)*smoothstep(.43,.782,t));
    }else if(dorsal){
        c=mix(vec3(.068,.037,.061),blood,band(u-.114,.067,.059));
        c+=vec3(.81,.877,.849)*band(u,.026,.039);
        alpha+=.692*(1.-smoothstep(.41,.87,u));
    }else if(anal){
        c=mix(vec3(.133,.14,.148),vec3(.964,.943,.936),band(u-.068,.036,.052));
        alpha+=.297;
    }
#elif defined(ZEBRA_PLECO)
    iris=vec3(.15,.214,.302);lip=vec3(.62,.577,.545);
    vec3 ink=vec3(.037,.043,.071);
    float s=(y+.026*x+.008*sin(22.*x+17.*y)+.004*fleck)*16.1+1.19;
    if(body){
        s=mix(8.1*t+.176*sin(35.*y),s,smoothstep(.258,.444,t));
        metal=.072;
    }else if(fin){
        if(dorsal)s=(y+.096*x+.011*sin(x*27.))*13.4;
        if(region==4.||region==5.)s=3.42*t+.19*sin(5.*u);
        alpha+=.516;
    }
    if(body||fin)c=mix(vec3(.931,.933,.946),ink,band(fract(s)-.5,.199,.047));
#elif defined(SCARLET_BADIS)
    iris=vec3(1.,.931,.707);lip=vec3(.761,.163,.042);
    vec3 flame=vec3(.915,.141,.019),frost=vec3(.705,.848,.921);
    if(body){
        float d=t*9.66+.095*sin(49.*y+91.*t)+.189*fleck-.149*side;
        float stripe=band(fract(d)-.59,.211,.121)*smoothstep(.211,.388,t);
        c=mix(flame,frost,stripe*band(side,.611,.396));
        c+=vec3(.11,.142,.201)*smoothstep(.41,.79,glaze);
        metal=.81;scales=37.;
        c*=.801+.248*mottling+.111*side;
    }else if(fin&&region!=4.){
        c=mix(flame,vec3(1.,.617,.153),.56*pow(ray,3.));
        if(region==5.)c=mix(mix(frost,vec3(.151,.073,.047),smoothstep(.071,.221,u)),flame,smoothstep(.198,.513,u));
        else if(!tail)c=mix(c,frost,smoothstep(.831,.979,t));
        alpha+=.539;
    }
#elif defined(EMPEROR_TETRA)
    iris=vec3(.233,.594,1.18);lip=vec3(.609,.427,.415);
    vec3 ink=vec3(.046,.042,.087);
    if(body){
        float d=y+.038-.043*t+.004*fleck;
        c=mix(vec3(.797,.742,.538),vec3(.585,.294,.178),smoothstep(-.59,.76,side));
        c=mix(c,vec3(.486,.421,.828),band(side-.246,.137,.291));
        c=mix(c,ink,band(d,.037,.016)*smoothstep(.141,.306,t));
        scales=44.;metal=.62;
    }else if(fin){
        c=vec3(.938,.866,.147);
        if(tail)c=mix(c,ink,band(y,.009+.017*(1.-t),.006));
        if(anal||dorsal)c*=1.-.51*band((dorsal?u:t)-.923,.034,.038);
        if(region==4.)alpha*=.326;
        alpha+=region==4.?.047:.242;
    }
#elif defined(BRICHARDI)
    iris=vec3(.535,.398,.223);lip=vec3(.572,.483,.361);
    vec3 sand=vec3(.768,.638,.406),silver=vec3(.774,1.047,1.145);
    if(body){
        c=mix(vec3(.894,.788,.605),vec3(.613,.511,.317),smoothstep(-.72,.691,side));
        float d=band(x-.298+.422*y,.009,.004)*band(y-.005,.043,.01);
        float bar=band(y-.024-.24*(x-.331),.008,.006)*band(x-.343,.028,.009);
        c=mix(c,vec3(.966,.706,.061),band(x-.286,.014,.008)*band(y-.046,.011,.008));
        c=mix(c,vec3(.089,.074,.044),max(d,bar));
        c+=vec3(.121,.2,.261)*band(y+.014,.018,.013)*band(t-.171,.062,.044)*glaze;
        metal=.826;scales=48.;
    }else if(fin&&region!=4.){
        float edge=tail?abs(2.*u-1.):t;
        c=mix(sand,silver,smoothstep(.796,.972,edge));
        if(tail)c+=vec3(.121,.243,.256)*band(fract(t*11.+.09*fleck)-.5,.131,.073)*smoothstep(.27,.96,ray);
        alpha+=.344;
    }
#elif defined(RAPHAEL)
    iris=vec3(.117,.177,.21);lip=vec3(.201,.159,.107);
    vec3 armor=vec3(.075,.056,.068),bone=vec3(.972,.851,.633);
    if(body){
        float d=y-.021-.032*band(t-.231,.133,.164)+.004*fleck;
        c=mix(armor,bone,band(d,.012+.005*sin(4.336*t),.008)*smoothstep(.064,.157,t));
        c=mix(c,bone,smoothstep(.33,.747,-side+.25*fleck)*(1.-smoothstep(.314,.451,t)));
        c+=vec3(.241,.205,.178)*band(side-.98,.01,.027);
        float plates=fract(t*31.-4.*abs(d)+.06*cloud);
        c*=1.-.312*band(plates-.342,.051,.084)*smoothstep(.276,.533,t);
        metal=.131;
        c+=vec3(.112,.111,.124)*smoothstep(.619,.891,glaze)*smoothstep(.292,.431,t);
    }else if(fin){
        float w=tail?abs(2.*u-1.):u;
        c=mix(armor,bone,band(w-.094,.101,.067));
        if(tail)c+=vec3(.268,.228,.182)*smoothstep(.69,.967,w);
        alpha+=.454;
    }
#elif defined(RED_RAINBOW)
    iris=vec3(.981,.829,.407);lip=vec3(.491,.36,.208);
    vec3 red=vec3(.797,.117,.024);
    if(body){
        c=mix(red,vec3(.618,.247,.033),smoothstep(.15,.92,side));
        c=mix(c,mix(vec3(.827,.736,.596),vec3(.461,.321,.081),smoothstep(-.73,.717,side)),1.-smoothstep(.082,.155,t+.019*cloud));
        float row=floor(y*42.+.197*cloud);
        vec2 p=vec2(x*52.+.5*row+.544*side*side+.251*fleck,42.*y+.197*cloud);
        float flash=pow(hash2(floor(p)),2.41)*band(length(fract(p)-.5),.217,.151);
        c+=vec3(.953,.917,.834)*flash*band(side-.349,.252,.289);
        c*=.96+.24*fleck;
        metal=.86;scales=46.;
    }else if(fin){
        c=red*(.84+.21*ray);alpha+=region==4.?.086:.493;
    }
#elif defined(REGAL_ANGEL)
    iris=vec3(.151,.197,.208);lip=yellow*.66;
    if(body){
        float d=fract(9.29*t-.54*side+.054*fleck);
        float mask=smoothstep(.172,.279,t);
        c=mix(vec3(.421,.477,.384),yellow,mask);
        c=mix(c,ink,mask*band(d-.433,.277,.041));
        c=mix(c,mix(azure,snow,band(side,.542,.287)),mask*band(d-.422,.129,.038));
        float eyeBand=x-.353+.536*(y-.071);
        c=mix(c,azure,band(eyeBand,.052,.008)*smoothstep(-.021,.051,y));
        c=mix(c,ink,band(eyeBand,.041,.007)*smoothstep(-.001,.054,y));
    }else if(fin){
        c=yellow;
        if(dorsal)c=mix(mix(yellow,navy,smoothstep(.586,.846,u)),azure,smoothstep(.704,.923,t));
        if(anal)c=mix(navy,yellow,band(fract(t*4.)-.5,.185,.078));
        if(region==4.)c=vec3(.344,.381,.213);
        alpha+=region==4.?.087:.626;
    }
#elif defined(FLAME_ANGEL)
    vec3 fire=vec3(.963,.123,.026);
    iris=fire*.63;lip=fire;
    if(body){
        c=mix(fire,yellow,band(side-.176,.283,.422)*band(t-.572,.157,.276));
        float d=t-.031*side+.044*side*side+.013*fleck;
        float bars=band(fract(d*8.29)-.561,.154,.074)*band(t-.617,.246,.046)*band(side-.175,.492,.148);
        c=mix(c,ink,max(bars,band(length(vec2((d-.315)*17.,(side-.041)*2.68))+.174*fleck,.924,.131)));
    }else if(fin){
        c=fire;
        if(anal||dorsal)c=mix(c,mix(ink,vec3(.196,.175,.826),smoothstep(.17,.87,ray)),smoothstep(.679,.784,u));
        if(tail)c=mix(yellow,vec3(.677,.391,.516),t);
        alpha+=tail?.156:.553;
    }
#elif defined(POWDER_BLUE)
    iris=vec3(.175,.456,.614);lip=ink;
    if(body){
        float mask=1.-smoothstep(.254,.275,t-.011*side+.094*side*side);
        c=mix(vec3(.084,.197,.742),vec3(.296,.382,1.08),smoothstep(-.24,.87,side));
        c=mix(c,ink+vec3(.031,.111,.217)*band(y-.071,.039,.039),mask);
        c=mix(c,snow,smoothstep(.397,.647,-side)*band(t-.16,.124,.051));
        c=mix(c,yellow,smoothstep(.819,.955,t));
    }else if(fin){
        c=dorsal?yellow:vec3(.752,.861,1.021);
        if(tail)c=mix(snow,navy,band(t-.217,.062,.037)+band(t-.841,.064,.057));
        alpha+=region==4.?.03:.611;
    }
#elif defined(ACHILLES)
    iris=vec3(.137,.086,.062);lip=ink;
    vec3 ember=vec3(1.057,.256,.016);
    c=mix(ink,vec3(.163,.106,.098),smoothstep(.51,.98,side));
    if(body){
        float d=length(vec2((t-.783)*7.93,(y-.012)*13.57));
        d-=max(0.,t-.782)*3.91*band(y,.023,.041);
        c=mix(c,ember,band(d+.045*cloud,.91,.061));
        c=mix(c,snow,band(y-.016-.37*(.298-x),.009,.006)*band(t-.221,.032,.015));
        c+=vec3(.174,.107,.073)*band(t-.146,.077,.064);
        metal=.161;
    }else if(fin){
        if(tail)c=mix(c,ember,smoothstep(.24,.438,t));
        else if(anal||dorsal)c+=vec3(.461,.064,.013)*band(t-.142,.12,.123);
        if(region==4.)c=ink;
        else c=mix(c,snow,smoothstep(.862,.956,t));
        alpha+=region==4.?.204:.567;
    }
#elif defined(FOXFACE)
    iris=vec3(.079,.052,.071);lip=ink;
    c=vec3(1.122,.927,.024);
    if(body){
        c=mix(snow,c,smoothstep(.342,.365,t+.021*side+.026*side*side+.029*cloud));
        float d=y+.045-.205*t-.927*t*t;
        c=mix(c,ink,band(d,.019+.064*t,.008)*(1.-smoothstep(.229,.302,t)));
        c=mix(c,ink,band(t-.229+.036*side,.049,.011)*smoothstep(-.051,.412,-side));
        metal=.194;
    }else if(fin){
        if(region==4.)c=snow;
        alpha+=region==4.?.214:.574;
    }
#elif defined(RACCOON)
    iris=vec3(.112,.086,.061);lip=snow;
    c=yellow;
    if(body){
        float d=t-.195+.342*y-.433*y*y;
        c=mix(c,vec3(.14,.125,.099),smoothstep(-.243,.611,side-.176*fleck));
        c*=1.-.356*band(fract(27.*(y+.394*x))-.5,.079,.11)*band(t-.539,.156,.113);
        c=mix(c,ink,band(d,.073,.014)*band(side,.57,.178));
        c=mix(c,snow,band(d-.102,.032,.012)*band(side-.136,.512,.167));
        c=mix(c,ink,band(t-.307-.68*y,.059,.017)*band(y-.094,.071,.038));
        c=mix(c,ink,band(t-.939,.048,.017));
    }else if(fin){
        c=mix(c,ink,band(t-.796,.044,.045));
        alpha+=region==4.?.032:.568;
    }
#elif defined(AURIGA)
    iris=ink;lip=vec3(.791,.656,.622);
    c=yellow;
    if(body){
        float hatch=fract((abs(x-.118+.59*y)*.843+.384*x-.652*y)*16.8+.035*fleck);
        c=mix(snow,ink,band(hatch-.5,.076,.073)*band(t-.541,.198,.127));
        c=mix(c,vec3(1.09,.621,.019),smoothstep(.679,.846,t+.18*side));
        c=mix(c,ink,band(t-.189+.119*y,.048,.009));
    }else if(fin){
        if(region==4.)c=navy;
        else c=vec3(1.09,.642,.019);
        alpha+=.512;
    }
    if(body||dorsal)c=mix(c,ink,band(length(vec2(x+.123,y-.244)),.029,.004));
    if(region==17.)lip=yellow;
#elif defined(BANGGAI)
    iris=vec3(.062,.049,.061);lip=ink;
    float spots=band(length(fract(rest.xy*33.+.037*cloud)-.5),.112,.059);
    if(body){
        float d=t-.18*y-.018*side*side;
        float bars=band(d-.168,.035,.009)+band(d-.361,.041,.009)+band(t-.632+.047*side*side,.044,.009);
        c=mix(vec3(.683,.711,.828),ink,bars);
        c+=.49*spots;
    }else if(fin&&region!=4.){
        float trim=tail?abs(2.*u-1.):1.-u;
        c=mix(vec3(.197,.256,.388),ink,smoothstep(.59,.816,trim));
        vec2 row=vec2((x+.171*y)*36.,(y+.092*sin(8.*x))*52.);
        float beads=band(length(fract(row+.055*cloud)-.5),.219,.077);
        if(tail||dorsal||region==7.)beads=band(fract(x*38.)-.5,.139,.061)*band(trim-.936,.012,.013);
        c+=snow*beads;
        alpha+=.07+.621*smoothstep(.432,.74,trim);
    }
#elif defined(PAJAMA)
    iris=vec3(.974,.136,.048);lip=vec3(.738,.578,.291);
    if(body){
        c=mix(vec3(.925,.738,.298),vec3(.896,.778,.641),smoothstep(.279,.543,t));
        c=mix(c,ink,band(t-.468+.017*fleck,.056,.013));
        vec2 p=vec2(19.*x,22.*y);
        p+=vec2(floor(p.y)*.5,.168*sin(46.*x))+.105*cloud;
        float j=hash2(floor(p));
        c=mix(c,vec3(.546,.139,.076),band(length(fract(p)-.5),.189+.123*j,.086)*smoothstep(.514,.603,t));
    }else if(fin){
        c=mix(ink,snow,.175+.447*ray);
        if(dorsal||region==5.){c=mix(yellow,ink,.311+.25*ray);c=mix(c,snow,band(u-.064,.048,.032));alpha+=.385;}
    }
#elif defined(ORCHID)
    iris=vec3(.271,.08,.53);lip=vec3(.504,.079,.384);
    c=mix(vec3(.559,.076,.846),vec3(.361,.028,.691),smoothstep(.11,.736,side));
    if(body){
        float stripe=band(y-.013+.416*(x-.423)+.007*fleck,.012,.007);
        c=mix(c,navy,stripe*(1.-smoothstep(.137,.256,t)));
        c+=vec3(.079,.052,.106)*smoothstep(.65,.966,glaze);
    }else if(fin){
        c=mix(vec3(.587,.113,.854),vec3(.638,.281,.609),t);
        alpha+=region==4.?.085:.413;
    }
#elif defined(PICASSO_TRIGGER)
    iris=vec3(.885,.618,.082);lip=vec3(.809,.492,.066);
    if(body){
        float g=x-.16-.911*y;
        metal=.129;
        c=mix(snow,vec3(.487,.413,.281),smoothstep(-.112,.154,y));
        float stripes=band(fract((y-.576*x)*21.)-.5,.197,.063);
        c=mix(c,ink,band(fract(y*63.+x*9.)-.5,.177,.051)*band(t-.914,.054,.024)*band(y-.071,.024,.01));
        c=mix(c,ink,band(x+.022-.411*y,.08,.044)*smoothstep(-.072,.081,y));
        c=mix(c,ink,band(t-.628,.119,.068)*stripes*band(side+.103,.351,.242));
        c=mix(c,ink,band(g,.041,.014)*smoothstep(-.082,-.018,y));
        c+=azure*band(abs(g)-.034,.004,.003)*smoothstep(-.051,.01,y);
        c=mix(c,yellow,band(y+.061-.029*x,max(.002,.076*x),.007)*smoothstep(.091,.138,x));
    }else if(fin){
        c=vec3(.664,.764,.879);alpha+=.131;
    }
#elif defined(CLOWN_TRIGGER)
    iris=vec3(.081,.071,.063);lip=yellow;
    c=ink;
    if(body){
        vec2 p=vec2((x+.024)*8.751,(y+.079-.024*t-.024*t*t)*11.93);
        p.x+=.52*floor(p.y);
        float dots=band(length(fract(p+.022*cloud)-.5),.375,.031)*smoothstep(.246,.337,t)*(1.-smoothstep(.906,1.11,p.y));
        c=mix(ink,snow,dots);
        metal=.206;
        c=mix(c,snow,band(x-.355-.16*y,.055,.009)*band(y-.101-.21*x+.084,.012,.006));
        c=mix(c,yellow,1.-smoothstep(.031,.044,t));
        c+=.792*band(t-.079,.004,.006);
        c=mix(c,yellow,smoothstep(.801,.877,t)*smoothstep(.364,.665,glaze));
    }else if(fin&&!dorsal){
        c=mix(ink,snow,band(t-.573,.191,.089));
        if(region==7.||anal)c=mix(c,yellow,band(t-.233,.084,.069));
    }
    if(fin)alpha+=.542;
#elif defined(ANTHIAS)
    iris=vec3(.441,.881,.991);lip=vec3(.926,.486,.248);
    c=vec3(1.12,.487,.117);
    if(body){
        c=mix(vec3(.861,.514,.429),c,smoothstep(-.761,.653,side));
        float d=y-.018+.168*(.437-x);
        c=mix(c,vec3(.839,.224,.353),band(d,.006,.006)*band(t-.176,.157,.058));
        scales=61.;metal=.806;
    }else if(fin){
        if(region==5.)c=vec3(.894,.174,.262);
        if(anal)c=mix(vec3(.881,.648,.304),yellow,t);
        alpha+=region==4.?.014:.311;
    }
#elif defined(SIX_LINE)
    iris=mix(vec3(.541,.137,.107),snow,band(abs(ey)-.48,.104,.081));lip=vec3(.853,.431,.169);
    vec3 green=vec3(.167,.513,.363);
    if(body){
        float d=(side+.382)*4.633;
        float line=band(fract(d)-.5,.189,.078)*band(d-3.,3.,.059);
        c=mix(vec3(.676,.383,.413),vec3(.251,.153,.604),smoothstep(-.724,.341,side));
        c=mix(c,vec3(.996,.459,.073),line*smoothstep(.117,.256,t));
        c=mix(c,green,smoothstep(.771,.966,t));
        c=mix(c,vec3(.954,.636,.397),smoothstep(.411,.917,-side)*(1.-smoothstep(.106,.309,t)));
        float spot=length(vec2(x+.225,y-.041));
        c=mix(c,azure,band(spot,.021,.004));c=mix(c,ink,band(spot,.013,.002));
    }else if(fin){
        c=tail?mix(green,lip,t):navy;alpha+=region==4.?.047:.331;
    }
#elif defined(YELLOWTAIL_DAMSEL)
    iris=vec3(.173,.18,.612);lip=navy;
    c=mix(vec3(.057,.086,.563),vec3(.164,.193,.912),smoothstep(-.735,.593,side));
    if(body){
        c=mix(c,yellow,smoothstep(.823,.873,t+.017*fleck));
        c+=vec3(.067,.171,.38)*band(y-.039,.005,.007)*band(t-.112,.091,.051);
        metal=.754;scales=43.;
        c+=vec3(.02,.06,.24)*band(fract(length(vec2(x-.397,y-.041))*58.)-.36,.16,.142)*band(t-.132,.076,.064);
    }else if(fin){
        c=tail?yellow:mix(navy,vec3(.236,.251,1.),ray);
        alpha+=tail?.61*(1.-smoothstep(.41,.687,t)):.226;
    }
#elif defined(LONGNOSE_HAWK)
    iris=vec3(.956,.728,.373);lip=vec3(.807,.217,.091);
    vec3 crimson=vec3(.691,.072,.026);
    c=snow;
    if(body){
        float row=fract(18.2*y+.041*sin(23.*x)+.18*x+.106*fleck);
        float col=fract(14.4*t+.144*side+.127*sin(23.*t)+.088*cloud);
        float lines=max(band(row-.47,.073,.029),band(col-.52,.057,.039)*smoothstep(.157,.331,t));
        c=mix(c,crimson,lines*smoothstep(-.866,-.41,side));
        c=mix(c,crimson,band(y-.027,.006,.004)*(1.-smoothstep(.17,.36,t)));
    }else if(fin){
        c=mix(c,crimson,ray*band(fract(t*4.)-.5,.111,.077));
        alpha+=.05;
    }
    if(region==18.)lip=mix(snow,crimson,.514+.446*cos(y*189.));
#elif defined(FIREFISH)
    iris=vec3(.426,.291,.847);lip=vec3(.752,.713,.321);
    vec3 orange=vec3(1.056,.228,.047),wine=vec3(.427,.019,.071);
    c=mix(vec3(.802,.799,1.01),orange,smoothstep(-.061,.109,-x));
    if(body){
        c=mix(c,vec3(.967,.846,.361),1.-smoothstep(.027,.133,t));
        c=mix(c,wine,smoothstep(.729,1.,t));
    }else if(fin){
        if(dorsal)c=mix(snow,azure,.29);
        if(tail)c=mix(wine,orange,ray*.351);
        if(region==4.)alpha*=.34;
        if(anal||region==7.)c=mix(orange,wine,u);
        alpha+=region==4.?.041:.474;
    }
#endif
    if(body){
        float gill=t-.255+.046*side*side;
        vec2 p=(vec2(x,y)+.0019*cloud)*scales+vec2(.57*side*side,.32*side+.16*sin(13.*x));
        float f=fract(p.y)-.5;
        float a=p.x+.5*mod(floor(p.y),2.)-1.71*f*f;
        float j=hash2(vec2(floor(a),floor(p.y)));
        float mask=metal*smoothstep(.0,.062,gill)*(1.-smoothstep(.26,.81,length(fwidth(p))))*band(f,.32,.18);
        float pearl=band(fract(a)-.76,.16,.16);
        c*=1.+mask*(.21*(j-.5)-.149*band(fract(a)-.157,.125,.115));
        c+=vec3(.096,.112,.104)*pearl*mask*(.22+j);
        c*=1.-.26*exp(-111.*abs(gill));
        c+=vec3(.108,.108,.097)*exp(-78.*abs(gill+.012));
        n=normalize(n+mask*vec3(.39*(fract(a)-.48),f*.41,0.));
        c+=vec3(.036,.044,.069)*pow(1.-max(0.,dot(n,eye)),2.);
#if defined(RIVER) || defined(REEF) || defined(ORNAMENTAL)
        float cheekLight=band(t-.196,.053,.062)*band(side+.28,.36,.34);
        c*=.91+.186*mottling;
        c+=vec3(.096,.124,.142)*smoothstep(.63,.83,glaze)*(mask+.81*cheekLight);
        c*=1.-.32*band(t-.24+.047*side*side,.0015,.0035)*band(side+.22,.42,.3);
        c*=1.-.46*band(length(vec2(x-eyeSpec.x-.048,(y-eyeSpec.y-.013)*1.4)),.004,.003);
        c*=1.-.35*smoothstep(.41,1.,-side);
        glint=.32;
#endif
        alpha=skin;
    }else if(fin){
        alpha=clamp(alpha,0.,1.)*(1.-smoothstep(.89,1.,t-.018*ray));
        c*=.886+.213*ray+.042*sin(435.*u);
        glint=.12;
    }else{
        alpha=1.;
        if(region==10.)c=iris*.41;
        else if(region==11.){
            float a=atan(y-eyeSpec.y,x-eyeSpec.x);
            c=iris*(.956+.138*cos(57.*a)+.065*cos(89.*a));
#if defined(RIVER) || defined(REEF) || defined(ORNAMENTAL)
            float rim=length(rest.xy-eyeSpec.xy)/eyeSpec.z;
            c*=.7+.33*ey+.35*glaze-.39*smoothstep(.78,.99,rim);
            c+=vec3(.316,.287,.21)*band(rim-.61,.026,.049);
#endif
        }else if(region==12.){c=vec3(.019,.015,.012);glint=.74;}
        else if(region==15.)c=vec3(1.02,.816,.109);
        else c=lip;
#ifdef ORNAMENTAL
        if(region==15.)c=vec3(.96,.897,.713);
        if(region==11.)c*=.86+.16*sin(angle*71.+glaze*4.);
#endif
    }
    c*=1.+.14*fine+.126*cloud;
    vec3 lit=c*(.67+.154*n.y+.529*max(0.,dot(n,sun)))+glint*pow(max(dot(n,h),0.),52.);
    if(region==12.)lit+=.78*pow(max(0.,dot(n,normalize(eye+vec3(-.47,.45,.0)))),66.);
    alpha*=opacity;
    if(alpha<.018)discard;
    fragment_color=vec4(lit*alpha,alpha);
}
