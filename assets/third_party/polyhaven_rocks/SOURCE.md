# Poly Haven scanned rocks

- Publisher: Poly Haven (https://polyhaven.com). License: CC0 1.0 (https://polyhaven.com/license). Cost: $0.
- Retrieved 2026-11-14 as the 1k glTF downloads (`<id>_1k.gltf`, `.bin`, diffuse / normal GL / ARM textures) from the public API.
- `tools/decimate_rocks.gd` writes `<id>_near.res` (about 6,000-8,000 triangles) and `<id>_far.res` (about 500-800) with Godot's LOD generator. `world/scenery.gd` (`rocks`) places them and `world/rock.gdshader` desaturates the warm scan colour.

| Rock | Page |
| --- | --- |
| rock_07 | https://polyhaven.com/a/rock_07 |
| rock_09 | https://polyhaven.com/a/rock_09 |
| stone_01 | https://polyhaven.com/a/stone_01 |
| boulder_01 | https://polyhaven.com/a/boulder_01 |

## File SHA-256

| Rock | File | SHA-256 |
| --- | --- | --- |
| rock_07 | gltf | `efcc2dcaa133ff8ad5c865dc2135772e8f5dbc83fa38db2ee2cf25382436b6e6` |
| rock_07 | rock_07.bin | `e4a532a6d6cf4a08c288f501b790f32cba0528136a29959ce774c3cd39369e7e` |
| rock_07 | textures/rock_07_arm_1k.jpg | `1ed76e9a8542c76bdc6b7b018720ae1f52cd75d9f5ae719f613de3f5032cf4da` |
| rock_07 | textures/rock_07_diff_1k.jpg | `8ff1965aa1664cc4abcc0131c44ee2b97ab14d6e131d7a51429ff261eeb101c8` |
| rock_07 | textures/rock_07_nor_gl_1k.jpg | `57cb2210951aeb376164fce5f7c65f03e5599def04873b56cad0f173c275d78d` |
| rock_09 | gltf | `636e57eb0090889627da18edaec202ff9f65f83101b94f91b7da4d21dc080ab9` |
| rock_09 | textures/rock_09_arm_1k.jpg | `594e2cec49e6bb40bd9bab2649e37dcc261079456cf4d6f680f56770c19db5ea` |
| rock_09 | textures/rock_09_nor_gl_1k.jpg | `2195b5c7da3a23af2a5f93dbb20f38bc069028509b106397bc8d2aee0bc55729` |
| rock_09 | textures/rock_09_diff_1k.jpg | `afb7ae5ae82238d304aba589391ac6bc87f7cf1dbfe50980c21f762cfdd87efd` |
| rock_09 | rock_09.bin | `780c37d6fc11ca3a01c3763535ef883908b6007271a46bd446d2289ded820751` |
| stone_01 | gltf | `e06d59972ef910acde1cc64f9450ddb9c12dcd052031bc9982a7c46e108f6111` |
| stone_01 | textures/stone_01_arm_1k.jpg | `1cb342823b2883e9885bf7bfe0ed12cd897d2f99a49d3c25b5e2c8f30f38263e` |
| stone_01 | stone_01.bin | `ad037d15be3619be6aa3ddb144d450aea43b5efb66b670ba756272bf839418e3` |
| stone_01 | textures/stone_01_diff_1k.jpg | `c3171a6108bf1b3656b4a3576b329065d7acf6e337506a9e1a15511300c8fc88` |
| stone_01 | textures/stone_01_nor_gl_1k.jpg | `4d08a934f846913e96152260c824f7d5e642350ede76569ce82d6dc50c45f535` |
| boulder_01 | gltf | `51487934db898b4c24072780a451e34eca5c02e3ada24a62bbc600bbc4019e92` |
| boulder_01 | textures/boulder_01_arm_1k.jpg | `c57187c5746b6be913fa53846cb44ff78743e7ca5000f131c9627b99563c2b87` |
| boulder_01 | textures/boulder_01_diff_1k.jpg | `c38f0e918f6dc16b8d386ba3cdd89805c78320c119a1ceec85856f82b09a65b8` |
| boulder_01 | boulder_01.bin | `7f5b06503d62bd95bfe9c6b8a354a5cc8ff04a4d271a8cf87a3e3125db4232d7` |
| boulder_01 | textures/boulder_01_nor_gl_1k.jpg | `0810cf6e89d89bb6eb065b4d2e2855288f5dcbd2c15c6e40ab90d462021b50aa` |
