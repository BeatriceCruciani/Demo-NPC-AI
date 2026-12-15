extends CsvLogger
##Registro dei dialoghi: una riga per ogni scambio tra giocatore e NPC, con la risposta.
##Serve a valutare coerenza e ripetitività e a confrontare i backend sugli stessi testi.

const PATH := "user://dialogues.csv"
const COLUMNS := ["npc", "backend", "giocatore", "risposta", "emozione", "azione", "formato_valido", "problemi"]


func _get_path() -> String:
	return PATH


func _get_columns() -> PackedStringArray:
	return PackedStringArray(COLUMNS)


func log_exchange(npc_id: String, backend_name: String, player_text: String, reply: NpcReply) -> void:
	_write([npc_id, backend_name, player_text, reply.text, reply.emotion, reply.action,
		reply.format_valid, " | ".join(reply.problems)])
