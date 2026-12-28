extends RefCounted
## Raven skin over the original UPDS match rules. Words live in raven_match3_copy.gd.
## Five special kinds come from UPDS Match3Game, not new Raven gameplay.
const COLORS := {"raven": Color("40506b"), "key": Color("b8954d"), "rose": Color("884f62"), "candle": Color("d5c38b"), "book": Color("5d704d"), "cup": Color("e8dcc8"), "brooch": Color("a883bc"), "quill": Color("bc9b73")}
const Copy = preload("res://scripts/raven/raven_match3_copy.gd")
# The Web font has no pictograms, so special items and cobwebs use drawn icons.
const BLOCKER_ICON = preload("res://assets/raven/ui/icons/cobweb.svg")
const DELIVER_ICON = preload("res://assets/raven/ui/icons/deliver.svg")
const SPECIAL_ICONS := {
	"flash-row": preload("res://assets/raven/ui/icons/special_row.svg"),
	"flash-column": preload("res://assets/raven/ui/icons/special_column.svg"),
	"evidence": preload("res://assets/raven/ui/icons/special_area.svg"),
	"lead": preload("res://assets/raven/ui/icons/special_cross.svg"),
	"insight": preload("res://assets/raven/ui/icons/special_star.svg"),
}
const TILE_IMAGES := {
	"candle": preload("res://assets/raven/match3/legacy_art/candle-v2.png"),
	"key": preload("res://assets/raven/match3/legacy_art/key-v2.png"),
	"rose": preload("res://assets/raven/match3/legacy_art/rose-v2.png"),
	"brooch": preload("res://assets/raven/match3/legacy_art/crystal-v2.png"),
	"raven": preload("res://assets/raven/match3/legacy_art/bat-v2.png"),
	"book": preload("res://assets/raven/match3/legacy_art/scroll-v2.png"),
	"cup": preload("res://assets/raven/match3/generated/cup-chatgpt-candidate-v1.png"),
	"quill": preload("res://assets/raven/match3/generated/quill-chatgpt-candidate-v1.png")
}

## Skin for one board. The level is used for its localized goal lines.
static func for_level(level: Dictionary = {}, locale: String = "ru") -> Dictionary:
	var skin: Dictionary = Copy.BOARD.get(locale, Copy.BOARD.ru).duplicate(true)
	var goals: Array[Dictionary] = []
	for objective: Dictionary in level.get("objectives", [level.objective] if level.has("objective") else []):
		var icons: Array[Texture2D] = []
		if str(objective.get("kind", "")) == "clearBlockers":
			icons.append(BLOCKER_ICON)
		for item in Copy.goal_items(objective):
			icons.append(TILE_IMAGES.get(item))
		goals.append({"text": Copy.goal(objective, locale), "icons": icons})
	skin.merge({
		"colors": COLORS.duplicate(true),
		"tile_names": Copy.TILE_NAMES.get(locale, Copy.TILE_NAMES.ru).duplicate(true),
		"tile_images": TILE_IMAGES.duplicate(),
		"special_icons": SPECIAL_ICONS.duplicate(),
		"special_names": Copy.SPECIAL_NAMES.get(locale, Copy.SPECIAL_NAMES.ru).duplicate(true),
		"blocker_icon": BLOCKER_ICON,
		"deliver_icon": DELIVER_ICON,
		"goals": goals,
	})
	return skin
