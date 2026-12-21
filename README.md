# PolyAqua

Explore **626 aquatic models** in your browser and download any one as a GLB. Rotate a flame angelfish, watch a turtle swim or inspect the structure of a branching coral. Each model comes in three levels of detail.

**[Open PolyAqua](https://henry-luo.github.io/polyaqua/)** · **[Wiki](https://henry-luo.github.io/polyaqua/docs/wiki/)** · [Clownfish](https://henry-luo.github.io/polyaqua/#nachat-fish/kakurekumanomi) · [Axolotl](https://henry-luo.github.io/polyaqua/#aqua-life/axolotl) · [Red lionfish](https://henry-luo.github.io/polyaqua/#world-fish/pterois-volitans) · [Anchor hammer](https://henry-luo.github.io/polyaqua/#homer-coral/hammer)

[![PolyAqua showing a flame angelfish with Swim and Glide controls](docs/viewer.png)](https://henry-luo.github.io/polyaqua/)

PolyAqua publishes the model library from Aqua, developed in [Lambda Script](https://github.com/henry-luo/lambda). It joins [PolyPlant](https://github.com/henry-luo/polyplant) and [PolyFlora](https://github.com/henry-luo/polyflora) in the [PolyWorld](https://github.com/henry-luo/polyworld) family. The browser viewer uses [three.js](https://threejs.org). The models are ready to use independently of the original aquarium editor.

## Find a model

Choose **Freshwater Fish** or **Saltwater Fish** from the category list. Search by common name, scientific name or Aqua ID. Press **/** to search and the **up and down arrows** to move through the results. On a phone, open **Library** first. Select **Model details** for a three-view sheet, triangle counts, file sizes, sources and available photo links.

| [Flame angelfish](https://henry-luo.github.io/polyaqua/#aqua-sea/flame-angel) | [Green sea turtle](https://henry-luo.github.io/polyaqua/#aqua-sea/sea-turtle) | [Blueface angelfish](https://henry-luo.github.io/polyaqua/#aqua-sea/blueface-angel) | [Axolotl](https://henry-luo.github.io/polyaqua/#aqua-life/axolotl) |
|:-:|:-:|:-:|:-:|
| ![Flame angelfish](docs/cards/aqua-sea/flame-angel.webp) | ![Green sea turtle](docs/cards/aqua-sea/sea-turtle.webp) | ![Blueface angelfish](docs/cards/aqua-sea/blueface-angel.webp) | ![Axolotl](docs/cards/aqua-life/axolotl.webp) |
| ![Bottlenose dolphin](docs/cards/aqua-sea/bottlenose.webp) | ![White water lily](docs/cards/plant2/white-lily.webp) | ![Longsnout seahorse](docs/cards/aqua-sea/seahorse.webp) | ![Skunk cleaner shrimp](docs/cards/aqua-sea/cleaner-shrimp.webp) |
| [Bottlenose dolphin](https://henry-luo.github.io/polyaqua/#aqua-sea/bottlenose) | [White water lily](https://henry-luo.github.io/polyaqua/#plant2/white-lily) | [Longsnout seahorse](https://henry-luo.github.io/polyaqua/#aqua-sea/seahorse) | [Skunk cleaner shrimp](https://henry-luo.github.io/polyaqua/#aqua-sea/cleaner-shrimp) |

| Category | Entries | Category | Entries |
|---|---:|---|---:|
| Freshwater Fish | 190 | Saltwater Fish | 256 |
| Invertebrates | 45 | Water plants | 37 |
| Marine mammals | 12 | Corals and sponges | 33 |
| Amphibians | 2 | Rocks and wood | 41 |
| Reptiles | 1 | Equipment | 10 |
| Substrate | 2 | Decorations | 6 |

**All categories** lists 626 distinct entries, including variants. Nine fish tagged for both habitats appear in both fish filters. The fish-shaped Taiyaki pastry is under Decorations.

The [barramundi](https://henry-luo.github.io/polyaqua/#habitat-fauna/barramundi) appears in both fish filters. Try the [bubble-tip anemone](https://henry-luo.github.io/polyaqua/#habitat/bubble-tip-anemone) and [ribbon kelp](https://henry-luo.github.io/polyaqua/#habitat/ribbon-kelp) to see how currents move the tips while the bases stay anchored. Older tank links open their current equivalents.

## View and download

- Each model opens centered between its title and the toolbar, with room for movement. Drag to orbit, scroll or pinch to zoom, and use **Reset camera** to restore the opening view. Choose **Front**, **Side** or **¾** for fixed views. Use the orbit, wireframe and expand controls to inspect a surface.
- When several animations are available, choose one beside the play button in the bottom toolbar. Try **Swim** and **Glide** on the [flame angelfish](https://henry-luo.github.io/polyaqua/#aqua-sea/flame-angel) or **Crawl** and **Idle** on the [axolotl](https://henry-luo.github.io/polyaqua/#aqua-life/axolotl). The underline marks the active animation.
- Pick **L0 Full**, **L1 Game** or **L2 Mobile**. The viewer keeps the camera, selected animation and playback time across level changes. **Share** copies a link to the model and level.
- **Download GLB** saves the selected level as a static glTF 2.0 model with embedded materials. The menu also offers a transparent PNG, a three-view image and, for 488 moving animals, an **Animated GLB**.
- The live viewer animates 571 entries. Of these, 446 have a second procedural motion. **Animated GLB** exports one cycle of the selected motion as 12 position morph targets. Longer secondary movements, procedural lighting, current effects and tank behavior stay in the viewer or the original simulation. The GLB uses vertex colors and PBR maps, so fine markings can look different in another renderer.

## Wiki

The [wiki](https://henry-luo.github.io/polyaqua/docs/wiki/) has a static page for each of the 626 entries, and an index with a search box and category filter. Each page has a short article, a facts table, a reference photo, the three-view sheet and the live viewer in a frame (`?embed#id`, the viewer without its library and header). The frame keeps the level buttons and animations. **Open in PolyAqua** opens the same model and level in the full viewer, and **Wiki** in the viewer opens the selected model's page. Variants share one article and photo, such as the six Seiryu stones and the four discus color forms. 618 pages have a photo. Eight, mostly equipment, have none because no suitable free photo was found.

- **Text.** `docs/wiki/text/<group>/<name>.md` holds each page's facts as `key: value` lines, then a `---` line, then the article in light Markdown. Living things use `kingdom`, `phylum`, `class`, `order`, `family`, `native`, `habitat`, `size` and `diet`. Equipment, rocks and decorations use `type`, `material`, `origin` and `use`. `also` gives other names, `scientific` replaces the catalog's scientific name and `models: id, id` shares the article with further entries. `[[group/name]]` or `[[group/name|words]]` links to another page.
- **Photos.** `node tools/wiki-photos.mjs` finds a photo on Wikimedia Commons for each page that lacks one and records it, with its author and license, in `docs/wiki/photos.json`. It takes the lead image of the English Wikipedia article for the `article` fact, the scientific name or the common name, and passes over maps and drawings while a photo is available. The pages link to the photos on Commons, and each caption credits its author. To choose a different photo, add `photo: File:Name.jpg` and optionally `caption:` to the facts and run the tool again, for example `node tools/wiki-photos.mjs aqua-sea/flame-angel`. `photo: none` keeps a page without a photo. The tool pauses between requests to stay within Wikimedia's rate limit, so a full `--refresh` takes several minutes.
- **Pages.** `node tools/wiki.mjs` writes the pages and the index from the texts, the photos and the catalog, and removes pages of entries no longer in the catalog. `--check` lists entries without a text or photo. The pages share `docs/wiki/wiki.css`.

The wiki text is under the MIT license with the rest of PolyAqua. Each photo keeps its own license, given in its caption.

## Use the files directly

[Browse the GLBs](models/) or read [the JSON catalog](data/models.json). Each record has a stable ID, category, credit and three level records with a path, triangle count, file size, estimated decoded texture bytes and SHA-256 digest. Texture estimates use RGBA8 before mipmaps. The `catalogId` field identifies replacements and shared models. The viewer uses `family` and `habitat` to group models. Freshwater Fish includes Freshwater and Planted. Saltwater Fish includes Marine, Reef and the three kelp forest fish. The optional `motion` and `alternateMotion` fields describe the viewer’s procedural animations. The internal `kind` field groups all moving animals under the same rendering route.

| Level | Example | Highest triangle count | Combined GLB size |
|---|---|---:|---:|
| L0 · full | [Flame angelfish](models/aqua-sea/flame-angel.lod0.glb) | 4,427,256 | 587 MB |
| L1 · game | [Flame angelfish](models/aqua-sea/flame-angel.lod1.glb) | 16,496 | 166 MB |
| L2 · mobile | [Flame angelfish](models/aqua-sea/flame-angel.lod2.glb) | 7,460 | 111 MB |

GLBs use metres and Y up. Swimmers face +X. Some large species use Aqua's aquarium display scale. Coral counts include the repeated branches and polyps. Use a reader with `EXT_mesh_gpu_instancing` for those colonies and `EXT_texture_webp` for WebP textures. Some small meshes still carry high-resolution maps. A reader may need to generate tangent space for normal maps.

## Run locally

With Node.js 22 or later, run `npm start` and open [localhost:8080](http://127.0.0.1:8080/). The viewer needs WebGL 2. The checked-in browser modules work offline. A full checkout includes about 865 MB of GLBs. The viewer fetches the chosen model and level on demand.

To use the library in an ES module, serve this checkout and use the import map from [index.html](index.html).

```js
import { catalog, loadModel } from './src/aqua.js';

const rows = await catalog();
const fish = rows.find(row => row.id === 'aqua-sea/flame-angel');
const model = await loadModel(fish, 1);
scene.add(model.object);
model.pose(0.5); // Call with elapsed seconds before each frame.
// When finished, remove model.object from the scene and call model.dispose().
```

The release includes the extracted geometry, shaders, previews, viewer and export tools. The upstream procedural builders and aquarium simulation run in the authoring checkout. [Build and test notes](docs/build.md) describe how the library is prepared and checked.

## Licenses

Original PolyAqua work is [MIT licensed](LICENSE). See [sources and credits](NOTICE.md) for the terms on imported models, materials and code. **The green sea turtle requires attribution to Eloi under CC BY 4.0.** Each GLB embeds its credit.
