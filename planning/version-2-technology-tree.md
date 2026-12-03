# Version 2 technology tree

Agreed design as of 2026-11-29. The current playable game is Test Version 1; this tree is preparation for Version 2. These decisions do not implement research or change the running game. A frozen Test Version 1 build or release snapshot has not been created by this design work.

## Research and equipment rules

- Research restarts each match. Each player may have one research facility for now, with only one project researched at a time. Selecting the active project is the player's allocation decision; research output cannot be split among projects.
- The research facility generates a separate research resource. Each technology node defines its research cost and unlock gates within the tree.
- The facility applies its research output directly to the selected project. Unused output does not accumulate in a stored research balance.
- Redirecting research pauses the previous project without losing its accumulated progress. Allocating research to it again resumes progress.
- Research unlocks equipment for purchase; it does not automatically equip troops.
- Equipment is purchased per soldier. Soldiers must reach a Barracks or supply center to receive equipment.
- The first time a unit equips a new item, training takes 30 seconds. The exact relationship between unit training and individual soldiers remains to be specified.
- Normal infantry can receive improvements from both the Shock Troop and Raider branches; these are not separate unit types.
- Each soldier initially has one equipment slot. Body armour occupies the same slot as weapon attachments, so soldiers must choose their item.
- Expanded Equipment Capacity increases capacity to two slots. Any two different items may be combined.
- Grenades, Javelins and Stingers require resupply.

## Infantry research tree

Prerequisites follow the user's diagram and subsequent decisions. Node names are working names.

| Tier | Technology | Prerequisite | Effect |
| --- | --- | --- | --- |
| 1 | Machine-Gun Attachment | Starting infantry | Unlocks purchase of a machine-gun attachment per soldier. Adds 50% damage against enemy personnel alongside existing weapons. Deployment takes 3, 2 or 1 seconds according to training level. |
| 2 | Shock Troop Equipment | Machine-Gun Attachment | Unlocks body armour for purchase: 10% less incoming infantry damage; occupies an equipment slot. |
| 2 | Raider Training | Machine-Gun Attachment | Woodland movement and helicopter assault capability; exact movement benefit remains open. |
| 3 | Grenade Training | Shock Troop Equipment | Unlocks grenades. Initial diagram: one grenade per soldier, 50 damage in a small radius; exact radius remains open. Requires resupply. |
| 3 | Specialist Weapons | Shock Troop Equipment | Unlocks purchase of Javelin and Stinger attachments. Both require resupply. |
| 3 | Close-Quarters Battle | Shock Troop Equipment | Adds 25% damage within 25% of the weapon's maximum range. |
| 3 | Fast-Rope Insertion | Raider Training | Infantry can fast-rope into woodland without the helicopter landing. |
| 3 | Airborne Drone Operations | Raider Training | Enables drone operations from helicopters; launch, control and recovery details remain open. |
| 4 | Expanded Equipment Capacity | Specialist Weapons only | Two equipment slots per soldier, allowing any two different items. Grenade Training and Close-Quarters Battle are not prerequisites. |
| 4 | Sniper Equipment | Airborne Drone Operations | Purchasable equipment for normal infantry, occupying a slot. Twice normal infantry weapon range. Detection distance is 50% of normal while moving and 25% while stationary. Firing reveals the soldier. Camouflage returns after 5 seconds without firing, provided no enemy is close enough to detect the soldier under the applicable movement rule. |

## Infantry research costs and times

Agreed research baseline: one operational research facility produces 1 research point per simulation second. Each project completes when its point cost is met; there is no additional completion timer. Times below assume uninterrupted research and satisfied combat gates. Facility construction time and cost are separate and remain open.

| Tier | Technology | Research points | Research time |
| --- | --- | --- | --- |
| 1 | Machine-Gun Attachment | 60 | 1 minute |
| 2 | Shock Troop Equipment | 90 | 1 minute 30 seconds |
| 2 | Raider Training | 90 | 1 minute 30 seconds |
| 3 | Grenade Training | 120 | 2 minutes |
| 3 | Specialist Weapons | 180 | 3 minutes |
| 3 | Close-Quarters Battle | 120 | 2 minutes |
| 3 | Fast-Rope Insertion | 120 | 2 minutes |
| 3 | Airborne Drone Operations | 180 | 3 minutes |
| 4 | Expanded Equipment Capacity | 240 | 4 minutes |
| 4 | Sniper Equipment | 240 | 4 minutes |

Timing from the start of research, excluding facility construction, equipment delivery, purchase and first-use training:

- Machine gun: 1 minute.
- Body armour or Raider Training: 2 minutes 30 seconds along its direct path.
- Two equipment slots: 9 minutes 30 seconds via Machine-Gun Attachment, Shock Troop Equipment and Specialist Weapons.
- Sniper Equipment: 9 minutes 30 seconds via Machine-Gun Attachment, Raider Training and Airborne Drone Operations. Fast-Rope Insertion is a sibling technology, not a prerequisite.
- All infantry research: 1,440 points, or 24 minutes with no idle time.

The equal Tier 4 path costs allow an early choice between equipment combinations and sniper capability. Researching side branches delays those unlocks. Equipment purchase prices remain separate from research point costs.

## Combat gates

Each tier also requires a minimum amount of damage dealt to encourage skirmishing. Damage dealt by the player's infantry counts double, regardless of enemy target type. The following thresholds are agreed initial balance values; they have not yet been playtested.

| Tier | Cumulative combat score required |
| --- | --- |
| 1 | 0 |
| 2 | 500 |
| 3 | 1,500 |
| 4 | 3,000 |

The attacker determines the multiplier: damage dealt by the player's infantry counts twice; damage dealt by the player's other forces counts once. Proposed remaining counting rules: count actual enemy HP removed after mitigation and cap each hit at remaining HP; exclude friendly damage, overkill and structures. Use a player-wide match total that is not spent when researching. Damage earned before reaching a tier counts toward later gates. Whether infantry-operated drones use the infantry multiplier remains open.

Proposed gate behavior: a project's tier threshold and prerequisite technologies must be satisfied before research starts or resumes. Tier 1 remains available without combat so the initial machine gun can be researched. Research times remain the minimum time investment; combat gates can delay the path.

## Open design decisions

- Remaining combat score counting rules (including infantry-operated drones) and gate timing; research facility construction cost and time, project selection controls, and explicit cancellation rules. Paused projects retain progress.
- Equipment prices, supply stock, ammunition capacities, grenade radius and replacement costs.
- Machine-gun deployment restrictions, movement reset and training-level mapping; the draft discussion proposed stationary firing but this has not been explicitly settled.
- Whether equipment training is tracked per soldier or shared by the selectable unit; handling replacements, interruptions and repeat equipping.
- Equipment switching and storage; whether unequipped items are retained, refunded or discarded.
- How machine-gun and close-quarters damage bonuses combine, and which attacks receive the close-quarters bonus.
- Raider movement benefit, helicopter compatibility and drone operation details.
- Sniper reveal duration versus ongoing enemy vision, and interactions with other equipment.
- Whether the jammer named in the original diagram receives its own research node or belongs under Specialist Weapons. Only Javelin and Stinger unlocks have been agreed there.
- Other military branches and shared technology prerequisites.

## Next design action

Define equipment purchase prices and facility construction cost; settle remaining combat score counting rules and gate timing before implementation. Keep Version 2 implementation separate from Test Version 1 balancing and testing.

## Design verification

Checked against the infantry diagram and subsequent chat decisions on 2026-11-29. Open mechanics are listed separately. Documentation only; no gameplay tests run.
