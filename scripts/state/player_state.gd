extends Node
##Stato del giocatore per tutta la partita, condiviso da tutti gli NPC: monete e oggetti
##posseduti, uno per chiave con la quantità (ad esempio "spada": 1).
##I valori iniziali vengono da data/giocatore.json.

const DATA_PATH := "res://data/giocatore.json"
const COINS := "monete"

var state: GameState


func _ready() -> void:
	state = GameState.new(_load_initial_values())


static func _load_initial_values() -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("PlayerState: %s mancante o non valido" % DATA_PATH)
		return {}
	return parsed
