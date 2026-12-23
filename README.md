# Georgia Open World — Godot 4 project

A third-person, Atlanta-inspired open-world prototype built for **Godot 4.3+**. The project generates its environment and props from Godot meshes at runtime, so the included build does not depend on paid asset packs or external downloads.

## Run
1. Install Godot 4.3 or newer.
2. Extract this folder.
3. Import `project.godot` in Godot Project Manager.
4. Open the project and press **F6** or **F5** to run the main scene.

## Controls
- **WASD** — move / drive
- **Mouse** — camera
- **Shift** — sprint
- **Space** — jump on foot / brake in a car
- **E** — enter or exit a car, talk, or collect nearby food
- **Left mouse** — use the prototype interaction action
- **Esc** — release or recapture the mouse

## Included
- Procedurally generated city blocks, roads, buildings, trees, streetlights and lighting.
- Atlanta-inspired landmarks including the Capitol, Mercedes-Benz Stadium, Centennial Olympic Park, Georgia Aquarium, Fox Theatre and Piedmont Park.
- Third-person player controller and camera.
- Drivable prototype cars, simple traffic and police pursuit logic.
- Wandering pedestrians and a basic delivery objective.
- HUD, wanted indicator, health/armor/cash readouts and minimap.
- Original procedural burger, fries and soda models. Approach one and press **E** to collect it. Burgers restore health, fries restore a smaller amount, and soda restores armor.
- Original Blender source files retained in `source_assets/`.

## Food props
The burger, fries and soda are built from standard Godot primitive meshes in `scripts/game.gd`. They are original project assets and require no third-party model pack. See `assets/README.md`.

## Project structure
- `project.godot` — project settings and input mappings
- `scenes/Main.tscn` — entry scene
- `scripts/game.gd` — gameplay layer, landmarks, vehicles, food props and HUD
- `scripts/world.gd` — shared world-generation and player/NPC helpers
- `scripts/player.gd` — third-person player controller
- `scripts/car.gd` — prototype car movement
- `scripts/pedestrian.gd` — pedestrian wandering
- `source_assets/` — original Blender source projects
- `assets/README.md` — procedural asset notes

## Validation note
This update was inspected and patched at source level. A Godot executable is not available in this environment, so the project still needs to be opened and run in Godot Editor to confirm engine-level parsing, rendering and runtime behavior on your device. It is a playable prototype foundation, not a finished photorealistic release.
