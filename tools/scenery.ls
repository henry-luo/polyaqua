// Select one complete Aquaria variant and keep its part transforms at all levels.
import cat: ~~.catalog
import gallery: ~~.gallery
import project: ~~.project
import lod: ~~.levels
import device: ~~.native_levels
import models: ~~.~~.aquaria.mod_models
import props: ~~.~~.aquaria.mod_procedural_scenery
import terrain: ~~.~~.aquaria.mod_terrain
import s: lambda.scene
let objects=[lod.charts("object",1)^,lod.charts("object",2)^]
let stones=[lod.charts("prop",1)^,lod.charts("prop",2)^]
fn materials(n) any^ => if (name(n)^=='material') [{*:n}] else
 [for (c in content(n)^ where c is element) *materials(c)^]
fn native(m) any^ {
 let key=m.name
 let simple=key in props.KINDS
 let sets=if (simple) [for (i,g in props.geometries(key)^)
   [{geo:g,index:i,mat:{color:if (key=="shell") "#e8d6bc" else "#83786c"},maps:[]}]]
 else {
  let assets=[for (i,v in models.SOURCE_VARIANTS[key]) device.object_asset(key,i,0)^];
  [for (group in models.source_groups(key)^) [for (part in group.parts,let n=assets[part.index],
   let mats=materials(n)^,let maps=models.source_textures(n)^)
   for (j,g in models.source_geometries(n)^)
    {geo:g,index:part.index,transform:part.matrix,mat:mats[j] or mats[0],maps:[for (t in maps) {*:t}]}]]
 }
 let counts=[for (group in sets) sum([for (p in group) len(p.geo.indices)^])^]
 // Preserve the published Acropora variant when all three have the same budget.
 let index=if (key=="acropora") 2 else index_of(counts,max(counts)^)
 let parts=sets[index]
 let charts=if (simple) stones else objects
 let geo=[for (i in 0 to 2,p in parts,
  let g=if (i==0) p.geo
    else if (key=="acropora") models.source_geometries(device.object_asset(key,p.index,i)^)^[0]
    else lod.reduce_mesh(p.geo,charts[i-1],key++"-"++string(p.index)^,null)^)
    {*:g,transform:p.transform}];
 {geometry:geo,variant:index,materials:[for (p in parts) p.mat],textures:[for (p in parts) *p.maps]}
}
fn ground(m) any^ {
 let a=project.template("empty")^.aquaria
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
  let data=if (m.kind=="vent") nozzle()^ else if (m.kind=="sand") ground(m)^ else native(m)^
  let row={id:id,family:cat.FAMILIES[m.family],height:m.size,source:m.source,*:data}
  output(row,sys.proc.self.env.POLYAQUA_OUT++replace(id,"/","--")++".json",{format:'json',atomic:true})^
 }
}
