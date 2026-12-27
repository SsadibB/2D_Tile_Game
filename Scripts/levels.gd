extends RefCounted
## The ten realms of Dawnbrand: story, maps, enemies and puzzles.
##
## Coordinates are tiles. The floor surface is row 11, so anything standing on
## the ground is placed at y = 10.
## Cells:  # ground   = bridge   ^ spikes   w water/lava   X cracked (slam)
##         V thorns (Sunfire)   R red block   U blue block

const H := 14
const POWERS := ["sword", "dash", "wings", "fire", "slam"]
const POWER_INFO := {
	"sword": ["DAWNBRAND", "J or left click to slash. Hold W to slash upward."],
	"dash": ["GALE DASH", "K or SHIFT to dash. It passes through enemies."],
	"wings": ["SKY WINGS", "Press jump again in mid-air."],
	"fire": ["SUNFIRE", "L or right click throws fire. It lights torches and burns thorns."],
	"slam": ["STAR SLAM", "In mid-air hold S and press J. It breaks cracked stone."],
}
const SYMBOLS := ["SUN", "MOON", "STAR", "LEAF"]

const PROLOGUE := [
	["", "Ninety days ago the sun over Aurelia went out."],
	["", "A king with no face took it, and took the children who were born in daylight."],
	["", "Liora was one of them."],
	["KAEL", "She is my little sister. I promised her I would never let go of her hand."],
	["KAEL", "They say a sword sleeps in the Greenwood. A sword that remembers the sun."],
]
const ENDING := [
	["UMBRA", "Strike, then. It is what I did, three hundred years ago..."],
	["SOL", "Kael. Look at his hands. He holds them the way you do."],
	["KAEL", "He was a wielder. He beat the last shadow and kept the sun to guard it."],
	["UMBRA", "I was afraid it would be taken again. I held it so tightly it went dark."],
	["KAEL", "Then let go."],
	["", "The crown cracks. Light pours out of it like water over a dam."],
	["LIORA", "You did not let go of my hand. Not really. I could feel you the whole way."],
	["SOL", "My work is done. Put me back in the stone, friend."],
]
const ENDING_PLAIN := [
	["", "DAWN RETURNS TO AURELIA."],
	["", "But some sun shards are still lost, and the mornings are pale.\nFind all 30 shards to see the true ending."],
]
const ENDING_TRUE := [
	["", "With all thirty shards the sun is whole again."],
	["UMBRA", "...It is warm. I had forgotten that it was warm."],
	["", "The old wielder walks out into the morning beside you.\n\nTHE TRUE DAWN.  Thank you for playing."],
]


# ------------------------------------------------------------ builder

static func _new(width: int, title: String, theme: String) -> Dictionary:
	var rows: Array = []
	for y in H:
		rows.append(".".repeat(width))
	var lv := {"title": title, "theme": theme, "w": width, "h": H, "rows": rows,
		"items": [], "gates": {}, "puzzles": {}, "intro": []}
	_fill(lv, 0, 11, width, 3, "#")
	return lv


static func _fill(lv: Dictionary, x: int, y: int, w: int, h: int, ch: String) -> void:
	for j in range(y, mini(y + h, H)):
		var row: String = lv.rows[j]
		for i in range(maxi(x, 0), mini(x + w, lv.w)):
			row[i] = ch
		lv.rows[j] = row


static func _put(lv: Dictionary, t: String, x: int, y: int, extra := {}) -> void:
	var item := {"t": t, "x": x, "y": y}
	item.merge(extra)
	lv.items.append(item)


static func _coins(lv: Dictionary, x: int, y: int, count: int) -> void:
	for i in count:
		_put(lv, "coin", x + i, y)


## A barrier from the sky to the floor, opened by the puzzle of the same name.
static func _gate(lv: Dictionary, id: String, x: int, type: String, hint: String, extra := {}) -> void:
	lv.gates[id] = {"x": x, "y0": 0, "y1": 10}
	var p := {"type": type, "hint": hint, "x": x}
	p.merge(extra)
	lv.puzzles[id] = p


## Parts of a puzzle placed in a row: levers, crystals, runes, dials, torches.
static func _parts(lv: Dictionary, t: String, group: String, spots: Array) -> void:
	for i in spots.size():
		_put(lv, t, spots[i].x, spots[i].y, {"group": group, "idx": i})


static func _sign(lv: Dictionary, x: int, text: String, y := 10) -> void:
	_put(lv, "sign", x, y, {"text": text})


static func count() -> int:
	return 10


static func build(i: int) -> Dictionary:
	return [_greenwood, _sands, _amber, _depths, _frost, _gardens, _dunes, _caverns, _sky, _keep][i].call()


# ------------------------------------------------------------ 1

static func _greenwood() -> Dictionary:
	var lv := _new(132, "Whispering Greenwood", "green")
	lv.goal = "Wake Dawnbrand and cross the forest."
	lv.intro = [["KAEL", "The Greenwood. Father used to say the birds here never stop singing."], ["KAEL", "I do not hear a single one."]]
	_put(lv, "npc", 6, 10, {"lines": [["HERMIT", "So someone finally came. The sword is just ahead, boy."], ["HERMIT", "The forest keeps three doors shut. It does not test your arm. It tests your head."], ["HERMIT", "Stuck? Press H for a hint. Made a mess? Press R to rewind."]]})
	_put(lv, "shrine", 13, 10, {"power": "sword", "lines": [["SOL", "...Mm. Morning already? No. Still dark."], ["KAEL", "The sword is talking."], ["SOL", "The sword is Sol, thank you. You want your sister back and I want my sun back."], ["SOL", "Swing me. Gently at first. Then not gently at all."]]})
	_sign(lv, 3, "A/D move, SPACE jump, E read and use.")
	_coins(lv, 17, 9, 4)
	_put(lv, "slime", 23, 10)
	_fill(lv, 26, 9, 4, 1, "=")
	_coins(lv, 26, 8, 4)
	_fill(lv, 30, 7, 3, 1, "=")
	_put(lv, "shard", 31, 6)
	_put(lv, "slime", 33, 10)
	_fill(lv, 36, 11, 3, 3, "w")
	_coins(lv, 36, 8, 3)
	_put(lv, "checkpoint", 41, 10)

	_sign(lv, 43, "THE FIRST DOOR\nA door stays open only while something heavy remembers to hold it.")
	_put(lv, "crate", 46, 10)
	_put(lv, "plate", 52, 10, {"group": "a"})
	_gate(lv, "a", 56, "plates", "Stand left of the crate and walk into it until it rests on the stone plate.")

	_put(lv, "checkpoint", 59, 10)
	_sign(lv, 61, "THE SECOND DOOR\n'By day the SUN wakes, the MOON sleeps,\nand the SUN wakes again.'")
	_fill(lv, 66, 9, 4, 1, "=")
	_parts(lv, "lever", "b", [Vector2i(64, 10), Vector2i(68, 8), Vector2i(73, 10)])
	_gate(lv, "b", 77, "levers", "Read the rhyme as the three levers from left to right: on, off, on.", {"target": [true, false, true]})

	_put(lv, "checkpoint", 80, 10)
	_put(lv, "slime", 85, 10)
	_put(lv, "bat", 89, 7)
	_fill(lv, 91, 11, 3, 3, "w")
	_fill(lv, 95, 9, 3, 1, "=")
	_fill(lv, 99, 7, 3, 1, "=")
	_fill(lv, 103, 5, 3, 1, "=")
	_put(lv, "shard", 104, 4)
	_coins(lv, 99, 6, 3)
	_put(lv, "spitter", 101, 10)
	_put(lv, "chest", 96, 8)
	_put(lv, "fruit", 105, 10)

	_put(lv, "checkpoint", 108, 10)
	_sign(lv, 110, "THE THIRD DOOR\n'The leaf grew first. The flame came for it.\nThe rain came last of all.'")
	_parts(lv, "crystal", "c", [Vector2i(113, 10), Vector2i(116, 10), Vector2i(119, 10)])
	lv.crystal_colors = {"c": ["r", "e", "b"]}
	_gate(lv, "c", 123, "sequence", "Strike with your sword in this order: green (leaf), red (flame), blue (rain).", {"order": [1, 0, 2]})
	_put(lv, "shard", 122, 6)
	_fill(lv, 120, 9, 3, 1, "=")
	_fill(lv, 121, 7, 2, 1, "=")
	_put(lv, "exit", 128, 10)
	return lv


# ------------------------------------------------------------ 2

static func _sands() -> Dictionary:
	var lv := _new(140, "Sunscar Sands", "sand")
	lv.goal = "Cross the quicksand and wake the old bells."
	lv.intro = [["SOL", "These sands used to burn your feet. Now they are cold."], ["KAEL", "Something moved under that dune."]]
	_put(lv, "shrine", 7, 10, {"power": "dash", "lines": [["SOL", "A Warden's spirit, still waiting. Take its gift."], ["SOL", "Jump first, THEN dash, and no pit this wide will stop you."]]})
	_fill(lv, 16, 11, 5, 3, "w")
	_coins(lv, 16, 7, 5)
	_put(lv, "slime_p", 25, 10)
	_put(lv, "bat", 27, 6)
	_put(lv, "checkpoint", 29, 10)

	_sign(lv, 30, "Strike the orb. What was solid is air, and what was air is solid.")
	_fill(lv, 34, 11, 16, 3, "w")
	_fill(lv, 41, 11, 2, 3, "#")
	_fill(lv, 34, 11, 7, 1, "R")
	_fill(lv, 43, 11, 7, 1, "U")
	_put(lv, "orb", 32, 10)
	_put(lv, "orb", 42, 9)
	_coins(lv, 35, 9, 5)
	_coins(lv, 44, 9, 5)
	_fill(lv, 36, 9, 3, 1, "U")
	_fill(lv, 37, 7, 3, 1, "=")
	_put(lv, "shard", 38, 6)

	_put(lv, "checkpoint", 53, 10)
	_put(lv, "husk", 58, 10)
	_put(lv, "fruit", 61, 10)
	_put(lv, "checkpoint", 63, 10)
	_put(lv, "bell", 65, 10, {"group": "a"})
	_sign(lv, 67, "THE BELLS OF THE DEAD\nRing the great bell with E and listen.\nThen answer with your sword.")
	_parts(lv, "crystal", "a", [Vector2i(70, 10), Vector2i(73, 10), Vector2i(76, 10), Vector2i(79, 10)])
	lv.crystal_colors = {"a": ["r", "y", "e", "b"]}
	_gate(lv, "a", 83, "sequence", "Ring the bell (E). Counting stones from the left as 1-4, the song is 3, 1, 4, 2.", {"order": [2, 0, 3, 1]})

	_put(lv, "checkpoint", 86, 10)
	_fill(lv, 90, 11, 5, 1, "^")
	_fill(lv, 90, 8, 1, 1, "=")
	_coins(lv, 90, 6, 5)
	_put(lv, "husk", 99, 10)
	_put(lv, "spitter", 102, 10)
	_fill(lv, 96, 9, 3, 1, "=")
	_fill(lv, 100, 7, 3, 1, "=")
	_put(lv, "shard", 101, 6)
	_put(lv, "chest", 102, 6)

	_put(lv, "checkpoint", 105, 10)
	_sign(lv, 106, "TWIN SEALS\nTwo stones, two weights, one door.")
	_put(lv, "plate", 109, 10, {"group": "b"})
	_put(lv, "crate", 113, 10)
	_put(lv, "crate", 118, 10)
	_put(lv, "plate", 123, 10, {"group": "b"})
	_gate(lv, "b", 127, "plates", "Hop between the crates. Push the left one left and the right one right.")
	_put(lv, "shard", 115, 8)
	_fill(lv, 114, 9, 3, 1, "=")
	_put(lv, "bat", 120, 6)
	_put(lv, "exit", 135, 10)
	return lv


# ------------------------------------------------------------ 3

static func _amber() -> Dictionary:
	var lv := _new(144, "Amber Hollow", "amber")
	lv.goal = "Light the runes, turn the dials, end the Slime King."
	lv.intro = [["KAEL", "Mushrooms taller than our house..."], ["SOL", "And something very fat living among them. I can smell it. I do not have a nose."]]
	_put(lv, "shrine", 7, 10, {"power": "wings", "lines": [["SOL", "The second Warden. It gives you the sky."], ["SOL", "Jump, then jump again while you fall."]]})
	_fill(lv, 13, 7, 3, 4, "#")
	_coins(lv, 13, 5, 3)
	_fill(lv, 19, 5, 3, 1, "=")
	_put(lv, "shard", 20, 4)
	_fill(lv, 18, 11, 5, 3, "w")
	_put(lv, "slime", 26, 10)
	_put(lv, "slime_p", 30, 10)
	_put(lv, "checkpoint", 33, 10)

	_sign(lv, 35, "THE SLEEPING RUNES\nStrike one and its neighbours stir with it.\nWake all five.")
	_parts(lv, "rune", "a", [Vector2i(38, 10), Vector2i(41, 10), Vector2i(44, 10), Vector2i(47, 10), Vector2i(50, 10)])
	_gate(lv, "a", 55, "runes", "Numbering runes 1-5 from the left, strike 1, then 3, then 4. Each once.", {"presses": [0, 2, 3]})

	_put(lv, "checkpoint", 58, 10)
	_fill(lv, 61, 7, 2, 4, "#")
	_put(lv, "spitter", 62, 6)
	_fill(lv, 66, 11, 9, 3, "w")
	_fill(lv, 69, 8, 2, 1, "=")
	_coins(lv, 68, 6, 4)
	_put(lv, "bat", 72, 5)
	_put(lv, "husk", 79, 10)
	_fill(lv, 75, 5, 3, 1, "=")
	_put(lv, "chest", 76, 4)

	_put(lv, "checkpoint", 83, 10)
	_sign(lv, 85, "THE THREE FACES\n'First, what rules the night. Second, what wishes are made on.\nLast, what falls in autumn.'")
	_parts(lv, "dial", "b", [Vector2i(88, 10), Vector2i(91, 10), Vector2i(94, 10)])
	_gate(lv, "b", 98, "dials", "Strike each dial until they read MOON, STAR, LEAF from left to right.", {"target": [1, 2, 3]})
	_fill(lv, 87, 7, 9, 1, "=")
	_coins(lv, 88, 6, 7)
	_put(lv, "shard", 96, 3)
	_fill(lv, 94, 4, 2, 1, "=")

	_put(lv, "checkpoint", 101, 10)
	_put(lv, "fruit", 103, 10)
	_put(lv, "trigger", 107, 10, {"lines": [["KING SLIME", "BLORP. TINY SWORD MAN. KING IS HUNGRY."], ["SOL", "Strike when it lands. Jump the shockwaves."]]})
	_fill(lv, 110, 7, 4, 1, "=")
	_fill(lv, 126, 7, 4, 1, "=")
	_put(lv, "king_slime", 122, 10, {"group": "boss"})
	_gate(lv, "boss", 134, "kill", "Jump over the shockwaves, then punish the King while it rests.")
	_put(lv, "exit", 140, 10)
	return lv


# ------------------------------------------------------------ 4

static func _depths() -> Dictionary:
	var lv := _new(146, "Ember Depths", "lava")
	lv.goal = "Bring fire back to the deep."
	lv.intro = [["KAEL", "The only light down here is the lava."], ["LIORA", "...Kael? It is so dark. There are others here with me..."], ["KAEL", "Liora! Hold on!"]]
	_put(lv, "shrine", 7, 10, {"power": "fire", "lines": [["SOL", "Now THIS I missed. Fire."], ["SOL", "It costs energy. Hitting things with me gives it back."]]})
	_fill(lv, 13, 4, 2, 7, "V")
	_sign(lv, 10, "Thorns fear only fire. Press L.")
	_put(lv, "wraith", 21, 7)
	_fill(lv, 24, 11, 5, 3, "w")
	_coins(lv, 24, 7, 5)
	_put(lv, "spitter", 32, 10)
	_put(lv, "checkpoint", 35, 10)

	_sign(lv, 37, "THE FOUR BEACONS\nOne flame fades quickly. Four together never die.")
	_parts(lv, "torch", "a", [Vector2i(40, 10), Vector2i(46, 8), Vector2i(52, 6), Vector2i(58, 10)])
	_fill(lv, 43, 9, 5, 1, "=")
	_fill(lv, 49, 7, 5, 1, "=")
	_gate(lv, "a", 63, "torches", "Light them left to right without stopping. Jump so the fire flies level with each beacon.", {"time": 14.0})

	_put(lv, "checkpoint", 66, 10)
	_put(lv, "husk", 72, 10)
	_fill(lv, 76, 11, 14, 3, "w")
	_fill(lv, 79, 9, 2, 1, "=")
	_fill(lv, 84, 8, 2, 1, "=")
	_fill(lv, 88, 9, 1, 1, "=")
	_put(lv, "bat", 82, 5)
	_put(lv, "shard", 84, 4)
	_coins(lv, 79, 7, 2)

	_put(lv, "checkpoint", 92, 10)
	_sign(lv, 94, "THE CHAINED LEVERS\nEach lever drags its neighbours with it.\nRaise all four.")
	_parts(lv, "lever", "b", [Vector2i(97, 10), Vector2i(100, 10), Vector2i(103, 10), Vector2i(106, 10)])
	_gate(lv, "b", 110, "levers", "Numbering levers 1-4 from the left, pull 2, then 4, then 1. Or experiment: order never matters.",
		{"target": [true, true, true, true], "linked": true, "start": [true, true, true, true], "scramble": [1, 3, 0]})
	_put(lv, "chest", 101, 7)
	_fill(lv, 100, 8, 3, 1, "=")

	_put(lv, "checkpoint", 113, 10)
	_put(lv, "wraith", 119, 6)
	_put(lv, "husk", 122, 10)
	_put(lv, "spitter", 128, 10)
	_fill(lv, 116, 7, 3, 1, "=")
	_fill(lv, 120, 4, 3, 1, "=")
	_put(lv, "shard", 121, 3)
	_fill(lv, 131, 8, 1, 3, "V")
	_put(lv, "shard", 134, 7)
	_fill(lv, 133, 8, 3, 1, "=")
	_put(lv, "fruit", 136, 10)
	_put(lv, "exit", 142, 10)
	return lv


# ------------------------------------------------------------ 5

static func _frost() -> Dictionary:
	var lv := _new(146, "Frostspire Peaks", "ice")
	lv.goal = "Break the ice, find the key, sing the star song."
	lv.intro = [["SOL", "Mind your feet. The ice has opinions."], ["KAEL", "The shadow king's tower. I can see it from here."]]
	_put(lv, "shrine", 7, 10, {"power": "slam", "lines": [["SOL", "The last Warden. Heavy fellow."], ["SOL", "Leap, hold DOWN and strike. Come down like a falling star."]]})
	_put(lv, "slime", 13, 10)
	_fill(lv, 17, 11, 5, 3, "w")
	_put(lv, "bat", 19, 6)
	_put(lv, "checkpoint", 25, 10)

	_sign(lv, 27, "The key sleeps under thin ice. Cracks show where.")
	_fill(lv, 33, 11, 3, 1, "X")
	_fill(lv, 31, 12, 8, 1, ".")
	_put(lv, "key", 38, 12)
	_coins(lv, 31, 12, 5)
	_put(lv, "shard", 31, 12)
	_put(lv, "door", 43, 10)
	_put(lv, "husk", 41, 10)

	_put(lv, "checkpoint", 47, 10)
	_sign(lv, 49, "THE STAR SONG\n'The middle star rose first, then the eastern,\nthen the western.' Only a falling star can wake them.")
	_parts(lv, "pad", "a", [Vector2i(52, 10), Vector2i(57, 10), Vector2i(62, 10)])
	_gate(lv, "a", 67, "sequence", "Slam the pads in this order: middle, right, left.", {"order": [1, 2, 0]})
	_put(lv, "wraith", 58, 5)

	_put(lv, "checkpoint", 70, 10)
	_fill(lv, 74, 11, 18, 3, "w")
	_put(lv, "orb", 72, 10)
	_fill(lv, 74, 9, 4, 1, "R")
	_fill(lv, 80, 8, 4, 1, "U")
	_fill(lv, 86, 9, 4, 1, "R")
	_put(lv, "orb", 76, 6)
	_put(lv, "orb", 82, 5)
	_coins(lv, 80, 6, 4)
	_put(lv, "shard", 88, 4)
	_fill(lv, 87, 6, 3, 1, "=")

	_put(lv, "checkpoint", 94, 10)
	_sign(lv, 96, "THE FROZEN RUNES\nSix sleep. Wake them all.")
	_parts(lv, "rune", "b", [Vector2i(99, 10), Vector2i(102, 10), Vector2i(105, 10), Vector2i(108, 10), Vector2i(111, 10), Vector2i(114, 10)])
	_gate(lv, "b", 118, "runes", "Numbering runes 1-6, strike 2, 3 and 6 once each.", {"presses": [1, 2, 5]})

	_put(lv, "checkpoint", 121, 10)
	_put(lv, "husk", 125, 10)
	_put(lv, "husk", 131, 10)
	_put(lv, "wraith", 128, 5)
	_fill(lv, 127, 7, 4, 1, "=")
	_put(lv, "chest", 129, 6)
	_put(lv, "fruit", 135, 10)
	_put(lv, "shard", 137, 6)
	_fill(lv, 136, 8, 3, 1, "=")
	_put(lv, "exit", 142, 10)
	return lv


# ------------------------------------------------------------ shared set pieces

## A quicksand pit with one orb on each side of a middle pillar.
static func _twin_bridge(lv: Dictionary, x: int) -> void:
	_fill(lv, x, 11, 16, 3, "w")
	_fill(lv, x + 7, 11, 2, 3, "#")
	_fill(lv, x, 11, 7, 1, "R")
	_fill(lv, x + 9, 11, 7, 1, "U")
	_put(lv, "orb", x - 2, 10)
	_put(lv, "orb", x + 8, 9)
	_coins(lv, x + 1, 9, 5)
	_coins(lv, x + 10, 9, 5)
	_fill(lv, x + 2, 9, 3, 1, "U")
	_fill(lv, x + 3, 7, 3, 1, "=")
	_put(lv, "shard", x + 4, 6)


## A wide drop crossed by striking orbs in mid-leap.
static func _star_bridge(lv: Dictionary, x: int) -> void:
	_fill(lv, x, 11, 18, 3, "w")
	_put(lv, "orb", x - 2, 10)
	_fill(lv, x, 9, 4, 1, "R")
	_fill(lv, x + 6, 8, 4, 1, "U")
	_fill(lv, x + 12, 9, 4, 1, "R")
	_put(lv, "orb", x + 2, 6)
	_put(lv, "orb", x + 8, 5)
	_coins(lv, x + 6, 6, 4)
	_put(lv, "shard", x + 14, 4)
	_fill(lv, x + 13, 6, 3, 1, "=")


## A hollow under cracked floor. Holds a key or a treasure, and a shard.
static func _vault(lv: Dictionary, x: int, prize: String) -> void:
	_fill(lv, x + 2, 11, 3, 1, "X")
	_fill(lv, x, 12, 8, 1, ".")
	_put(lv, prize, x + 7, 12)
	_coins(lv, x + 1, 12, 5)
	_put(lv, "shard", x, 12)


## Four beacons that climb two ledges and come down again.
static func _beacons(lv: Dictionary, x: int, group: String) -> void:
	_parts(lv, "torch", group, [Vector2i(x, 10), Vector2i(x + 6, 8), Vector2i(x + 12, 6), Vector2i(x + 18, 10)])
	_fill(lv, x + 3, 9, 5, 1, "=")
	_fill(lv, x + 9, 7, 5, 1, "=")


static func _row(x: int, count: int, gap := 3) -> Array:
	var spots: Array = []
	for i in count:
		spots.append(Vector2i(x + i * gap, 10))
	return spots


# ------------------------------------------------------------ 6

static func _gardens() -> Dictionary:
	var lv := _new(150, "Sunken Gardens", "swamp")
	lv.goal = "Wade through the drowned gardens."
	lv.intro = [["SOL", "The queen's gardens. They sank the night the sun went out."], ["LIORA", "Kael... I can hear water. Are you near water?"], ["KAEL", "I'm coming. Keep talking to me."]]
	_put(lv, "fruit", 6, 10)
	_fill(lv, 12, 11, 4, 3, "w")
	_coins(lv, 12, 7, 4)
	_put(lv, "slime", 20, 10)
	_put(lv, "slime_p", 24, 10)
	_put(lv, "checkpoint", 28, 10)

	_sign(lv, 30, "THE GARDENER'S RULE\n'The first and last stand tall.\nThe two between them bow.'")
	_parts(lv, "lever", "a", _row(33, 4, 4))
	_gate(lv, "a", 49, "levers", "Levers from the left: up, down, down, up.", {"target": [true, false, false, true]})

	_put(lv, "checkpoint", 52, 10)
	_fill(lv, 55, 4, 2, 7, "V")
	_put(lv, "spitter", 61, 10)
	_fill(lv, 64, 11, 12, 3, "w")
	_fill(lv, 67, 9, 2, 1, "=")
	_fill(lv, 72, 8, 2, 1, "=")
	_put(lv, "bat", 70, 5)
	_put(lv, "shard", 72, 4)
	_put(lv, "husk", 80, 10)

	_put(lv, "checkpoint", 84, 10)
	_sign(lv, 86, "THE LILY STONES\nStir one, stir its neighbours.")
	_parts(lv, "rune", "b", _row(89, 5))
	_gate(lv, "b", 105, "runes", "Strike runes 2 and 5 once each.", {"presses": [1, 4]})

	_put(lv, "checkpoint", 108, 10)
	_put(lv, "crate", 112, 10)
	_put(lv, "plate", 119, 10, {"group": "c"})
	_put(lv, "husk", 116, 6)
	_fill(lv, 114, 7, 5, 1, "=")
	_put(lv, "chest", 118, 6)
	_gate(lv, "c", 124, "plates", "Push the crate right, onto the stone plate.")
	_put(lv, "wraith", 130, 6)
	_put(lv, "shard", 134, 7)
	_fill(lv, 133, 8, 3, 1, "=")
	_put(lv, "exit", 145, 10)
	return lv


# ------------------------------------------------------------ 7

static func _dunes() -> Dictionary:
	var lv := _new(160, "Clockwork Dunes", "dusk")
	lv.goal = "Set the old machine turning."
	lv.intro = [["KAEL", "Gears under the sand. Who built all this?"], ["SOL", "Wielders before you. They tried to make a second sun. It did not take."]]
	_fill(lv, 10, 11, 5, 1, "^")
	_coins(lv, 10, 7, 5)
	_put(lv, "husk", 19, 10)
	_put(lv, "bat", 22, 6)
	_put(lv, "checkpoint", 26, 10)

	_sign(lv, 28, "THE FOUR HOURS\n'Dawn is the sun, then falls the leaf,\nthen comes the moon, and last a star.'")
	_parts(lv, "dial", "a", _row(31, 4, 4))
	_gate(lv, "a", 47, "dials", "Dials from the left: SUN, LEAF, MOON, STAR.", {"target": [0, 3, 1, 2]})

	_put(lv, "checkpoint", 50, 10)
	_twin_bridge(lv, 56)
	_put(lv, "checkpoint", 75, 10)
	_put(lv, "spitter", 78, 10)

	_sign(lv, 81, "THE ENGINE FIRES\nFour flames, one breath.")
	_beacons(lv, 84, "b")
	_gate(lv, "b", 107, "torches", "Light them left to right, jumping so the fire flies level.", {"time": 12.0})

	_put(lv, "checkpoint", 110, 10)
	_put(lv, "husk", 114, 10)
	_sign(lv, 117, "THE LINKED GEARS\nEvery lever drags its neighbours.\nRaise all five.")
	_parts(lv, "lever", "c", _row(120, 5))
	_gate(lv, "c", 136, "levers", "Pull levers 1, 3 and 4 once each.",
		{"target": [true, true, true, true, true], "linked": true, "start": [true, true, true, true, true], "scramble": [0, 2, 3]})

	_put(lv, "checkpoint", 139, 10)
	_put(lv, "fruit", 141, 10)
	_put(lv, "wraith", 146, 6)
	_put(lv, "shard", 148, 7)
	_fill(lv, 147, 8, 3, 1, "=")
	_put(lv, "shard", 17, 4)
	_fill(lv, 16, 7, 3, 1, "=")
	_put(lv, "exit", 155, 10)
	return lv


# ------------------------------------------------------------ 8

static func _caverns() -> Dictionary:
	var lv := _new(156, "Crystal Caverns", "cave")
	lv.goal = "Find the key below and answer the singing stones."
	lv.intro = [["SOL", "Listen. The stone here remembers songs."], ["LIORA", "The king sings at night, Kael. It is always the same sad tune."]]
	_put(lv, "wraith", 14, 6)
	_put(lv, "slime_p", 18, 10)
	_put(lv, "checkpoint", 23, 10)

	_sign(lv, 25, "Something glitters under the thin stone.")
	_vault(lv, 29, "key")
	_put(lv, "husk", 41, 10)
	_put(lv, "door", 45, 10)

	_put(lv, "checkpoint", 49, 10)
	_sign(lv, 51, "THE SAD TUNE\nRing the bell and listen.\nThen answer with your sword.")
	_put(lv, "bell", 54, 10, {"group": "a"})
	_parts(lv, "crystal", "a", _row(57, 5))
	lv.crystal_colors = {"a": ["b", "p", "e", "y", "r"]}
	_gate(lv, "a", 73, "sequence", "Stones 1-5 from the left: 2, 5, 3, 1, 4.", {"order": [1, 4, 2, 0, 3]})

	_put(lv, "checkpoint", 76, 10)
	_fill(lv, 79, 11, 4, 3, "w")
	_put(lv, "bat", 81, 6)
	_put(lv, "spitter", 87, 10)
	_put(lv, "husk", 92, 10)
	_fill(lv, 89, 7, 4, 1, "=")
	_put(lv, "chest", 90, 6)

	_put(lv, "checkpoint", 96, 10)
	_sign(lv, 98, "THE FOUR FALLEN STARS\n'Outer before inner, right before left.'\nOnly a falling star wakes them.")
	_parts(lv, "pad", "b", _row(101, 4, 5))
	_gate(lv, "b", 120, "sequence", "Slam the pads numbered 4, 1, 3, 2.", {"order": [3, 0, 2, 1]})
	_put(lv, "shard", 109, 5)
	_fill(lv, 107, 6, 5, 1, "=")

	_put(lv, "checkpoint", 123, 10)
	_sign(lv, 125, "THE SEVEN SLEEPERS")
	_parts(lv, "rune", "c", _row(128, 6))
	_gate(lv, "c", 147, "runes", "Strike runes 1, 4 and 5 once each.", {"presses": [0, 3, 4]})
	_put(lv, "shard", 149, 7)
	_fill(lv, 148, 8, 3, 1, "=")
	_put(lv, "exit", 153, 10)
	return lv


# ------------------------------------------------------------ 9

static func _sky() -> Dictionary:
	var lv := _new(164, "Skyward Ruins", "cloud")
	lv.goal = "Climb the sky road to the king's door."
	lv.intro = [["KAEL", "Nothing under us but cloud."], ["SOL", "Past these ruins is the Keep. Everything you have learned, use it now."]]
	_fill(lv, 9, 11, 14, 3, "w")
	_fill(lv, 12, 9, 2, 1, "=")
	_fill(lv, 17, 8, 2, 1, "=")
	_put(lv, "bat", 15, 5)
	_coins(lv, 17, 6, 2)
	_put(lv, "shard", 17, 3)
	_put(lv, "checkpoint", 26, 10)

	_put(lv, "orb", 29, 10)
	_star_bridge(lv, 31)
	_put(lv, "checkpoint", 52, 10)

	_sign(lv, 54, "THE GUARD OF THE SKY\nThe door opens when no guard stands.")
	_put(lv, "husk", 62, 10, {"group": "a"})
	_put(lv, "husk", 70, 10, {"group": "a"})
	_put(lv, "wraith", 66, 6, {"group": "a"})
	_put(lv, "spitter", 74, 10, {"group": "a"})
	_fill(lv, 59, 7, 4, 1, "=")
	_fill(lv, 71, 7, 4, 1, "=")
	_put(lv, "fruit", 60, 6)
	_gate(lv, "a", 79, "arena", "Defeat every guard before the gate. Dash behind the shielded ones.")

	_put(lv, "checkpoint", 82, 10)
	_sign(lv, 84, "THE SKY BEACONS\nThe wind is quick to put them out.")
	_beacons(lv, 87, "b")
	_gate(lv, "b", 110, "torches", "Light them left to right without stopping.", {"time": 11.0})

	_put(lv, "checkpoint", 113, 10)
	_vault(lv, 115, "chest")
	_put(lv, "wraith", 127, 6)
	_sign(lv, 129, "THE LAST SEAL\n'Moon, moon's friend the star,\nthen sun, then sun again.'")
	_parts(lv, "dial", "c", _row(132, 4, 4))
	_gate(lv, "c", 149, "dials", "Dials from the left: MOON, STAR, SUN, SUN.", {"target": [1, 2, 0, 0]})
	_put(lv, "checkpoint", 152, 10)
	_put(lv, "exit", 160, 10)
	return lv


# ------------------------------------------------------------ 10

static func _keep() -> Dictionary:
	var lv := _new(150, "The Umbral Keep", "keep")
	lv.goal = "Use everything you have learned. Face the king."
	lv.intro = [["UMBRA", "Little wielder. You carry my old sword."], ["SOL", "...No. That voice."], ["KAEL", "Give me back my sister."]]
	_fill(lv, 9, 11, 6, 1, "^")
	_fill(lv, 11, 8, 2, 1, "=")
	_put(lv, "husk", 19, 10)
	_fill(lv, 23, 3, 2, 8, "V")
	_put(lv, "wraith", 29, 6)
	_put(lv, "checkpoint", 30, 10)

	_sign(lv, 32, "THE KING'S MEMORY\nRing the bell. Five voices. Do not forget one.")
	_put(lv, "bell", 34, 10, {"group": "a"})
	_parts(lv, "crystal", "a", [Vector2i(37, 10), Vector2i(40, 10), Vector2i(43, 10), Vector2i(46, 10), Vector2i(49, 10)])
	lv.crystal_colors = {"a": ["r", "y", "e", "b", "p"]}
	_gate(lv, "a", 53, "sequence", "Stones 1-5 from the left: 4, 2, 5, 1, 3.", {"order": [3, 1, 4, 0, 2]})

	_put(lv, "checkpoint", 56, 10)
	_fill(lv, 60, 11, 14, 3, "w")
	_put(lv, "orb", 58, 10)
	_fill(lv, 60, 9, 3, 1, "R")
	_fill(lv, 66, 8, 3, 1, "U")
	_fill(lv, 71, 9, 2, 1, "R")
	_put(lv, "orb", 62, 6)
	_put(lv, "orb", 68, 5)
	_put(lv, "shard", 67, 3)
	_put(lv, "bat", 65, 4)

	_put(lv, "checkpoint", 76, 10)
	_sign(lv, 78, "THE LAST BEACONS\nThe tower breathes out every flame. Be quick.")
	_parts(lv, "torch", "b", [Vector2i(81, 10), Vector2i(87, 6), Vector2i(93, 10)])
	_fill(lv, 84, 9, 2, 1, "=")
	_fill(lv, 86, 7, 4, 1, "=")
	_gate(lv, "b", 97, "torches", "Climb with Sky Wings, throw fire at the high beacon, then drop to the last.", {"time": 9.0})
	_put(lv, "shard", 91, 3)
	_fill(lv, 90, 4, 3, 1, "=")

	_put(lv, "checkpoint", 100, 10)
	_fill(lv, 104, 11, 3, 1, "X")
	_fill(lv, 102, 12, 7, 1, ".")
	_put(lv, "shard", 108, 12)
	_put(lv, "chest", 102, 12)
	_put(lv, "fruit", 110, 10)
	_put(lv, "fruit", 111, 10)
	_put(lv, "checkpoint", 113, 10)
	_put(lv, "trigger", 117, 10, {"lines": [["UMBRA", "Three hundred years I have kept it safe. You will not take it from me."], ["SOL", "His dark shield drinks my edge. Burn it away with Sunfire."]]})
	_fill(lv, 122, 7, 4, 1, "=")
	_fill(lv, 138, 7, 4, 1, "=")
	_put(lv, "umbral", 134, 10, {"group": "boss"})
	_gate(lv, "boss", 146, "kill", "When the king raises his shield, hit him with Sunfire. Then strike.")
	_put(lv, "exit", 148, 10)
	return lv
