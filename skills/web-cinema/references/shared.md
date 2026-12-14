# One set, two outputs

Choose `--mode both` when a walkable scene and a film should share the same layout. The generator places the C++ camera, geometry, material table, light positions and two renderers under a single project root.

| Change | Edit | What else changes |
| --- | --- | --- |
| Architecture and material assignment | `native/bay.hpp` | Both paths call `setup(g)` and `scenery(g)`. The film overload calls the shared scene builder. Rebake the web scene after changing static geometry. |
| Geometry and camera conventions | `native/scene.hpp`, `native/lens.hpp`, `native/surface.h` | Use meters with +Y up, +Z forward. The web loader flips Z for Three.js. |
| Window, sconces and ceiling fixtures | `native/lighting.h` | The bake, the browser shader and the film use the same reference positions. Intensity, area and small housing offsets are tuned per renderer. |
| Floor, water and their reflections | `native/reflection.h` | Rebuild the HTML and render a new film frame. Moving the floor geometry also requires a new bake. |
| Jellyfish centers and radii | `native/drifters.inc` | `src/sea.ts` deforms transparent layers in real time. `native/shots.hpp` builds animated geometry for ray intersections. |
| Camera and movement | `src/main.ts`, `src/walk.ts`, `native/shots.hpp` | Walking, collision and cinematography are distinct. For identical camera motion, author one time-indexed transform track and sample it in both paths. |

When changing the setting, replace the shared geometry first. Update browser actors, colliders and film actions next. Match the visible light housings to the emitter centers and shaft openings. Replace the sample's window, gauges, docking signs and sea life as appropriate.

From the generated root, inspect the web result and a single frame before rendering all shots.

```sh
npm ci
npm run build
npm test
npm run test:reflections
python3 render.py list
python3 render.py still --shot 0 --frame 8 --size 960x540 --samples 12 --out build/surface.png
python3 render.py film --size 960x540 --samples 8 --out build/preview.mp4
```

The film cache tracks changes to the native source files. Use `--fresh` after modifying external data that lives outside that tree. The two renderers have different shading, motion and postprocessing paths. Expect reflections to agree in placement with differences in roughness and illumination.

See [browser baking](pipeline.md), [Metal film rendering](renderer.md) and [reflections](reflections.md) for the individual passes.
