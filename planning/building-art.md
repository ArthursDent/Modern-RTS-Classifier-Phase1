# Building model sourcing option · 2026-11-13

Requested deliverable: an option for importing visual assets for all twelve building entries. Assumption: 3D models for the merged, continuously zoomable Godot world. This is a sourcing proposal, not approval of a new art style or implementation of upgrades/defenses.

Acceptance check for this deliverable: map all twelve entries to a source candidate or explicit custom-art gap; record public cost/license, Godot import route, and remaining verification. Public publisher pages and Godot documentation checked; no archives acquired or models tested.

## Recommended free trial

Use Kenney industrial models as production-building shells and Zsky military-base pieces as a barracks/defense candidate. Assemble distinct upgrade variants around each base building. These are stylized low-poly candidates; the current realistic military art goal still needs a visual-fit review.

| Source | Public cost/license | Verified scope and remaining checks |
| --- | --- | --- |
| [Kenney City Kit Industrial](https://kenney.nl/assets/city-kit-industrial) | Free, CC0 | Publisher lists 40 files, factory/warehouse tags and variations. Candidate production shells; inspect archive for exact models/formats and usable footprints. |
| [Kenney Factory Kit](https://kenney.nl/assets/factory-kit) | Free, CC0 | Publisher lists 140 files, conveyor/industrial/warehouse tags and animation. Candidate processing and factory details; not a verified complete mining facility. Inspect archive/formats. |
| [Zsky Low Poly Military Base Pack 3D](https://zsky2000.itch.io/military-base-pack) | Name your own price, free option; CC BY 4.0 | Publisher lists 20+ models including quarters, medic tent and sniper tower. Barracks/defense candidate. Exact bunker coverage and archive formats are unverified. Retain attribution and identify modifications if adopted. |
| [Kenney Tower Defense Kit](https://kenney-assets.itch.io/tower-defense-kit) | Name your own price, free option; CC0 | Publisher lists modular towers/weaponry and glTF, OBJ, FBX, DAE, STL. Optional defense prototype source; stylized appearance needs review. Not verified as a modern military kit. |

No paid assets purchased. Project spending remains $0 of the existing $50 total ceiling. Free assets still require integration and custom art work.

## Coverage of the requested list

The appearances below are proposed designs, not claims that matching named models exist in the packs.

| Requested entry | Proposed appearance / sourcing | Gap |
| --- | --- | --- |
| Mining Facility | Industrial shell plus processing/conveyor pieces from the Kenney kits | Custom mine entrance/headframe and assembled layout; not a ready-made gold mine. |
| Vehicle Factory | Wide factory/warehouse shell from City Kit Industrial | Select suitable shell and add readable vehicle bays. |
| Vehicle Factory Upgrade 1 | Same factory with an additional workshop bay and crane/gantry | Custom variant; no verified upgrade model. |
| Barracks | Zsky quarters candidate | Inspect archive, size and camera readability before adoption. |
| Barracks Upgrade 1 | Same barracks with a second accommodation/armory wing | Custom variant. |
| UAV Factory | Smaller industrial workshop with a drone assembly/launch area | Custom UAV-specific details and layout. |
| UAV Upgrade 1 | Base workshop plus electronics annex and antenna | Custom variant. |
| UAV Upgrade 2 | Expanded workshop with a larger hangar and radar/radome silhouette | Custom variant; keep tiers visually distinct. |
| Defensive Buildings | Zsky tower candidate; optional Kenney modular towers/weaponry | Category remains unspecified; weapon emplacement types need design decisions. |
| Dug in Bunkers | Purpose-built low-profile bunker entrance, earth roof and firing slit | No verified matching asset in this shortlist; custom model and terrain integration. |
| Trenches | Modular straight, corner, junction and end sections | Custom art gap. Current ~4.17 m Terrain3D vertex spacing needs review for narrow trench excavation; mesh lining/terrain concealment must be tested. |
| Mine field | Ground-area visualization and owner-visible warning markers | Custom visual gap; a field is an area rather than one building model. Enemy visibility and mine gameplay remain undecided. |

## Godot integration proposal

Use `.glb` / glTF 2.0 when available; [Godot recommends glTF](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html). FBX is also supported; Blender sources can be exported to GLB. A compatible format is not proof that a particular model has passed import/render verification.

Keep original source assets, license, source URL and hashes under `assets/third_party/<pack>/`. Put project-owned assembly scenes under a separate building-visual directory, with a stable origin, metre scale, footprint and optional upgrade-detail children. Leave simulation IDs, queues and picking authoritative in the existing production code. The existing `prototype3d/building_visual.gd` provides a foundation/terrain-placement reference; production visuals are currently owned by `world/production_view.gd`.

First implementation acceptance: import one vehicle-factory shell and view it through `world/world.tscn`; place/select it using the normal Build controls, complete one Technical order exactly once at the existing price/time, and inspect terrain contact, selection, fog and close/distant camera readability in Compatibility rendering. Run the existing production suite. This trial does not require enabling upgrade or defensive-building mechanics.

Next action: trial a free industrial shell on the existing Vehicle Factory, then review its appearance before extending this art approach to the full roster. Exact archive coverage, visual cohesion, bunker/trench sourcing and all custom variants remain open.
