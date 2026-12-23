# Changelog

## 0.2.0
- Added a third-person SpringArm camera with collision handling.
- Replaced the player sedan with a VehicleBody3D using four suspension/traction wheels.
- Added pedestrian wandering and proximity dialogue.
- Added basic AI traffic vehicles.
- Expanded the procedural Atlanta-inspired district with roads, sidewalks, varied buildings, windows, trees, streetlights, hills and a civic tower landmark.
- Added a GTA-inspired HUD, location indicator, in-game clock, speed display and minimap.
- Preserved both original Blender projects in `source_assets/`.

## 0.3.0
- Landmarks placed from real coordinates, any car drivable, carjacking, police and wanted stars, shooting, delivery jobs, radar, new character model.
- Fixed: parse errors, camera facing away, inverted movement, stuck traffic.

Controls: WASD move/drive, Shift sprint, Space jump/brake, E enter/exit/talk, left click shoot, Esc mouse.

## 0.4.0
- Added original, procedural burger, fries and soda 3D props with pickup labels.
- Added food pickup interactions: burgers/fries restore health and soda restores armor.
- Added a small collection of food props around the starting district.
- Replaced statically typed calls to player-only methods with safe dynamic calls.
- Named the player collision node explicitly for reliable vehicle enter/exit toggling.
- All added props are generated from built-in Godot meshes; no paid or externally licensed model packs are required.
