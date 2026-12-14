# Astra 6.3 Skill · Web Cinema

Build one 3D set, walk through it in a browser, and film it with Apple Metal. This repository packages **`$web-cinema`**, a Codex skill developed with GPT-6.3 Astra. You can also run the project generator directly.

> **Credit to [Thomas Ricouard (@Dimillian)](https://x.com/Dimillian).** His [original post on X](https://x.com/Dimillian/status/2131676819099361417) and [Afterlight · Piscine des Ormes](https://afterlight-piscine-des-ormes.openai.chatgpt.site/) inspired the browser lighting workflow, especially the ability to switch individual effects on and off while walking through a scene. The observatory and orrery below are independent examples by [Tes-90](https://github.com/Tes-90). [Full credits and provenance](skills/web-cinema/CREDITS.md)

![Abyss 07 in WebGL, with a jellyfish reflected in shallow water beneath a circular observation window](docs/media/abyss.jpg)

*Abyss 07 runs in WebGL 2. The built HTML includes the geometry, lighting, textures, shaders and runtime dependencies.*

## Try it in a browser

Use Python 3.9+, Node.js 22+ and npm. The included light bake lets you build the walkthrough without a Mac. Run the following commands in a directory where you want to keep the repository.

```sh
git clone https://github.com/Tes-90/astra6.3skill.git
cd astra6.3skill
python3 skills/web-cinema/scripts/new_project.py work/abyss --mode both --surface mixed
cd work/abyss
npm ci
npm run build
```

Open **`dist/Abyss-07.html`** in a WebGL 2 browser. Once built, the file works offline. Drag to look around, walk toward the window, then press **Space** to freeze the scene. Press **V** to remove the jellyfish reflection while keeping the water in place.

| Water reflection off | Water reflection on |
| --- | --- |
| ![The deck and shallow pool without the reflected scene](docs/media/water-off.png) | ![The same camera with the window and jellyfish reflected in the pool](docs/media/water-on.png) |

## Use it in Codex

Copy the [`skills/web-cinema`](skills/web-cinema) directory into your Codex skills directory. The following command runs from the repository root and leaves an existing installation untouched.

```sh
dest="${CODEX_HOME:-$HOME/.codex}/skills"
mkdir -p "$dest"
if [ -e "$dest/web-cinema" ] || [ -L "$dest/web-cinema" ]; then
  printf '%s\n' "Existing installation found at $dest/web-cinema"
else
  cp -R skills/web-cinema "$dest/"
fi
```

Start a new Codex session and try a prompt like this.

> Use $web-cinema to build a deserted railway station after rain. Put a warm lamp over the ticket window and let its reflection break up in the puddles. Make the platform walkable and render a six-second shot from the same set.

## Choose an output

The generator writes to a **new directory**. Pick a mode and a surface preset when you create it.

| Mode | Starting scene | Output |
| --- | --- | --- |
| `web` (default) | Abyss 07, a deep-sea observatory | Walkable HTML |
| `film` | Meridian, a mechanical orrery | PNG stills and a three-shot MP4 |
| `both` | Abyss 07 with a two-shot camera track | Walkable HTML and a six-second MP4 |

Surface presets are `dry`, `wet` (default), `mixed` and `water`. In the shared project, edit `native/reflection.h` to change the water level, pool bounds, floor wetness, wave strength and roughness.

## Film the same set

The native path needs macOS, a GPU with Metal ray tracing, Apple Clang, FFmpeg with libx264 and ffprobe. From the **`work/abyss`** directory created above, render a still first.

```sh
python3 render.py list
python3 render.py still --shot 0 --frame 18 --size 960x540 --samples 16 --out build/preview.png
python3 render.py film --size 960x540 --samples 24 --out build/abyss.mp4
```

![A six-second Metal render moving from the reflected jellyfish to the observation window](docs/media/metal.webp)

*Preview of the 24 fps Metal render, sampled at 12 fps for this page. The film is silent by default. Add `--audio path/to/mix.wav` to the film command to include a local soundtrack.*

The two renderers share static geometry, the material table, key light positions, and the positions and sizes of the jellyfish. WebGL uses precomputed indirect light and mirrored cameras. Metal traces rays through the scene, including a refracted ray into shallow water. The camera tracks, transparency and shading differ between the two paths.

## Controls

| Input | Action |
| --- | --- |
| WASD, Shift, C | Walk, run, crouch |
| Drag or arrow keys | Look around |
| E, F, G | Toggle cabin lights, flashlight, bounced light |
| R, T, V | Toggle floor reflections, the water layer, water reflections |
| Space, Q | Freeze time, send a sonar pulse and resume time |
| 1, 2, 3 | Fast, balanced, high quality |
| Escape, H, X | Settings, hide controls, reset |

On a touchscreen, move on the left and look around on the right. Open Settings to adjust exposure, wetness and ripple strength, or save a still.

## Edit and verify

| Task | Guide |
| --- | --- |
| Change the set or share it between outputs | [Shared geometry, lights and actors](skills/web-cinema/references/shared.md) |
| Change indirect light or collision | [WebGL and Metal baking](skills/web-cinema/references/pipeline.md) |
| Change a pool or wet floor | [Reflections and water](skills/web-cinema/references/reflections.md) |
| Write a shot or render a film | [Metal renderer](skills/web-cinema/references/renderer.md) |

Run `npm test` and `npm run test:reflections` from a built web project with Google Chrome installed. The reflection test locks the camera, compares the two reflection passes against a repeat capture, and saves images in `build/reflections/`.

After editing static geometry, diffuse colors or baked light positions, run `npm run bake -- 12` for a preview on a compatible Mac. Rebuild with `npm run build` after each bake. The supplied observatory uses 96 samples per point.

The sample supports a horizontal deck and one shallow rectangular pool. Ripples perturb the surface normals. Breaking waves and fluid dynamics need a separate simulation.

## License

[ISC](LICENSE) for the original project. See [credits](skills/web-cinema/CREDITS.md) for the creative reference, generated assets and third-party licenses. This is an independent community project.
