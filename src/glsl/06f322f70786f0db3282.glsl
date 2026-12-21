vec2 fish_bend_turn(vec2 v,float angle){float c=cos(angle),s=sin(angle);return vec2(v.x*c-v.y*s,v.x*s+v.y*c);}
void fish_deform(inout vec3 p,inout vec3 n,vec3 rest,float phase,float amplitude,float effort,float bend,bool curved){
 float rear=1.0-smoothstep(-0.5,0.25,rest.x),wave=sin(phase-rest.x*6.0),sweep=amplitude*effort;
 p.z+=wave*sweep*rear;p.x-=abs(wave)*sweep*0.15*rear;
 if(curved){float normal_angle=bend*max(0.2-rest.x,0.0);n.xz=fish_bend_turn(n.xz,normal_angle);
  float d=max(0.2-p.x,0.0),curvature=abs(bend)<0.0001?0.0001:bend,angle=curvature*d,ahead=max(p.x-0.2,0.0);
  vec2 spine=vec2(0.2+ahead-sin(angle)/curvature,-(1.0-cos(angle))/curvature);
  p.xz=spine+fish_bend_turn(vec2(0.0,p.z),angle);}}
float fish_gill_breath(float seconds,float rate,float slot){
 float moment=fract(sin(slot*12.9898)*43758.5453);
 return 0.5-0.5*cos(6.2831853*(seconds*rate+moment));}
void fish_gill_move(inout vec3 p,vec3 rest,vec4 gills,vec3 config,float breath){
 float edge=gills.x+config.y*pow(rest.y-0.5*(gills.y+gills.z),2.0);
 float cover=(1.0-smoothstep(edge,edge+0.07,rest.x))*smoothstep(edge-0.012,edge,rest.x);
 float span=smoothstep(gills.z,gills.z+0.03,rest.y)*(1.0-smoothstep(gills.y-0.03,gills.y,rest.y));
 p.z+=sign(rest.z)*max(gills.w,0.0)*cover*span*breath;}

out vec3 aquaNormal,aquaWorld,aquaTint,specimenRest,specimenEye;
out float aquaAlpha,specimenFin;
out vec2 aquaUV;
void main(){
 float phase=motor.x;
 uint masks=floatBitsToUint(fishMotion.y);
 specimenFin=float(masks&4095u)/4095.;
 specimenEye=vec3(position.xy-vec2(.447,-.031),float((masks>>12u)&1023u)/1023.);
 specimenRest=position;
 float breath=.5-.5*cos(phase);
 vec3 p=position+fishDirection.xyz*fishMotion.x*.08*breath,n=normal;
 fish_gill_move(p,position,vec4(.25,.012,-.124,.006),vec3(1.1,6.,.06),breath);
 fish_deform(p,n,position,phase,.06,motor.y,0.,false);
 aquaNormal=n;
 aquaWorld=p*anchor.w;
 aquaTint=vec3(1.);
 aquaAlpha=1.;
 aquaUV=uv;
 gl_Position=projection_matrix*view_matrix*vec4(aquaWorld,1.);
}