class_name DialogueController
extends Node
##Gestisce l'interazione tra giocatore e NPC: mostra il suggerimento quando il giocatore
##è vicino a un NPC, apre il dialogo con il tasto di interazione e blocca il giocatore
##finché il pannello è aperto.

const HINT_TEXT := "Premi E per parlare con %s"

@export var player: Player
@export var panel: DialoguePanel
@export var hint: Label

var _nearby: NpcCharacter  

func _ready() -> void:
	for character in get_tree().get_nodes_in_group(NpcCharacter.GROUP):
		character.player_in_range.connect(_on_player_in_range)
		character.player_out_of_range.connect(_on_player_out_of_range)
	panel.closed.connect(_on_panel_closed)
	hint.hide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _nearby != null and not panel.visible:
		get_viewport().set_input_as_handled()  # la "e" non deve finire nel campo di testo
		_open_dialogue()


func _open_dialogue() -> void:
	hint.hide()
	player.set_controls_enabled(false)
	panel.open(_nearby.npc)


func _on_panel_closed() -> void:
	player.set_controls_enabled(true)
	_update_hint()


func _on_player_in_range(character: NpcCharacter) -> void:
	_nearby = character
	_update_hint()


func _on_player_out_of_range(character: NpcCharacter) -> void:
	if _nearby == character:
		_nearby = null
	_update_hint()


##La scritta è visibile solo se c'è un NPC vicino e il dialogo è chiuso.
func _update_hint() -> void:
	hint.visible = _nearby != null and not panel.visible
	if _nearby != null:
		hint.text = HINT_TEXT % _nearby.npc.profile.name
