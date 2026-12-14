# Cinematic 3D

A **Codex skill for 3D modeling and rendering** by [Tes-90](https://github.com/Tes-90). It covers geometry, materials, lighting, reflections and camera work, from close-up props to full interiors.

**Recommended setup for best results** · GPT-6.3 Astra in Persistent mode

[Download the skill](https://github.com/Tes-90/Cinematic-3D-Skill/releases/latest/download/web-cinema.zip) · [The Third Knock](https://ashcroft-the-third-knock.kylecc9.chatgpt.site/) · [Water reflections](#water-reflections) · [Technical stack](#technical-stack)

[![Ashcroft House at night, with a chandelier, stained glass and a flashlight crossing the marble floor](docs/media/ashcroft-house.jpg)](https://ashcroft-the-third-knock.kylecc9.chatgpt.site/)

**[The Third Knock · Ashcroft House](https://ashcroft-the-third-knock.kylecc9.chatgpt.site/)** · A first-person study of a mansion during a thunderstorm.

*The linked experience contains flashing lights, sudden sounds and a close-up scare. The clips below avoid the scare.*

> **Inspiration and credit** · [Thomas Ricouard (@Dimillian)](https://x.com/Dimillian) shared [Afterlight · Piscine des Ormes](https://afterlight-piscine-des-ormes.openai.chatgpt.site/) in [his original post on X](https://x.com/Dimillian/status/2131676819099361417). His treatment of indirect light and reflected detail inspired this work. [Sources and attribution](skills/web-cinema/CREDITS.md)

## Ashcroft House in detail

The door at the top of the stairs is the visual anchor. The carpet and rails lead toward it. Moonlight crosses the route at an angle, leaving a warm patch around the door that stays legible in the dark.

| Moonlight through stained glass | The typewriter and the note |
| --- | --- |
| ![An oblique shaft of moonlight catches fine dust over the grand staircase](docs/media/ashcroft-moonlight.gif) | ![A camera move across the typewriter reveals the raised key rims, ribbon, metal type bars and paper](docs/media/ashcroft-typewriter.gif) |
| A light volume follows the window openings. Dust catches the beam and fades near the lens. | Individual keys and type bars cast fine shadows. Paper fibers and ink occupy separate layers. |
| **The third knock** | **The empty wheelchair** |
| ![A brass ring swings three times against the lion-head door knocker](docs/media/ashcroft-knocker.gif) | ![The wheelchair moves in a moonlit corridor, revealing the wood frame, tufted leather and rotating spokes](docs/media/ashcroft-wheelchair.gif) |
| The ring pivots on its mount. The highlight travels across the fluted brass as it falls. | The wheels rotate with the chair's travel. A soft blanket breaks the silhouette of the leather backrest. |

These loops use dedicated camera paths in the mansion's production renderer. The mansion is a linked case study. The repository includes the Abyss 07 and Meridian examples, with the presentation code kept separate from the skill.

## Water reflections

[![Abyss 07, with a jellyfish reflected in shallow water beneath an observation window](examples/abyss/preview.jpg)](https://github.com/Tes-90/Cinematic-3D-Skill/releases/latest/download/Abyss-07.html)

**Abyss 07** · A damp steel deck and a shallow pool catch the same moving subject at two different heights.

Wet steel retains its seams and scuffs. Standing water has its own elevation, moving normals and a stronger reflection at grazing angles. The two frames below hold the camera, light and water level fixed. Only the reflected scene changes.

| Water reflection off | Water reflection on |
| --- | --- |
| ![The shallow pool with the lit floor visible beneath it](docs/media/water-off.png) | ![The same pool reflecting the circular window and jellyfish](docs/media/water-on.png) |

[![A ray-traced camera move from the pool to the observation window](docs/media/metal.webp)](https://github.com/Tes-90/Cinematic-3D-Skill/releases/latest/download/Abyss-07.mp4)

*The same observatory rendered with ray tracing. This six-second preview samples the 24 fps film at 12 fps.*

## Technical stack

The skill describes modeling and rendering techniques. The table lists the tools used for these particular scenes.

| Layer | Technology | Rendering features |
| --- | --- | --- |
| Mansion modeling | Blender, Python | Beveled woodwork, articulated hardware, curved upholstery, a physical paper carriage and separate wheel assemblies |
| Shared geometry | C++ and Objective-C++ | Procedural meshes, material IDs, emissive fixtures, camera tracks and animated geometry |
| Indirect light | Apple Metal ray tracing | Two diffuse bounces, separate warm and cool lighting groups, light maps and 1,536 six-direction probes in Abyss 07 |
| Real-time rendering | Three.js, WebGL 2 and GLSL | Dynamic flashlight shadows, planar reflections, depth-limited light shafts, temporal reprojection and bloom |
| Wet surfaces | Mirrored cameras and ray intersections | Independent floor and pool heights, roughness filtering, Fresnel response, four wave components and depth-dependent absorption |
| Mansion atmosphere | 3D light volume and particle shaders | A 512 × 368 × 48 moonlight field, 4,655 world-space dust particles, rain on glass and transient lightning |
| Geometry detail | meshoptimizer and GPU buffers | Spatial culling and distance-based mesh detail in the mansion, preserving close-up silhouettes |
| Offline rendering | Metal, Metal Performance Shaders and FFmpeg | Reflected and refracted rays, motion blur, depth of field, highlight diffusion, film color and H.264 output |

## Modeling and rendering references

[**The skill**](skills/web-cinema/SKILL.md) · [Modeling and materials](skills/web-cinema/references/modeling.md) · [Lighting](skills/web-cinema/references/lighting.md) · [Reflections](skills/web-cinema/references/reflections.md) · [Camera and rendering](skills/web-cinema/references/camera.md)

The original code is released under the [ISC license](LICENSE). [Creative sources](skills/web-cinema/CREDITS.md) and [example dependencies](examples/abyss/DEPENDENCIES.md) are documented separately.
