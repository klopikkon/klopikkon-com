# INCOMING: RECKONING — Audio Assets

Drop `.ogg` files into the paths below matching `public/audio/manifest.json`.
`AudioManager` automatically preloads all SFX buffers on the first user gesture, plays them with random `pitchVariance`, loops vehicle ambience modulated by throttle, and crossfades theatre BGM tracks over 1.5s. When any file is missing, `AudioManager` seamlessly falls back to the procedural `AudioSynth` with zero console errors.

## SFX (`public/audio/sfx/`)
- `sfx_primary_plasma.ogg`
- `sfx_primary_laser.ogg`
- `sfx_secondary_rocket.ogg`
- `sfx_secondary_lightning.ogg`
- `sfx_explosion.ogg`
- `sfx_hit.ogg`
- `sfx_shield_hit.ogg`
- `sfx_crystal.ogg`
- `sfx_wave_start.ogg`
- `sfx_vehicle_switch.ogg`
- `sfx_rotor_loop.ogg` (seamless loop)
- `sfx_jet_afterburner_loop.ogg` (seamless loop)

## Music (`public/audio/music/`)
- `savannah_theme.ogg`
- `polar_theme.ogg`
- `north_sea_theme.ogg`
- `launch_complex_theme.ogg`
- `citadel_theme.ogg`
