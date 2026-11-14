# External quadcopter camera

- Publisher/contributor: 3D Assets (`3dassets`), 3DAssets.dev. Robots and Drones Kit / Quadcopter Camera, id 38997, version 1.
- Page: https://3dassets.dev/assets/robots-and-drones-kit-quadcopter-camera-16e693ab
- Download: https://cdn.3dassets.dev/assets/38997/v1/model.glb
- License statement: https://3dassets.dev/license . CC0 1.0 Universal; full legal text and publisher metadata retained here. Retrieved 2026-11-13. Cost $0.
- Publisher discloses AI-assisted creation (Muse Spark via T3 Code). Not an identified military drone or historical vehicle.
- Published dimensions 0.833 x 0.460 x 0.573m; 508 triangles, seven materials. Native rigid-node `rotor-spin` animation; no skeletal rig or gameplay behaviors.
- Unmodified download retained as `original.glb.source`; SHA-256 `40AEE753B9359B3E3C6F73C4D65F01AD43B539631B2267086E9B97D8CD6C2294`.
- `prepare_asset.py` reuses the sibling technical pickup's standard-library FLOAT-vertex converter to remove `KHR_mesh_quantization`, preserving node transforms, materials and animation. Reproduce from the root: `python assets/third_party/quadcopter/prepare_asset.py`.
- Runtime `quadcopter.glb` SHA-256 `71DCDBD2765AA7A2186EE9DB5E63AF8B2029728954D5804E171F8D326F6A724B`.
- `prototype3d/drone_visual.gd` adds role labels/rings and manually clocks native rotor animation. Flight, range, observation and impact remain simulation-owned. Scout and attack use the same trial geometry; final distinct realistic models remain open.
