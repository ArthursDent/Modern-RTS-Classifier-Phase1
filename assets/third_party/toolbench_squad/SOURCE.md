# Toolbench Low-poly Squad Kit

- Publisher: Toolbench.
- Source: https://toolbenchdev.com/gamedev/cc0-game-assets/low-poly-squad-kit/
- Download: https://toolbenchdev.com/downloads/lowpoly-squad-kit-1.0.zip
- Version: 1.0. Retrieved: 2026-11-13. Cost: $0.
- License: CC0 1.0 Universal. Full supplied legal text is retained in `LICENSE.txt`; original publisher instructions are retained in `README.md`. Commercial use, modification and redistribution are permitted; attribution is optional.
- Original ZIP SHA-256: `6C3DB6E53A3DC76AEF149FED90246BF1981B3002C2E20812673E1D0C5376C99D`.
- Only `glb/figure.glb` and `glb/weapon_rifle.glb` are imported, unmodified. The FBX versions, other weapons, scenery, preview sheets and archive are not retained. The publisher's README describes the whole source kit; it does not imply all those assets are in this project.
- Figure SHA-256: `D38802F68A639D82CEF2ED9D27A6E2A3E2A83930B8884CC2C33C63DB06AAC8ED`.
- Rifle SHA-256: `C74F1C8C586D95EEE8456381F1982C41B0A464562761061A638CB81BAEA494DB`.
- The publisher states that these are original script-generated assets with flat palette colors. This free low-poly model is an animation/integration trial, not the final textured realistic military art direction.
- Soldier: 1.8m, 22 bones, 53 animation actions. Rifle: 300 triangles, attached to `Socket_Hand_R` at its authored zero transform.
- Local adaptation is in `prototype3d/rifle_visual.gd`: correct +Z source facing to the game's -Z forward, tint only TeamColour surfaces, enable locomotion loops, play rifle-specific idle/run/fire clips and manually advance playback from scene simulation time. Body/weapon GLB files remain unchanged.
- Movement and firing clips are played as whole-body states; layered firing-while-running animation is not implemented. Gameplay still allows fire while moving. Casualties retain the existing hidden-member presentation; no persistent corpse/death-animation behavior is added.
- No animation callback applies damage or issues an order. Simulation shot counts trigger presentation firing; selection, fog, HP and combat resolution remain in their existing systems.
