# Kenney Particle Pack

- Publisher: Kenney (www.kenney.nl). Asset: Particle Pack 1.1.
- Page: https://kenney.nl/assets/particle-pack
- Retrieved: 2026-11-13 through the page's free "continue without donating" download. Cost: $0.
- License: CC0 1.0 (Creative Commons Zero). Commercial use and modification permitted; credit optional. Full bundled `License.txt` retained unmodified.
- Archive zip SHA-256: `B631D4B07F7002549FDCF155F01141AD482F79F3440E4E301EED49CE5F1D8958` (80 greyscale 512x512 sprites in black-background and transparent sets plus Unity samples; only the files below are imported).
- Imported unmodified from `PNG (Transparent)`:
  - `muzzle_02.png` (muzzle flash) `96164063353CC0386B3D3AD0D64B9BE6C369E1D5D8510F84FCF33604B4729084`
  - `trace_01.png` (tracer streak) `34DE69BC3F665B23FE9BED15F388EFD8E8E4DC1A99F2FC5DB9BA8715C525711F`
  - `dirt_02.png` (impact dirt spray) `FCECC70B561F80568B3391C3DC1180126D86CE4FBD4D1B01518E6045203E10A3`
  - `smoke_04.png` (impact smoke puff) `2DB2F69874CDB1E5203F2F86803D5DEBDE30402590CF50A810AFABA882184616`
- `prototype3d/projectile_visuals.gd` tints the white sprites at runtime and draws them on unshaded quads. Render-only: effects are spawned from simulation shot events after damage is already applied, and never feed back into hits, damage, timers or AI.
