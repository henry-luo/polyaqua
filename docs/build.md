# Running and checking PolyAqua

For local viewing, run `npm start` in the repository root with Node.js 22 or newer. The static site uses the checked-in three.js modules. GitHub Pages serves the repository root on `main`. No server-side rendering or API keys are needed.

## Checks

- `npm test` checks IDs, credits, file lengths, SHA-256 digests, detailed triangle counts including GPU instances, texture sizes, shader dependencies and preview files.
- `npm ci` installs development tools. Then `npm run test:all` also runs the Khronos glTF Validator on every GLB.
- Set `CHROME` to your Chrome or Chromium executable if you use a different path from the macOS default. `npm run test:browser` checks the toolbar on desktop, tablet and phone widths, exercises switching embedded glTF clips, validates 42 animated downloads and checks the wiki pages and the framed viewer. `npm run test:browser -- --all` additionally checks for changing morph positions in every supported animal export.
- `node tools/motions.mjs` updates `alternateMotion` in the catalog. It compares vertex positions at three matching phases with normal and reduced effort. The toolbar offers Glide or Idle only when the second motion differs from the first and continues to animate at every level.
- `node tools/wiki.mjs --check` lists wiki entries without a text or photo. The [README](../README.md#wiki) describes the wiki sources and tools.
- `node tools/preview.mjs` rewrites the model cards and comparison sheets. It renders two phases per level and checks pixel coverage. Pass space-separated Aqua IDs to update a subset. The ignored `preview.log` holds the visible and changed pixel counts.

The first release rendered 650 entries at all three levels and checked 1,461 animated exports. The static GLBs passed validation with two types of warning. Some viewers generate tangents at load time and the validator cannot inspect all features of WebP images. The browser checks exercise the textured models. A pixel difference establishes that something moved. It cannot certify anatomical accuracy.

## Refreshing the library

These steps are for maintainers with the complete Aqua authoring checkout, assets, a built Lambda runtime, Python 3, Node.js, Chrome and the `cwebp` command. Work in a clean release tree and keep intermediate JSON outside the repository. The generated public artifacts can be used without these tools.

```sh
npm ci
export LAMBDA_ROOT=/path/to/built/lambda
export AQUA_SOURCE=/path/to/authoring-checkout
work=$(mktemp -d)
python3 tools/extract.py "$AQUA_SOURCE" "$work"
node tools/bake.mjs "$AQUA_SOURCE" "$work"
node tools/pack.mjs "$AQUA_SOURCE" "$work"
node tools/motions.mjs
node tools/preview.mjs
node tools/wiki.mjs
npm run test:all
npm run test:browser -- --all
```

The extractor stages short Lambda harnesses in the author's ignored `aqua/temp` directory and runs the original library builders. It uses the published default coral growth plans, the largest full-detail variant of each Aquaria object, the bounded floor surface for each substrate, and the nozzle for the vent. The same Aquaria variant is kept at every level. A few reduced meshes therefore have fewer triangles than the per-level maxima of all possible variants.

The packer checks the inventory against the model registry and records input revisions in [sync.json](../sync.json). It retains the model-space attributes for live animation. Embedded maps use glTF texture orientation. Procedural charts keep their original coordinates. The color pass samples Aqua shaders at vertices for readers that use standard materials. The viewer evaluates the live surfaces in WebGL 2. Aquaria foliage uses a simplified current animation.

For the initial release the largest L1 and L2 triangle counts were 16,496 and 7,460 against limits of 16,500 and 7,500. Embedded images contribute to the GLB byte count. Aqua's internal mesh storage limits exclude those shared images. For memory planning use the per-level `textureBytes` alongside the geometry and download sizes. The five Poly Haven stone sets retain 2K maps at L0 and use 1K and 512-pixel maps at L1 and L2.

Before publishing a refresh, review the diff for removed or renamed outputs, updated upstream credits, unintended local paths and new photo links. Check the model appearance separately from file validation.
