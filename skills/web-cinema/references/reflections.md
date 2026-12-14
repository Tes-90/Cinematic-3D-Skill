# Floor and water reflections

Choose the surface by how it should behave at a grazing angle. Damp metal needs a roughness pattern, while a standing pool needs a separate height and a moving normal field.

| Preset | Result |
| --- | --- |
| `dry` | Matte deck with direct highlights and no planar reflection |
| `wet` | Damp floor with local variations in wetness and blur |
| `mixed` | Wet deck and a separate, smaller pool |
| `water` | A larger water plane above a matte floor |

## Control the surfaces

Edit `native/reflection.h` in the web and shared projects, or `src/reflection.h` in the film project. Each renderer reads the same numeric definitions. Use one decimal literal per line for scalar values, and integer 0 or 1 for switches.

| Definition | Meaning |
| --- | --- |
| `CINE_FLOOR_Y` | Floor elevation in meters. Align custom meshes to it, then rebake the web geometry. |
| `CINE_WETNESS` | Wetness from 0 to 1 on materials tagged `WET`. |
| `CINE_FLOOR_REFLECT` | Floor reflection switch. Set a nonzero wetness to see the reflection. |
| `CINE_POOL` | Water layer switch. |
| `CINE_WATER_REFLECT` | Water reflection switch, independent of the layer itself. |
| `CINE_POOL_Y` | Absolute water level in meters. Set it above the floor. Their difference sets the nominal water depth. |
| `CINE_POOL_X`, `CINE_POOL_Z` | Pool center in native coordinates. The web build handles the Z conversion. |
| `CINE_POOL_WIDTH`, `CINE_POOL_LENGTH` | Positive full extents in meters along X and Z. |
| `CINE_WAVE` | Normal perturbation from 0 to 2. Use 0 for still water. |
| `CINE_WATER_ROUGHNESS` | Roughness from 0 to 1. Higher values spread the reflected detail. |

Rebuild the HTML after editing these defaults. Changes to water level, coverage, wetness and ripple strength can reuse the existing light bake. The sample has one horizontal floor and one rectangular water surface. Pool walls, stones and raised ground can hide its edges. For an irregular puddle, apply a shared boundary mask to both receivers and use a matching mesh in the film. Wave silhouettes, buoyancy and breaking surf require extra geometry or simulation.

## WebGL path

Give a floor material the `WET` tag in `g.surface(rgb, roughness, metalness, WET)`. The loader separates receiver triangles by material and elevation. In `src/reflections.ts`, each visible plane gets a reflected camera at `2 * height - eye.y`. Reflect the viewing direction and up vector too. The oblique clip plane rejects geometry below the surface. Hide the receivers and detach target textures while capturing. Restore the previous target and visibility afterward.

`src/surface.glsl` chooses a mip level based on the local wetness. The submerged region suppresses the deck reflection to avoid double images. `src/water.glsl` combines four traveling waves, a Fresnel response with about 2% reflectance at normal incidence and depth-dependent attenuation over the lit floor. Projected samples fade into ambient color at the edge of the capture.

Each visible, enabled plane costs an extra scene pass. If the frame budget is tight, lower the capture scale in `resize` in `src/scene.ts`. A lower refresh rate can be appropriate when the camera, lighting and reflected objects are nearly stationary.

## Metal path

`render.mm` creates an independent water plane tagged `SEA` with face label 71. `shade.metal` traces one reflection ray against static and animated geometry. Roughness controls directional spread. A second, refracted ray into the pool estimates absorption from the distance to the submerged hit. The underwater lighting is approximate.

For a custom shoreline, replace the generated rectangle in `render.mm` with a matching triangulation and keep label 71. Other `SEA` labels use the open-water and foam branches.

## Verify

1. Generate a `both` project with `--surface mixed`. Run `npm ci`, `npm run build` and `npm run test:reflections`. Inspect `build/reflections/` for the floor toggle, water toggle, still water, side and portrait views. The test compares changes against a repeat capture. Reframe it after replacing the sample set.
2. Press Space to freeze time. Toggle R for the floor, T for the water layer and V for its reflection. Test with both room lighting and a moving flashlight. Look for double reflections at the waterline and stretched samples near the edges.
3. Render a still with `python3 render.py still --shot 0 --frame 8 --size 768x432 --samples 12 --out build/wet.png`. Disable each reflection in turn and render the same frame under a new filename. Check contact points, moving actors and submerged objects. If the reflection flickers, check coplanar geometry, texture feedback and stale temporal history.
