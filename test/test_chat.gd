extends Node
##chat in tempo reale con un NPC tramite il pannello di dialogo.

const PROFILE_PATH := "res://data/npc/test.json"
const PANEL_SCENE := preload("res://ui/dialogue_panel.tscn")


func _ready() -> void:
	var npc := Npc.new()
	npc.profile_path = PROFILE_PATH
	add_child(npc)
	if npc.profile == null:
		return

	var panel: DialoguePanel = PANEL_SCENE.instantiate()
	add_child(panel)
	panel.open(npc)
