# HUD Redesign: Compact Selected-Item Panels

Agreed in interview on 2026-11-26.

## Agreed
- **Footprint & width:** Fit-content compact (`panel` shrinks horizontally to fit its active contents rather than stretching across to the Stock/Minimap block); scale tiles/padding down ~35%.
- **Cut prose & footer:**
  - Remove multi-line instructional text from `detail` (`"Choose an order..."`, `"Click a card to recruit..."`, `"Click ground to place..."`, `"Each pool / minute... Unused capacity is idle"`), keeping explanations in tooltips.
  - Trim the left `info` column to title + 1–2 short lines (`HP`, strength/workers, current state).
  - Hide the bottom footer help line (`"Click/drag select..."`), keeping control hints in tooltips.
- **Hovered unit flag:** Hovered units show a compact flag/badge with their current status.
- **Cards & 5-slot queue:**
  - Shrink order tiles (`Move`, `Attack`, `Suppress`, `Capture`, `Call for Fire`) and recruitment/build cards (`~48–56 px`), moving availability/requirement text (`Ready`, `Needs 1 Steel`, etc.) to tint/badge + hover tooltip.
  - Compact the 5-slot production queue to small icon squares with progress bars.
- **Group roster (`SelectedUnits`):**
  - Shrink unit cards (`72×70` → `~44×44` icon + thin HP bar).
  - Collapse header controls by hiding `"Name this layout"` behind a small `Save` toggle button until clicked.
- **Secondary actions:** Move `Demobilize`, `Decommission`, `Haul priority`, etc. to small corner icon buttons; keep `Training`, `UAV Factory` steppers, `Embassy`, and `Cargo Truck / Rail` inline in tighter form.
