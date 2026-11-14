> **Archived 2026-11-13.** Original campaign design from before the merged world (merge stage 7). It describes retired scenes (the Macedonia campaign map, battalions, the Stonecross encounter, the small 3D trial). Screenshots of those scenes, the hamlet map and LimboAI were deleted in the cleanup, so some links no longer resolve. Current state: [the handoff](../M1.md).

# Combined-arms RTS campaign

The player produces and commands rifle infantry, armored units, and drones under fog of war. The campaign should reward decisions about where to spend, how long to train, when to open fire, and which experienced units to preserve. Age of Empires III is the reference for the campaign feel. The campaign runs continuously. Each side maintains its own economy. Factories keep operating as fighting moves elsewhere, subject to their queues and available inputs. Territorial control, stockpiles, shipments and surviving units persist across engagements.

## Development order

The long-term campaign should support both theater-scale orientation and playable district-scale command. The user's first reference shows the broader geography of multiple fronts. The second shows a dated district assessment around Robotyne, with settlements, distinct control claims, field fortifications and a distance scale. Treat the images as historical visual references. A future historical scenario needs a chosen date, sourced map geometry and explicit uncertainty for assessed positions and control.

The first operational preview uses a fictional 40 × 22.5 km district. Each battalion has one identity and one order with four representative subelement marks. Those marks are a display abstraction. Infantry and armored battalions use terrain-specific traversal. Defensive belts are initially map annotations. Proposed follow-up: link a belt segment to tactical fortifications and a persistent control objective, so a change in one engagement affects the larger map.

The campaign advances in simulation time. In the initial single-player game, leaving pauses the entire campaign. Returning resumes the same tick, including remaining production times, advisor terms, income epochs, shipments and engagements. Elapsed time away grants no production or combat progress. Verify this by saving partway through an order and resuming after its remaining duration has passed in real time.

Multiplayer is a long-term goal. Human players can compete against one another or cooperate against an AI opponent. Each human commander can choose their own method of AI support. The available support roles, authority to issue orders, and handling of a participant leaving a live shared campaign remain open design decisions.

A human commander can delegate selected maneuver elements to AI control while personally commanding the rest of the force. The player designates a sector for the assignment. The AI can reposition its assigned units within that sector to carry out the objective. It must obtain player authorization before moving them across the boundary, including during pursuit. The player can independently authorize fire across the sector boundary. With that permission, the force may engage visible targets within weapon range according to its standing firing orders. Otherwise it must request authorization before engaging across the boundary.

For the initial game, the player produces and commands formations: a four-vehicle technical unit, a twelve-person infantry unit, or a four-person drone infantry unit. Each formation has one selection and command identity, represented by multiple visible members. Units handle routine movement and firing. The player decides where to scout, what ground to hold, and when to commit or withdraw.

The player can train infantry squads and build machine-gun technicals and small drones domestically. Larger vehicles initially come from abroad. Special operations units and larger drones require an upfront capability investment. Once unlocked, each unit still costs resources and takes time to deploy. Players can also invest in greater numbers of basic units. Each barracks trains one squad at a time. The starting conditions for a new campaign remain open.

Build and playtest the game and simulation first. A proposed review point is a playable campaign stretch where the player can scout, produce forces, contest a site, and act on the outcome. Use those playtests to decide when the game is ready for the later replica phase.

## Initial three-unit baseline · confirmed 2026-11-13

The initial roster is limited to technicals, infantry and drone infantry. Existing prototype specialists and other vehicles remain implemented, but are outside this initial roster. The following user-supplied values are the design baseline, pending implementation and balancing. They supersede older provisional costs, training durations and formation counts for these three types; the longer-term advisor and training progression below remains future design work.

Visual direction: more realistic military art and map resources, with Command & Conquer as visual inspiration. Produce each formation as one unit with multiple visible soldiers or vehicles. The choice between rendered sprites and real-time 3D remains open.

Confirmed sourcing decision: maximize useful external asset reuse, with an initial US$50 total paid-asset budget including tax and conversion. Trial free samples first and prioritize compatible technical, infantry and FPV coverage. The [asset adoption register](../assets.md) tracks sources, licenses, spending, gaps and integration checks. Current ground-texture trial retains the existing 2D renderer; it does not settle the final presentation choice.

Confirmed code selection: adapt Open RTS fog of war, then use LimboAI for combat decision-making. Simulation remains authoritative for faction observation, movement and combat results; AI consumes faction-scoped knowledge and issues commands. Open RTS's current fog implementation uses a 3D scene and requires adaptation for this 2D project. Dependency compatibility, fog persistence and AI integration must pass the checks in the asset register before adoption is considered complete.

Confirmed 3D trial: build a small, separate Terrain3D battlefield before converting the campaign. Height is visual only for now: no slope-dependent speed, elevated visibility, hill cover or height-dependent weapon effects. Keep horizontal simulation coordinates and sample terrain height for visual placement and cursor picking. The initial fixture has twelve infantry and four technicals, camera/selection/movement and an adapted Open RTS fog subset. Its provisional model art and fixture rules are not the final unit balance implementation. LimboAI and battlefield persistence follow in separate increments.

Long-term presentation target, confirmed after the 3D trial: merge the 3D battlefield and campaign into one continuous command space, zooming between campaign orientation and detailed formations while economy and production continue. A shared simulation must own formation identity, position, observation, combat outcomes and saves. This remains backlog work; the current 3D fixture is separate from campaign state. Merge confirmed 2026-11-13: about 10x compressed world (4.0 × 6.75 km), battalions retired in favour of produced units as company-scale formations, and the 2D map kept as the zoomed-out symbol view. See the [merge plan](../merge.md).

Confirmed terrain follow-up: improve the separate 3D map with authored terrain, roads and textures first. Roadside Hamlet now loads saved editable Terrain3D region files with a curved gravel/earth road, hamlet track/clearings, meadow and rocky ridge. Native editor sculpting/painting is preserved on gameplay entry. The terrain remains fictional and height/roads remain visual only. This completes a map-authoring increment, not campaign unification or tactical terrain effects.

| Property | Technical | Infantry | Drone infantry |
| --- | --- | --- | --- |
| Entire formation health | 100 | 150 | 80 |
| Members per formation | 4 | 12 | 4 |
| HP per member | 25 | 12.5 | 20 |
| Weapon | Machine gun | Rifle | FPV drone |
| Damage type | Non-armor-piercing | Non-armor-piercing | Armor-piercing |
| Attack damage per member | 5 | 4 | 25 |
| Attack speed / concurrency | 1.25 per second | 1.25 per second | One scout plus one attack drone airborne per formation |
| Armor class | Unarmored | Unarmored | Unarmored |
| Weapon range | 600 units | 400 units | 300 units from airborne attack drone |
| Drone operating range | — | — | 2,000 units from operators, for both aircraft |
| Movement speed | 200 units/second | 66 units/second | 66 units/second |
| Target types | Infantry and unarmored targets | Infantry and unarmored targets; armored targets with upgrades | All types |
| Observation range | 800 units | 600 units | 800 units from airborne scout |
| Fire while moving | Yes | Yes | No |
| Production cost | 100 | 50 | 75 |
| Population cost | 8 | 24 | 12 |
| Production time | 30 seconds | 20 seconds | 40 seconds |
| Required facility | Vehicle factory | Barracks | Barracks and UAV factory |
| Armor bypass | 0% | 0% | 50% |

Confirmed follow-up: attack damage is per member. Armor penetration percentage specifies the fraction of target armor ignored: a drone attack with 50% bypass resolves against half the target's armor, rather than receiving a 50% chance to penetrate. A replacement FPV drone can launch within three simulation seconds after the previous drone attacks or is destroyed; flight time is separate from this replacement interval.

Latest drone clarification: each four-operator formation may launch one scout and one attack aircraft concurrently. Both operate within 2,000 units of the operators. The scout's 800 observation radius is measured from the airborne scout. The attack drone's 300 strike radius is measured from that aircraft, superseding the original 1,200/1,500 range entries. Each expendable attack aircraft deals one 25-damage hit, not four hits. The isolated 3D trial uses 20 sheet units per metre, an external CC0 quadcopter with manually clocked rotors, and separate operator/scout/attack commands. Attacks require a visible designated target. Operator losses reduce the visible team; losing the team disables both aircraft. Lost-link aircraft cease observing/attacking and return toward their operators. Attack replacement is available after three simulation seconds; recalling an attack aircraft also starts this interval.

Provisional trial rules: unlimited replacement airframes; ground operators observe 600 units; attack aircraft observe 300 units locally; attack launch requires stationary operators while an airborne mission may continue during operator movement. These are tuning assumptions, not settled ammunition or supply mechanics. All fixture targets are unarmored, so the agreed half-armor bypass remains unimplemented. Production costs/times and campaign integration remain separate work.

Open rules before implementation:

- Whether fire rate applies per member or to the entire formation; how member losses reduce firepower and how casualties are assigned.
- The armor-to-damage calculation after applying armor bypass, including its relationship to the earlier penetration-versus-armor check.
- Drone infantry ammunition supply, final ground/attack-aircraft observation, and the new formation's relationship to the earlier scout-to-expendable-drone production design remain to be settled. Concurrency is one scout plus one attack aircraft per formation; a single FPV hit is not multiplied by operator count.
- Whether drone infantry can capture objectives, and whether "all types" includes airborne targets and structures.
- World-unit distance scale, population capacity/reservation rules and how the UAV factory requirement enables barracks recruitment.

Documentation acceptance: all three supplied stat rows are recorded, formation health equals member count times member HP, and unresolved rules remain explicit. No gameplay values have changed as part of recording this decision.

## Economy

Every player starts with a fixed base income. It grows by 5% each epoch, provisionally every two minutes of simulation time. A player can also invest in a base production facility, provisionally called a gold mine, to earn additional gold.

For the prototype, assume the base income rate compounds at each epoch boundary. With an illustrative starting rate of 100 gold per minute, the rate becomes 105 at minute two and 110.25 at minute four. For initial balancing, account for mine output separately. Starting funds, payout timing, mine cost, construction time and output are open tuning parameters.

The first gold mine should recover its construction cost in about four minutes of operation, equivalent to two income epochs. Measure payback using the mine's additional gold alone. For initial tuning, choose the build cost and set average gold output per minute to one quarter of that cost. Construction time adds to the wait between placing the order and breaking even.

Implemented 2026-11-13 with provisional values: 200 gold, 60 s construction, 50 gold/min. Each player can build their first mine at their home base. Additional mines require designated deposits on the map, giving players a reason to scout and defend expansion sites.

Only infantry can capture and hold sites, including expansion mines. Armor can support the infantry and drones can scout. When the last friendly infantry squad leaves a captured mine, the owner keeps it and production continues. Enemy infantry can begin capturing the unoccupied site on arrival. A completed capture transfers ownership and subsequent mine income to the capturing side. Capture duration and production during an active capture remain open.

An owner receives an early warning of an enemy capture attempt only when a friendly unit observes it. Otherwise, the owner learns of the loss when control transfers.

### Domestic production and foreign trade

The opening economy represents a small country with an established light industry. It trains infantry and produces small arms, bullets, machine-gun technicals, basic anti-armor equipment, and armed and unarmed small drones. Foreign purchases serve three distinct needs:

- Imported advisors embed at one training facility at a time for a short term. An unassisted rifle squad reaches standard proficiency in 120 seconds. With an advisor throughout training, it reaches that standard in 60 seconds. The player can deploy it then or keep it training for the full 120 seconds to earn higher damage and effective range. Maximum weapon range stays fixed. If the advisor's term ends mid-course, the squad keeps its earned progress and subsequent training proceeds at the unassisted rate. Contract duration and renewal price remain open.
- Domestic workshops can sustain basic production with local inputs. Imported materials can accelerate basic production and supply inputs required for advanced capabilities. Players can purchase materials ahead of need and stockpile them when delivered to base.
- During a trade disruption, facilities can keep drawing on the stockpile. Once the required material runs out, basic production returns to its domestic rate and dependent advanced production pauses. Deliveries can restore output. Sufficient investment in domestic industry lets the player produce the required input locally. Its production rate then matters alongside consumption.
- The player sets a material reserve for advanced orders and can change or release it. A basic order can draw materials for a speed boost only if that draw leaves at least the reserve in stock. Advanced orders can draw from the reserve. For example, with 23 components in stock and a reserve of 20, up to three components are available to accelerate basic production.
- The first investment in domestic component production is a small factory that adds components to the same stockpile at a steady rate. Its output can accumulate during quiet periods and sustain production during import delays. If workshops consume components faster than the factory supplies them, the stockpile still falls. Factory cost, construction time and output rate remain open for playtesting.
- The starting vehicle is a domestically built machine-gun technical. Producing one requires no imported parts or vehicle assembly upgrade, so a blockade leaves this production line available even with an empty component stockpile.
- Heavier vehicles can initially be imported complete. Investing in a vehicle assembly plant lets the player build them locally from components. The plant can draw on imported stock and on components made by domestic factories as that industry develops.
- A finished heavier vehicle costs more gold to import. Local assembly saves gold per vehicle but consumes components and occupies the workshop. Both paths include a brief crew-training period before deployment, starting on delivery to base or completion of assembly. Its duration and whether basic technicals use the same rule remain open.
- Crew training takes place outside the assembly workshop. Completing a hull frees the workshop to start another vehicle immediately. An imported vehicle can enter crew training while the workshop is busy.
- Each heavier vehicle has its own crew-training timer. If two vehicles arrive together, both crews can train immediately and become ready together.
- Small drones use a common domestically produced airframe. Each starts as an unarmed scout. The player can return it to base and spend gold and workshop time to fit a weapon to that same drone. It is unavailable for scouting during conversion. The basic armed configuration can be produced domestically.
- The converted small drone is expendable. Attacking consumes the airframe. Replacing it requires producing another scout airframe and converting it at base if an armed replacement is wanted.
- The larger drone combines longer reconnaissance endurance with one high-penetration anti-armor weapon per sortie. It can threaten heavily armored vehicles through the standard penetration check. After firing, the surviving airframe can keep scouting or return to base to rearm.
- Players can import and stockpile finished anti-armor rounds for the larger drone. Investing in domestic munitions production unlocks a second supply path: manufacture the same rounds at base from advanced components. Both sources replenish the same ammunition stockpile, and finished rounds can still be imported after local production unlocks.
- Infantry launcher rockets and heavy drone rounds share a munitions production line. Once the heavy-round recipe is unlocked, the player chooses which ammunition order runs next. Each recipe replenishes its own ammunition stockpile.

Players can order multiple imports as soon as they can afford them. Each order has its own price and delivery time. Orders travel through a protectable route from an entry point to the base, where the purchase becomes available. Orders can be in transit concurrently. The player selected independent deliveries and route protection and ruled out scheduled shipment capacity. A raid delays delivery. Paid cargo stays safe while the route is blocked and resumes its journey when the route reopens, with no repeat purchase required. The first prototype could use one foreign supplier.

Each barracks has one active training slot. A squad kept for its second minute occupies that slot until deployment. With sufficient gold and two full minutes of advisor coverage, a barracks can graduate two standard rifle squads in succession or one better-trained squad.

## Combat

The force roster includes a breaching role for infantry and armored technicals. The first implementation gives engineers timed wall and minefield clearance. Planned fire support consists of four-piece mortar, 105 mm and M777 batteries with progressively longer reach, strong area effects, weak anti-armor performance and limited self-defense. Planned electronic warfare uses a two-vehicle element for drone jamming and uncertain reports of possible pilot origins. See the unit expansion queue in [the milestone](../M1.md) for acceptance checks.

Rivers, mountain ground and woods slow infantry. Woods also slow ground vehicles. Rivers and mountains block vehicles, including technicals and armored cars. Aerial scouts fly over those features. Infantry inside woodland is concealed from aerial observation. A friendly ground observer with sight of that position can supply a current contact. Losing observation leaves a last-known position until new information arrives.

The playable outpost includes walls, dug-in support, minefields and bunkers. Roads improve ground speed and woods slow vehicles more than infantry. In the first balance pass, walls block ground travel and fire, a rifle squad can dig in over four seconds, one stationary squad can use a bunker for stronger cover, and a minefield is spent on its first hostile contact.

The first diplomatic action is to negotiate supplier access and trade terms. The outpost prototype offers a choice of two posted agreements at the border depot, followed by purchases of armored cars. Entry fees, unit prices, travel time, crew time and the assumption that an active raid holds the entire supply route are provisional.

The player sets firing orders at squad level and can override a squad's standing order directly. Proposed stances are fire at will, return fire and hold fire. The default stance and when a squad resumes its standing order after an override remain open.

Weapons have an effective range and a fixed maximum range. Fire is less likely to hit beyond effective range and can reach a target up to maximum range. A unit can continue firing during an engagement. For every armed unit type, including infantry, armor and armed drones, both time spent training and earned combat experience increase damage and extend effective range. Effective range is capped at the weapon's maximum range. Maximum range stays fixed as the unit gains proficiency.

When a squad loses sight of a target it is engaging, it automatically fires a short final burst at the last observed position, then ceases fire. The aim point stays fixed while the target is hidden. The player can interrupt the burst. Burst duration is a balance parameter.

Sustained incoming fire can suppress infantry even when rounds miss. A suppressed squad moves more slowly and fires less accurately. The player retains command and can order it to advance, withdraw, or return fire. The suppression threshold, penalty strengths, and recovery time are open for playtesting.

Armor penetration is required for a hit to deal damage to an armored vehicle. Resolve a hit, compare the weapon's penetration against the armor struck, then apply damage for a penetrating hit. Training and combat experience increase damage after penetration and extend effective range. A veteran rifle squad still needs a suitable anti-armor weapon to defeat tank armor. Verify that repeated nonpenetrating hits leave vehicle health unchanged and that the proficiency damage bonus applies to penetrating hits.

In the first combat prototype, each vehicle has one armor rating that applies from every direction. Given the same vehicle, weapon and range, a hit from the front, side or rear uses the same penetration check.

For the first prototype, a player can spend additional gold and training time to equip a rifle squad with an anti-armor launcher alongside its rifles. The launcher uses its own penetration rating and range limits. The squad remains a single selectable unit.

A launcher squad carries a small rocket load and returns to base to replenish it. Rocket load size and base stock consumption remain open for tuning.

Proposed combat check: give four otherwise identical units the same weapon. Compare a basic unit, one with extra training, one with combat experience, and one with both. Below the cap, verify that training and experience each improve damage and effective range, including when combined. Repeat for each armed unit type. All four must share the same maximum range.

## Later phase · Learn an enemy commander's behavior

Use a sequence of matches to build a second AI that makes decisions like the original enemy commander. The replay should let the designer follow what information the commander had, how recently it received that information, which orders were already active, and what it chose to do next.

Proposed first experiment: pair each decision opportunity with the commander's observation history up to that tick and its issued order, including decisions to continue an existing order. Retain match and tick identifiers so the sequence can be replayed. Reserve entire matches for evaluation. Compare scouting, reinforcement and withdrawal decisions on unfamiliar maps, including when each commander acts.

Confirmed interview decision: after a match, the designer can rewind the enemy command replay. The initial training data pairs the fog-of-war information actually delivered to the enemy commander before each decision with the order it issued at that time. Preserve the age of contact reports so the replay distinguishes a fresh sighting from a remembered position. The first experiment uses this recorded perspective directly.

Confirmed interview decision: the replica's first evaluation focuses on battlefield command, including scouting, committing forces, and withdrawing. The first comparison can give both commanders identical starting forces so differences in their orders are easier to interpret.

## Example campaign objective · Secure the relay

A rifle squad can capture a relay before enemy reinforcements arrive. A drone can locate the patrol. Armor can cover the squad's approach. The player sees the reinforcement countdown and the production queue. Several basic scouts cost about as much as one advanced sensor package that can spot the patrol from farther away. Buying it leaves less supply for reinforcements. Training a squad longer improves its starting proficiency but delays its arrival at the relay.

| Stage | Playable increment | Acceptance check |
| --- | --- | --- |
| M1 · Orders | Select and redirect two friendly drones. | The addressed unit reaches the new destination while the other holds. |
| M2 · Recon and contact | Fly a drone ahead of a rifle squad. Discover a patrol, withdraw the drone, then choose where to engage. | Unexplored terrain hides contacts. Explored ground stays on the map. Losing sight freezes the last known contact position. A visible enemy beyond rifle range takes no fire. A shot within hearing range prompts an unseen patrol to investigate its approximate origin. |
| M3 · Force generation | Train rifle squads, build technicals and small drones, and trial one foreign supplier. Compare buying a larger vehicle with investing in materials or training advisors. | Replay from the same campaign checkpoint with equal starting gold. Compare what each force can field before first contact, what arrives later, and whether the investment helps capture the relay. Track deployment time and cost separately for each choice. |
| M4 · Campaign continuity | Surviving units earn combat experience and can redeploy to the next engagement while factories continue operating. | Capture the relay while a factory order runs elsewhere. Verify the order advances and the squad keeps its earned proficiency. Save and resume mid-order and verify progress, stockpiles and site ownership persist without duplicate output. A replacement starts at its purchased training level. Compare a veteran and a fresh squad using one observable effect, such as target acquisition time. |

## Rules for the team

- Sight grants live information to a faction. Weapon range governs whether a unit can engage a target. An alert gives an enemy a reason and a place to investigate. The principal defines the observations available to both the player and enemy AI so a hidden unit moving elsewhere cannot silently update either side's map.
- Simulation owns supply, production time, equipment, starting proficiency and experience earned after deployment. These values can be tuned separately. Player experience owns the queue, map feedback and range display. Playtest compares alternative choices on a repeatable map.
- Before committing to campaign-scale production, choose the intended peak unit count and lowest target machine. Measure frame times and simulation ticks in a representative battle with group movement, active fog updates and engaged enemies. If elevation changes what units can see or hit, prototype it in M2 before authoring more maps.
