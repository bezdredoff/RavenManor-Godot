extends RefCounted
## Raven skin over the original UPDS match rules. Words live in raven_match3_copy.gd.
## Five special kinds come from UPDS Match3Game, not new Raven gameplay.
## Colours of the clearing flash and of the letter fallback, close to each picture.
const COLORS := {"raven": Color("8a68b8"), "key": Color("c9973f"), "rose": Color("b01c3a"), "candle": Color("f3dca2"), "book": Color("c4a36a"), "cup": Color("efe2c6"), "brooch": Color("4a62b8"), "quill": Color("5a9c90")}
const Copy = preload("res://scripts/raven/raven_match3_copy.gd")
# ART-M3-01: the painted gothic items of Raven Manor, enlarged and brightened
# with a rim so they read on the dark board without coloured squares. Special
# items are gilded ornaments with stained-glass gems.
const BLOCKER_ICON = preload("res://assets/raven/match3/gothic/cobweb.webp")
const DELIVER_ICON = preload("res://assets/raven/ui/icons/deliver.svg")
const SPECIAL_ICONS := {
	"flash-row": preload("res://assets/raven/match3/gothic/special_row.webp"),
	"flash-column": preload("res://assets/raven/match3/gothic/special_column.webp"),
	"evidence": preload("res://assets/raven/match3/gothic/special_area.webp"),
	"lead": preload("res://assets/raven/match3/gothic/special_cross.webp"),
	"insight": preload("res://assets/raven/match3/gothic/special_star.webp"),
}
const TILE_IMAGES := {
	"raven": preload("res://assets/raven/match3/gothic/raven.webp"),
	"key": preload("res://assets/raven/match3/gothic/key.webp"),
	"rose": preload("res://assets/raven/match3/gothic/rose.webp"),
	"candle": preload("res://assets/raven/match3/gothic/candle.webp"),
	"book": preload("res://assets/raven/match3/gothic/book.webp"),
	"cup": preload("res://assets/raven/match3/gothic/cup.webp"),
	"brooch": preload("res://assets/raven/match3/gothic/brooch_dusk.webp"),
	"quill": preload("res://assets/raven/match3/gothic/quill_dusk.webp"),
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
		"remarks": Copy.REMARKS.get(locale, Copy.REMARKS.ru).duplicate(true),
	})
	return skin
