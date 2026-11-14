# Kenney City Kit Suburban

- Publisher: Kenney (www.kenney.nl). Asset: City Kit Suburban 2.0, created 2025-04-23.
- Page: https://kenney.nl/assets/city-kit-suburban
- Retrieved: 2026-11-13 through the page's free "continue without donating" download. Cost: $0.
- License: CC0 1.0 (Creative Commons Zero). Commercial use and modification permitted; credit optional. Full bundled `License.txt` retained unmodified.
- Archive `kenney_city-kit-suburban` zip SHA-256: `5869C35CF30B1C87BDB2D197B6D325EEBADD2EF08EA27F04797E8E08D77A9A39` (40 GLBs plus FBX/OBJ; only the files below are imported).
- Imported unmodified:
  - `building-type-c.glb` `86A69F30F1A09461283E158514945AE5CC9D56357B0DDC83A9A3F0EECD113591`
  - `building-type-e.glb` `9EC43994C8C332B1AE5B058D8B9646255831FD91047C1A35B1FC1ECAE4C082FC`
  - `building-type-i.glb` `798BB0F1EB644B64A19584E6765DA23750F04A86C3703704CE56BC63E5512B39`
  - `Textures/colormap.png` (default palette the GLBs reference) `9B5DE86078C25EF02351A80D35FF3C978693A1044565B73EEDD9AE9B5B80665D`
  - `Textures/variation-b.png` (kit's terracotta palette, applied at runtime) `476B218961C0485BC4C32F80368DB7CFDD5D3F1ABA2573AD941069996C89BC5F`
- Source units: roughly 1 unit per house plot, +Y up, one `colormap` material per model, no collision or animation.
- `prototype3d/building_visual.gd` scales by 6.5 (about 8m frontage, 5–7.4m tall), swaps the material's palette to variation B, levels each house at the highest terrain sample under its footprint and adds a local stone foundation box down to the lowest. Render-only: no collision, cover, passability or picking change.
- Style: clean low-poly suburban houses, a trial for the 1996 Balkan hamlet, not the final realistic art.
