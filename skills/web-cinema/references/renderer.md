# Metal film rendering

Use a Mac with hardware support for Metal ray tracing, Apple Clang, Python 3.9+, FFmpeg with libx264 and ffprobe. The shader library compiles on the device at runtime. On a machine without this hardware, prepare the shot list and make the untested parts explicit.

Paths below use the standalone film layout. For a [shared project](shared.md), replace `src/` with `native/`. Keep the common scene builder in `bay.hpp` when working on the shared set.

```sh
python3 render.py list
python3 render.py still --shot 0 --frame 12 --size 960x408 --samples 12 --out build/still.png
python3 render.py shot --shot 0 --size 640x272 --samples 4 --out build/shot.mp4
python3 render.py film --size 960x408 --samples 6 --out build/rough.mp4
```

Inspect frames near the beginning, peak action and end of each important shot. Review timing at low sample counts before increasing them. Existing output files are protected. Use new paths or pass `--replace` for a preview you intend to overwrite.

## Replace the orrery

In a standalone project, this complete `src/shots.hpp` makes a bouncing ball. Replace the old reel and all of its branches together. For a floor or pool, consult [the reflection guide](reflections.md).

```cpp
#pragma once
#include "lens.hpp"
constexpr int fps=24;
constexpr Cut reel[]={{"Bounce",48,.45f}};
inline NSArray<NSString*>* labels(){return @[];}
int floorMat,ball;
void setup(Mesh& g){
    floorMat=g.surface({.09,.1,.12},.22,.4);
    ball=g.surface({.78,.27,.06},.19,.85,POLISHED);
}
void scenery(Mesh& g,int shot){
    g.plane(O,16*X,16*Z,floorMat);
    g.light({-2,4,-1},{42,28,19},.55,10);
    g.light({2,2,1},{9,16,34},.45,7);
}
void animate(Mesh& g,const Shot& s,Lens& l){
    float u=fract(s.t);
    float h=.25f+4.905f*u*(1-u);
    g.oval({s.t-1,h,0},{.25,.25,.25},ball,{},44,24);
    l.look({.35f*s.u,1,-4},{0,.85,0},63,0,.009);
}
```

## Camera and performance

- `Cut{name, frames, shutter}` stores a positive frame count and a shutter fraction. Keep shutter in the 0–1 range. A value of zero disables time sampling within a frame. `fps` is an integer shared by the reel. Frame intervals include the start and exclude the end.
- `Shot.no` starts at zero. `t` is local time in seconds, `lenS` is shot duration, `u` is normalized progress, and `delta` is time from the start of the film. Use `delta` for continuous action. Evaluate motion from time so a still, a resumed render and a motion-blurred sample agree.
- `Lens.look(eye, target, horizontalFovDegrees, rollRadians, apertureRadius, focusDistance)` uses a horizontal field of view. The default focus is at the target. A zero aperture radius disables depth of field. World up is +Y, forward is +Z and right is +X. Check vertical shots when the viewing direction approaches the up vector.
- `scenery` runs once per shot. `animate` sets the camera and builds moving geometry for each sampled time. Declare materials once in `setup`. A moving object and its lights need matching transforms.

## Geometry, materials and lighting

`V` is a three-component vector. The mesh API in `scene.hpp` includes `box(center, fullSize, material, bevel, axes)`, `oval(center, radii, material, axes, longitudeSegments, latitudeSegments)`, `rod(start, end, radius, material, segments, endRadius)` and `torus(center, axis, radius, tubeRadius, material)`. There are helpers for cables, Bézier curves, tubes, planes and quads. For custom geometry, check units and winding, then submit triangles with `Mesh::tri`. Importers for rigs, motion capture and GLB files are outside this template.

Group geometry by recording `int first = g.v.size();` before drawing a part at the origin. Call `g.move(first, origin, axes, scale)` to transform the new vertices. Transform light positions separately. Use a fixed seed for random details.

`surface(rgb, roughness, metalness, kind, glow, detail)` takes linear RGB. See `surface.h` and `shade.metal` for material behavior. Procedural textures use world coordinates. Use a plain material or local coordinates for fast-moving parts. Glass is a surface approximation. Add a light if an emissive object should illuminate its neighbors.

`g.light(position, rgbIntensity, radius, reach, aim, coneCosine)` accepts up to 1,024 lights per sample. A positive radius produces soft shadows. A negative radius suppresses occlusion and halo for a light inside a housing. Adjust `mist`, `density`, `shafts`, `gain` and `bloom` on the lens.

Declare up to 64 strings in `labels()`. A label plane uses the string index and a `VFD`, `DECAL` or `PAINTED` material. Check glyph coverage on the rendering machine. Offset it from the underlying surface to avoid flicker.

## Output and debugging

Use even dimensions from 16 to 8192. `--view normals` and `--view albedo` help diagnose geometry and shading. The shader compilation order is `reflection.h`, `surface.h`, `base.metal`, `shade.metal`, then `film.metal`. Keep the buffer layouts in the CPU headers, `render.mm` and `base.metal` consistent. The `list` command exercises the host build. A still exercises the GPU code.

The renderer validates decoded frame count, dimensions and frame rate, then concatenates H.264 shots. It reuses verified shots for matching source, size, samples and view. Use `--fresh` after changing external data. The default film is silent. `film --audio mix.wav` trims or pads the audio to the picture. In the seven-second standalone orrery example, `python3 chimes.py` produces `build/chimes.wav`.
