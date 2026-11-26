# Breaching Vehicle and bridge art (2026-11-26)

Integrated into the normal world; appearance approval is the user's.

| Asset | Source / builder | Export | Notes |
| --- | --- | --- | --- |
| Breaching Vehicle | `art_source/vehicles/breacher.blend`, `breacher_build.py` | `assets/models/vehicles/breacher.glb` (`BV`) | Bulldozer footprint; woodland camo, V mine plough, folded scissor bridge, line-charge boxes. `BV_Hull` > `BV_Hull_Mesh`, one 1024 px atlas. |
| Bridge deck, 5 m | `art_source/defenses/bridge_deck.blend`, `bridge_kit_build.py` (`MODULE="deck"`) | `assets/models/defenses/bridge_deck_5m.glb` (`BG`) | Length along X, deck top 0.65 m, trestle reaching 3 m below ground. 512 px atlas. |
| Bank ramp, 5 m | `art_source/defenses/bridge_ramp.blend`, same builder (`MODULE="ramp"`) | `assets/models/defenses/bridge_ramp_5m.glb` (`BQ`) | Deck falls from 0.65 to 0.07 m toward +X. |

Rebuild: exec `art_source/pipeline/model_kit.py` and the builder in a fresh file, save, reopen, then `unwrap_atlas`, `bake_textures` (`panel=None`, 16 samples; vehicle `body_mats=["M_BV_Body"]`, `camo_scale=0.5`; bridge `body_mats=[]`), `finalize`, `export_glb`.

**In game:** a river span runs straight between the two bank heights (the bed is up to about 8 m lower), with a ramp on each end piece; ground units on it are drawn at deck height (`deck_height` in `world/production_view.gd`). A trench bridge is one deck module over the trench.

Previews: [beside the Bulldozer](media/models/breacher-beside-bulldozer.png), [river span from the side](media/models/bridge-river-side.png).

**Known limits:** the trestle depth is fixed at 3 m, so over the deepest bed the piles stop above the ground; a click on the deck is read as the ground behind it; the vehicle has its own toolbar icon and a Breach (B) order button.
