uniform float seconds;
 out vec4 specimenLeaf;
 out vec2 plant_uv;
 out vec3 plant_world,plant_normal,painted;
 void main(){
   vec3 p=position;
   float sway=flex.x,phase=flex.y*6.2831853;
   float bend=sway*sway;
   #ifdef ANEMONE
   float t=seconds*(.75+.5*fract(flex.y*7.31));
   p.xz+=vec2(sin(t*1.7+phase-2.4*sway),cos(t*1.2+phase*1.3-2.*sway))*.055*bend;
   p.xz+=vec2(sin(2.7*seconds+46.*flex.y-3.*sway),cos(1.7*seconds+33.*flex.y))*.013*bend;
   #else
   p.xz+=vec2(sin(1.5*seconds+1.5*sway),cos(1.1*seconds))*.065*bend;
   p+=normal*.016*bend*sin(seconds*1.6+position.x*17.+position.z*9.);
   #endif
   specimenLeaf=vec4(position,sway);
   plant_world=(model_matrix*vec4(p,1.)).xyz;
   plant_normal=normalize(mat3(model_matrix)*normal);
   painted=color.rgb;plant_uv=uv;
   gl_Position=projection_matrix*view_matrix*vec4(plant_world,1.);
 }