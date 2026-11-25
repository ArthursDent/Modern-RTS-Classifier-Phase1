"""Bake the atlas and export one piece of rolling stock with its bogie/axle pivots as separate meshes.
Run in the saved, reopened .blend (unwrap needs a 3D viewport). Set PROJECT, COL, PREFIX, BODY (body mesh name),
PIVOTS, OUT (glb file name) and optional ROUGH {material: roughness}; result reports bake and export."""
import io, contextlib
for _f in ("pipeline/model_kit.py", "pipeline/atlas_pipeline.py"):
    exec(open(PROJECT + "art_source/" + _f).read(), globals())
kit_begin(COL, PREFIX)
_r = {}
with contextlib.redirect_stdout(io.StringIO()):
    _r['unwrap'] = unwrap_atlas(COL, body_mats=[])
    _b = bake_textures(COL, COL + '_Root', PREFIX, body_mats=[], panel=None, size=1024, samples=16, rough=globals().get('ROUGH'))
    _r['bake'] = {k: v for k, v in _b.items() if not isinstance(v, (list, dict))}
    _r['final'] = finalize(COL, PREFIX)
    save()
    _r['export'] = export_glb(COL, COL + '_Root', auto_groups(BODY, PIVOTS), PROJECT + "assets/models/rail/" + OUT,
                              animations=False)
result = _r
