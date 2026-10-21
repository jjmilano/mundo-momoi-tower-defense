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
	var source: String = "res://assets/portraits/%s.svg" % hero_id
	if ResourceLoader.exists(source):
		var imported: Resource = load(source)
		if imported is Texture2D:
			portrait_texture = imported
			texture_cache[hero_id] = portrait_texture
			return
	if not FileAccess.file_exists(source):
		portrait_texture = null
		return
	# Rasterizar el SVG una sola vez permite usarlo antes de un import de editor.
	var artwork: Image = Image.new()
	var error: Error = artwork.load_svg_from_string(FileAccess.get_file_as_string(source), 2.0)
	if error != OK:
		portrait_texture = null
		return
	portrait_texture = ImageTexture.create_from_image(artwork)
	texture_cache[hero_id] = portrait_texture

func _draw() -> void:
	if portrait_texture == null or size.x <= 0 or size.y <= 0:
		return
	var source_size: Vector2 = Vector2(280, 320)
	var ratio: float = minf(size.x / source_size.x, size.y / source_size.y)
	var dimensions: Vector2 = source_size * ratio
	var destination: Rect2 = Rect2((size - dimensions) * 0.5, dimensions)
	draw_texture_rect(portrait_texture, destination, false)
