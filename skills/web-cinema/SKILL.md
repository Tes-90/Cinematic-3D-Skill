---
name: web-cinema
description: Build a walkable WebGL 2 scene, an offline Apple Metal film, or both from shared 3D geometry. Use for first-person environments, cinematic lighting, baked indirect light, moving shadows, wet floors, water reflections, and camera work. Includes the former Metal Cinema workflow. Use other tools for basic editing, transcoding, or remote video generation.
---

# Web Cinema

Use the user's scene as the starting point when it exists. Keep its units, coordinate system, material IDs and camera conventions. For a new project, choose the output first, then build a copy outside the installed skill. The sample sets, subjects, labels and lighting can all be replaced.

**Creative credit.** [Thomas Ricouard (@Dimillian)](https://x.com/Dimillian/status/2131676819099361417) shared [Afterlight · Piscine des Ormes](https://afterlight-piscine-des-ormes.openai.chatgpt.site/). His demo inspired the browser lighting approach and the ability to inspect individual effects. This independent skill uses its own observation chamber and orrery. See [credits and provenance](CREDITS.md).

## Choose a project

| User goal | Mode | Read |
| --- | --- | --- |
| First-person walkthrough, interactive exhibit or offline HTML | `web` (default) | [Browser rendering and baking](references/pipeline.md) |
| Individual stills, cinematic shots or a complete film | `film` | [Metal rendering](references/renderer.md) |
| Two outputs from a shared set | `both` | [Shared project](references/shared.md) |

Set `SKILL` to the directory containing this file. The generator requires Python 3.9 or later and a destination that does not exist.

```sh
python3 "$SKILL/scripts/new_project.py" work/scene --mode both --surface mixed
cd work/scene
```

Use `--surface dry` for matte flooring, `wet` for a damp deck, `mixed` for a damp deck with a shallow pool, or `water` for a larger body of water. The default is `wet`. For reflection, ripple, water level or roughness changes, read [Floor and water reflections](references/reflections.md).

## Build and check

1. Establish scale, the initial view and a second view that exposes parallax. Review contact points, silhouettes, occlusion and character motion. When replacing the sample setting, update the camera, collision volumes, signs and lights together.
2. Separate ambient light, practical fixtures and moving lights. Compare direct light, bounce, shadows and reflected images from one locked camera. Check a moving subject and a grazing angle before adjusting exposure, volumetrics and bloom.
3. On the web path use Node.js 22+, npm and a WebGL 2 browser. Run `npm ci`, `npm run build` and `npm test`. Run `npm run test:reflections` when the receivers are in view. Inspect `dist/Abyss-07.html` and the screenshots. Use the included bake for the unchanged geometry. After changes to geometry, diffuse color or baked light positions, rebake on a ray-tracing-capable Mac and rebuild the HTML.
4. On the Metal path use macOS, a GPU with Metal ray tracing, Apple Clang, FFmpeg with libx264 and ffprobe. Run `python3 render.py list`, then `python3 render.py still --shot 0 --frame 12 --size 768x432 --samples 8 --out build/first.png`. Inspect actual frames at the start, peak action and end of each important shot. Test timing with `shot` and `film` before increasing samples.
5. Deliver the requested outputs at the requested size. Keep the lockfile, authored assets, bake, licenses and reproduction commands with any source handoff. Omit caches and dependencies. Report which paths were tested, the device used, and any stale bake or approximation that affects the result.
