# PolyAqua sources and credits

The [MIT license](LICENSE) covers original PolyAqua code, models and shaders by Henry Luo. The assets below retain their own licenses. Each GLB carries credit in `asset.copyright`. The [model index](data/models.json) includes the credit, Aqua ID, catalog ID, geometry levels and available photographic references. [Source records](data/sources.json) contain upstream URLs and SHA-256 digests for the barramundi, Aquarium gallery and World Fish inputs.

## Green sea turtle · attribution required

[Sea Turtle](https://sketchfab.com/3d-models/sea-turtle-23dcb315dea44f5082b020b04710bd31) by [Eloi](https://sketchfab.com/Eloiart), licensed under [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/), via Aquaria. Aqua reoriented the bind pose, converted bone influences to flipper weights, adapted the material and texture bindings, simplified the mesh and added procedural swimming. Keep this attribution, license link and description of changes with the three `aqua-sea/sea-turtle` files and their derivatives.

## Aqua tank models

[Microsoft’s Barramundi Fish](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/BarramundiFish) is a CC0 1.0 asset. Aqua refined the body and jaw geometry, retained the original maps and mouth target, and added scales, a lateral line and swimming motion. The [barramundi](https://henry-luo.github.io/polyaqua/#habitat-fauna/barramundi) has three detail levels.

Aqua rebuilt the bubble-tip, carpet, long-tentacle and magnificent anemones, ribbon kelp, sea lettuce and turtle grass using dimensions and pigments from the CC0 objects credited below. The new geometry, vertex colors, and tissue effects use the [MIT license](LICENSE). Each specimen carries its flex weights and strand phases at all three levels.

## Blue-tipped Acropora

The [Acropora model](https://henry-luo.github.io/polyaqua/#habitat/acropora) uses the same colony variant and placement as the earlier release. Henry Luo’s new *Acropora tenuis* geometry and tissue texture use the [MIT license](LICENSE). The Acropora entry in the historical Aquaria credits refers to the previous model. The new colony uses [Corals of the World](https://www.coralsoftheworld.org/image/0074_C04_04/) and [Walt Smith International](https://waltsmith.com/PhotoGallery/CulturedCorals/S_Farm_A_tenuis.jpg) as visual references only.

## Aquarium gallery

[Nachat's Aquarium gallery](https://cda-social.github.io/aquarium/models-gallery.html) identifies the models and textures as [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). This covers the gallery fish, plants, driftwood, sand maps, the bigfin reef squid measurements and texture views and the nine `aquascaping/k*` and `aquascaping/r*` stones. Aqua adapted motion attributes, shape samples, topology and level selection. Some gallery IDs now display a World Fish replacement. The catalog ID identifies the published version.

## World Fish

97 entries use [World Fish GLB by codepawl](https://huggingface.co/datasets/codepawl/world-fish-glb/tree/d611224be0f7b357a1ff957eb4bd742e5017fab6), which credits the Fish Kit method by [@nachat_dayo](https://x.com/nachat_dayo). The [dataset notice](https://huggingface.co/datasets/codepawl/world-fish-glb/blob/d611224be0f7b357a1ff957eb4bd742e5017fab6/LICENSES.md) lists [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The adapter adjusts fin attachments, poses and geometry levels and adds procedural motion.

## Aquaria, Kelp, Rock and ProcThreeTree

- [Aquaria](https://github.com/nispa/Aquaria/tree/9e55edf9ebe7a620b840c01e83cfebf9b54753b8), © 2026 Aquaria contributors, [MIT](licenses/aquaria.txt). The [per-object credits](licenses/aquaria-objects.md) cover the CC0 object assets including the Seiryu sources. The terrain, procedural props, placement transforms and object adapters derive from Aquaria. This collection includes one complete variant per library ID. See the separate sea turtle attribution above.
- [Kelp](https://github.com/mrdoob/codevember-2026/tree/6c8166d0ecca815413b4aeb857cd03fd7ec90fe0/17), © 2026 mrdoob, [MIT](licenses/kelp.txt). Includes the three kelp fish, four giant kelp forms, seafloor algae, urchin and associated geometry, tissue map and shader adaptations.
- [ProcThreeTree](https://github.com/SamG-Coder/ProcThreeTree/tree/591002a62b6807d3876162e8477370ed8c5f1d5d) and its [tideline forms](https://github.com/SamG-Coder/ProcThreeTree/blob/8623be33d626b3e7d13900bdd4e1e981b9b01407/src/nature/tideline.js), © 2026 SamG-Coder and contributors, [MIT](licenses/treegen.txt). Includes adaptations of shell, reef and procedural plant geometry and surface patterns.
- Rock uses [Rock Lab](https://github.com/smithmw7/rock-lab), [MIT](licenses/rock-lab.txt), and [three-pinata](https://github.com/dgreenheck/three-pinata), [MIT](licenses/three-pinata.txt). Five tidepool forms use [Poly Haven maps and artist credits](licenses/rockery.md) under CC0.
- The browser modules under `vendor/` and shader adaptations use [three.js](https://github.com/mrdoob/three.js) 0.187.0, © 2010–2026 three.js authors, [MIT](licenses/three.txt).

The catalog links to photographs for comparison. Their respective owners retain the rights to the photographs. Preview images in this repository are renders of the models.

## Wiki photos

The [wiki](docs/wiki/) pages show reference photos from [Wikimedia Commons](https://commons.wikimedia.org/). The photos are not copied into this repository. Each page links to the file on Commons, and its caption names the author and license. [photos.json](docs/wiki/photos.json) records the file, author, license and license URL for every page. The wiki text is original PolyAqua work under the [MIT license](LICENSE).
