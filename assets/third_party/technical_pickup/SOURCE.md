# External technical pickup

- Publisher/contributor: 3D Assets (`3dassets`) on 3DAssets.dev.
- Asset: Technical Pickup (Battle Royale Town and Airfield), id 28244, version 1.
- Page: https://3dassets.dev/assets/battle-royale-town-and-airfield-technical-pickup-56654094
- Model: https://cdn.3dassets.dev/assets/28244/v1/model.glb
- Publisher license statement: https://3dassets.dev/license
- Retrieved: 2026-11-13. Cost: $0. License: CC0 1.0 Universal, commercial modification/redistribution permitted, credit optional. Generic CC0 legal text is retained in `LICENSE-CC0.txt`; publisher attribution/licensing metadata is retained in `publisher-metadata.json`.
- Publisher discloses AI use (Claude Fable 5.1, contributor-reported). This is an invented gun-truck design, not an identified vehicle manufacturer's model or a sourced historical vehicle.
- Published size: 2.44 x 2.562 x 5.44m, +Y up / +Z front; 27,300 triangles, eight materials, no textures in this specific GLB. Native rigid-node clips: open, close, gun-spin, wheel-roll. No skeleton, collisions, navigation, gun elevation or belt-feed animation.
- Original downloaded SHA-256: `E4142CCC801E535B2022E8D49F13AC682E5D18587EC26E7863A9789135C535ED`. Retained byte-for-byte as `original.glb.source`, using a non-importable extension.
- Godot 4.7.2 rejected the original file's required `KHR_mesh_quantization` extension despite the publisher's general Godot compatibility statement. The local `dequantize.py` expands vertex attributes to standard FLOAT accessors using the extension's normalized integer decoding, retains all node transforms/materials/indices/animations, and removes the now-unneeded extension requirement. It uses only Python's standard library.
- Conversion reference: https://github.com/KhronosGroup/glTF/tree/main/extensions/2.0/Khronos/KHR_mesh_quantization . No specification text is bundled.
- Reproduce: `python assets/third_party/technical_pickup/dequantize.py` from the project root. Input/output paths are resolved relative to the script, not the working directory.
- Converted runtime `technical_pickup.glb` SHA-256: `20D2A0CB66CD6E1E1EE54683840DF3693C9307F4DF2926E79ED4190DC51A2DF7`. Geometry/metre bounds and wheel animation are checked after Godot import. The source lacks a default scene index; Godot imports its first and only scene (an import warning only).
- `prototype3d/technical_visual.gd` corrects source facing, drives the native wheel clip from horizontal travel distance, aims the separate gun pivot at observed targets and adds a local, short muzzle-flash mesh triggered by simulation shot counts. It does not play the source's showcase gun-spin or door clips during combat, and never generates damage or orders.
- Four members retain the existing formation identity. Display spacing is 6.8 x 7.4m so the full-size vehicles do not overlap at different facings; the selection ring is enlarged accordingly. These are presentation changes only.
