extends RefCounted
## The campaign: areas, powers, level pieces and the twenty levels of the story.
##
## A level is a row of pieces joined left to right. Pieces are aligned at the
## bottom: the last two rows are floor, the third from the bottom is where you
## stand. Columns of G J H X V Z are extended to the ceiling automatically.
##
## New symbols (the older ones are listed in story.gd)
##   o coin  * gem  Q spring  T falling rock  F fire jet  @ saw blade
##   k skeleton  b bat  p spider  a archer  r charger  W boss
##   X cracked wall (slam)  V veil (shadow step)  Y crystal (bolt) opens Z

const Story := preload("story.gd")

const AREAS := [
	{"name": "Hollowmere Village", "outdoor": true, "sky": Color(0.34, 0.34, 0.6), "block": Vector2i(6, 0), "dark": Color(0.2, 0.2, 0.3), "tone": 1.0, "decor": ["12-Other Objects/Barrel.png", "12-Other Objects/Table.png", "12-Other Objects/Chair.png", "12-Other Objects/Green Bottle.png", "12-Other Objects/Windows.png"]},
	{"name": "The Weeping Woods", "outdoor": true, "sky": Color(0.2, 0.4, 0.4), "block": Vector2i(0, 8), "dark": Color(0.17, 0.23, 0.22), "tone": 1.12, "decor": ["12-Other Objects/Skull.png", "12-Other Objects/Barrel.png", "12-Other Objects/Red Bottle.png", "9-Small Chain/1.png"]},
	{"name": "The Sunken Mines", "outdoor": false, "sky": Color(0.2, 0.15, 0.13), "block": Vector2i(6, 4), "dark": Color(0.13, 0.1, 0.09), "tone": 0.84, "decor": ["12-Other Objects/Barrel.png", "12-Other Objects/Barrel.png", "12-Other Objects/Skull.png", "9-Small Chain/1.png", "10-Big Chain/1.png"]},
	{"name": "The Frozen Cathedral", "outdoor": false, "sky": Color(0.14, 0.2, 0.32), "block": Vector2i(0, 0), "dark": Color(0.13, 0.17, 0.27), "tone": 1.26, "decor": ["6-Candle/1.png", "6-Candle/1.png", "12-Other Objects/Windows.png", "12-Other Objects/Chair.png", "10-Big Chain/1.png"]},
	{"name": "The Underworld", "outdoor": false, "sky": Color(0.28, 0.08, 0.09), "block": Vector2i(17, 4), "dark": Color(0.16, 0.07, 0.08), "tone": 0.7, "decor": ["12-Other Objects/Skull.png", "12-Other Objects/Skull.png", "12-Other Objects/Red Bottle.png", "10-Big Chain/1.png", "9-Small Chain/1.png"]},
]

const POWERS := {
	"sword": {"name": "Sir Aldren's Sword", "keys": "J or X", "touch": "the SWORD button",
		"text": "Strike what stands in your way. Three quick cuts finish most dead things. A cut also knocks arrows out of the air."},
	"double": {"name": "Mara's Feather", "keys": "SPACE, then SPACE again in the air", "touch": "JUMP twice",
		"text": "Leap a second time from empty air. Jump, jump, then kick off a wall to clear the tallest ledges."},
	"bolt": {"name": "Lantern Bolt", "keys": "L or C", "touch": "the BOLT button",
		"text": "Throw a shard of lantern light. It burns enemies from afar and wakes blue crystals that open iron bars. It costs oil."},
	"slam": {"name": "Gravebreaker", "keys": "hold S in the air and press J", "touch": "the SLAM button while in the air",
		"text": "Drive yourself down like a falling bell. The shock hurts everything nearby and shatters cracked stone walls."},
	"veil": {"name": "Shadow Step", "keys": "SHIFT or K into a violet veil", "touch": "ROLL into the veil",
		"text": "Your roll now passes through violet veils, and through your enemies, as if you were already a ghost."},
}

const PIECES := {
	"flat": [
		"      o o o       ",
		"                  ",
		"                  ",
		"##################"],
	"gaps": [
		"             *            ",
		"                          ",
		"       o         o        ",
		"      ooo       ooo       ",
		"                          ",
		"                          ",
		"######   ####    ####   ##",
		"######^^^####^^^^####^^^##"],
	"stairs": [
		"             o o            ",
		"             ###            ",
		"                  *         ",
		"         ##  #######        ",
		"                            ",
		"     ##  ##  #######  ##    ",
		"     ##  ##  #######  ##    ",
		"############################"],
	"slimes": [
		"            *            ",
		"           ===           ",
		"       ooo       ooo     ",
		"       ===       ===     ",
		"                         ",
		"        s    j      s    ",
		"#########################"],
	"skeletons": [
		"              *             ",
		"             ====           ",
		"       o o          o o     ",
		"      ====          ====    ",
		"                            ",
		"          k           k     ",
		"############################"],
	"bats": [
		"         b          b       ",
		"                            ",
		"               b            ",
		"      o o o        o o o    ",
		"                            ",
		"                            ",
		"########   ########   ######",
		"########^^^########^^^######"],
	"spiders": [
		"        p        p       p   ",
		"                             ",
		"                             ",
		"            * ===            ",
		"      ===                    ",
		"          o o o      o o     ",
		"#############################"],
	"archers": [
		"                               ",
		"         a                  a  ",
		"       ====     *         ==== ",
		"                ===            ",
		"   ==                ==        ",
		"          o o o                ",
		"###############################"],
	"chargers": [
		"                                ",
		"         ==          ==         ",
		"        *                       ",
		"                                ",
		"      ==        ==       ==     ",
		"          o   r       o   r     ",
		"################################"],
	"crumble": [
		"           o   o   o       ",
		"             *             ",
		"                           ",
		"                           ",
		"######~~~~~~~~~~~~~~~######",
		"######^^^^^^^^^^^^^^^######"],
	"springs": [
		"        o                  ",
		"        o          *       ",
		"                           ",
		"            ###            ",
		"            ###            ",
		"            ###            ",
		"      Q     ###    o o     ",
		"###########################"],
	"saws": [
		"                              ",
		"        o o       o o         ",
		"                              ",
		"      ====       ====   *     ",
		"                       ===    ",
		"          @          @        ",
		"##############################"],
	"rocks": [
		"       T   T     T   T   T    ",
		"                              ",
		"                              ",
		"                              ",
		"         o o o       o o o    ",
		"           *                  ",
		"##############################"],
	"fire": [
		"                               ",
		"             *                 ",
		"           ====                ",
		"      o o        o o      o o  ",
		"         F   F      F   F      ",
		"###############################"],
	"wraiths": [
		"           o o o            ",
		"           =====     w      ",
		"      w              *      ",
		"                    ===     ",
		"      ==        ==          ",
		"          O                 ",
		"########^^^^####^^^^########"],
	"eyes": [
		"         e           e        ",
		"                              ",
		"               e              ",
		"            * ===             ",
		"      ==              ==      ",
		"         o o      o o         ",
		"##############################"],
	"lever": [
		"    L                  ",
		"   ===       *         ",
		"             ===       ",
		"       ==              ",
		"               k    G  ",
		"#######################"],
	"candles": [
		"   C              C       ",
		"  ===     w      ===      ",
		"                          ",
		"      ==        ==        ",
		"                          ",
		"           C      s    H  ",
		"##########################"],
	"rest": [
		"                  ",
		"      o   O   o   ",
		"##################"],
	"teach_sword": [
		"                              ",
		"           o o o              ",
		"          s        s      k   ",
		"##############################"],
	"teach_double": [
		"                              ",
		"              *               ",
		"                              ",
		"           ##                 ",
		"           ##                 ",
		"           ##         ##      ",
		"           ##         ##      ",
		"           ##         ##      ",
		"           ##  o o o  ##      ",
		"##############################"],
	"tall_walls": [
		"                   *             ",
		"                                 ",
		"       ##             ##         ",
		"       ##             ##         ",
		"       ##      ##     ##         ",
		"       ##      ##     ##         ",
		"       ##      ##     ##         ",
		"       ##   k  ##  b  ##     o o ",
		"#################################"],
	"teach_bolt": [
		"                         ",
		"          o o            ",
		"         Z    Y          ",
		"#########################"],
	"crystals": [
		"                                ",
		"        a                       ",
		"      ====           *          ",
		"                    ===         ",
		"             Z   Y       Z   Y  ",
		"################################"],
	"teach_slam": [
		"                         ",
		"           o o           ",
		"         X       s  X    ",
		"#########################"],
	"cracked": [
		"                              ",
		"               *              ",
		"              ===             ",
		"      k                 r     ",
		"          X         X      X  ",
		"##############################"],
	"teach_veil": [
		"                         ",
		"          o o            ",
		"         V       V       ",
		"#########################"],
	"veils": [
		"                                 ",
		"                *                ",
		"          b           b          ",
		"                                 ",
		"      @  V     ^^^ V      @  V   ",
		"#################################"],
	"gauntlet": [
		"                                      ",
		"                  *                   ",
		"         a                    a       ",
		"       ====       ===       ====      ",
		"                                      ",
		"          k    @        r          s  ",
		"#########      ###############    ####",
		"#########^^^^^^###############^^^^####"],
	"pigs": [
		"                                 ",
		"             f                   ",
		"          ======                 ",
		"    o o o              o o o     ",
		"                      ======     ",
		"       g        g          g     ",
		"#################################"],
	"ambush": [
		"                                ",
		"                *               ",
		"               ===              ",
		"     o o o            o o o     ",
		"                                ",
		"        x    x    g      x      ",
		"################################"],
	"cannons": [
		"                                  ",
		"           o o          o o       ",
		"          =====        =====      ",
		"      ##                          ",
		"      ##           ##             ",
		"      ##     n     ##        n    ",
		"##################################"],
	"crushers": [
		"                                  ",
		"       R       R       R          ",
		"                                  ",
		"                                  ",
		"                                  ",
		"          o o     o o      f      ",
		"##################################"],
	"pendulum": [
		"                                  ",
		"                *                 ",
		"      m         m         m       ",
		"                                  ",
		"                                  ",
		"           o o       o o          ",
		"##################################"],
	"fans": [
		"            o o o                 ",
		"              *           o o     ",
		"                                  ",
		"                                  ",
		"             ===                  ",
		"                                  ",
		"             A             A      ",
		"##################################"],
	"crates": [
		"                              ",
		"           f                  ",
		"         =====                ",
		"   o                  o       ",
		"             ====             ",
		"    h h h          h h h      ",
		"##############################"],
	"bridges": [
		"                                  ",
		"          o           o           ",
		"                *                 ",
		"       ===        ===       ===   ",
		"                                  ",
		"                                  ",
		"######        ##        ##      ##",
		"######^^^^^^^^##^^^^^^^^##^^^^^^##"],
	"ledges": [
		"                                  ",
		"              o o o               ",
		"             #######              ",
		"                                  ",
		"        ##              ##        ",
		"        ##    g     k   ##        ",
		"##################################"],
	"pirates": [
		"                                  ",
		"                *                 ",
		"              =====               ",
		"      ====              ====      ",
		"                                  ",
		"         u           u       h    ",
		"##################################"],
	"bombers": [
		"                                  ",
		"        a                  a      ",
		"      ====       f       ====     ",
		"                ===               ",
		"   ==                        ==   ",
		"           g          h           ",
		"##################################"],
	"arena": [
		"                                        ",
		"                                        ",
		"       ====                  ====       ",
		"                                        ",
		"                  ====                  ",
		"                                        ",
		"    ====                        ====    ",
		"                                        ",
		"   O           W                 O  H  E",
		"########################################"],
}

## "old" uses one of the nine hand-made chapter maps from story.gd.
const LEVELS := [
	{"area": 0, "name": "The Road Home", "old": 0, "parts": ["teach_sword", "gaps", "rest", "stairs", "slimes"], "unlock": "sword",
		"story": ["The road to Hollowmere has not been walked in weeks.", "Beside a dead horse lies my old sword, where someone laid it out for me.\nSomeone small."]},
	{"area": 0, "name": "Barred Streets", "old": 1, "parts": ["slimes", "springs", "rest", "skeletons", "gaps"],
		"story": ["Doors hang open. Suppers rot on the tables.", "The dead from the churchyard are walking the lanes,\nand they are looking for something."]},
	{"area": 0, "name": "The Foundling House", "old": 2, "parts": ["crumble", "lever", "rest", "bats", "skeletons"],
		"story": ["Twelve small beds. Twelve pairs of shoes.", "On the wall, a drawing: a tall man digging,\nand a bell drawn under the ground."]},
	{"area": 0, "name": "The Gravedigger", "boss": "gravedigger", "parts": ["skeletons", "rest", "arena"],
		"story": ["Osric dug every grave in Hollowmere.", "Now he digs them for people who are not dead yet.", "\"One for one,\" he croaks. \"That was the price, soldier.\""],
		"outro": ["Osric crumbles. His last words come out with the dirt.", "\"The herb woman hid them in the woods. Ask Mara.\""]},

	{"area": 1, "name": "The Weeping Woods", "parts": ["teach_double", "gaps", "spiders", "rest", "tall_walls", "springs", "bats", "slimes"], "unlock": "double",
		"story": ["A woman made of fog waits at the tree line.", "\"I am Mara. I died hiding your daughter,\" she says.\n\"Take this feather. She said you were too heavy to climb.\""]},
	{"area": 1, "name": "Silk and Bone", "parts": ["spiders", "archers", "rest", "tall_walls", "crumble", "skeletons", "saws", "spiders", "candles"],
		"story": ["Cocoons hang in the branches, child-sized.", "I cut every one open. All of them are empty.\nSomething is using them as bait."]},
	{"area": 1, "name": "The Gallery of Eyes", "old": 5, "parts": ["eyes", "rest", "archers", "tall_walls", "wraiths"],
		"story": ["The trees grow into walls. The walls grow eyes.", "Mara whispers: \"They only see light.\""]},
	{"area": 1, "name": "The Brood Mother", "boss": "brood", "parts": ["spiders", "rest", "arena"],
		"story": ["She has made a nest of twelve little blankets."],
		"outro": ["Under the nest is a mine shaft, and a child's ribbon.", "\"They went down to the diggers,\" says Mara. \"I cannot follow you there.\""]},

	{"area": 2, "name": "The Dry Well", "old": 4, "parts": [], "unlock": "bolt",
		"story": ["The floor gave way and dropped me into the old well.", "My lantern hit the stones and did not break.\nIt leapt. The light has learned to leap."]},
	{"area": 2, "name": "The Sunken Mines", "parts": ["teach_bolt", "rocks", "chargers", "rest", "crystals", "saws", "crumble", "skeletons", "rocks"],
		"story": ["The miners broke into something hollow seven winters ago.", "Their ledger's last line reads:\n\"We have found a bell. It is warm.\""]},
	{"area": 2, "name": "The Deep Shaft", "parts": ["lever", "springs", "crystals", "rest", "fire", "bats", "tall_walls", "rocks", "chargers", "gaps"],
		"story": ["The carts still run by themselves.", "Far below, children are singing the counting song.\nThey stop when they hear my boots."]},
	{"area": 2, "name": "The Foreman", "boss": "foreman", "parts": ["chargers", "rest", "arena"],
		"story": ["The man who raised the bell never stopped working."],
		"outro": ["\"We carried it to the Abbot,\" the Foreman sighs.", "\"He said it could buy back any life. For a price.\""]},

	{"area": 3, "name": "Chapel of the Last Candle", "old": 3, "parts": ["teach_slam", "candles", "rest", "cracked", "wraiths"], "unlock": "slam",
		"story": ["Father Ivo kept candles burning so nothing could climb up.", "His great mace is gone, but the weight of it is still in my arms."]},
	{"area": 3, "name": "The Frozen Nave", "parts": ["cracked", "archers", "rest", "crystals", "rocks", "eyes", "cracked", "saws", "candles", "wraiths"],
		"story": ["It snows indoors.", "The pews are full of people frozen at prayer.\nI know their faces. They turn as I pass."]},
	{"area": 3, "name": "The Bell Tower", "old": 6, "parts": [],
		"story": ["Above the chapel hang three small bells.", "On the wall, in chalk:\n\"LAST the low one. FIRST the high one. The middle waits its turn.\""]},
	{"area": 3, "name": "The Frozen Abbot", "boss": "abbot", "parts": ["wraiths", "rest", "arena"],
		"story": ["\"You knelt here,\" says the Abbot. \"You wept. You signed.\"", "I do not remember. I am afraid that I do."],
		"outro": ["The ice over the altar cracks and I see my own hand print in red.", "I rang the bell. Wren had the fever. I traded every child in Hollowmere for mine."]},

	{"area": 4, "name": "The Ashen Road", "parts": ["teach_veil", "veils", "gauntlet", "rest", "tall_walls", "veils", "fire", "cracked", "crystals", "gauntlet"], "unlock": "veil",
		"story": ["Below the altar the world is red and quiet.", "My shadow steps ahead of me.\n\"You have been half a ghost for seven years,\" it says."]},
	{"area": 4, "name": "The Flight", "old": 7, "parts": ["gaps", "stairs", "crumble", "gaps", "springs", "stairs"], "chase": 46.0,
		"story": ["The bells are answered.", "Something vast is coming up the passage behind me.", "Do not look back."]},
	{"area": 4, "name": "Hall of Echoes", "parts": ["veils", "crystals", "gauntlet", "rest", "cracked", "eyes", "saws", "tall_walls", "rest", "fire", "veils", "gauntlet", "candles"],
		"story": ["Every choice I ever made is down here, still happening.", "At the end of the hall, a small lantern is waiting in a doorway."]},
	{"area": 4, "name": "Beneath", "old": 8, "parts": [], "final": true,
		"story": ["The great bell hangs over a floor of small footprints.", "Before it stands a knight in my armour.\n\"You promised,\" it says, with my mouth.", "Fire. It was always afraid of being seen."]},
]

const PAGES := [
	"\"Papa, the others say you will not come back. I leave my candle in the window so you can find us.\"",
	"\"The bell under the chapel rang three nights. On the fourth morning Tomas's bed was empty.\"",
	"\"We are not asleep. We hear it breathing under the boards. It says it is only collecting what it is owed.\"",
	"\"Osric says the graves are for later. He dug a little one and would not say whose.\"",
	"\"Mara took us into the woods. She says if we are quiet the bell cannot count us.\"",
	"\"The spiders wrap the empty blankets. I think they are lonely too.\"",
	"\"It wears a helmet like Papa's. When it speaks, it uses his voice.\"",
	"\"Mara went back to lead it away. She did not come back the same.\"",
	"\"Papa rang the bell for me. I remember being hot, then being well. Then the others began to go.\"",
	"\"The miners say the bell is warm because somebody is inside it.\"",
	"\"I count us every night. Ten. Nine. Eight. I sing so the little ones do not hear me counting.\"",
	"\"The Foreman cannot stop digging. He says if he stops he will remember his son.\"",
	"\"God forgive me. I let him ring it. A father was weeping, and his child was dying.\" - Fr. Ivo",
	"\"The frozen ones are the people who came looking. They knelt to ask for someone back.\"",
	"\"If you read this, Papa: the big bell is below. It only takes back a life when it is given one.\"",
	"\"The Abbot says nobody is made to ring it. That is the worst part.\"",
	"\"I am not angry. I came down so the others could go up.\"",
	"\"Run, Papa. Not away. Down.\"",
	"\"The thing that looks like you is only the part of you that signed. Do not let it tell you it is all of you.\"",
	"\"I would like to see you once more. That is all I would have bought.\" - Wren",
]


## Extra rooms that make each level long. Each land has its own favourites; rooms
## that need a power only appear once that power has been earned.
const ROOMS := [
	["slimes", "pigs", "ambush", "crates", "cannons", "gaps", "stairs", "skeletons", "ledges", "bridges"],
	["spiders", "bats", "archers", "bombers", "springs", "fans", "pendulum", "pigs", "bridges", "wraiths", "crates"],
	["rocks", "chargers", "saws", "crumble", "cannons", "crushers", "pirates", "ambush", "lever", "ledges"],
	["eyes", "candles", "wraiths", "pendulum", "crushers", "pirates", "bombers", "crumble", "fans", "bridges"],
	["fire", "gauntlet", "saws", "pirates", "crushers", "pendulum", "bombers", "cannons", "chargers", "ambush"],
]
const RUNNING_ROOMS := ["gaps", "stairs", "crumble", "springs", "bridges", "fans", "crates", "flat"]
const POWER_ROOMS := {"double": "tall_walls", "bolt": "crystals", "slam": "cracked", "veil": "veils"}


static func powers_at(index: int) -> Array:
	var out: Array = []
	for i in index + 1:
		if LEVELS[i].has("unlock"):
			out.append(LEVELS[i].unlock)
	return out


## The names of the extra rooms of one level. Always the same for the same level.
static func extra_rooms(index: int, length: int) -> Array:
	var level: Dictionary = LEVELS[index]
	var pool: Array = []
	if level.has("chase"):
		pool = RUNNING_ROOMS.duplicate()
	else:
		pool = ROOMS[level.area].duplicate()
		for power in powers_at(index):
			if POWER_ROOMS.has(power):
				pool.append(POWER_ROOMS[power])
	var rng := RandomNumberGenerator.new()
	rng.seed = 4099 + index * 7919
	var bag: Array = []
	var out: Array = []
	var total := 0
	var last := ""
	while total < length:
		if bag.is_empty():
			bag = pool.duplicate()
		var room: String = bag.pop_at(rng.randi() % bag.size())
		if room == last:
			continue
		last = room
		out.append(room)
		total += PIECES[room][-1].length()
		# Somewhere to breathe, and lamp oil, every few rooms.
		if out.size() % 4 == 3:
			out.append("rest")
			total += PIECES.rest[-1].length()
	out.append("rest")
	return out


static func _piece(name: String) -> Array:
	var piece: Array = PIECES[name].duplicate()
	# Every piece stands on two rows of floor, so the ground stays level.
	if not piece[-2].begins_with("#"):
		piece.append(piece[-1])
	return piece


## Builds the text rows of a level and the x offset of each piece.
static func build(index: int) -> Dictionary:
	var level: Dictionary = LEVELS[index]
	var parts: Array = level.parts.duplicate()
	var pieces: Array = []
	if level.has("boss"):
		# A long road to the arena.
		var road := extra_rooms(index, 340 + index * 8)
		var at := parts.find("arena")
		parts = parts.slice(0, at) + road + parts.slice(at)
	var old: Array = []
	if level.has("old"):
		old = Story.CHAPTERS[level.old].map.duplicate()
	# The climbs and the last chamber come at the end of their road.
	var enclosed: bool = not old.is_empty() and old[0].begins_with("#")
	if enclosed:
		for name in extra_rooms(index, 480 + index * 12):
			pieces.append(_piece(name))
		# Cut a doorway into the left wall, and give it the same floor as the road.
		if old[-2].begins_with("# "):
			old.append(old[-1])
		for y in range(old.size() - 5, old.size() - 2):
			old[y] = " " + old[y].substr(1)
		pieces.append(old)
		for name in parts:
			pieces.append(_piece(name))
	else:
		if not old.is_empty():
			pieces.append(old)
		for name in parts:
			pieces.append(_piece(name))
		if not level.has("boss"):
			for name in extra_rooms(index, (560 if level.has("chase") else 450 + index * 14)):
				pieces.append(_piece(name))
	return join(pieces)


static func join(pieces: Array) -> Dictionary:
	var height := 13
	for piece in pieces:
		height = maxi(height, piece.size())
	var rows: Array[String] = []
	for y in height:
		rows.append("")
	var offsets: Array[int] = []
	for i in pieces.size():
		var piece: Array = pieces[i]
		var width := 0
		for line in piece:
			width = maxi(width, line.length())
		offsets.append(rows[0].length())
		for y in height:
			var src := y - (height - piece.size())
			var line: String = piece[src] if src >= 0 else ""
			line = line.rpad(width, "#" if y >= height - 2 and pieces.size() > 1 else " ")
			# Only the first piece keeps the start, only the last keeps the exit.
			if i > 0:
				line = line.replace("P", " ")
			if i < pieces.size() - 1:
				line = line.replace("E", " ")
			rows[y] += line
	# Make sure there is a start and an exit.
	var all := "".join(rows)
	var floor_row := height - 3
	if not all.contains("P"):
		rows[floor_row] = rows[floor_row].substr(0, 1) + "P" + rows[floor_row].substr(2)
	if not all.contains("E"):
		var w := rows[floor_row].length()
		rows[floor_row] = rows[floor_row].substr(0, w - 2) + "E" + rows[floor_row].substr(w - 1)
	return {"rows": rows, "offsets": offsets}
