extends RefCounted
## The skill tree: three branches of four. Change names, costs and text here.
## [id, name, cost in skill points, what it does]

const BRANCHES := [
	["BLADE", "f77622", [
		["upper", "Rising Dawn", 3, "Hold the up key and slash: a leaping uppercut."],
		["wave", "Dawn Wave", 5, "Every third slash throws a crescent of light."],
		["whirl", "Sun Whirl", 5, "Hold slash, then let go: spin and cut all around you."],
		["edge", "Keen Light", 6, "Every sword move does one more damage."],
	]],
	["SKY", "2ce8f5", [
		["glide", "Feather Fall", 3, "Hold jump while falling to drift down."],
		["swift", "Quick Step", 3, "Run faster."],
		["triple", "Third Wing", 4, "One more jump in mid-air."],
		["airdash", "Twin Gale", 4, "Dash twice before you land."],
	]],
	["ULTIMATE", "ff9bd8", [
		["nova", "Solar Nova", 4, "ULTIMATE: a burst of light burns every foe in sight."],
		["rain", "Blade Rain", 8, "ULTIMATE: swords of light fall on your foes."],
		["still", "Still Hour", 9, "ULTIMATE: time stops for your foes for five seconds."],
		["grace", "Sabrina's Grace", 10, "ULTIMATE: heal fully and be untouchable for six seconds."],
	]],
]
const ULTIMATES := ["nova", "rain", "still", "grace"]


static func info(id: String) -> Array:
	for branch in BRANCHES:
		for skill in branch[2]:
			if skill[0] == id:
				return skill
	return []


static func spent(owned: Dictionary) -> int:
	var total := 0
	for id in owned:
		var skill := info(id)
		if not skill.is_empty():
			total += skill[2]
	return total
