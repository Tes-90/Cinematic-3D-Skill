# Wet floors and water

## Separate the two surfaces

A damp floor carries the texture and shape of its solid substrate. A standing pool has its own elevation and normals. In the Abyss 07 study, the steel panels remain visible through a thin layer of water, while the window and drifting jellyfish appear in the reflection.

| Surface | Material treatment |
| --- | --- |
| Dry stone or steel | Broad specular highlights with fine surface relief |
| Damp floor | Irregular wetness mask, darker base color and smoother local patches |
| Shallow pool | A separate surface above the bed, with angle-dependent reflection and attenuated transmission |
| Still water | Low normal variation, clear silhouettes and roughness appropriate to the scale of the reflection |

Preserve the seams and construction of the underlying floor. Reduce its reflected contribution inside the pool to avoid a double image. Use the same shoreline for the surface boundary and the floor mask. A raised rim, drainage channel or changing terrain height can define an edge.

## Reflect the actual scene

For a horizontal plane at height `h`, mirror the eye to `2h - eye.y`. Mirror the view direction and the up direction. Clip geometry beneath the receiver, exclude the receiver from its own reflection and avoid sampling a render target while writing to it. Distinct elevations need distinct projections.

Project the world-space hit into the reflected view. Reject invalid homogeneous coordinates and fade to the surrounding lighting near the capture boundary. Blur the projected image according to roughness. Inspect a foreground post from an oblique view, where even a small height error is obvious.

In a ray-traced image, offset each reflected ray slightly toward the correct side of the geometric normal. Intersect both static and moving geometry. Spread directions according to surface roughness. Apply the atmospheric attenuation of the reflected path as well as the path to the camera.

## Water response

At the air–water interface, an index of refraction near 1.333 gives a normal-incidence reflectance of about 0.0204. For a unit normal `N` and unit view vector `V`, a useful approximation is

```text
c = clamp(dot(N, V), 0, 1)
F = 0.0204 + 0.9796 * (1 - c)^5
T = exp(-absorption * distance_through_water)
color = F * reflected + (1 - F) * (T * bed + (1 - T) * scattered)
```

A shallow layer can approximate the optical path from its depth. A refracted ray against the submerged geometry yields better attenuation around steps, cables and raised details. Use separate absorption coefficients for color channels.

## Ripple field

Combine waves with different wavelengths, travel directions, phases and speeds in world space. Derive normals from the gradient of the height field. Small capillary waves mostly break highlights. Broad waves change reflected silhouettes. Reduce high-frequency detail with distance so the pattern stays stable.

The included shallow-water model uses four wave components and a fixed water level. It changes the surface normals. Breaking waves, changing silhouettes, wakes that displace geometry and buoyancy need additional modeling or simulation.

## Visual checks

At fixed exposure, compare the dry floor, damp floor, clear pool and moving pool. Hold the surface still while moving a reflected object. Track its feet or mounting point, then move the camera sideways and check parallax. The image should remain attached to the receiver. A highlight that follows the camera too closely can indicate a screen-space offset or a mirrored camera at the wrong height.
