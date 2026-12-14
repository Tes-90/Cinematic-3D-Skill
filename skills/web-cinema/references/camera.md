# Optics and rendering

## Lens and composition

Establish eye height and the direction of travel before setting the field of view. Check the same composition at wide and tall aspect ratios. Keep a stable world-up axis when looking steeply downward. Near an overhead angle, use an alternate up vector to prevent a sudden roll.

Choose the focus plane deliberately. For a small mechanical object, place the focal plane through the principal feature and let the background lose detail gradually. In a room, keep enough depth of field to read the route and silhouette. Excessive blur can hide a modeling error.

## Time and motion

Sample motion from absolute time, with a separate local time for each shot. A still at the midpoint should match the same instant in a sequence. Use shutter duration as a fraction of the frame interval. A 180-degree shutter at 24 fps integrates about 1/48 second of movement.

Give a moving camera a plausible center of mass. Ease into a turn, allow a short settling interval and keep the horizon coherent. Preserve world-space anchors across cuts. Check the leading edge of fast-moving props, thin spokes, wet hair and reflected highlights for strobing or ghost trails.

## Image formation

Accumulate lighting in linear space. Weight temporal history by depth and neighborhood agreement. Reject history when a surface becomes visible, when a camera cuts or when lighting changes sharply. A separate motion field is useful for moving transparent geometry.

Inspect a diffuse-color pass, a normal pass and the final shaded frame. If a narrow highlight sparkles, check roughness, geometric continuity and the number of samples before softening the whole image. Increase sampling where depth of field, reflected detail and motion blur overlap.

## Film color

Set exposure from a stable midtone and preserve a gentle shoulder on bright fixtures. Let deep shadows retain color without tinting every neutral surface. Keep bloom concentrated around radiance peaks. Inspect grain at the output resolution and in motion. The final grade should preserve the separation between a cool window, a warm practical and the true color of the materials.

## Stability at material boundaries

A nearly front-facing sheet can expose numerical errors in the specular term. Clamp normalized dot products to their physical range before raising the Fresnel base to a fractional power. Reject non-finite radiance before it enters temporal history or bloom. If a single sample fails, use valid immediate neighbors from the same frame. Inspect a bright sheet, brass trim and deep shadow in consecutive frames to distinguish an invalid sample from a legitimate glint.
