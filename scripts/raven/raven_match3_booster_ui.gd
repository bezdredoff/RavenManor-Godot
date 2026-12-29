extends RefCounted
## Read-only Match-3 booster presentation. Only this file owns booster
## button labels, unlock visibility and locale copy; game rules and inventory
## mutations remain in RavenReducer/RavenMatch3Session.
const UI = preload("res://scripts/raven/raven_ui.gd")
const COPY := {
	"ru": {"hammer":"Молот", "shuffle":"Смешать", "selected":"Выбран", "target":"Выберите предмет или паутину для молота.", "saved":"Не удалось сохранить применение бустера", "unavailable":"Перемешивание сейчас недоступно"},
	"be": {"hammer":"Молат", "shuffle":"Змяшаць", "selected":"Выбраны", "target":"Абярыце прадмет або павуцінне для молата.", "saved":"Не ўдалося захаваць выкарыстанне бустара", "unavailable":"Перамяшэнне цяпер недаступнае"},
	"en": {"hammer":"Hammer", "shuffle":"Shuffle", "selected":"Selected", "target":"Choose an item or a cobweb for the hammer.", "saved":"Could not save booster use", "unavailable":"Shuffle is unavailable right now"}
}


static func text(key: String, locale: String) -> String:
	var lang: String = locale if COPY.has(locale) else "en"
	return str(COPY[lang].get(key, key))


static func render_bar(parent: VBoxContainer, state: Dictionary, locale: String,
		active_booster: String, on_hammer: Callable, on_shuffle: Callable) -> void:
	var bar := HBoxContainer.new()
	bar.name = "RavenBoosterBar"
	bar.add_theme_constant_override("separation", 7)
	parent.add_child(bar)
	var inventory: Dictionary = state.get("boosterInventory", {})
	var restorations: Array = state.get("completedRestorations", [])
	var hammer_count := int(inventory.get("hammer", 0))
	var shuffle_count := int(inventory.get("shuffle", 0))
	var chosen := active_booster == "hammer"
	var hammer := _button(bar, text("selected" if chosen else "hammer", locale), on_hammer, "hammer", hammer_count)
	if chosen:
		hammer.get_node("Disc").modulate = Color(1.9, 1.1, 1.5)
	hammer.name = "RavenHammerBooster"
	hammer.disabled = not restorations.has("RM-REST-001") or hammer_count <= 0
	var shuffle := _button(bar, text("shuffle", locale), on_shuffle, "shuffle", shuffle_count)
	shuffle.name = "RavenShuffleBooster"
	shuffle.disabled = not restorations.has("RM-REST-002") or shuffle_count <= 0


static func _button(parent: Container, caption: String, on_pressed: Callable, object: String, count: int) -> Button:
	var button := Button.new()
	button.text = caption
	button.pressed.connect(on_pressed)
	parent.add_child(button)
	var narrow := button.is_inside_tree() and button.get_viewport_rect().size.x < 360.0
	var side := 52.0 if narrow else 62.0
	UI.make_object(button, object, side, 14 if narrow else 16)
	UI.set_badge(button, count, side)
	return button
