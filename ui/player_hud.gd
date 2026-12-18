class_name PlayerHud
extends Control
##Interfaccia del giocatore: monete sempre visibili e un avviso temporaneo quando ottiene
##un oggetto. Ascolta solo lo stato del giocatore, quindi mostra l'effetto di qualsiasi azione
##accettata senza conoscere gli NPC né le loro meccaniche.

const COINS_TEXT := "Monete: %d"
const ITEM_TEXT := "Hai ottenuto: %s"
const NOTICE_SEC := 3.0
const FONT_SIZE := 22
const OUTLINE_SIZE := 8
const MARGIN := 16

var _coins: Label
var _notice: Label
var _notice_timer: Timer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins = _create_label()
	_coins.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, MARGIN)
	_notice = _create_label()
	_notice.anchor_left = 0.0
	_notice.anchor_right = 1.0
	_notice.offset_left = 0.0
	_notice.offset_right = 0.0
	_notice.offset_top = MARGIN
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.hide()
	_notice_timer = Timer.new()
	_notice_timer.one_shot = true
	_notice_timer.wait_time = NOTICE_SEC
	_notice_timer.timeout.connect(_notice.hide)
	add_child(_notice_timer)

	_show_coins(PlayerState.coins())
	PlayerState.state.changed.connect(_on_player_changed)


##Le monete aggiornano il contatore.
func _on_player_changed(key: String, value: Variant) -> void:
	if key == PlayerState.COINS:
		_show_coins(int(value))
	else:
		_show_notice(ITEM_TEXT % key)


##Aggiorna il contatore delle monete.
func _show_coins(coins: int) -> void:
	_coins.text = COINS_TEXT % coins


##Mostra l'avviso e lo nasconde dopo NOTICE_SEC secondi.
func _show_notice(text: String) -> void:
	_notice.text = text
	_notice.show()
	_notice_timer.start()


##Etichetta con il bordo scuro, leggibile sopra la scena.
func _create_label() -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_constant_override("outline_size", OUTLINE_SIZE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(label)
	return label
