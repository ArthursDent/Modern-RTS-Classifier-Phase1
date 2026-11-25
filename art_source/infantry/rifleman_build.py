# Rifleman (IN) + rifle (RF) build, art pass 2 2026-11-21. Placeholder: assets/third_party/toolbench_squad/figure.glb
# + weapon_rifle.glb, driven by prototype3d/rifle_visual.gd. Run after model_kit.py, in a file that already holds the
# imported CC0 Toolbench `Rig` (22 bones, Socket_* empties, 53 actions) with its own mesh deleted (rifleman_setup).
# Every part is rigidly skinned to one bone (vertex group, weight 1), so all clips keep working. Materials are flat
# like the source: `TeamColour` (uniform, tinted per team at runtime), M_IN_Gear, M_IN_Skin, M_IN_Dark. No atlas.
# Rest pose: arms hang at the sides, front -Y, character's right = -X (Hand_R at -X), ground Z=0.
import math
kit_begin("Rifleman", "IN")
RIG = bpy.data.objects["Rig"]
RIG.data.pose_position = 'REST'
mat("Uniform", (0.10, 0.136, 0.07, 1))   # #596748, the game's default coat
mat("Gear", (0.16, 0.15, 0.09, 1))       # coyote-olive plate carrier, helmet, pack
mat("Skin", (0.55, 0.36, 0.24, 1))
mat("Dark", (0.025, 0.025, 0.022, 1))    # boots, gloves, belt, NVG mount
PARTS = {}


def part(o, bone):
    PARTS[o.name] = bone
    return o


# Hips: pelvis, belt, hip pouches.
part(tube("IN_Pelvis", (0, 0, 0.84), (0, 0, 1.07), [(0, 0.15), (0.6, 0.16), (1, 0.158)], "Uniform", n=10, squash=0.72), "Hips")
part(tube("IN_Belt", (0, 0, 0.97), (0, 0, 1.03), [(0, 0.168), (1, 0.168)], "Dark", n=10, squash=0.74, smooth=None), "Hips")
for side in (-1, 1):
    part(box(f"IN_HipPouch{'RL'[side > 0]}", (0.06, 0.09, 0.09), (side * 0.16, 0.05, 0.96), "Gear"), "Hips")
# Spine + chest: torso, plate carrier, cummerbund, mag pouches, assault pack.
part(tube("IN_Belly", (0, 0, 1.02), (0, 0, 1.21), [(0, 0.155), (1, 0.165)], "Uniform", n=10, squash=0.68), "Spine")
part(tube("IN_Chest", (0, 0, 1.18), (0, 0, 1.47), [(0, 0.168), (0.55, 0.186), (0.85, 0.17), (1, 0.1)], "Uniform",
          n=10, squash=0.66), "Chest")
part(tube("IN_Cummerbund", (0, 0, 1.13), (0, 0, 1.27), [(0, 0.182), (1, 0.19)], "Gear", n=10, squash=0.72, smooth=None),
     "Spine")
part(box("IN_PlateFront", (0.3, 0.05, 0.27), (0, -0.125, 1.3), "Gear", rot=(0.08, 0, 0)), "Chest")
part(box("IN_PlateBack", (0.3, 0.05, 0.3), (0, 0.125, 1.3), "Gear", rot=(-0.05, 0, 0)), "Chest")
for k, x in enumerate((-0.085, 0.0, 0.085)):
    part(box(f"IN_MagPouch{k}", (0.075, 0.05, 0.11), (x, -0.165, 1.22), "Gear"), "Chest")
for side in (-1, 1):
    part(box(f"IN_Strap{'RL'[side > 0]}", (0.06, 0.26, 0.04), (side * 0.11, 0, 1.44), "Gear"), "Chest")
part(box("IN_Pack", (0.25, 0.13, 0.3), (0, 0.215, 1.27), "Gear", taper=(0.92, 0.9)), "Chest")
part(box("IN_Radio", (0.06, 0.05, 0.16), (0.1, 0.3, 1.36), "Dark"), "Chest")
part(cyl("IN_Antenna", 0.006, 0.28, (0.12, 0.3, 1.56), "Z", "Dark", segs=4), "Chest")
# Neck + head: face, helmet with a cut-away brim, NVG mount.
part(tube("IN_Neck", (0, 0, 1.42), (0, -0.01, 1.58), [(0, 0.066), (1, 0.06)], "Skin", n=8), "Neck")
part(blob("IN_Head", (0, -0.015, 1.645), (0.085, 0.1, 0.11), "Skin", segs=10, rings=7), "Head")
part(blob("IN_Helmet", (0, 0.008, 1.648), (0.124, 0.136, 0.13), "Gear", segs=12, rings=8, zcut=0.0, rot=(-0.08, 0, 0)),
     "Head")
part(box("IN_NVGMount", (0.05, 0.03, 0.04), (0, -0.13, 1.725), "Dark", rot=(-0.3, 0, 0)), "Head")
part(box("IN_Goggles", (0.15, 0.02, 0.035), (0, -0.112, 1.68), "Dark", rot=(-0.15, 0, 0)), "Head")
# Arms: shoulder caps, upper/lower sleeves, gloves.
for side, s in ((1, "L"), (-1, "R")):
    part(blob(f"IN_Shoulder{s}", (side * 0.17, 0, 1.4), (0.068, 0.075, 0.068), "Uniform", segs=8, rings=5),
         f"Shoulder_{s}")
    part(tube(f"IN_UpperArm{s}", (side * 0.165, 0, 1.44), (side * 0.19, 0, 1.15), [(0, 0.06), (0.5, 0.057), (1, 0.048)],
              "Uniform", n=8), f"UpperArm_{s}")
    part(box(f"IN_ArmPocket{s}", (0.02, 0.07, 0.08), (side * 0.235, -0.005, 1.33), "Uniform"), f"UpperArm_{s}")
    part(tube(f"IN_Forearm{s}", (side * 0.19, 0, 1.18), (side * 0.2, 0, 0.935), [(0, 0.048), (0.6, 0.045), (1, 0.038)],
              "Uniform", n=8), f"LowerArm_{s}")
    part(blob(f"IN_Glove{s}", (side * 0.204, -0.005, 0.885), (0.034, 0.046, 0.062), "Dark", segs=8, rings=5),
         f"Hand_{s}")
    # Legs: thighs with cargo pockets, knee pads, shins, boots.
    part(tube(f"IN_Thigh{s}", (side * 0.095, 0, 0.98), (side * 0.1, 0, 0.5), [(0, 0.088), (0.5, 0.08), (1, 0.062)],
              "Uniform", n=8), f"UpperLeg_{s}")
    part(box(f"IN_CargoPocket{s}", (0.03, 0.11, 0.14), (side * 0.18, 0.0, 0.72), "Uniform"), f"UpperLeg_{s}")
    part(tube(f"IN_Shin{s}", (side * 0.1, 0, 0.53), (side * 0.1, 0, 0.17), [(0, 0.061), (0.35, 0.058), (1, 0.048)],
              "Uniform", n=8), f"LowerLeg_{s}")
    part(box(f"IN_KneePad{s}", (0.1, 0.05, 0.12), (side * 0.1, -0.055, 0.5), "Dark", rot=(0.1, 0, 0)), f"LowerLeg_{s}")
    part(tube(f"IN_BootShaft{s}", (side * 0.1, 0, 0.22), (side * 0.1, 0, 0.06), [(0, 0.055), (1, 0.058)], "Dark", n=8),
         f"LowerLeg_{s}")
    part(box(f"IN_Boot{s}", (0.1, 0.18, 0.1), (side * 0.1, -0.03, 0.05), "Dark", taper=(1.0, 0.85)), f"Foot_{s}")
    part(box(f"IN_BootToe{s}", (0.095, 0.11, 0.075), (side * 0.1, -0.165, 0.0375), "Dark", taper=(1.0, 1.0)), f"Toe_{s}")

# Rigid skinning: one vertex group per part, an Armature modifier, parented to the rig (the export joins them).
for name, bone in PARTS.items():
    o = bpy.data.objects[name]
    vg = o.vertex_groups.new(name=bone)
    vg.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    m = o.modifiers.new("Armature", 'ARMATURE')
    m.object = RIG
    mw = o.matrix_world.copy()
    o.parent = RIG
    o.matrix_world = mw
TeamColour = bpy.data.materials["M_IN_Uniform"]
TeamColour.name = "TeamColour"
RIG.data.pose_position = 'POSE'
soldier = stats()

# Rifle in the source rifle's frame: grip at the origin, barrel +X, top +Y, sides +/-Z (Blender axes).
kit_begin("Rifle", "RF")
mat("Dark", (0.03, 0.032, 0.033, 1))
mat("Furniture", (0.07, 0.055, 0.035, 1))
rr = KIT["root"]
box("RF_Receiver", (0.32, 0.07, 0.048), (0.13, 0.066, 0), "Dark")
box("RF_Cover", (0.26, 0.02, 0.04), (0.15, 0.108, 0), "Dark")
box("RF_Rail", (0.16, 0.012, 0.03), (0.12, 0.124, 0), "Dark")
box("RF_Optic", (0.08, 0.035, 0.036), (0.12, 0.147, 0), "Dark")
box("RF_Grip", (0.04, 0.12, 0.03), (-0.005, -0.03, 0), "Furniture", rot=(0, 0, -0.3))
box("RF_TriggerGuard", (0.07, 0.01, 0.012), (0.045, -0.015, 0), "Dark")
box("RF_MagTop", (0.055, 0.1, 0.028), (0.135, -0.02, 0), "Furniture", rot=(0, 0, 0.12))
box("RF_MagLow", (0.055, 0.09, 0.028), (0.16, -0.105, 0), "Furniture", rot=(0, 0, 0.38))
box("RF_Handguard", (0.24, 0.058, 0.05), (0.4, 0.062, 0), "Furniture", taper=(0.9, 0.9))
cyl("RF_GasTube", 0.011, 0.22, (0.41, 0.104, 0), "X", "Dark", segs=6)
cyl("RF_Barrel", 0.011, 0.14, (0.57, 0.062, 0), "X", "Dark", segs=6)
cyl("RF_Brake", 0.017, 0.05, (0.625, 0.062, 0), "X", "Dark", segs=6)
box("RF_FrontSight", (0.012, 0.04, 0.012), (0.56, 0.095, 0), "Dark")
box("RF_Stock", (0.25, 0.04, 0.036), (-0.155, 0.06, 0), "Furniture", rot=(0, 0, 0.05))
box("RF_StockLow", (0.2, 0.02, 0.03), (-0.17, 0.015, 0), "Furniture", rot=(0, 0, -0.12))
box("RF_Butt", (0.025, 0.115, 0.045), (-0.285, 0.045, 0), "Dark")
result = {"soldier": soldier, "rifle": stats()}
