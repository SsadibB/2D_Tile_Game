@tool
extends RefCounted
## Hand-placed pixel art for everything the tile sheets do not provide.

const TILES := preload("res://Sprites/sprites/world_tileset.png")

const PALETTE := {
	"k": Color("181425"), "w": Color("ffffff"), "l": Color("c0cbdc"), "g": Color("8b9bb4"),
	"d": Color("5a6988"), "y": Color("fee761"), "o": Color("f77622"), "r": Color("e43b44"),
	"m": Color("a22633"), "b": Color("0099db"), "c": Color("2ce8f5"), "e": Color("63c74d"),
	"f": Color("265c42"), "n": Color("b86f50"), "t": Color("e4a672"), "u": Color("733e39"),
	"p": Color("b55088"), "v": Color("68386c"), "a": Color("feae34"), "s": Color("ead4aa"),
}

const MAPS := {
	"heart": [
		".kk.kk.", "krrkrrk", "krwrrrk", "krrrrrk", ".krrrk.", "..krk..", "...k..."],
	"heart_empty": [
		".kk.kk.", "kddkddk", "kdddddk", "kdddddk", ".kdddk.", "..kdk..", "...k..."],
	"shard": [
		"...k...", "..kyk..", ".kywak.", "kyyyaak", ".kyaok.", "..kok..", "...k..."],
	"key": [
		".kkk......", "kayak.....", "ka.akkkkkk", "kayaaaaaak", ".kkkkakkak", ".....kk.kk"],
	"spike": [
		".......k........", "......klk.......", "..k...klk...k...", ".klk..klk..klk..", ".klk.klwgk.klk..",
		"klwgkklwgkklwgk.", "klwgkklggkklwgk.", "kkkkkkkkkkkkkkk."],
	"sword": [
		"...kk...............", "...kak..kkkkkkkkkk..", ".kkkakkkllllllllllk.", "kanuaaawwwwwwwwwwwwk",
		".kkkakkkggggggggggk.", "...kak..kkkkkkkkkk..", "...kk..............."],
	"bat0": [
		"kk............kk", "kvk..........kvk", "kvvk..k..k..kvvk", "kvvvk.kkkk.kvvvk", ".kvvvkvvvvkvvvk.",
		"..kk.kvrvrk.kk..", "......kvvk......", ".......kk......."],
	"bat1": [
		"................", "......k..k......", "......kkkk......", "..kkkkvvvvkkkk..", ".kvvvkvrvrkvvvk.",
		"kvvkk.kvvk.kkvvk", "kvk....kk....kvk", "k..............k"],
	"wraith": [
		"....kkkk....", "..kklllllk..", ".klwwllllgk.", ".klwllllllk.", "klkkllkklggk", "klkbllkblggk",
		"kllllllllggk", "kllllkklllgk", "klllkkkkllgk", ".klllkkllgk.", ".kllllllggk.", ".klkllklggk.",
		".kk.kk.kkk..", ".k...k..k..."],
	"gear": [
		"..kkkk..", ".klllgk.", "klkkkkgk", "klkyakgk", "klkaokgk", "klkkkkgk", ".kggggk.", "..kkkk.."],
}

static var cache := {}


static func tex(name: String) -> Texture2D:
	if not cache.has(name):
		cache[name] = ImageTexture.create_from_image(_from_map(MAPS[name], {}))
	return cache[name]


static func _from_map(rows: Array, swap: Dictionary) -> Image:
	var w := 0
	for r in rows:
		w = maxi(w, r.length())
	var img := Image.create_empty(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var ch: String = rows[y][x]
			if PALETTE.has(ch):
				img.set_pixel(x, y, swap.get(ch, PALETTE[ch]))
	return img


## The blade changes colour with every Forge tier.
static func sword(tier: int) -> Texture2D:
	var key := "sword%d" % tier
	if not cache.has(key):
		var looks: Array = [
			["c0cbdc", "ffffff", "8b9bb4"], ["fee761", "ffffff", "feae34"],
			["2ce8f5", "ffffff", "0099db"], ["ff9bd8", "ffffff", "b55088"]]
		var c: Array = looks[clampi(tier, 0, 3)]
		cache[key] = ImageTexture.create_from_image(_from_map(MAPS.sword,
			{"l": Color(c[0]), "w": Color(c[1]), "g": Color(c[2])}))
	return cache[key]


static func blade_color(tier: int) -> Color:
	return [Color("bfe9ff"), Color("ffd83d"), Color("2ce8f5"), Color("ff6fd0")][clampi(tier, 0, 3)]


## Soft stepped circle used for glows, so light stays chunky like the tiles.
static func glow() -> Texture2D:
	if not cache.has("glow"):
		var img := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
		for y in 48:
			for x in 48:
				var d := Vector2(x - 23.5, y - 23.5).length() / 24.0
				var a := floorf(clampf(1.0 - d, 0.0, 1.0) * 5.0) / 5.0
				img.set_pixel(x, y, Color(1, 1, 1, a))
		cache["glow"] = ImageTexture.create_from_image(img)
	return cache["glow"]


## Nine-patch frame for panels and buttons: bevelled edge, shaded fill and,
## for the larger windows, a gem in each corner.
static func frame(fill: Color, edge: Color, shine: Color, gems := false) -> StyleBoxTexture:
	var n := 16
	var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var ring := mini(mini(x, y), mini(n - 1 - x, n - 1 - y))
			var c := fill
			if y < 6:
				c = fill.lightened(0.09)
			elif y > 9:
				c = fill.darkened(0.14)
			c.a = fill.a
			if ring == 0:
				c = Color("181425")
			elif ring == 1:
				c = shine if (y == 1 or x == 1) else edge
			elif ring == 2:
				c = Color("181425")
			var corner := (x == 0 or x == n - 1) and (y == 0 or y == n - 1)
			img.set_pixel(x, y, Color(0, 0, 0, 0) if corner else c)
	if gems:
		for corner in [Vector2i(0, 0), Vector2i(n - 5, 0), Vector2i(0, n - 5), Vector2i(n - 5, n - 5)]:
			for y in 5:
				for x in 5:
					var d := absi(x - 2) + absi(y - 2)
					if d <= 2:
						var c := Color("181425") if d == 2 else (Color.WHITE if x + y < 4 else Color("feae34"))
						img.set_pixel(corner.x + x, corner.y + y, c)
	var box := StyleBoxTexture.new()
	box.texture = ImageTexture.create_from_image(img)
	box.set_texture_margin_all(6)
	box.set_content_margin_all(6)
	return box


## Draws one 16px cell of the tile sheet onto any canvas item.
static func tile(canvas: CanvasItem, pos: Vector2, atlas: Vector2i, tint := Color.WHITE) -> void:
	canvas.draw_texture_rect_region(TILES, Rect2(pos.floor(), Vector2(16, 16)), Rect2(atlas * 16, Vector2(16, 16)), tint)
