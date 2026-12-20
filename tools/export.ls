import fixtures: ~~.fixtures
import cat: ~~.catalog
import project: ~~.project
import gallery: ~~.gallery
import marine: ~~.marine
import freshwater: ~~.freshwater
import benthic: ~~.benthic
import kelp: ~~.kelp
import coast: ~~.kelp_fish
import submerged: ~~.submerged
import shells: ~~.shells
import sponges: ~~.sponges
import clams: ~~.bivalves
import rocks: ~~.rocks
import shared: ~~.~~.coral.prototype
import coral: ~~.~~.coral.catalog
import recipe: ~~.~~.coral.recipe
fn prepared(m) any^ =>
 if (m.fixture) fixtures.prepare(m,m.heightM,0,[0.015,0.0,0.003])^
 else if (m.world!=null or m.source=="Gallery") gallery.prepare(m,gallery.load(m)^,[0.015,0.0,0.003])^
 else if (m.kelp!=null) coast.load(m)^
 else if (m.frond!=null) kelp.prepare(m,kelp.load(m)^,[0.015,0.0,0.003])^
 else if (m.animal!=null) marine.load(m)^
 else if (m.kind=="fish" and m.crawler) benthic.load(m)^
 else if (m.kind=="fish") freshwater.load(m)^
 else if (m.submerged) submerged.prepare(m,submerged.load(m)^,[0.015,0.0,0.003])^
 else if (m.bivalve) clams.prepare(m,m.heightM,0)^
 else if (m.sponge) sponges.prepare(m,m.heightM,0)^
 else if (m.shell) shells.prepare(m,m.heightM,0)^
 else rocks.prepare(project.place("stone",m.id,0.0,-0.25)^.recipe,0)^
fn item(m) any^ {
 let isCoral=m.kind=="coral"
 let plan=if (isCoral) coral.plan(recipe.preset(m.name)^)^ else null
 let proto=if (isCoral) null else prepared(m)^
 let groups=if (isCoral) [for (i in 0 to 2) shared.prototype(plan,0,i,1.0,[1.0,0.0])^.groups] else []
 let geo=if (isCoral) [for (gs in groups,g in gs) {*:g.geo,instances:g.matrices}] else
   [for (g in proto.resources where name(g)^=='geometry') {*:g}]
 let mats=if (isCoral) [for (gs in groups,g in gs) {*:g.mat}] else
   [for (v in proto.resources where name(v)^=='material') {*:v}]
 let maps=if (isCoral) [] else [for (v in [*proto.resources,*(proto.maps or [])] where name(v)^=='texture') {*:v}]
 let sw=m.world.swim or m.swim;
 {id:m.id,family:cat.FAMILIES[m.family],source:m.source,habitat:m.habitat or (if (m.freshwater) "Freshwater" else if (m.marine) "Marine" else null),
  length:sw.length,height:m.heightM,flat:sw.flat,frequency:sw.freq,rigid:sw.rigid,crawler:m.crawler,
  clip:m.clip or m.animal.clip,polar:m.animal.polar,card:m.card,alias:m.aliases,
  geometry:geo,materials:mats,textures:maps,parts:[for (gs in groups) len(gs)^]}
}
pn main() {
 let ids=parse(sys.proc.self.env.POLYAQUA_IDS,'json')^
 for (id in ids) {
  let m=cat.card(id)^
  let row=item(m)^
  output(row,sys.proc.self.env.POLYAQUA_OUT++replace(id,"/","--")++".json",{format:'json',atomic:true})^
 }
}
