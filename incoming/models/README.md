# INCOMING: RECKONING — Custom `.glb` Hero Asset Drop-In Guide

Drop Draco-compressed or standard `.glb` models exported from **Tripo3D, Meshy, Rodin, or Blender** directly into `public/models/` using the exact filenames below. Missing files automatically fall back to the built-in procedural PBR meshes with zero errors.

All loaded `.glb` files are automatically:
- Decompressed via the local Draco decoder in `public/draco/`
- Normalized to exact in-game world meters (`targetSize`) and aligned (`center` or `bottom`)
- Calibrated for HDR sky reflections (`envMapIntensity: 1.35–1.5`) and glossy clearcoat canopies
- Repainted live by all 5 **Squadron Paint Liveries** (for player vehicles)
- Animated automatically if optional named sub-nodes exist (`MainRotor`, `TailRotor`, `Turret`, `Barrel`, `ControlSurface_*`, `Thruster_*`, `Muzzle_*`)

## Player Vehicles (6)
- `defence_turret.glb` (`8.5m`, bottom-aligned)
- `hover_tank.glb` (`10.5m`, centered)
- `attack_helicopter.glb` (`14.5m`, centered)
- `interceptor_fighter.glb` (`15.5m`, centered)
- `zenith_prototype.glb` (`16.0m`, centered — swaps in when Zenith Prototype is unlocked/active)
- `aegis_mech.glb` (`11.2m`, bottom-aligned)

## Enemy Fleet, Bosses & Alien Base Structures (18)
- `light_fighter.glb` (`11.5m`)
- `alien_interceptor_ace.glb` (`12.8m`)
- `flying_saucer.glb` (`15.5m`)
- `heavy_bomber.glb` (`26.0m`)
- `alien_dropship.glb` (`28.0m`)
- `alien_light_tank.glb` (`10.5m`)
- `alien_heavy_tank.glb` (`14.5m`)
- `alien_artillery_walker.glb` (`18.0m`)
- `ground_skimmer.glb` (`11.0m`)
- `alien_submarine.glb` (`24.0m`)
- `assault_carrier.glb` (`64.0m`)
- `command_ship.glb` (`82.0m`)
- `alien_leviathan.glb` (`112.0m`)
- `shield_generator.glb` (`22.0m`)
- `alien_command_spire.glb` (`58.0m`)
- `alien_aa_turret.glb` (`16.0m`)
- `alien_hangar.glb` (`32.0m`)
- `alien_reactor.glb` (`26.0m`)
