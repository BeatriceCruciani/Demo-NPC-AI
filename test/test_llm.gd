extends Node
##Recita un copione fisso con un NPC e stampa, per ogni battuta, risposta, emozione,
##azione e stato. Serve per le misure: stesso copione, più prove, backend diversi.

const PAUSE_SEC := 10.0

@export_file("*.json") var profile_path := "res://data/npc/marta.json"
@export var backend_name := "cloud"
@export_file("*.json") var script_path := "res://data/test/cliente_onesto.json"

var _npc: Npc
var _state_keys := PackedStringArray()
var _player_keys := PackedStringArray()


func _ready() -> void:
	_npc = Npc.new()
	_npc.profile_path = profile_path
	_npc.backend_name = backend_name
	add_child(_npc)
	if _npc.profile == null:
		return
	var lines = JsonFile.read(script_path, TYPE_ARRAY)
	if lines == null or lines.is_empty():
		return
	_prepare_keys()
	print("Copione: %s | NPC: %s | backend: %s\n" % [script_path.get_file(), _npc.profile.name, backend_name])
	print("System prompt iniziale:\n%s\n" % _npc.system_prompt())

	var greeting := await _npc.greet()
	_print_exchange(Npc.GREETING_LOG, greeting)
	for line in lines:
		await get_tree().create_timer(PAUSE_SEC).timeout
		var reply := await _npc.talk(line)
		_print_exchange(line, reply)
	print("Fine del copione.")


##Le chiavi da stampare si ricavano dal catalogo della scheda, così lo script vale per ogni mercante.
func _prepare_keys() -> void:
	_player_keys.append(PlayerState.COINS)
	for entry in _npc.profile.data.get(TradeMechanic.CATALOG_KEY, []):
		var item := str(entry["oggetto"]).to_lower()
		_state_keys.append(TradeMechanic.STOCK_PREFIX + item)
		_player_keys.append(item)
	_state_keys.append(OffenseMechanic.STATE_TURNS)


func _print_exchange(player_text: String, reply: NpcReply) -> void:
	print("Giocatore: %s" % player_text)
	print("%s: %s" % [_npc.profile.name, reply.text])
	print("   emozione: %s | azione: %s | formato valido: %s" % [
		reply.emotion, reply.action, reply.format_valid])
	print("   oggetto proposto: %s" % str(reply.data.get(TradeMechanic.FIELD_ITEM, "-")))
	if not reply.rejection.is_empty():
		print("   azione rifiutata: %s" % reply.rejection)
	print("   stato NPC: %s" % str(_npc.state.select(_state_keys)))
	print("   giocatore: %s" % str(PlayerState.state.select(_player_keys)))
	if not reply.format_valid:
		print("   problemi: %s" % ", ".join(reply.problems))
	print("")
