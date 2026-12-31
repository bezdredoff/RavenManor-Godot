extends "res://scripts/raven/map_prod_01_hc_cb_art.gd"
## The same signed wall patches, cut from the sharp copy of the painting that the
## player map shows (assets/raven/map/crisp/README.md). Coordinates stay those of
## the approved original.
const PAINTING = preload("res://assets/raven/map/crisp/first_floor_2x.webp")


## The sharp copy of a thing of the story, if there is one.
static func sharp(path: String) -> Texture2D:
	var crisp := "res://assets/raven/map/crisp/props/%s.webp" % path.get_file().get_basename()
	return load(crisp if ResourceLoader.exists(crisp) else path)


static func cut(on: CanvasItem, destination: Rect2, source: Rect2) -> void:
	var sharper := PAINTING.get_size() / ORIGINAL.get_size()
	on.draw_texture_rect_region(PAINTING, destination, Rect2(source.position * sharper, source.size * sharper))


func _source_patch(destination: Rect2, source: Rect2) -> void:
	cut(self, destination, source)
