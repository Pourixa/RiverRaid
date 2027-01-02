# River Raid
River Raid is a top-down vertical scrolling game recreated in Godot 4. I built the game’s music and sprite artwork myself. The project also includes a procedural river map, scrolling terrain, enemy vehicles and aircraft, fuel management, score tracking, and checkpoints that preserve progress near destroyed bridges.
The Godot project is ready to open with `project.godot`. The exported web build is included in `docs/`.
## Controls
| Action | Keyboard |
|---|---|
| Move left | `A` or Left Arrow |
| Move right | `D` or Right Arrow |
| Thrust / increase scrolling speed | `W` or Up Arrow |
| Brake / decrease scrolling speed | `S` or Down Arrow |
| Shoot | `Space` |
The player starts with five lives and 7,500 fuel units. Destroying enemies awards score, collecting fuel depots restores fuel, hitting terrain or running out of fuel costs a life, and pressing Space restarts after game over.
## Gameplay
- Pilot a jet through a continuously generated river channel.
- Fly over water and avoid grass, roads, and bridges.
- Shoot boats, helicopters, enemy jets, and bridges.
- Collect fuel depots to extend the flight.
- Survive as the river becomes narrower, introduces islands, and creates bridges.
- Difficulty increases with score through faster spawning, more aggressive enemies, shorter jet intervals, and narrower rivers.
## Problems and Solutions
### 1. Building a continuous, readable river
**Problem:** The map must scroll continuously without obvious line seams or invalid combinations of river, grass, and islands.
**Solution:** `MapGenerator` creates one logical row at a time. `make_line()` represents the left half of a symmetric 64-column map, and `map.gd` mirrors every row to the right side. This keeps the river and banks visually balanced while using less generation state.
The generator maintains states for narrowing, widening, islands, and bridges. It clamps the river width and island size to safe minimums and uses a seeded `RandomNumberGenerator` so the same seed produces repeatable map behavior.
### 2. Keeping scrolling smooth
**Problem:** Updating and redrawing every part of the terrain every frame would be inefficient and hard to keep synchronized.
**Solution:** The terrain is stored as a small RGBA image and scaled to the viewport. `terrain_texture.update()` refreshes the image as rows are generated, while `_draw()` draws the textured scrolling area once. A nearest-neighbor texture filter preserves the pixel-art style.
The map advances only after `scrollOffset` reaches the height of one terrain row. At that point, `expand()` shifts existing rows upward, generates a new line, spawns entities for that line, and removes off-screen objects.
### 3. Preventing the player from landing on terrain
**Problem:** Checking only the jet's center position allows a jet to overlap grass or a bridge even though the collision sprite has not fully reached it.
**Solution:** `map.gd` maps the positions of the player's four corners into map cells and checks each corner for grass, streets, and bridges. This provides earlier, more forgiving terrain detection for a compact CharacterBody2D.
Bullets use an independent map check, so they remove terrain when fired at grass or streets and destroy a complete bridge row when they hit a bridge.
### 4. Spawning enemies and items in valid locations
**Problem:** Boats, helicopters, and fuel depots must appear in water or open river space rather than inside banks or on top of one another.
**Solution:** `find_free_spaces()` filters candidate columns to water cells with enough surrounding clearance. Each spawned object is then assigned the corresponding left or right side of the symmetric map.
Moving enemies select a reachable target in the water and periodically reverse direction. Enemy and item spawning rates are separated, making each entity system easier to tune independently.
### 5. Scaling difficulty without breaking playability
**Problem:** The game needs to become more challenging over time without making it impossible or causing unstable random behavior.
**Solution:** `apply_difficulty()` derives bounded spawn and speed values from the player's score. Enemy chances, island frequency, jet interval, moving-enemy probability, bridge interval, and fuel frequency each change within safe limits.
For example, enemy chances increase to a maximum while the grand opening chance and fuel frequency decrease to minimums. This gives later stages more pressure while retaining usable river passages.
### 6. Implementing fuel as a real game resource
**Problem:** Fuel must be consumed while moving, restored by pickups, and able to trigger the same death flow as collisions.
**Solution:** The player stores fuel and a maximum capacity. `_physics_process()` consumes a small amount based on movement speed, and the main map loop burns more fuel according to scrolling distance.
Fuel depots add a randomized amount without exceeding the player's maximum capacity. When fuel reaches zero, the player uses the same `die()` lifecycle as terrain collisions, reducing lives and clearing/reloading the scene as appropriate.
### 7. Restoring progress after a bridge is destroyed
**Problem:** Reloading the scene after a life loss should not unnecessarily recreate every bridge, especially when a destroyed bridge is part of a checkpoint.
**Solution:** Before the bridge row is destroyed, `MapGenerator.take_snapshot()` records the random state and the variables required to regenerate future map lines. Destroying a bridge saves this state as `Global.checkpoint`, and `_ready()` restores it when the scene reloads.
The checkpoint also delays repeated bridge snapshots until the player passes a new bridge, while `restart_whole_game()` clears the checkpoint and resets score, lives, and map state after a full restart.
### 8. Coordinating score, lives, UI, and scene resets
**Problem:** Bullets, enemies, fuel, and the player change shared state in separate scripts.
**Solution:** The game uses an autoload `Global` object for score, lives, and the checkpoint dictionary. Signals connect entity deaths and bullet hits to UI updates and scene effects:
- Bullets add the enemy's score and emit an explosion.
- Enemy death methods free the entity.
- Player death decrements lives and emits a death signal.
- The map creates the explosion, sound, and game-over UI.
### 9. Supporting a browser build
**Problem:** The project should be easy to distribute without requiring users to install the Godot editor.
**Solution:** The project includes Web export settings and a generated build in `docs/`. The `docs/index.html` entry point can be hosted by GitHub Pages or any static web server.
## Project Structure
```text
Scenes/
  map.gd             Main scrolling loop, rendering, spawning, collisions
  map_generator.gd   Procedural river and difficulty state
  jet.gd             Player movement, fuel, shooting, and lives
  enemy_jet.gd       Enemy aircraft behavior
  boat.gd            Boat behavior
  helicopter.gd      Helicopter behavior
  bullet.gd          Bullet movement and hit handling
  fuel_depot.gd      Fuel pickup behavior
  ui.gd              Lives and score display
  global.gd          Shared score, lives, and checkpoint state
Sprites/             Player, enemies, terrain objects, and UI art
Textures/            Bank decorations
Particles/           Jet engine and effect textures
Music/               Sound effects
docs/                Exported browser build
```
## Running the Project
1. Install Godot 4.8 or a compatible Godot 4 release.
2. Open the repository folder in the Godot editor.
3. Select `project.godot` and press **Run**.
To create the web build, use **Project > Export**, select the **Web** preset, and export to `docs/index.html`.
