class_name TrustBar
extends Sprite3D
##Barra della fiducia sopra la testa di un NPC. Si collega allo stato dell'NPC e si aggiorna
##solo quando cambia la fiducia; resta nascosta se la scheda non prevede questa meccanica.
##La barra è un ProgressBar disegnato in un SubViewport e mostrato come texture nel mondo 3D.

const BAR_SIZE := Vector2i(200, 20)
const WORLD_PIXEL_SIZE := 0.004
const FILL_COLOR := Color(0.35, 0.75, 0.45)
const BACKGROUND_COLOR := Color(0.0, 0.0, 0.0, 0.5)

var _bar: ProgressBar


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pixel_size = WORLD_PIXEL_SIZE
	var viewport := SubViewport.new()
	viewport.size = BAR_SIZE
	viewport.transparent_bg = true
	add_child(viewport)
	_bar = _create_bar()
	viewport.add_child(_bar)
	texture = viewport.get_texture()
	hide()


##Collega la barra a un NPC: si mostra solo se la sua scheda prevede la fiducia.
func bind(npc: Npc) -> void:
	var trust := _find_trust(npc.mechanics)
	if trust == null:
		return
	_bar.min_value = trust.min_value
	_bar.max_value = trust.max_value
	_bar.value = npc.state.get_value(TrustMechanic.STATE_TRUST, trust.min_value)
	npc.state.changed.connect(_on_state_changed)
	show()


func _on_state_changed(key: String, value: Variant) -> void:
	if key == TrustMechanic.STATE_TRUST:
		_bar.value = value


static func _find_trust(mechanics: Array[NpcMechanic]) -> TrustMechanic:
	for mechanic in mechanics:
		if mechanic is TrustMechanic:
			return mechanic
	return null


static func _create_bar() -> ProgressBar:
	var bar := ProgressBar.new()
	bar.size = BAR_SIZE
	bar.show_percentage = false
	bar.add_theme_stylebox_override("fill", _flat_style(FILL_COLOR))
	bar.add_theme_stylebox_override("background", _flat_style(BACKGROUND_COLOR))
	return bar


static func _flat_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	return style
