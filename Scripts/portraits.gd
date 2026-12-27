extends RefCounted
## Faces shown beside dialogue, painted from letters. One letter is one pixel.

const PALETTE := {
	"K": "181425", "s": "f6c9a0", "S": "d99b78", "w": "ffffff", "p": "f08a8a", "m": "a8324a",
	"h": "4a2a24", "H": "6e3d2f", "g": "fee761", "G": "d99424", "b": "0099db", "B": "124e89",
	"c": "2ce8f5", "v": "68386c", "V": "3e2745", "r": "e43b44", "t": "2f7a4a", "T": "1f5236",
	"e": "3a2418", "a": "c0cbdc", "A": "8b9bb4", "n": "5a6988", "x": "ff6fd0", "l": "63c74d",
}
const FACES := {
	"SABRINA": [
		".......g.gg.g.......", "......gGgcgGgG......", ".....hhGGGGGGhh.....", "....hHHHHHHHHHHh....",
		"...hHHHsssssHHHHh...", "...hHHssssssssHHh...", "..hHHssssssssssHHh..", "..hHsKKssssssKKsHh..",
		"..hHswessssssweshh..", "..hHsessssssssessH..", "..hHppsssSSsssppHh..", "..hHssssssssssssHh..",
		"..hHHsssmmmmsssHHh..", "..hHHHssssssssHHHh..", ".hHHhHHsSSSSsHHhHHh.", ".hHH.bbsssssssbbHHh.",
		"hHHbbbbbsssbbbbbHHh.", "hHbbccbbbgbbbccbbHh.", "Hbbbcbbbbcbbbbcbbbh.", "BbbbbbbbbbbbbbbbbbB.",
	],
	"SADIB": [
		"....................", "......KKKKKKK.......", "....KKhhhhhhhKK.....", "...KhHHHHHHHHhhK....",
		"...KhHhhhhhhhhhK....", "...KhsssssssssshK...", "...KssssssssssssK...", "...KsKKKssssKKKsK...",
		"...Ksswessssswesk...", "...KssssssSsssssK...", "...KsssssSSsssssK...", "...KhsssssssssshK...",
		"...KhhhsmmmmshhhK...", "....KhhhhhhhhhhK....", ".....KhhhhhhhhK.....", "....ttKSSSSSSKtt....",
		"..tttttKSSSSKttttt..", ".ttTtttttKKttttTttt.", "tttTtggggggggggTtttt", "ttTTttttttttttttTTtt",
	],
	"SOL": [
		".........gg.........", "....g....gg....g....", ".....g..gwwg..g.....", "......ggwwwwgg......",
		".g...ggwwwwwwgg...g.", "..ggggwwwwwwwwgggg..", "....gwKKwwwwKKwg....", "....gwwKwwwwwKwg....",
		"ggggwwwwwwwwwwwwgggg", "....gwpwwKKwwpwg....", "..gg.gwwwwwwwwg.gg..", ".g...ggwwwwwwgg...g.",
		"......GGGGGGGG......", "..GGGGGGGGGGGGGGGG..", "..G.....hhhh.....G..", "........HHHH........",
		"........hhhh........", "........HHHH........", ".......GGccGG.......", "........GGGG........",
	],
	"UMBRA": [
		"....x...x..x...x....", "....vx.xv..vx.xv....", "....vvvvvvvvvvvv....", "...VVVVVVVVVVVVVV...",
		"..VVKKKKKKKKKKKKVV..", "..VKKKKKKKKKKKKKKV..", ".VVKKKKKKKKKKKKKKVV.", ".VKKKxxKKKKKKxxKKKV.",
		".VKKKxwKKKKKKwxKKKV.", ".VKKKKKKKKKKKKKKKKV.", ".VKKKKKKKKKKKKKKKKV.", ".VVKKKKKVVVVKKKKKVV.",
		"..VKKKKKKKKKKKKKKV..", "..VVKKKKKKKKKKKKVV..", "...VVKKKKKKKKKKVV...", "..vvVVVKKKKKKVVVvv..",
		".vvvvVVVVxxVVVVvvvv.", "vvVvvvVVVVVVVVvvvVvv", "vvVvvvvvVVVVvvvvvVvv", "vVVvvvvvvvvvvvvvvVVv",
	],
	"HERMIT": [
		"....................", ".......nnnnnn.......", ".....nnnnnnnnnn.....", "....nnnnnnnnnnnn....",
		"...nnnsssssssnnnn...", "...nnssssssssssnn...", "...nsaaassssaaasn...", "...nsseessssseesn...",
		"...nssssssSsssssn...", "...nsssssSSSssssn...", "...naaaaaaaaaaaan...", "...aaaaammmmaaaaa...",
		"...aaaaaaaaaaaaaa...", "....aaaaaaaaaaaa....", ".....aaaaaaaaaa.....", "...nnnAaaaaaaAnnn...",
		"..nnnnnAaaaaAnnnnn..", ".nnnnnnnAaaAnnnnnnn.", "nnnnnnnnnAAnnnnnnnnn", "nnnnnnnnnnnnnnnnnnnn",
	],
	"KING SLIME": [
		"....................", "....g...g..g...g....", "....gg.ggggg.ggg....", "....gggggggggggg....",
		"....GrGGGcGGGrGG....", "......llllllll......", "....llllllllllll....", "...llwwllllllllll...",
		"..llwllllllllllllt..", "..llllKKllllKKllll..", ".lllllKwllllKwlllll.", ".llllllllllllllllll.",
		".lllllKKKKKKKKlllll.", "llllllKmmmmmmKllllll", "lllllllKKKKKKlllllll", "llllllllllllllllllll",
		"tlllllllllllllllllt.", "ttllllllllllllllltt.", ".tttttttttttttttttt.", "....................",
	],
}

static var _cache := {}


## The face for a speaker, or null for the narrator.
static func face(speaker: String) -> Texture2D:
	var who := "SABRINA" if speaker.begins_with("SABRINA") else speaker
	if not FACES.has(who):
		return null
	if not _cache.has(who):
		var img := Image.create_empty(20, 20, false, Image.FORMAT_RGBA8)
		for y in 20:
			var row: String = FACES[who][y]
			for x in mini(20, row.length()):
				if PALETTE.has(row[x]):
					img.set_pixel(x, y, Color(PALETTE[row[x]]))
		_cache[who] = ImageTexture.create_from_image(img)
	return _cache[who]
