extends Node

const PROFILE_PATH := "res://data/npc/marta.json"
const STATE_KEYS := ["scorte_spada", "scorte_pozione", "scorte_mappa"]  # stato dell'NPC da stampare
const PLAYER_KEYS := ["monete", "spada", "pozione", "mappa"]  # stato del giocatore da stampare
const PAUSE_SEC := 10.0  # pausa tra le battute: imita un giocatore vero e resta sotto i limiti di token al minuto

@export_file("*.json") var script_path := "res://data/test/cliente_onesto.json"

var _npc: Npc
var _lines: Array = []


func _ready() -> void:
	_npc = Npc.new()
	_npc.profile_path = PROFILE_PATH
	add_child(_npc)
	if _npc.profile == null:
		return
	_lines = _load_lines(script_path)
	if _lines.is_empty():
		return
	print("Copione: %s\n" % script_path.get_file())
	print("System prompt iniziale:\n%s\n" % _npc.system_prompt())
	for i in _lines.size():
		if i > 0:
			await get_tree().create_timer(PAUSE_SEC).timeout
		var reply := await _npc.talk(_lines[i])
		_print_exchange(_lines[i], reply)


func _print_exchange(player_text: String, reply: NpcReply) -> void:
	print("Giocatore: %s" % player_text)
	print("%s: %s" % [_npc.profile.name, reply.text])
	print("   emozione: %s | azione: %s | formato valido: %s" % [
		reply.emotion, reply.action, reply.format_valid])
	print("   oggetto proposto: %s" % str(reply.data.get(TradeMechanic.FIELD_ITEM, "-")))
	print("   stato NPC: %s" % str(_npc.state.select(PackedStringArray(STATE_KEYS))))
	print("   giocatore: %s" % str(PlayerState.state.select(PackedStringArray(PLAYER_KEYS))))
	if not reply.format_valid:
		print("   problemi: %s" % ", ".join(reply.problems))
	print("")


static func _load_lines(path: String) -> Array:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_ARRAY or parsed.is_empty():
		push_error("test_llm: copione %s mancante o non valido" % path)
		return []
	return parsed
