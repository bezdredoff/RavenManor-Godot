extends RefCounted
## Raven skin over the original UPDS match rules. Words live in raven_match3_copy.gd.
## Five special kinds come from UPDS Match3Game, not new Raven gameplay.
## Colours of the clearing flash and of the letter fallback, close to each picture.
const COLORS := {"raven": Color("5a55a0"), "key": Color("ffd95a"), "rose": Color("e8487a"), "candle": Color("fff6e0"), "book": Color("d9542b"), "cup": Color("3f6fd8"), "brooch": Color("8a44d8"), "quill": Color("25c2bd")}
const Copy = preload("res://scripts/raven/raven_match3_copy.gd")
# ART-M3-01: Raven items drawn from scratch in the UPDS tile language: one bright
# object per tile, dark outline, its own silhouette and colour. No UPDS art is copied.
const BLOCKER_ICON = preload("res://assets/raven/match3/upds_style/cobweb.svg")
const DELIVER_ICON = preload("res://assets/raven/ui/icons/deliver.svg")
const SPECIAL_ICONS := {
	"flash-row": preload("res://assets/raven/match3/upds_style/special_row.svg"),
	"flash-column": preload("res://assets/raven/match3/upds_style/special_column.svg"),
	"evidence": preload("res://assets/raven/match3/upds_style/special_area.svg"),
	"lead": preload("res://assets/raven/match3/upds_style/special_cross.svg"),
	"insight": preload("res://assets/raven/match3/upds_style/special_star.svg"),
}
const TILE_IMAGES := {
	"raven": preload("res://assets/raven/match3/upds_style/raven.svg"),
	"key": preload("res://assets/raven/match3/upds_style/key.svg"),
	"rose": preload("res://assets/raven/match3/upds_style/rose.svg"),
	"candle": preload("res://assets/raven/match3/upds_style/candle.svg"),
	"book": preload("res://assets/raven/match3/upds_style/book.svg"),
	"cup": preload("res://assets/raven/match3/upds_style/cup.svg"),
	"brooch": preload("res://assets/raven/match3/upds_style/brooch.svg"),
	"quill": preload("res://assets/raven/match3/upds_style/quill.svg"),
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
