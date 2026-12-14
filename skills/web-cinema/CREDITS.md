# Credits and provenance

## The reference that started the browser experiment

**Thomas Ricouard ([@Dimillian](https://x.com/Dimillian))** shared [Afterlight · Piscine des Ormes](https://afterlight-piscine-des-ormes.openai.chatgpt.site/) in [this original post on X](https://x.com/Dimillian/status/2131676819099361417).

Afterlight made it possible to walk through a pool hall and judge how bounced light, reflections, a flashlight and a camera treatment change the same room. That experiment inspired the Web Cinema browser workflow and its lighting controls. We studied the public demo and its rendering approach.

Afterlight belongs to its creator. The credit is for inspiration and technical reference. This release contains the Abyss 07 observatory and Meridian orrery, with their own scenes, materials and camera work. It does not distribute the Afterlight pool hall, its textures or its application bundle. This is an independent community project.

## This release

[Tes-90](https://github.com/Tes-90) developed the project with GPT-6.3 Astra in Codex. It combines an earlier Metal Cinema renderer with a Web Cinema scene generator. The shared project uses the same native geometry and material definitions, emitter positions and actor centers for two distinct rendering paths.

- **Abyss 07** contains a procedural observation chamber, animated jellyfish, a dynamic flashlight and an underwater environment. The packed light data in `cabin.bin` was generated from the chamber with the included Metal baking pipeline.
- **Material atlas.** The four material samples in `atlas.png` were created using OpenAI image generation. The original prompt is included in `material-prompt.txt`. Surface wear, wetness and highlights are computed in the shaders.
- **Meridian** is a procedural orrery with three camera shots. The optional clock chimes are synthesized locally by `chimes.py`.
- **Preview media.** The repository images and animation are captures of this project's own WebGL and Metal examples. No reference-scene media is included.

## Dependencies

| Component | Use | License |
| --- | --- | --- |
| [Three.js](https://github.com/mrdoob/three.js) | WebGL scene and render targets | MIT |
| [Rapier](https://github.com/dimforge/rapier.js) | Character movement and collision | Apache-2.0 |
| [fflate](https://github.com/101arrowz/fflate) | Decoding the packed scene | MIT |
| [esbuild](https://github.com/evanw/esbuild) | Browser bundling | MIT |
| [Playwright](https://github.com/microsoft/playwright) | Browser verification | Apache-2.0 |

The browser build includes runtime dependency licenses. Chrome, Apple frameworks, the system fonts, FFmpeg and ffprobe are supplied by the local machine. Their own terms apply. See the project's ISC license for the original code.
