# Building model sourcing option · 2026-11-13

Cleanup 2026-11-22: the retired Hardpoint sample and Kenney industrial factory trial files were deleted. Current buildings use authored models under `assets/models/buildings/`; the trial descriptions below are historical.

## Vehicle Factory CC0 shell trial · 2026-11-15

Implemented for the existing Vehicle Factory only: Kenney City Kit Industrial 2.0 `building-p.glb`, a wide two-bay workshop. [Publisher](https://kenney.nl/assets/city-kit-industrial) and [Kenney's OpenGameArt upload](https://opengameart.org/content/city-kit-industrial) verified free CC0; bundled license and SHA-256 provenance retained in `assets/third_party/kenney_city_industrial/SOURCE.md`. Cost $0; spending remains $0 of $50. The downloaded archive has forty GLBs, including twenty building shells; only the chosen shell and palette are imported.

`world/factory_visual.gd` fits the source shell uniformly inside the existing 32 x 20 m footprint and 10 m body height, turns its doors toward +Z (the existing production bay), and adds a foundation at the highest sampled terrain point. `world/production_view.gd` retains the existing construction ghost, rising construction, selection ring, label and queue display. No campaign rules, costs, durations, picking radius or save fields changed for this art trial.

Verification: `test_factory_art.gd -- render` passes through the normal world Build card, mouse placement and mouse selection; factory charges 500g once and retains its 60s construction duration. A Technical queues for 100g/30s, appears once after completion and never duplicates. Existing `test_production.gd` passes. Compatibility rendering used NVIDIA GTX 1650 / OpenGL 3.3. Screenshots rendered and inspected: close, 85m (historical image removed during cleanup), distant, 450m (historical image removed during cleanup), fog enabled (historical image removed during cleanup). Terrain contact and doors are readable close; the distant silhouette relies on its label, as expected at theatre scale. Logs: `%TEMP%/factory-art-render.log` and `%TEMP%/factory-production-regression.log`.

Trial acceptance passed; user visual approval remains open before broader rollout. This is clean low-poly industrial art with pale walls and colored props, visibly simpler than the Hardpoint military reference. No other building appearance or upgrade mechanics changed. Next art action: user hand-check the factory appearance before extending this source to other buildings.

## Wider web comparison · 2026-11-13

User requested free or other packages similar to Hardpoint. Acceptance: direct publisher/marketplace links, free versus paid distinguished, actual building coverage and available formats recorded. Source review complete; no assets downloaded, imported or purchased. Appearance and Godot performance remain untested. These alternatives do not replace the user's Hardpoint style reference.

| Candidate | Cost/license observed | Coverage and Godot route |
| --- | --- | --- |
| [Winyunq WW2 RTS & SLG Production Buildings](https://www.fab.com/listings/797a378d-ce56-4abe-9746-622a8431f4ec) | Free; description specifies CC BY 4.0; listing flags AI-generated | 15 stylized WW2 production/economic/civic buildings: barracks, vehicle/artillery workshop, tank factory, airfield, seven economic factory levels and others. GLB with LODs and shared PBR atlas; original source retained alongside Unreal package. Best free production-building candidate from this search by inventory, with an older-era style tradeoff. |
| [Heartgrinder WW1 Modular Asset Pack](https://heartgrinder.itch.io/ww1-modular-asset-pack) | Free/name your price, CC0; publisher says no generative AI | About 39 models: modular trenches, bunker interior, sandbags and props; GLB/FBX. Only 512px albedo textures, so less material detail than Hardpoint PBR. Not a verified dug-in bunker exterior. |
| [3DAssets.dev WW1 Trench Line 1917](https://3dassets.dev/packs/trench-line-1917) | Free, CC0; AI use disclosed for all 97 files | Modular trench pieces, dugouts/shelters, earthworks and period props; 97 GLBs. Source-listed candidate only; fidelity needs inspection. |
| [3DAssets.dev Underground Mine and Shaft Works](https://3dassets.dev/packs/underground-mine-and-shaft-works) | Free, CC0; AI use disclosed in source catalogue | 63 GLBs: headframe/shaft, underground modules, haulage and equipment. Components to assemble a Mining Facility, rather than a single finished RTS building. |
| [HexForge Military Pack](https://www.fab.com/listings/03d4327d-c4d5-436c-958f-748ae08be8ca) | Paid; price/license tier not exposed in retrieved page | 12 modern military assets including barracks, bunker, factory, refinery, research lab, walls, ground/air turrets. PBR textures; FBX. Strong modern-building inventory to compare with Hardpoint. |
| [CGPitbull RTS PACk03](https://www.cgtrader.com/3d-models/architectural/other/rts-pack03) | Paid; confirm checkout price/license before adoption | Futuristic military barracks, factory, hangar, landing pad and modular props/defenses. FBX/OBJ, PBR, three color variants. Publisher explicitly says no animations or LODs. More science-fiction than the requested reference. |
| [Military Base Barracks Buildings](https://www.fab.com/listings/d9a468c3-1334-466d-a825-a8f16e9ca0c6) | Paid; price/license tier not exposed in retrieved page | Old-style military dormitory/barracks buildings intended for distant RTS views; FBX plus converted GLB/glTF. Narrower barracks-specific option. |

No verified complete free set covers all requested modern buildings and upgrade tiers. Compare Winyunq first for free production coverage, Heartgrinder for trenches, and HexForge for modern military buildings. Next action: user chooses visual direction from these previews; then inspect/download the selected free sample or free pack and run a normal-world import trial before any purchase. Existing spending stays $0 of $50.

## Hardpoint HQ trial result · 2026-11-13

The free sample was imported and tested in Godot 4.7.2 Compatibility and displayed as the Construction Center. At the user's request, the in-game visual has since been restored to the code-built Construction Center; the sample remains in `assets/third_party/hardpoint_ru_cn_sample` but is not loaded by the world. The user says the rest of the visuals are good. No purchase was made. The sample covers only the HQ; the factory, depot, airfield, relay and FOB models need the full pack (itch page shows prices of $15 and $7.99; confirm at checkout; $0 of $50 spent).

## Updated style direction

User supplied [Hardpoint Russia/China Units](https://itsashn.itch.io/hardpoint-russiachina-units) as the desired reference. Prioritize this detailed military RTS direction over the generic low-poly shortlist below. Follow-up acceptance: identify matching building packs and distinguish their published inventory from adaptations. Source review passed; only the separate free HQ sample has been imported and tested.

- [Russia/China Buildings](https://itsashn.itch.io/hardpoint-russiachina-buildings): brutalist concrete; vehicle factory, HQ, depot, airfield, relay, FOB tiers 1–3, AT/AA emplacements and destroyed variants.
- [Europe Buildings](https://itsashn.itch.io/hardpoint-europe-buildings): modular panels/faceted roofs; equivalent building categories.
- [America Buildings](https://itsashn.itch.io/hardpoint-america-buildings): prefab steel/HESCO; equivalent building categories.
- [Neutral Sites](https://itsashn.itch.io/hardpoint-neutrals): militia camps in three tiers, SAM site, UAV ground-control station, minefield warning sign and marker picket. The station is not a UAV factory.

All four publisher pages advertise GLB, PBR textures, three LODs, Godot 4 compatibility and free samples. The separate HQ sample imports in Godot; compatibility of these full packs remains untested. Published contents do not establish mining facilities, dedicated barracks, trenches, dug-in bunkers or requested factory upgrade tiers. FOB tiers are not factory upgrades. Publisher discloses AI-assisted procedural generation. Public license summary permits commercial games and prohibits standalone asset redistribution; review the archive EULA upon acquisition.

Next art action: none selected. Keep the Construction Center code-built unless the user asks to revisit imported building art. Spending remains $0 of $50.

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
