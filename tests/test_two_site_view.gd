extends SceneTree

const Map = preload("res://shared/two_site_map.gd")
const View = preload("res://world/two_site_view.gd")
var failures := 0

class Fixture extends Node:
	var map_site_id := "blue_south"

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	Map.configure(true)
	var fixture := Fixture.new()
	root.add_child(fixture)
	var view := View.new()
	fixture.add_child(view)
	view.setup(fixture)
	check(view.name == "TwoSiteView","Named development view")
	var ground: MeshInstance3D = view.get_node("ContinuousGround")
	var bounds := ground.mesh.get_aabb()
	check(bounds.position.x == 0 and bounds.position.z == 0 and bounds.size.x == 10000 and bounds.size.z == 6000,"Visible ground covers the complete 10 x 6 km map")
	var normals: PackedVector3Array = ground.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	check(not normals.is_empty() and normals[0].y > 0.99,"Ground front faces and lighting normals point upward")
	var peak := 0.0
	var height_ok := true
	for vertex in view.terrain_vertices:
		height_ok = height_ok and absf(vertex.y-Map.height_at(Vector2(vertex.x,vertex.z))) < 0.001
		peak = maxf(peak,vertex.y)
	check(height_ok,"All terrain vertices agree with authoritative picking height")
	for area in Map.definition().layout.capture_area_terrain:
		for hill in area.hilltops:
			var at := Map.point(hill.center)*Map.METRES_PER_UNIT
			var found := false
			for vertex in view.terrain_vertices:
				if Vector2(vertex.x,vertex.z).distance_to(at) < 0.001:
					found = absf(vertex.y-15.0) < 0.001
					break
			check(found,"Rendered 15m hill crest "+str(at))
	check(peak > 15,"Mountain outcrops are present in the ground mesh")
	for site in Map.definition().layout.sites:
		check(view.get_node(str(site.id)+"Clearing").get_meta("side_m") == 600,"600m clearing "+str(site.id))
		check(view.get_node(str(site.id)+"Territory").get_meta("side_m") == 1000,"1000m reference territory "+str(site.id))
		var label: Label3D = view.get_node(str(site.id)+"Label")
		check(label.text.contains("ACTIVE") == (site.id == fixture.map_site_id),"Active label agrees with selected anchor")
	for point in Map.definition().layout.capture_sites:
		var ring: MeshInstance3D = view.get_node(str(point.id)+"Exclusion")
		check(ring.get_meta("radius_m") == 50,"50m capture exclusion")
		check(view.has_node(str(point.id)+"Flag"),"Neutral flag marker")
		for vertex in ring.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			check(absf(vertex.y-Map.height_at(Vector2(vertex.x,vertex.z))-0.7) < 0.001,"Exclusion line follows terrain")
	for hub in Map.definition().placement.map_edit_20261126.export_hubs:
		var link: Node3D = view.get_node(str(hub.site)+"EdgeLink")
		var road: MeshInstance3D = link.get_node("Road")
		var reach := road.mesh.get_aabb()
		var edge: float = link.get_meta("edge_x")
		check(absf((reach.position.x if edge == 0.0 else reach.end.x)-edge) < 0.01 and link.get_child_count() > 20,
			"Road and rail run from the Export Hub to the map edge: "+str(hub.site))
	check(view.find_children("*","CollisionObject3D",true,false).is_empty(),"Reference overlays and scenery never add collisions")
	check(view.tree_positions.size() > 1000,"Repeated woodland patches have visible trees")
	var tree_ok := true
	var patches := {}
	for tree in view.tree_positions:
		tree_ok = tree_ok and Map.terrain_at(tree/Map.METRES_PER_UNIT) == "Woods"
		for area in Map.definition().layout.capture_area_terrain:
			for patch in area.woodland_patches:
				var at := Map.point(patch.center)*Map.METRES_PER_UNIT
				var delta: Vector2 = (tree-at)/Vector2(patch.radii[0],patch.radii[1])
				if delta.length_squared() <= 1: patches[str(patch.center)] = true
	check(tree_ok and patches.size() == 16,"Trees stay inside every wood, all 16 round patches planted")
	var rocks_ok := true
	for rock in view.rock_positions:
		rocks_ok = rocks_ok and Map.terrain_at(rock/Map.METRES_PER_UNIT) == "Mountain"
	check(view.rock_positions.size() > 600 and rocks_ok,"Boulders and cliffs stand on mountain ground: %d" % view.rock_positions.size())
	var first_rocks := view.rock_positions.duplicate()
	var first_trees := view.tree_positions.duplicate()
	var child_count := view.get_child_count()
	fixture.map_site_id = "red_north"
	view.setup(fixture)
	check(first_rocks == view.rock_positions,"Mountain rocks are deterministic")
	check(first_trees == view.tree_positions,"Tree placement is deterministic across scenario setup")
	check(child_count == view.get_child_count(),"Setup replaces old view without duplicated markers")
	check(view.get_node("red_northLabel").text.contains("ACTIVE"),"Setup refreshes selected-site label")
	if "render" in OS.get_cmdline_user_args():
		await _capture(view)
	await process_frame
	fixture.queue_free()
	await process_frame
	Map.configure(false)
	if failures == 0: print("PASS: continuous development-map view, dimensions, heights, markers and deterministic woods")
	quit(1 if failures else 0)

# Optional scripted visual evidence, separate from the principal's native input
# smoke check: --script res://tests/test_two_site_view.gd -- render
func _capture(view: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-25,0)
	sun.light_energy = 1.2
	view.add_child(sun)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color(0.12,0.16,0.19)
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.8,0.85,0.95)
	environment.environment.ambient_light_energy = 0.7
	view.add_child(environment)
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.current = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 16000
	camera.size = 6800
	camera.position = Vector3(3000,8000,3000)
	camera.look_at(Vector3(3000,0,3000),Vector3(0,0,-1))
	await _save_capture("view-full-map.png")
	camera.size = 1150
	var center := Map.site_anchor("red_north")*Map.METRES_PER_UNIT
	camera.position = Vector3(center.x+450,900,center.y+650)
	camera.look_at(Vector3(center.x,0,center.y))
	await _save_capture("view-active-site.png")
	camera.size = 1500
	center = Map.point([1415,1750])*Map.METRES_PER_UNIT
	camera.position = Vector3(center.x,1200,center.y+950)
	camera.look_at(Vector3(center.x,0,center.y))
	await _save_capture("view-central-terrain.png")

func _save_capture(filename: String) -> void:
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://outputs/two-site-map")
	check(root.get_texture().get_image().save_png("res://outputs/two-site-map/"+filename) == OK,"Rendered "+filename)
