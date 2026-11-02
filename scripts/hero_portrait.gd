extends Control
## Retratos vectoriales originales y provisionales: reemplazables por arte de Carlos.
## API compartida con la UI: hero_id y set_hero(id). No modifica estado de juego.
var hero_id: String = "archer":
	set(value):
		var next_id: String = value if value in ["archer", "mage", "sentinel"] else "archer"
		if hero_id == next_id and portrait_texture != null:
			return
		hero_id = next_id
		_load_portrait()
		queue_redraw()
var portrait_texture: Texture2D
static var texture_cache: Dictionary = {}
const PORTRAIT_PNG: Dictionary = {
	"archer": "res://assets/iteration14/portraits/archer.png",
	"mage": "res://assets/iteration14/portraits/mage.png",
	"sentinel": "res://assets/iteration14/portraits/sentinel.png"
}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	resized.connect(queue_redraw)
	_load_portrait()
	queue_redraw()

func set_hero(id: String) -> void:
	hero_id = id

func _load_portrait() -> void:
	if texture_cache.has(hero_id):
		portrait_texture = texture_cache[hero_id]
		return
	# Los PNG de personaje tienen prioridad sobre el SVG provisional de la interfaz.
	for source: String in [str(PORTRAIT_PNG.get(hero_id, "")), "res://assets/portraits/%s.svg" % hero_id]:
		if source.is_empty() or not ResourceLoader.exists(source):
			continue
		var imported: Resource = load(source)
		if imported is Texture2D:
			portrait_texture = imported
			texture_cache[hero_id] = portrait_texture
			return
	portrait_texture = null
	texture_cache[hero_id] = null

func _draw() -> void:
	if portrait_texture == null or size.x <= 0 or size.y <= 0:
		return
	var source_size: Vector2 = portrait_texture.get_size()
	if source_size.x <= 0.0 or source_size.y <= 0.0:
		return
	var ratio: float = minf(size.x / source_size.x, size.y / source_size.y)
	var dimensions: Vector2 = source_size * ratio
	var destination: Rect2 = Rect2((size - dimensions) * 0.5, dimensions)
	draw_texture_rect(portrait_texture, destination, false)
