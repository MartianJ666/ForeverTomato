class_name HandArt
extends RefCounted
## Hand-drawn props supplied by the team. Textures are trimmed offline so the
## renderer can place each one by foot position and target height.

const KEYS := [
	"player", "eggtart", "door", "laba", "desk", "shelf", "shelf2", "cabinet",
	"tomatotoy", "document", "package", "chips", "bucket_empty", "bucket_water",
	"bucket_juice", "tap", "shampoo", "golden", "wheel", "elevator", "reception",
	"extinguisher", "nofire", "error", "window", "window_broken", "window_shape",
	"sunset", "tomato_moon", "tomato_sky", "clock1", "clock2", "clock3", "clock4",
	"clock5", "clock6",
]
var textures: Dictionary = {}

func _init() -> void:
	for key in KEYS:
		var path := "res://art/hand/%s.png" % key
		if ResourceLoader.exists(path):
			textures[key] = load(path)

func has(key: String) -> bool:
	return textures.get(key) != null

## Draw a sprite with its bottom-centre at `foot`.
func draw(g: Node2D, key: String, foot: Vector2, height: float, facing: float = 1.0, tint: Color = Color.WHITE) -> bool:
	var texture: Texture2D = textures.get(key)
	if texture == null:
		return false
	var width := height * float(texture.get_width()) / maxf(float(texture.get_height()), 1.0)
	g.draw_set_transform(foot, 0.0, Vector2(facing, 1.0))
	g.draw_texture_rect(texture, Rect2(-width * 0.5, -height, width, height), false, tint)
	g.draw_set_transform(Vector2.ZERO)
	return true

## Draw a sprite inside an explicit rectangle, preserving aspect (centred).
func draw_in(g: Node2D, key: String, rect: Rect2, tint: Color = Color.WHITE) -> bool:
	var texture: Texture2D = textures.get(key)
	if texture == null:
		return false
	var scale := minf(rect.size.x / float(texture.get_width()), rect.size.y / float(texture.get_height()))
	var size := Vector2(texture.get_width(), texture.get_height()) * scale
	var pos := rect.position + (rect.size - size) * 0.5
	g.draw_texture_rect(texture, Rect2(pos, size), false, tint)
	return true

## Fill a rectangle with a plate, cropping to cover (used for skies).
func cover(g: Node2D, key: String, rect: Rect2, tint: Color = Color.WHITE) -> bool:
	var texture: Texture2D = textures.get(key)
	if texture == null:
		return false
	var extent := texture.get_size()
	var zoom := maxf(rect.size.x / extent.x, rect.size.y / extent.y)
	var visible := rect.size / zoom
	g.draw_texture_rect_region(texture, rect, Rect2((extent - visible) * 0.5, visible), tint)
	return true
