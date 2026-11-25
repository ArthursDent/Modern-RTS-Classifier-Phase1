"""Military Training Complex: 70 x 60 m open training ground, front +Y, ground Z=0.

Run after pipeline/model_kit.py and buildings/building_kit.py in a fresh Blender file.
Art only: range, obstacles and helipad are decorative, not gameplay facilities.
"""
kit_begin("TrainingComplex", "TC")
building_mats("#6f7a55")
for key, color in {"Ground":"#82795f", "Gravel":"#a19a83", "Roof":"#485347",
                   "Sand":"#a3916b", "Earth":"#626444", "Mark":"#d6d0b7",
                   "Target":"#b65e43", "Wood":"#67503a", "Blue":"#488d8c"}.items():
    mat(key, hexc(color))

# A shallow base rather than the placeholder's six-metre solid block.
box("TC_Ground", (70, 60, 0.22), (0, 0, 0.11), "Ground")
box("TC_DrillSquare", (24, 24, 0.05), (0, 5, 0.245), "Gravel")
for side in (-1, 1):
    box(f"TC_SquareEdgeX{side}", (0.16, 24, 0.025), (side*11.6, 5, 0.285), "Mark")
    box(f"TC_SquareEdgeY{side}", (23.2, 0.16, 0.025), (0, 5+side*11.6, 0.285), "Mark")
for x in (-7.5, -2.5, 2.5, 7.5):
    for y in (0, 5, 10):
        box(f"TC_DrillMark{x}_{y}", (1.6, 0.18, 0.025), (x, y, 0.29), "Mark")

# Backstop and side berms leave an unmistakable entrance at the front.
prism_y("TC_BackBerm", [(-34.5,0.22),(-32,2.6),(32,2.6),(34.5,0.22)], -29.4, -26.3, "Earth")
for side in (-1, 1):
    box(f"TC_SideBerm{side}", (1.4, 54, 0.95), (side*33.8,-0.5,0.69), "Earth")
    box(f"TC_FrontBerm{side}", (25, 1.4, 0.95), (side*21.5,27.7,0.69), "Earth")
    box(f"TC_GatePillar{side}", (1.0, 1.1, 3.2), (side*8.3,27.7,1.82), "Trim")
box("TC_EntranceRoad", (15, 11, 0.035), (0,24,0.245), "Gravel")
for x in (-6, -3, 0, 3, 6):
    box(f"TC_EntranceStripe{x}", (1.5,0.4,0.025), (x,26.5,0.28), "Mark")

# Five range lanes, red target faces, firing shelter and sandbag rests.
box("TC_RangeBed", (42,17,0.045), (4,-17,0.25), "Gravel")
for i in range(5):
    x = -12+i*8
    box(f"TC_Lane{i}", (0.12,13,0.02), (x-3.4,-17,0.285), "Mark")
    box(f"TC_TargetPost{i}", (0.18,0.2,2.6), (x,-24,1.52), "Steel")
    box(f"TC_Target{i}", (1.7,0.16,1.7), (x,-23.9,2.45), "Target")
    cyl(f"TC_Bullseye{i}", 0.38, 0.035, (x,-23.79,2.45), "Y", "Mark", segs=12)
    cyl(f"TC_TargetCenter{i}", 0.13, 0.045, (x,-23.76,2.45), "Y", "Dark", segs=10)
    for row in range(2):
        box(f"TC_Rest{i}_{row}", (3.0,0.7,0.4), (x,-10.8,0.43+row*0.39), "Sand")
    box(f"TC_RangeBench{i}", (2.2,0.55,0.45), (x,-8.9,0.45), "Wood")
for x in (-17, 25):
    for y in (-12,-8):
        cyl(f"TC_ShelterPost{x}_{y}", 0.12, 2.8, (x,y,1.62), "Z", "Steel", segs=8)
box("TC_RangeCanopy", (44,5,0.22), (4,-10,3.1), "Roof")

# Instructor/classroom block and observation platform along the left flank.
box("TC_Classroom", (11,15,4.0), (-25,-10,2.22), "Body")
gable("TC_ClassRoof", 11,15,4.22,1.2,"Roof",ridge="Y",overhang=0.4,cx=-25,cy=-10)
box("TC_ClassPlinth", (11.4,15.4,0.35), (-25,-10,0.4), "Plinth")
for i in range(3):
    box(f"TC_ClassWindow{i}", (2,0.16,1.3), (-28.5+i*3.5,-2.42,2.7), "Glass")
box("TC_ClassDoor", (0.14,1.7,2.6), (-19.43,-6,1.57), "Dark")
box("TC_ClassCanopy", (2.6,3.0,0.2), (-18.3,-6,3.15), "Roof")
box("TC_ObservationDeck", (5,5,0.3), (-26,-22,4.8), "Trim")
for x in (-28,-24):
    for y in (-24,-20):
        box(f"TC_TowerLeg{x}_{y}", (0.28,0.28,4.5), (x,y,2.47), "Steel")
        box(f"TC_TowerRailPost{x}_{y}", (0.1,0.1,1.2), (x,y,5.5), "Steel")
for y in (-24,-20):
    box(f"TC_TowerRail{y}", (4.2,0.1,0.1), (-26,y,6.0), "Steel")
box("TC_TowerBackRail", (0.1,4.2,0.1), (-28,-22,6.0), "Steel")
box("TC_TowerRoof", (5.8,5.8,0.2), (-26,-22,7.15), "Roof")
for x in (-28,-24):
    box(f"TC_TowerRoofPost{x}", (0.12,0.12,2.2), (x,-24,6.0), "Steel")
for i in range(12):
    box(f"TC_TowerStep{i}", (1.5,0.48,0.37), (-26,-14.4-i*0.48,0.4+i*0.37), "Trim")

# Obstacle lane: crawl frame, hurdles and a climbing wall.
box("TC_ObstacleBed", (15,23,0.035), (-25,13,0.25), "Gravel")
for i in range(3):
    y = 5+i*4
    for x in (-30,-24):
        cyl(f"TC_HurdlePost{i}_{x}", 0.14, 1.5, (x,y,0.99), "Z", "Wood", segs=8)
    cyl(f"TC_HurdleBar{i}", 0.16, 6.3, (-27,y,1.62), "X", "Wood", segs=8)
for x in (-30,-24):
    for y in (17,22):
        box(f"TC_CrawlPost{x}_{y}", (0.15,0.15,1.1), (x,y,0.78), "Steel")
    box(f"TC_CrawlSide{x}", (0.1,5,0.1), (x,19.5,1.33), "Steel")
for y in (17,18,19,20,21,22):
    box(f"TC_CrawlBar{y}", (6,0.12,0.1), (-27,y,1.33), "Steel")
box("TC_ClimbingWall", (0.35,5,2.5), (-19,17,1.47), "Wood")
for i in range(4):
    box(f"TC_ClimbingGrip{i}", (0.3,3.8,0.12), (-18.7,17,0.7+i*0.5), "Trim")

# Decorative helipad: familiar feature from the placeholder, on the ground.
cyl("TC_Helipad", 7.2, 0.08, (23,14,0.28), "Z", "Dark", segs=32)
for side in (-1,1):
    box(f"TC_HStroke{side}", (0.65,5.0,0.025), (23+side*1.7,14,0.335), "Mark")
box("TC_HCross", (4.0,0.65,0.025), (23,14,0.335), "Mark")
for i in range(12):
    a = i*math.tau/12
    box(f"TC_PadRing{i}", (1.8,0.22,0.025), (23+6*math.cos(a),14+6*math.sin(a),0.335), "Mark", rot=(0,0,a+math.pi/2))
cyl("TC_Flagpole", 0.11, 6.5, (13,25,3.47), "Z", "Steel", segs=8)
box("TC_Flag", (2.4,0.08,1.3), (14.2,25,6.0), "Blue")

bpy.context.view_layer.update()
points = [o.matrix_world @ Vector(c) for o in KIT["col"].all_objects if o.type == 'MESH' for c in o.bound_box]
assert all(abs(p.x)<=35.001 and abs(p.y)<=30.001 and p.z>=-0.001 for p in points), "Training Complex exceeds footprint/ground"
result = stats()
assert result["tris"] < 8000, result
