# Vehicle Factory art trial assignment · 2026-11-15

Role: building art specialist. Exclusive writes: `world/factory_visual.gd`, imported `assets/third_party/kenney_city_industrial/`, `tests/test_factory_art.gd`, three `planning/media/world-factory-art-*.png` screenshots, this assignment and `planning/building-art.md`. Principal owns production view integration and milestone. No commit.

Acceptance: import one publisher-verified free CC0 industrial shell for Vehicle Factory only; retain footprint, picking and queues. Place/select through normal world Build controls and complete one Technical once at unchanged price/time. Run production suite; render and inspect Compatibility terrain contact, fog and close/distant readability.

## Result

Acceptance passed. Imported Kenney City Kit Industrial 2.0 `building-p.glb`, texture and license; source URLs and hashes are in the pack's SOURCE.md. Added render-only assembly module; principal integrated production_view hooks, using highest terrain sample and preserving construction ghost, rise, ring, queue and picking. Source shell turned toward the +Z production bay after one visual tune.

`test_factory_art.gd -- render` passes: normal card placement/selection; 500g factory charge; unchanged 60s factory duration/footprint; 100g/30s Technical completes exactly once. `test_production.gd` passes. Compatibility OpenGL 3.3 renders inspected at85m/450m and with fog enabled: `planning/media/world-factory-art-close.png`, `world-factory-art-distant.png`, `world-factory-art-fog.png`. Logs `%TEMP%/factory-art-render.log`, `%TEMP%/factory-production-regression.log`. Focused `git diff --check` passed before final documentation update.

Publisher direct download returned HTML and signed-link403; Kenney's verified OpenGameArt upload supplied the archive. User initially rejected reading extracted pack contents; task paused, then explicitly authorized continuation. The resumed task inspected bundled CC0 license before importing. No alternate-tool bypass used. Import initially scanned temporary node dependencies; principal added `outputs/.gdignore`, then import completed normally.

Open: user visual approval before wider rollout; pale stylized shell differs from Hardpoint reference, distant detail relies on label. No gameplay or save issue found. No tests or art changes outside this scoped trial. Principal owns integrated regression and milestone handoff.
