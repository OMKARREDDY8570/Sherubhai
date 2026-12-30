# Drop real rigged 3D `.glb` models here to replace the built-in stylized meshes automatically!
# No code edits are required — `game_manager.gd` detects these exact filenames at launch.

Required / Optional filenames:
- `sheru_bhai.glb`        -> Rigged anthropomorphic white lion (optional AnimationPlayer clips: `idle`, `run`, `jump`, `slide`, `victory`)
- `sheru_gtr.glb`         -> Default luxury sports coupe
- `imperial_suv.glb`      -> Luxury G-Wagon style SUV
- `bombay_roadster.glb`   -> Open-top convertible roadster
- `royal_superbike.glb`   -> Superbike motorcycle
- `maharaja_v12.glb`      -> Flagship golden hypercar
- `bus_city.glb`          -> Mumbai BEST / Express city bus obstacle
- `traffic_taxi.glb`      -> Kaali-Peeli taxi traffic car
- `traffic_car.glb`       -> Regular street traffic car

Best free sources for commercial-ready low-poly / mobile-optimized `.glb` models:
1. Sketchfab (filter: Downloadable + glTF + low poly)
2. Mixamo (upload your lion rig for free idle/run/jump/slide animations)
3. Meshy.ai or Tripo3D (generate a white lion in a white suit & sunglasses -> export GLB)
4. Kenney.nl (free CC0 city buildings, palms, cars, road props)

Mobile 60 FPS recommendation:
- Keep character < 12,000 triangles, vehicles < 18,000 triangles
- Use 512px or 1024px textures (ETC2/ASTC compression is already enabled in project.godot)
