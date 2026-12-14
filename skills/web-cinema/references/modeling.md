# Geometry and materials

## Read the space in layers

Choose a real scale anchor such as a stair riser, door handle or wheel diameter. Establish the footprint and sight lines from that anchor before adding trim. Keep structural members thick enough to catch light and cast shadows. Use a simple material override to check the silhouette without texture or emission.

For a deep interior, separate the foreground, the main subject and the far wall by overlap and value. At Ashcroft House the desk and railings frame the staircase. The arch, landing and upper door give the staircase depth. The strongest silhouette should survive a smaller image and a change in lighting.

## Spend geometry where it changes the image

- **Edges.** Match the radius to the object and the shot scale. A narrow radius can catch a thin line on machined brass. A deep radius on upholstery should carry a wide, soft highlight. A normal map cannot round a visible silhouette.
- **Revolutions.** For a circle of projected radius `r` pixels and maximum chord error `e`, use at least `ceil(pi / acos(1 - e/r))` segments for `0 < e < r`. Evaluate at the closest view. A 200-pixel wheel with 0.4-pixel tolerance needs 50 segments. Add tessellation when the specular edge still facets.
- **Joins.** Model a compressed seam where leather meets wood. A wheel needs a tire, rim, spokes, hub, axle and fork with a common center. Separate moving parts at their pivots. Check that a rolling wheel turns through distance divided by radius, in radians.
- **Thin stock.** Give paper a visible edge, restrained curl and a point of constraint at the roller. Separate the paper fibers, ink and mechanical contact shadows. On a typewriter, the cylindrical platen, key rims, type bars and ribbon carry more of the silhouette than a label.
- **Hair.** Arrange clumps along a scalp part before adding individual tapered strands. Vary length, separation, curl and roughness. Anchor the roots, allow delayed motion toward the tips and use tangent-aligned highlights. Damp hair gathers into locks with finer strands breaking the contour. Preserve subpixel coverage at distance.

## Let the material explain the wear

Use linear color for lighting. Keep albedo separate from illumination and specular response. Align grain with construction, darken compressed fabric at seams and place wear near contacts, corners and frequently touched surfaces. Keep random seeds stable. Use object space on moving parts to avoid a texture that slides as the object moves.

The included four-quadrant atlas contains painted metal, brass, scuffed floor steel and gunmetal. It provides base color. Local surface relief and roughness supply the changing highlights. A wet patch should darken the substrate without erasing the grain.

## Scale and continuity

The native geometry uses meters, Y up and positive Z forward. When a rendering convention reverses Z, transform positions, normals, lights, actor tracks and reflection bounds consistently. Preserve winding after a handedness change. Recalculate normals after nonuniform scaling. Check geometry at grazing angles and against a bright background.
