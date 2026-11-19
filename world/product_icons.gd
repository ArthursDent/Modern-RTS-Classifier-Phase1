extends RefCounted

# Small procedural icons for the production menu and queue, one per product.
# Drawn into an Image so they work without art files (and headless).
const SIZE := 40
const BG := Color("#27302a")
static var _cache := {}

static func icon(product: String) -> ImageTexture:
	if not _cache.has(product):
		_cache[product] = ImageTexture.create_from_image(_draw(product))
	return _cache[product]

# Stockpile icons for the HUD: steel, chips, munitions, drones.
static func resource_icon(resource: String) -> ImageTexture:
	var key := "resource_"+resource
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_draw_resource(resource))
	return _cache[key]

static func _draw_resource(resource: String) -> Image:
	var image := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	image.fill(BG)
	match resource:
		"steel": # Stacked ingots.
			for row in 3:
				for col in 3-row:
					var x := 5+col*12+row*6
					var y := 28-row*8
					_rect(image,Rect2i(x,y,11,7),Color("#aeb8c2"))
					_rect(image,Rect2i(x,y,11,2),Color("#d9e1e8"))
		"chips": # A chip with pins.
			_rect(image,Rect2i(10,10,20,20),Color("#2f3b34"))
			_rect(image,Rect2i(14,14,12,12),Color("#4d6a5c"))
			for i in 4:
				var o := 12+i*5
				_rect(image,Rect2i(o,6,2,4),Color("#d4b84a"))
				_rect(image,Rect2i(o,30,2,4),Color("#d4b84a"))
				_rect(image,Rect2i(6,o,4,2),Color("#d4b84a"))
				_rect(image,Rect2i(30,o,4,2),Color("#d4b84a"))
		"munitions": # Three shells.
			for x in [9,18,27]:
				_rect(image,Rect2i(x,16,6,16),Color("#c79a3c"))
				_rect(image,Rect2i(x+1,10,4,6),Color("#8a5a2b"))
				_rect(image,Rect2i(x,30,6,2),Color("#8a6a24"))
		"drones": # A quadcopter from above.
			_rect(image,Rect2i(16,16,8,8),Color("#c9d6d9"))
			for p in [Vector2(9,9),Vector2(31,9),Vector2(9,31),Vector2(31,31)]:
				_rect(image,Rect2i(int(p.x)-1,int(p.y)-1,3,3),Color("#7d8a8d"))
				_circle(image,p,5,Color("#3f8f84"))
			_rect(image,Rect2i(11,11,18,2),Color("#7d8a8d").darkened(0.2))
	return image

static func _draw(product: String) -> Image:
	var image := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	image.fill(BG)
	match product:
		"infantry":
			for x in [9,20,31]:
				_soldier(image,x,30,Color("#596748"))
		"javelin_infantry":
			for x in [9,20,31]:
				_soldier(image,x,30,Color("#596748"))
			_rect(image,Rect2i(12,9,21,3),Color("#c9d6d9"))
			_rect(image,Rect2i(30,7,5,7),Color("#d9573e"))
			_rect(image,Rect2i(15,13,3,7),Color("#9aabaf"))
		"engineer":
			for x in [13,27]:
				_soldier(image,x,30,Color("#8a7436"))
			_rect(image,Rect2i(30,6,8,8),Color("#d8c27a"))
			_rect(image,Rect2i(32,8,4,4),BG)
		"drone_infantry":
			_soldier(image,11,31,Color("#46707c"))
			_soldier(image,24,31,Color("#46707c"))
			_rect(image,Rect2i(22,8,14,2),Color("#c9d6d9"))
			_rect(image,Rect2i(28,4,2,10),Color("#c9d6d9"))
			_rect(image,Rect2i(27,7,4,4),Color("#f2d16b"))
		"technical", "anti_armor":
			var armored := product == "anti_armor"
			_rect(image,Rect2i(4,20,32,8),Color("#8a7d5f") if not armored else Color("#6f7a66"))
			_rect(image,Rect2i(22,13,12,8),Color("#a89c78") if not armored else Color("#86927c"))
			_circle(image,Vector2(11,29),4,Color("#15181a"))
			_circle(image,Vector2(29,29),4,Color("#15181a"))
			_rect(image,Rect2i(8,13,3,7),Color("#3a3d3a"))
			if armored:
				_rect(image,Rect2i(2,10,16,3),Color("#d8d2c0"))
				_rect(image,Rect2i(2,10,3,3),Color("#d9573e"))
			else:
				_rect(image,Rect2i(4,13,9,2),Color("#d8d2c0"))
		"bmp2":
			_tracked(image,Color("#6f7a5a"),Rect2i(14,12,12,6),Rect2i(2,14,14,2))
		"chinook":
			_rect(image,Rect2i(6,17,28,7),Color("#5b6648"))
			_rect(image,Rect2i(2,12,14,2),Color("#c9c3a8"))
			_rect(image,Rect2i(24,10,14,2),Color("#c9c3a8"))
			_rect(image,Rect2i(9,24,4,3),Color("#15181a"))
			_rect(image,Rect2i(27,24,4,3),Color("#15181a"))
		"apache":
			_rect(image,Rect2i(10,16,16,6),Color("#4b5240"))
			_rect(image,Rect2i(24,18,12,2),Color("#4b5240"))
			_rect(image,Rect2i(4,12,28,2),Color("#c9c3a8"))
			_rect(image,Rect2i(11,22,4,2),Color("#15181a"))
			_rect(image,Rect2i(30,14,2,7),Color("#4b5240"))
		"f18":
			_rect(image,Rect2i(4,18,32,4),Color("#6c7480"))
			_rect(image,Rect2i(16,10,6,20),Color("#7c8490"))
			_rect(image,Rect2i(30,12,3,7),Color("#6c7480"))
			_rect(image,Rect2i(10,17,6,2),Color("#1d2a33"))
		"helo_factory", "air_factory":
			_rect(image,Rect2i(3,14,34,18),Color("#6e7683"))
			_rect(image,Rect2i(3,11,34,4),Color("#53575f"))
			_rect(image,Rect2i(10,19,20,13),Color("#2a2c29"))
			_rect(image,Rect2i(18,5,4,6),Color("#c9c3a8"))
			_rect(image,Rect2i(12,4,16,2),Color("#c9c3a8"))
		"apc":
			_tracked(image,Color("#56624a"),Rect2i(10,12,18,6),Rect2i(24,14,8,2))
		"bradley":
			_tracked(image,Color("#8a7f62"),Rect2i(13,11,14,7),Rect2i(3,13,12,2))
			_rect(image,Rect2i(26,9,6,4),Color("#3a3d3a")) # Missile box.
		"abrams":
			_tracked(image,Color("#9a8c66"),Rect2i(12,10,16,8),Rect2i(0,12,14,3))
		"artillery_105", "artillery_155":
			var heavy := product == "artillery_155"
			for i in (14 if heavy else 11):
				_rect(image,Rect2i(8+i*2,20-i,3,2 if not heavy else 3),Color("#2f342c")) # Raised barrel.
			_rect(image,Rect2i(4,22,22,5),Color("#4f5a43"))
			_rect(image,Rect2i(22,26,14,3),Color("#4f5a43")) # Trail.
			_circle(image,Vector2(12,29),5,Color("#15181a"))
		"bulldozer":
			_rect(image,Rect2i(10,14,22,10),Color("#d1a33a"))
			_rect(image,Rect2i(18,8,9,7),Color("#b98c2c"))
			_rect(image,Rect2i(3,12,4,16),Color("#8e8e86")) # Blade.
			_rect(image,Rect2i(8,24,26,6),Color("#15181a"))
		"miner":
			_rect(image,Rect2i(4,16,32,9),Color("#8a6a4a"))
			_rect(image,Rect2i(24,9,10,8),Color("#a88866"))
			_rect(image,Rect2i(6,10,14,6),Color("#c9a227")) # Ore load.
			_circle(image,Vector2(10,28),4,Color("#15181a"))
			_circle(image,Vector2(30,28),4,Color("#15181a"))
		"engineer_technical":
			_rect(image,Rect2i(4,20,32,8),Color("#8a7436"))
			_rect(image,Rect2i(22,13,12,8),Color("#a48d4a"))
			_circle(image,Vector2(11,29),4,Color("#15181a"))
			_circle(image,Vector2(29,29),4,Color("#15181a"))
			_rect(image,Rect2i(5,12,14,8),Color("#6f664f")) # Barrier blocks in the bed.
			_rect(image,Rect2i(11,12,1,8),Color("#4f4a3a"))
			_rect(image,Rect2i(30,4,8,8),Color("#d8c27a")) # Engineer mark.
			_rect(image,Rect2i(32,6,4,4),BG)
		"s300", "antiair_battery", "sa7_infantry":
			_rect(image,Rect2i(5,26,30,6),Color("#657165"))
			for x in [9,17,25]:
				_rect(image,Rect2i(x,6,5,22),Color("#a7b69a"))
				_rect(image,Rect2i(x,5,5,3),Color("#dedcca"))
		"ew_vehicle":
			_rect(image,Rect2i(4,21,32,8),Color("#657165"))
			_rect(image,Rect2i(23,14,10,8),Color("#737e71"))
			_circle(image,Vector2(11,30),4,Color("#15181a"))
			_circle(image,Vector2(29,30),4,Color("#15181a"))
			_rect(image,Rect2i(13,11,2,10),Color("#c9d6d9"))
			_rect(image,Rect2i(8,8,12,2),Color("#c9d6d9"))
		# Engineer works (engineer build bar).
		"trench":
			_rect(image,Rect2i(3,11,34,20),Color("#796747"))
			_rect(image,Rect2i(5,16,30,9),Color("#29241e"))
			for x in [8,18,28]:
				_rect(image,Rect2i(x,15,2,11),Color("#a28d68"))
		"wall":
			for row in 3:
				for col in 4:
					var shift := 4 if row % 2 == 1 else 0
					_rect(image,Rect2i(2+col*9+shift,12+row*7,8,6),Color("#8b7f63"))
			_rect(image,Rect2i(2,33,36,2),Color("#4a463a"))
		"bunker":
			_rect(image,Rect2i(3,24,34,8),Color("#8d8461")) # Sandbags.
			_rect(image,Rect2i(7,14,26,12),Color("#77776f"))
			_rect(image,Rect2i(5,11,30,4),Color("#66665f"))
			_rect(image,Rect2i(12,18,16,3),Color("#1d1f1c")) # Slit.
		"minefield":
			_rect(image,Rect2i(2,30,36,2),Color("#c0392b")) # Tape.
			for x in [4,20,35]:
				_rect(image,Rect2i(x,22,2,12),Color("#d9d2b5"))
			for i in 7: # Warning triangle.
				_rect(image,Rect2i(20-i,6+i*2,i*2+1,2),Color("#c0392b"))
			_rect(image,Rect2i(19,9,3,6),Color("#f6eed4"))
			_circle(image,Vector2(10,36),2,Color("#3e3a2c"))
			_circle(image,Vector2(28,37),2,Color("#3e3a2c"))
		# Buildings (Bulldozer build bar).
		"barracks":
			_rect(image,Rect2i(4,18,32,14),Color("#7d7a5c"))
			_rect(image,Rect2i(2,14,36,5),Color("#5b5a44")) # Roof.
			for x in [8,16,24]:
				_rect(image,Rect2i(x,22,4,4),Color("#1d211d"))
			_rect(image,Rect2i(31,4,2,11),Color("#c9c3a8"))
			_rect(image,Rect2i(33,4,6,4),Color("#d9573e")) # Flag.
		"vehicle_factory", "artillery_factory", "munitions_foundry":
			_rect(image,Rect2i(3,12,34,20),Color("#6d6e66"))
			_rect(image,Rect2i(3,9,34,4),Color("#53544e"))
			_rect(image,Rect2i(11,18,18,14),Color("#2a2c29")) # Bay door.
			for y in range(20,32,3):
				_rect(image,Rect2i(11,y,18,1),Color("#45473f"))
		"uav_factory":
			_rect(image,Rect2i(3,18,34,14),Color("#5f6f73"))
			_rect(image,Rect2i(3,15,34,4),Color("#4a585b"))
			_rect(image,Rect2i(14,24,12,8),Color("#22292b"))
			_rect(image,Rect2i(10,7,20,2),Color("#c9d6d9")) # Drone above the roof.
			_rect(image,Rect2i(17,5,6,5),Color("#f2d16b"))
		"construction_center":
			_rect(image,Rect2i(3,20,24,12),Color("#8c7a52"))
			_rect(image,Rect2i(3,17,24,4),Color("#6f603f"))
			_rect(image,Rect2i(31,6,3,26),Color("#d1a33a")) # Crane mast.
			_rect(image,Rect2i(14,6,24,3),Color("#d1a33a")) # Jib.
			_rect(image,Rect2i(16,9,1,7),Color("#c9c3a8"))
			_rect(image,Rect2i(14,15,5,3),Color("#5a5f5a"))
		"gold_mine":
			_rect(image,Rect2i(6,14,28,18),Color("#4a3f33"))
			_circle(image,Vector2(20,26),8,Color("#15181a")) # Adit.
			_rect(image,Rect2i(12,26,16,6),Color("#15181a"))
			_circle(image,Vector2(9,31),3,Color("#f2c84b"))
			_circle(image,Vector2(31,30),4,Color("#f2c84b"))
		"iron_mine":
			_rect(image,Rect2i(6,14,28,18),Color("#4a3f33"))
			_circle(image,Vector2(20,26),8,Color("#15181a")) # Adit.
			_rect(image,Rect2i(12,26,16,6),Color("#15181a"))
			_circle(image,Vector2(9,31),3,Color("#9a5f43")) # Rust-red ore.
			_circle(image,Vector2(31,30),4,Color("#9a5f43"))
		"rare_earth_mine":
			_rect(image,Rect2i(0,6,40,10),Color("#6b6a6e")) # Mountain rock behind the adit.
			_rect(image,Rect2i(6,14,28,18),Color("#4a4452"))
			_circle(image,Vector2(20,26),8,Color("#15181a")) # Adit.
			_rect(image,Rect2i(12,26,16,6),Color("#15181a"))
			_circle(image,Vector2(9,31),3,Color("#a58ad6")) # Violet rare-earth ore.
			_circle(image,Vector2(31,30),4,Color("#a58ad6"))
		"chip_factory":
			_rect(image,Rect2i(3,18,34,14),Color("#5d6f6a"))
			_rect(image,Rect2i(3,15,34,4),Color("#46544f"))
			_rect(image,Rect2i(12,4,16,12),Color("#2f3b34")) # A chip on the roof sign.
			_rect(image,Rect2i(15,7,10,6),Color("#4d6a5c"))
			for i in 3:
				_rect(image,Rect2i(14+i*5,2,2,2),Color("#d4b84a"))
			_rect(image,Rect2i(10,22,20,6),Color("#9fd8c8")) # Clean-room windows.
		"oil_well":
			for x in [12,26]:
				_rect(image,Rect2i(x,6,2,28),Color("#3a352d")) # Derrick legs.
			for y in [12,20,28]:
				_rect(image,Rect2i(12,y,16,2),Color("#3a352d"))
			_rect(image,Rect2i(16,2,8,4),Color("#9aa3ab"))
			_rect(image,Rect2i(2,34,36,4),Color("#4d4a44"))
			_circle(image,Vector2(33,30),3,Color("#15181a")) # Crude.
		"refinery":
			_rect(image,Rect2i(3,20,34,14),Color("#6b6152"))
			_circle(image,Vector2(12,18),7,Color("#b9b6aa")) # Tanks.
			_circle(image,Vector2(26,18),7,Color("#b9b6aa"))
			_rect(image,Rect2i(33,4,3,16),Color("#3a3f45")) # Flare stack.
			_rect(image,Rect2i(32,1,5,4),Color("#e0742a"))
		"uas_team_medium", "uas_team_large":
			var long_range := product == "uas_team_large"
			_rect(image,Rect2i(4,24,32,7),Color("#5f7f8a")) # Carrier truck.
			_rect(image,Rect2i(24,18,10,7),Color("#7fa0aa"))
			_circle(image,Vector2(11,32),4,Color("#15181a"))
			_circle(image,Vector2(29,32),4,Color("#15181a"))
			_rect(image,Rect2i(6,10,22 if long_range else 14,2),Color("#c9d6d9")) # Wing: longer for Long Range.
			_rect(image,Rect2i(15 if long_range else 12,5,3,12),Color("#c9d6d9"))
			_rect(image,Rect2i(14 if long_range else 11,9,5,4),Color("#f2d16b"))
		"steel_mill":
			_rect(image,Rect2i(3,18,34,14),Color("#5f6872"))
			_rect(image,Rect2i(3,15,34,4),Color("#464e57"))
			_rect(image,Rect2i(28,4,6,14),Color("#3a3f45")) # Stack.
			_rect(image,Rect2i(10,22,14,10),Color("#e0742a")) # Furnace glow.
		"road":
			_rect(image,Rect2i(4,8,32,26),Color("#6c675b"))
			_rect(image,Rect2i(8,12,24,18),Color("#8f8672"))
			_rect(image,Rect2i(19,12,2,18),Color("#d9d2b5"))
		"embassy":
			_rect(image,Rect2i(5,18,30,14),Color("#827b67"))
			_rect(image,Rect2i(3,14,34,5),Color("#615b4d"))
			for x in [9,16,23,30]:
				_rect(image,Rect2i(x,19,2,12),Color("#c9c3a8"))
			_rect(image,Rect2i(32,3,2,12),Color("#c9c3a8"))
			_rect(image,Rect2i(34,3,5,4),Color("#3f8f84"))
		_:
			_rect(image,Rect2i(10,10,20,20),Color("#5a5f5a"))
	return image

static func _rect(image: Image, rect: Rect2i, color: Color) -> void:
	image.fill_rect(rect.intersection(Rect2i(0,0,SIZE,SIZE)),color)

static func _circle(image: Image, centre: Vector2, radius: float, color: Color) -> void:
	for y in range(int(centre.y-radius),int(centre.y+radius)+1):
		for x in range(int(centre.x-radius),int(centre.x+radius)+1):
			if x >= 0 and y >= 0 and x < SIZE and y < SIZE and Vector2(x,y).distance_to(centre) <= radius:
				image.set_pixel(x,y,color)

# Tracked armored vehicle facing left: hull, track band, turret and gun.
static func _tracked(image: Image, hull: Color, turret: Rect2i, gun: Rect2i) -> void:
	_rect(image,Rect2i(4,18,32,8),hull)
	_rect(image,Rect2i(3,25,34,6),Color("#1f221f"))
	for x in range(6,36,6):
		_circle(image,Vector2(x,28),2,Color("#4a4d48"))
	_rect(image,turret,hull.lightened(0.15))
	_rect(image,gun,Color("#2f342c"))

# A figure standing at `foot` (x, y of the boots).
static func _soldier(image: Image, x: int, foot: int, coat: Color) -> void:
	_rect(image,Rect2i(x-3,foot-14,6,10),coat)
	_rect(image,Rect2i(x-3,foot-4,2,4),coat.darkened(0.4))
	_rect(image,Rect2i(x+1,foot-4,2,4),coat.darkened(0.4))
	_circle(image,Vector2(x,foot-18),3.0,Color("#d9b48f"))
	_rect(image,Rect2i(x-3,foot-22,6,2),coat.darkened(0.2))
