# INCOMING: RECKONING — `.glb` Model Asset Catalog

All `.glb` files in this folder are Draco-compressed with embedded PBR textures and loaded via `src/engine/ModelLoader.ts`. Missing optional files fall back silently to either an existing sculpted `.glb` or the built-in procedural mesh.

## Currently Deployed (36 `.glb`s)
- **Player Vehicles (5):** `defence_turret.glb`, `hover_tank.glb`, `attack_helicopter.glb`, `interceptor_fighter.glb`, `aegis_mech.glb`
- **Enemies & Bosses (18/18):** `light_fighter.glb`, `alien_interceptor_ace.glb`, `flying_saucer.glb`, `heavy_bomber.glb`, `alien_dropship.glb`, `alien_light_tank.glb`, `alien_heavy_tank.glb`, `alien_artillery_walker.glb`, `ground_skimmer.glb`, `alien_submarine.glb`, `assault_carrier.glb`, `command_ship.glb`, `alien_leviathan.glb`, `shield_generator.glb`, `alien_command_spire.glb`, `alien_aa_turret.glb`, `alien_hangar.glb`, `alien_reactor.glb`
- **Escort Flagships (3):** `vanguard_lifter.glb`, `missile_frigate.glb`, `sovereign_shuttle.glb`
- **Shared Base Props (3, `InstancedMesh`):** `radar_dish_array.glb`, `sam_battery_crate.glb`, `bunker_pillbox.glb`
- **Per-Theatre Signature Props (6, `InstancedMesh`):** `acacia_boulder_cluster.glb`, `glacial_ice_arch.glb`, `sea_buoy_beacon.glb`, `crawler_gantry_tower.glb`, `alien_obelisk_pillar.glb`, `volcanic_vent_spire.glb`
- **Landmarks (1):** `alien_warp_gate.glb`

## Wired Reuse Fallbacks (Zero Extra Download)
| System | Primary Optional `.glb` | Fallback `.glb` | Target Span | Alignment / Rotation |
| --- | --- | --- | ---: | --- |
| `AlliedWingmen.ts` | `allied_wingman_fighter.glb` | `interceptor_fighter.glb` | `13.5m` | center, `rotationY: Math.PI / 2`, `InstancedMesh` |
| `AlliedDefenses.ts` (Patrol Tanks) | `allied_patrol_tank.glb` | `hover_tank.glb` | `8.5m` | bottom, `rotationY: Math.PI`, `shareMaterials: true` |
| `AlliedDefenses.ts` (AA Batteries) | `allied_aa_battery.glb` | `defence_turret.glb` | `6.2m` | bottom, `rotationY: Math.PI`, `shareMaterials: true` |
| `CargoTransports.ts` | `evac_dropship.glb` | `vanguard_lifter.glb` | `24.0m` | center, `rotationY: Math.PI`, `shareMaterials: true` |
| `VehicleManager.ts` (Zenith) | `zenith_prototype.glb` | `interceptor_fighter.glb` | `16.0m` | center, `liveryEnabled: true` |

## Optional Drop-In `.glb` Hooks (Silent Procedural Fallback)
| System | Filename | Target Span | Alignment / Rotation |
| --- | --- | ---: | --- |
| `EscortFleet.ts` (T3 Fuel Tankers) | `fuel_tanker.glb` | `48.0m` | center, `rotationY: Math.PI`, preserves Kelvin wake |
| `NorthSeaTerrain.ts` (6 Moored Vessels) | `supply_vessel.glb` | `28.0m` | bottom, `rotationY: Math.PI`, `InstancedMesh` |
| `PolarTerrain.ts` (Shipwreck) | `arctic_icebreaker.glb` | `62.0m` | bottom, `rotationY: Math.PI`, pitched/listed hull |
| `AlliedConvoy.ts` (M02 Convoy) | `allied_convoy_truck.glb` | `9.5m` | bottom, `rotationY: -Math.PI / 2`, `shareMaterials: true` |
| `TowRescueSystem.ts` (`[T]` Pods) | `uav_rescue_pod.glb` | `4.5m` | bottom, preserves pulsing beacon beam |
| `EnvPropPlacer.ts` (Base Motor Pool) | `parked_military_truck.glb` | `8.5m` | bottom, fallback `allied_convoy_truck.glb`, `InstancedMesh` |
| `LaunchComplexTerrain.ts` (LC-39A/B) | `space_shuttle_stack.glb` | `58.0m` | bottom, keeps vertical procedural stack if absent |
| `EnvPropPlacer.ts` (Base Landmark) | `atc_radar_tower.glb` | `28.0m` | bottom, `shareMaterials: true` |
| `EnvPropPlacer.ts` (Base Landmark) | `military_hangar.glb` | `38.0m` | bottom, `shareMaterials: true` |
