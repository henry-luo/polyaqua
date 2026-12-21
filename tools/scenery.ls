// Select one complete Aqua tank variant and keep its part transforms at all levels.
import cat: ~~.catalog
import gallery: ~~.gallery
import project: ~~.project
import lod: ~~.levels
import device: ~~.native_levels
import models: ~~.tank.models
import terrain: ~~.tank.terrain
import data: ~~.tank.data
import s: lambda.scene
import shaders: ~~.tank.shaders

// Use the tank's motion, masks and surface detail in the single-model studio.
// The glTF material remains independent of these live shader programs.
let scales=input("scales.glsl",'text')^
let tissue=input("tissue.glsl",'text')^
let skin=input("skin.frag.glsl",'text')^
let fish_vertex=shaders.FISH_DEFORMATION++shaders.FISH_GILL_VERTEX++"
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
}"
let fish_fragment="#define SKIN_MAP\n#define SKIN_NORMAL\n#define FISH_SKIN\n"++
 "in vec3 specimenRest,specimenEye;in float specimenFin;
 const float rowCount=53.;
 const vec3 sheen=vec3(.20,.22,.21);
 vec3 fish_diffuse;
 void silver(inout vec3 base,inout vec3 n,vec3 v_world){
 vec4 detail=vec4(0.);
 "++scales++"}\n"++replace(skin,"vec3 sun=normalize(scene_sun);",
 "silver(base.rgb,n,aquaWorld);vec3 sun=normalize(scene_sun);")^
fn living(key,mat) any^ {
 let tag=if (ends_with(key,"anemone")^) "#define ANEMONE\n"
   else if (key=="ribbon-kelp") "#define KELP\n" else if (key=="turtle-grass") "#define GRASS\n" else ""
 let inputs=" vec3 plant_world,plant_normal,painted;"
 let vertex=tag++"uniform float seconds;
 out vec4 specimenLeaf;
 out vec2 plant_uv;
 out"++inputs++"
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
 }"
 let fragment=tag++"in vec4 specimenLeaf;
 in vec2 plant_uv;
 in"++inputs++"
 void main(){
   vec3 v=normalize(camera_position-plant_world);
   vec3 n=normalize(plant_normal)*(gl_FrontFacing?1.:-1.);
   float plant_tone=.5;
   vec3 base=painted*mix(.48,1.15,clamp(specimenLeaf.y,0.,1.)),plant_diffuse;
 "++tissue++"
   float nl=dot(n,normalize(scene_sun));
   vec3 light=base*(.68+.59*max(0.,nl)+.32*max(0.,-nl)+.11*n.y);
   fragment_color=vec4(light,1.);
 }";
 {*:mat,vertex:vertex,fragment:fragment,uniforms:{seconds:0.0}}
}
fn materials(n) any^ => if (name(n)^=='material') [{*:n}] else
 [for (c in content(n)^ where c is element) *materials(c)^]
fn native(m) any^ {
 let key=m.name
 let assets=[for (i,v in models.SOURCE_VARIANTS[key]) device.object_asset(key,i,0)^]
 let counts=[for (n in assets) len(models.source_geometries(n)^[0].indices)^]
 let index=if (key=="acropora") 2 else index_of(counts,max(counts)^)^
 let asset=assets[index]
 let matrix=models.SOURCE_VARIANTS[key][index].matrix
 let geo=[for (i in 0 to 2,let n=if (i==0) asset else device.object_asset(key,index,i)^,
    let g=models.source_geometries(n)^[0]) {*:g,transform:matrix,*:(if (key=="acropora") {} else {attributes:{flex:g.uvs1}})}]
 let mats=materials(asset)^;
 {geometry:geo,variant:index,materials:if (key=="acropora") mats else [living(key,mats[0])^],textures:[for (t in models.source_textures(asset)^) {*:t}]}
}
// The population fish uses the refined rest pose and the same two remaps as Aqua.
fn barramundi() any^ {
 let key="barramundi"
 let body=models.fish_streams(input("assets/specimens/barramundi-0.ply")^)^
 let asset=models.fish_source(key,false,[body])^
 let mat=materials(asset)^[0]
 let geo=[for (i in 0 to 2,let g=if (i==0) body else
    lod.reduce_mesh(body,device.EDITION_LEVELS[string(i)^],"barramundi-0",null)^)
    {*:g,attributes:{fishMotion:g.uvs1,fishDirection:g.tangents}}];
 {geometry:geo,length:data.species(key)^.length.mean,habitat:"Both",frequency:1.1,
  materials:[{*:mat,vertex:fish_vertex,fragment:fish_fragment,
   uniforms:{albedo:[1.0,1.0,1.0],skinMap:mat.texture,normalMap:mat['normal-texture']}}],textures:[for (t in models.source_textures(asset)^) {*:t}]}
}
fn ground(m) any^ {
 let a=project.template("empty")^.habitat
 let sand=gallery.sand(gallery.load(m)^)^
 let u=sand.uniforms;
 {geometry:[for (d in [[240,120],[128,64],[86,43]]) terrain.visible_mesh(a,d[0],d[1],true)^],
  textures:[for (t in sand.maps) {*:t}],materials:[{texture:u.surface_map,'normal-texture':u.normal_map,color:u.sand}]}
}
fn nozzle() any^ => {
 geometry:[for (d in [[8,12],[6,9],[4,6]]) {*:s.sphere(d[0],d[1])}],
 textures:[],materials:[{color:"#566056",roughness:0.8}]}
pn main() {
 let ids=parse(sys.proc.self.env.POLYAQUA_IDS,'json')^
 for (id in ids) {
  let m=cat.card(id)^
  let result=if (m.population) barramundi()^ else if (m.kind=="vent") nozzle()^ else if (m.kind=="sand") ground(m)^ else native(m)^
  let row={id:id,family:cat.FAMILIES[m.family],height:m.size,source:m.source,*:result}
  output(row,sys.proc.self.env.POLYAQUA_OUT++replace(id,"/","--")++".json",{format:'json',atomic:true})^
 }
}
