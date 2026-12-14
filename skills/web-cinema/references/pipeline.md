# Browser rendering and baking

The web and dual-output projects include a ready-to-use light bake. Run these commands from the generated project directory.

```sh
npm ci
npm run build
npm test
npm run test:reflections
```

Open `dist/Abyss-07.html` directly in a WebGL 2 browser. The finished file embeds the scene, shaders, atlas, JavaScript, WebAssembly and runtime licenses. If you rename the HTML, update both the build and verification paths.

## Work in the right coordinate space

The native scene uses meters, +Y up and +Z forward. Three.js looks along −Z. The loader in `src/scene.ts` flips the Z component of both positions and normals. The reflection bounds and actor centers undergo the same conversion. Avoid flipping a second time.

- **Geometry.** Define materials in `native/bay.hpp` with `setup`. Build the static set in `scenery`. See `native/scene.hpp` for boxes, planes, rods, tubes, tori, ellipsoids, Bézier curves and triangles. Bevel hard edges in the foreground. Check small gaps, contact shadows and decal offsets.
- **Materials.** The four quadrants of `src/atlas.png` contain teal marine paint, brass, scuffed floor steel and gunmetal. The texture prompt is preserved in `material-prompt.txt`. `src/surface.glsl` blends triplanar samples and derives small normal changes from texture height. Match sign indices between `src/scene.ts` and `native/bay.hpp`.
- **Lighting.** `native/lighting.h` defines the window, sconces and ceiling light positions. `native/bake.metal` samples the emitters for indirect light. `src/surface.glsl` handles direct light and specular response. The flashlight has a live depth map. Check the light housings and the window geometry used by the shafts in `src/post.ts` after moving a fixture.
- **Motion.** `native/drifters.inc` lists the jellyfish centers and radii. `src/sea.ts` and `src/sea.glsl` animate the mesh and the underwater environment. Replace the call to `ocean(scene,U)` when changing the subject. The swinging instrument demonstrates irradiance probe lookup.
- **Interaction.** `src/walk.ts` uses a Rapier capsule and static collision boxes. Rebuild the colliders when you change a passage or the scale of the room. `src/main.ts` controls the camera and inputs. Match changes in `src/index.html` and `verify.mjs`.
- **Postproduction.** `src/post.ts` applies depth-limited shafts, history reprojection, neighborhood clamping, five bloom levels and a film curve. If moving transparent surfaces leave trails, check history weight first. The renderer has no per-object velocity buffer. The final output is SDR.

## When to rebake

Change static geometry, diffuse colors or the positions of baked emitters on a Mac with a Metal ray-tracing device and Apple Clang. Use a small test first.

```sh
npm run bake -- 12
npm run build
npm run bake -- 96
npm run build
```

Exposure, interface, postprocessing and water-surface controls can reuse the existing bake. On a machine without compatible hardware, use the supplied bake and flag any lighting mismatch after editing the geometry.

## Packed data

`native/bake.mm` unwraps triangles along their longest edge and stores independent charts with a half-texel offset. Tiny triangles may get just one sample. Inspect normals and thin geometry when light leaks through a wall. The sample includes cabin-specific orientation corrections. Light maps have no mip chain.

`native/bake.metal` traces up to two diffuse intersections with cosine-weighted hemisphere sampling. Cold and warm contributions occupy separate RGB groups. Ambient occlusion and window visibility occupy their alpha channels. Decode a stored channel as five times its square.

The little-endian header contains five unsigned 32-bit integers for vertex count, material count, chart width, chart height and samples per point. It is followed by eight floats per material, four floats per vertex for position and material index, three signed 16-bit normal components per vertex, and five unsigned 16-bit values for light UV, label UV and label index. The last section stores the charts and the 12 × 8 × 16 grid of six-direction probes, eight bytes per item. Probe directions are −X, +X, −Y, +Y, −Z, +Z. Update the decoder if the layout changes.

## Verify the scene

`npm test` launches the installed Google Chrome in offline mode. Inspect the starting composition, floor, near and reverse views, movement, flashlight, controls, portrait layout and saved still. Hold the camera and use Space to freeze motion. Test bounce with G and the two reflection passes with R and V. See [reflection checks](reflections.md) for the water test. Report the actual renderer when discussing performance.
