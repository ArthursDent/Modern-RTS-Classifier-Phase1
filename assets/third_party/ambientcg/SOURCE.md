# ambientCG terrain surfaces

- Publisher: ambientCG (https://ambientcg.com). License: CC0 1.0 (https://docs.ambientcg.com/license/). Cost: $0.
- Retrieved 2026-11-13 as the 2K-JPG zips through the public API download links.
- Packed for Terrain3D by `tools/pack_terrain_textures.gd`: Color RGB + Displacement in A (`_alb_ht`), NormalGL RGB + Roughness in A (`_nrm_rgh`), resized to 1024². No other pixel changes.

| Surface | Asset | Zip SHA-256 |
| --- | --- | --- |
| Meadow grass | [Grass004](https://ambientcg.com/view?id=Grass004) | `D7D3F08E8BB1E59AED0C3DBB85EA0B46D5308481F89B6A3FD62C0EC9E862245B` |
| Gravel road | [Ground110](https://ambientcg.com/view?id=Ground110) | `61B550147E82350EC12F3F1D92E9CCD3AE6B6BFC8B3F8991CD80B54524C2A515` |
| Mountain rock | [Rock051](https://ambientcg.com/view?id=Rock051) | `3494755EE283B120A62E1ADF1C46B00AAD1436ED21C48882DFFB9654E7830D64` |
| Forest floor | [Ground078](https://ambientcg.com/view?id=Ground078) | `F0B7F313A5D504C085E95C5D655914B6CE430DE146AB056DD7CAEEAAEF44ABE2` |
| Riverbed mud | [Ground054](https://ambientcg.com/view?id=Ground054) | `643E7C8689BAC041F17C660EFF6A5459BFE0535D4466737BEB0E64902B23235A` |

## Grass sprigs

- [Foliage007](https://ambientcg.com/view?id=Foliage007), CC0 1.0, retrieved 2026-11-14 as the 1K-PNG zip (SHA-256 `a36543eb2cf403cb2f799d033c41920faebd03ceba0bd629444bce7219f46823`). `tools/pack_grass_sprigs.gd` packs Color RGB + Opacity A into `grass_sprigs.png` (3x3 atlas of sprigs; empty pixels filled with plain green). Used by `world/scenery.gd` (`grass_tuft`) and `world/grass.gdshader`.
