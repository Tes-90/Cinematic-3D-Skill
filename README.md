# Astra 6.3 Skill · Cinematic 3D

A skill for modeling and rendering scenes with convincing scale, motivated lighting and reflections that hold up in motion. Built by [Tes-90](https://github.com/Tes-90) with GPT-6.3 Astra.

[![Moonlight through stained glass, a warm chandelier and a flashlight crossing the marble floor in Ashcroft House](docs/media/ashcroft-house.jpg)](https://ashcroft-the-third-knock.kylecc9.chatgpt.site/)

**[The Third Knock · Ashcroft House](https://ashcroft-the-third-knock.kylecc9.chatgpt.site/)** · Featured scene

*Horror imagery, lightning and a sudden close-up scare.*

> **Creative credit** · [Thomas Ricouard (@Dimillian)](https://x.com/Dimillian) shared [Afterlight · Piscine des Ormes](https://afterlight-piscine-des-ormes.openai.chatgpt.site/) in [his original post on X](https://x.com/Dimillian/status/2131676819099361417). His study of bounced light and reflections inspired this work. Ashcroft House and the examples here are independent scenes. [Sources and attribution](skills/web-cinema/CREDITS.md)

## Inside Ashcroft House

The upper door is the visual anchor. The stair rails and carpet lead toward it, and the brightest patch of moonlight falls just to one side. A moving flashlight picks out the relief of the door hardware without flattening the rest of the room.

| Layer | Detail to look for |
| --- | --- |
| Geometry | Rounded woodwork, turned balusters and the separate spokes, rims and upholstery of the wheelchair |
| Materials | The soft sheen of leather, narrow brass highlights and interrupted reflections on marble |
| Light | Cool window light, warm practical fixtures, soft indirect bounce and a moving beam with its own shadows |
| Atmosphere | Dust catching the light, short flashes through stained glass and a subtle film curve |

The mansion is a linked case study. Its full production assets are separate from this repository. The included examples are the **Abyss 07** observatory and the **Meridian** orrery.

## Floor and water reflections

[![Abyss 07, with the observation window and jellyfish reflected in a shallow pool](examples/abyss/preview.jpg)](https://github.com/Tes-90/astra6.3skill/releases/latest)

*Abyss 07 · A damp steel deck and a shallow pool catch the same moving subject at two different heights.*

A damp floor keeps the grain and seams of its underlying material. Standing water has a separate elevation, moving normals and a stronger reflection at grazing angles. The two frames below hold the camera, lighting and water level fixed. Only the reflected scene changes.

| Water reflection off | Water reflection on |
| --- | --- |
| ![The shallow pool with the lit floor visible beneath it](docs/media/water-off.png) | ![The same pool reflecting the circular window and jellyfish](docs/media/water-on.png) |

![A ray-traced camera move from the shallow pool to the observation window](docs/media/metal.webp)

*Six seconds from the same observatory, rendered with ray tracing. The animation samples the 24 fps film at 12 fps.*

## The skill

[The modeling and rendering brief](skills/web-cinema/SKILL.md) covers four parts of the image.

- [Modeling](skills/web-cinema/references/modeling.md) · Scale, silhouettes, bevels, joins and material boundaries
- [Lighting](skills/web-cinema/references/lighting.md) · Practical sources, indirect illumination, contact shadows and atmospheric depth
- [Reflections](skills/web-cinema/references/reflections.md) · Wet surfaces, water depth, Fresnel response and wave normals
- [Camera and rendering](skills/web-cinema/references/camera.md) · Framing, optical focus, temporal stability and sampling

The original code is released under the [ISC license](LICENSE). [Creative sources](skills/web-cinema/CREDITS.md) and [example dependencies](examples/abyss/DEPENDENCIES.md) are documented separately.
