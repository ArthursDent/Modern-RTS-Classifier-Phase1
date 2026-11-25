# Terrain3D and bundled terrain textures

Cleanup 2026-11-22: the four unused Ground037/Rock023 texture images and their import sidecars were removed. Current terrain surfaces use `assets/third_party/ambientcg/`. Terrain3D and retained licensing records are unchanged; the texture notes below describe their historical use.

- Official release: https://github.com/TokisanGames/Terrain3D/releases/tag/v1.1.0-stable
- Download: https://github.com/TokisanGames/Terrain3D/releases/download/v1.1.0-stable/Terrain3D_v1.1.0-stable.zip
- Retrieved: 2026-11-13. Cost: $0.
- Source ZIP SHA-256: `51B78BC758F5759CBC8EAAAB14E5CF4E8661717E265FDD760F5ABF945F15B243`.
- `addons/terrain_3d` is copied from the official release, including its MIT `LICENSE.txt`, editor tools and platform binaries. The plugin is enabled in `project.godot`. Windows x86_64 was tested on Godot 4.7.2 with the OpenGL Compatibility renderer; other platforms/exports have not been tested.
- `ground037_alb_ht.png` and `ground037_nrm_rgh.png` are copied from the release's `demo/assets/textures`. They are packed albedo/height and normal/roughness textures derived from ambientCG Ground 037, credited under CC0 in the bundled `asset_licenses.txt` retained here.
- Underlying material: https://ambientcg.com/view?id=Ground037 ; license: https://docs.ambientcg.com/license/ . The license statements for other materials in `asset_licenses.txt` do not imply those other textures were imported.
- Texture images are unmodified. Godot import settings now generate mipmaps for 3D filtering. The fixture loads a locally authored, saved Terrain3D region; it is not a real geographic dataset.
- The original release ZIP and unused demo scenes are not required at runtime and are not retained.

## Authored map surface addition · 2026-11-13

- Added unmodified `rock023_alb_ht.png` and `rock023_nrm_rgh.png` from the same pinned official source tree: `https://raw.githubusercontent.com/TokisanGames/Terrain3D/v1.1.0-stable/project/demo/assets/textures/` plus each filename.
- Underlying ambientCG Rock023: https://ambientcg.com/view?id=Rock023 . CC0, credited in the retained upstream `asset_licenses.txt`. No new paid assets; $0 total spending.
- Albedo/height SHA-256: `AD598379CD27E113E78C869B743A77F8D8B442824DBF3FC43DCC03925BB91832`.
- Normal/roughness SHA-256: `E9A0E4175D6CF569F85143B740C91B860C409B3C7203C0AAD410314B3D3AB5FF`.
- `prototype3d/maps/hamlet/surfaces.tres` uses Ground037 for meadow and Rock023 for ridge stone and a brown, more densely tiled gravel/earth variant. Color/UV settings are local material choices; no image pixels were changed. The gravel variant is a reuse of rock art, not an additional captured gravel scan.
- The local authoring script bakes floating-point heights, soft road/clearing texture blends and color-painted road wear into native saved region data. `layout.json` records that initial layout. Editor sculpting/painting is supported; gameplay never overwrites those files. See the map README before deliberately rebaking.
- API references: https://terrain3d.readthedocs.io/en/stable/api/class_terrain3ddata.html and https://terrain3d.readthedocs.io/en/stable/api/class_terrain3dutil.html . No documentation text bundled.
