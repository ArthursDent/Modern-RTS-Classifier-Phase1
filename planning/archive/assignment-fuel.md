# Fuel and Gold economy tuning

Role: production and economy specialist, requested by principal for the user's tuning batch.

Outcome: each blue fuel-burning formation consumes 1 Fuel/min moving and 0.1/min stationary; Gold income is halved, extra Miner Vehicles cost 100g, and ore collection keeps its current rate.

Owned files: campaign/fuel.gd; fuel accounting in campaign/forces.gd; SETTINGS and Miner price in campaign/production_data.gd; campaign/mining.gd and campaign/economy.gd defaults; focused fuel, mining, economy and iron tests. Parent owns world integration and handoff; balance specialist owns workbook and mapping.

Interface: Forces.vehicle_fuel_seconds accumulates formation elapsed seconds weighted by the moving/stationary Fuel/min settings. World passes this to Fuel.step as its final argument and resets it after collection. Fuel.step divides by 60. Settings are fuel_per_min and fuel_idle_per_min. The accumulator is transient; saved Fuel state retains fractional burned debt.

Acceptance: focused fuel suite through the real world entry point verifies moving and stopped rates, half-speed when empty, per-formation accounting, and saved fractional debt. Economy/mining/iron suites check Gold rates, Miner price and unchanged ore throughput.

Verification: test_economy, test_mining, test_iron_steel, test_fuel and test_world_economy pass through Godot headless. Fuel checks cover moving/stationary world consumption, two independent stationary formations, unchanged per-second burn at empty-fleet speed, and saved fractional debt. Iron suite verifies unchanged ore throughput. git diff --check passes (line-ending warnings only). The first fuel world run encountered an in-progress parent UI parse error; the integrated rerun passes after its fix. No open specialist issues; next action is principal review and integrated verification.
