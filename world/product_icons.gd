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

# A figure standing at `foot` (x, y of the boots).
static func _soldier(image: Image, x: int, foot: int, coat: Color) -> void:
	_rect(image,Rect2i(x-3,foot-14,6,10),coat)
	_rect(image,Rect2i(x-3,foot-4,2,4),coat.darkened(0.4))
	_rect(image,Rect2i(x+1,foot-4,2,4),coat.darkened(0.4))
	_circle(image,Vector2(x,foot-18),3.0,Color("#d9b48f"))
	_rect(image,Rect2i(x-3,foot-22,6,2),coat.darkened(0.2))
