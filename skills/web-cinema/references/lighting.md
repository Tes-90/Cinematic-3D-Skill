# Light and atmosphere

## Give light a source

Map the major emitters before setting exposure. In Ashcroft House, stained glass supplies broad cool light, the chandelier and sconces make smaller warm pools, and the flashlight travels across them. Maintain useful shadow separation around the staircase and the upper door. Reserve the brightest values for a few surfaces that establish depth.

Emitter size changes shadow softness. Place a source close to the visible fixture without burying it in an opaque housing. Check for a bright lamp whose surroundings receive no light. The geometry of the opening must agree with the direction of the beam and the shape of its shadow.

## Direct and bounced light

Treat direct lighting, indirect light and local occlusion as separate quantities. Check them at a fixed exposure. Light reflected from a red carpet should tint nearby surfaces most strongly near the floor. Keep broad fill weaker under a table, inside a corner and behind a thick rail.

The observatory uses separate warm and cool illumination groups. Its static lighting bake samples a cosine-weighted hemisphere and follows up to two diffuse intersections. Cold and warm RGB values store the square root of radiance divided by five. Recover radiance as five times the squared channel. Occlusion and window visibility occupy distinct alpha channels.

Each of 1,536 probe positions holds irradiance from six directions. Moving objects interpolate nearby probes using their surface normals. This captures low-frequency changes as they pass a fixture. Use a separate dynamic shadow solution for sharp contact and a moving beam.

Recompute indirect light after changing geometry, diffuse color or baked emitter positions. Changes to camera exposure, bloom and color grading leave the underlying light transport intact.

## Moving light and weather

Use a finite cone, soft penumbra and distance falloff for a flashlight. A slight response lag can separate wrist motion from camera motion. Check that the shadow originates at the emitter and that the beam disappears behind solid objects.

During lightning, light enters through a consistent opening and changes the values of surfaces facing it. A practical losing power should leave the window contribution in place. Check adjacent frames for clipped highlights, pumping exposure or a discontinuous shadow.

## Air and depth

Restrict light shafts to the part of the ray in front of the nearest surface. Use depth-dependent extinction rather than a uniform veil. Dust becomes visible where a beam crosses it. Vary particle size, velocity and depth so the specks do not move with the lens. Keep enough clear air around foreground silhouettes to preserve material contrast.

For moonlight through stained glass, project the apertures into a light-space volume. Use the same visibility field for illuminated surfaces and floating dust. Preserve occlusion at the stair rails. Give separate wings their own incoming directions when the windows face different parts of the sky. During a lightning strike, reduce the steady shaft contribution so the highlights retain shape.

At close range, fade particles before they turn into oversized discs. Limit the soft footprint in output pixels and discard nearly transparent corners. Compare a bright sheet of paper and a dark passage at the same exposure. Particles should catch light without lifting the entire black level.
