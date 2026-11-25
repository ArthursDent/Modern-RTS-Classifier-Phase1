# Military Training Complex art (2026-11-25)

Standalone base model completed; user appearance review and game integration remain. No gameplay files, workbook or saves changed by this art task. The parallel session retains ownership of service/locality work.

- Source: `art_source/buildings/training_complex.blend`; reproducible geometry: `art_source/buildings/training_complex_build.py`.
- Export: `assets/models/buildings/training_complex.glb`, **2,496 triangles, one mesh, one material**, 852,988 bytes. One embedded 1024 px colour atlas and ORM atlas; no external texture dependencies or animations. Editable source retains 157 separate mesh parts.
- Metres, ground Z=0, origin at footprint centre, **70 x 60 m** plot. Blender front +Y; rotate PI around Godot Y as for existing building imports. Maximum height is about 7.25 m including observation canopy. The shallow ground slab replaces the placeholder's solid six-metre box visually; integration must avoid drawing that old box underneath.
- Features: five-target firing range with covered firing line and sandbag rests; marked drill square; instructor building; observation platform and steps; hurdle/crawl/climbing obstacles; decorative helipad; perimeter berms and entrance. These details do not introduce functional landing, cover or combat rules. No separate upgrade model is included.

## Verification

Geometry builder asserts every vertex lies within +/-35 m X, +/-30 m Y and above ground, and stays below 8,000 triangles. PASS at 2,496 triangles.

Godot 4.7.2 isolated project `outputs/training-complex/` imports the GLB without touching the main project's cache. Existing `outputs/check-model-import.gd`, copied there as `check.gd`, reports one mesh, 2,496 triangles, one `M_TC_Atlas` material, root `TrainingComplex_Root` present, PASS. Import/check/render logs and standalone `render.gd` are in that folder.

Four final Compatibility views rendered on GTX 1650 and inspected: [close](media/models/training_complex-close.png), [overhead](media/models/training_complex-overhead.png), [120 m](media/models/training_complex-game-120m.png), [500 m](media/models/training_complex-game-500m.png). Close framing/light were adjusted once. Layout remains identifiable at distance; small obstacle/range details disappear at 500 m. Render error log empty. No main-world placement, construction, fog, upgrade or performance test; no full regression or commit.

## Rebuild

In a fresh Blender file, execute `model_kit.py`, `building_kit.py`, then `training_complex_build.py`. Save the source to its path above. Execute `atlas_pipeline.py`, then:

```python
unwrap_atlas('TrainingComplex', body_mats=[])
baked = bake_textures('TrainingComplex', 'TrainingComplex_Root', 'TC',
                      body_mats=[], panel=None, size=1024, samples=16)
assert baked['error'] is None, baked
finalize('TrainingComplex', 'TC')
save()
export_glb('TrainingComplex', 'TrainingComplex_Root',
           auto_groups('TC_Ground', []),
           '<workspace>/assets/models/buildings/training_complex.glb', animations=False)
```

Next art action: user reviews the close render. Once the look is accepted, integrate through the existing building-import path with normal-world placement/construction/selection, both factions, fog and upgrade checks; coordinate game-file ownership with the other session first.
