extends RefCounted
## Loads and draws the sprite packs in Sprites/sprites (Pixel Frog's Pixel
## Adventure, Kings and Pigs, and Pirate Bomb).

const ROOT := "res://Sprites/sprites/"
const PIGS := ROOT + "Sprites/"
const FREE := ROOT + "Free/"

static var _cache := {}
static var _anchors := {}


static func tex(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


## Frames of a horizontal strip.
static func strip(path: String, width: int) -> Array:
	var key := "%s#%d" % [path, width]
	if not _cache.has(key):
		var sheet: Texture2D = load(path)
		var frames: Array = []
		for i in int(sheet.get_width() / width):
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(i * width, 0, width, sheet.get_height())
			frames.append(at)
		_cache[key] = frames
	return _cache[key]


## Frames stored as 1.png, 2.png ... in one folder.
static func numbered(folder: String) -> Array:
	if not _cache.has(folder):
		var frames: Array = []
		var i := 1
		while ResourceLoader.exists("%s/%d.png" % [folder, i]):
			frames.append(load("%s/%d.png" % [folder, i]))
			i += 1
		_cache[folder] = frames
	return _cache[folder]


## Where the feet are inside a frame: the bottom middle of what is painted.
static func anchor(frame: Texture2D) -> Vector2:
	var key := frame.get_rid().get_id()
	if frame is AtlasTexture:
		key = hash([frame.atlas.resource_path, frame.region])
	if not _anchors.has(key):
		var img := frame.get_image()
		if img.is_compressed():
			img.decompress()
		var used := img.get_used_rect()
		_anchors[key] = Vector2(used.position.x + used.size.x / 2.0, used.end.y)
	return _anchors[key]


## Draws a frame with its anchor on "feet".
static func stamp(c: CanvasItem, frame: Texture2D, feet: Vector2, pivot: Vector2, scale := 1.0, flip := false, tint := Color.WHITE) -> void:
	c.draw_set_transform(feet, 0.0, Vector2(-scale if flip else scale, scale))
	c.draw_texture(frame, -pivot, tint)
	c.draw_set_transform(Vector2.ZERO)


static func pick(frames: Array, time: float, fps := 10.0) -> Texture2D:
	return frames[int(absf(time) * fps) % frames.size()]


# ------------------------------------------------------------ heroes

const HEROES := [
	{"id": "knight", "name": "Sir Aldren", "cost": 0, "text": "The soldier who came home."},
	{"id": "king", "name": "The Old King", "cost": 300, "text": "Lord of Hollowmere, hammer and all."},
	{"id": "bomber", "name": "Jack Powder", "cost": 600, "text": "A sailor who lost his ship."},
	{"id": "frog", "name": "Ninja Frog", "cost": 900, "text": "Nobody knows how he got here."},
	{"id": "mask", "name": "Mask Dude", "cost": 900, "text": "Under the mask, another mask."},
	{"id": "virtual", "name": "Virtual Guy", "cost": 1200, "text": "He says this is all a game."},
]


## Animations for a hero: {idle, run, jump, roll} plus size, scale and feet.
static func hero(id: String) -> Dictionary:
	match id:
		"king":
			var f := PIGS + "01-King Human/"
			var idle := strip(f + "Idle (78x58).png", 78)
			return {"idle": idle, "run": strip(f + "Run (78x58).png", 78), "jump": strip(f + "Jump (78x58).png", 78),
				"roll": strip(f + "Run (78x58).png", 78), "scale": 0.75, "size": Vector2(78, 58), "feet": Vector2(32, 44)}
		"bomber":
			var f := PIGS + "1-Player-Bomb Guy/"
			return {"idle": numbered(f + "1-Idle"), "run": numbered(f + "2-Run"), "jump": numbered(f + "4-Jump"),
				"roll": numbered(f + "2-Run"), "scale": 0.5, "size": Vector2(58, 58), "feet": Vector2(33, 58)}
		"frog", "mask", "virtual":
			var f: String = FREE + "Main Characters/" + {"frog": "Ninja Frog", "mask": "Mask Dude", "virtual": "Virtual Guy"}[id] + "/"
			return {"idle": strip(f + "Idle (32x32).png", 32), "run": strip(f + "Run (32x32).png", 32),
				"jump": strip(f + "Jump (32x32).png", 32), "roll": strip(f + "Double Jump (32x32).png", 32),
				"scale": 0.85, "size": Vector2(32, 32), "feet": Vector2(16, 32)}
	var knight: Texture2D = tex(ROOT + "knight.png")
	var cut := func(rows: Array, count: int) -> Array:
		var out: Array = []
		for row in rows:
			for i in count:
				var at := AtlasTexture.new()
				at.atlas = knight
				at.region = Rect2(i * 32, row * 32, 32, 32)
				out.append(at)
		return out
	var idle: Array = cut.call([0], 4)
	var run: Array = cut.call([2, 3], 8)
	return {"idle": idle, "run": run, "jump": [run[2]], "roll": cut.call([5], 8), "scale": 1.0,
		"size": Vector2(32, 32), "feet": Vector2(16, 28)}
