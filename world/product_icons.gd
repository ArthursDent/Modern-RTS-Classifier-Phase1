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

static func _draw(product: String) -> Image:
	var image := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	image.fill(BG)
	match product:
		"infantry":
			for x in [9,20,31]:
				_soldier(image,x,30,Color("#596748"))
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
