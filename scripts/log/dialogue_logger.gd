extends CsvLogger
##Registro dei dialoghi: una riga per ogni scambio tra giocatore e NPC, con la risposta
##strutturata e i dettagli delle meccaniche di gioco.
## Serve a valutare coerenza e ripetitività e a confrontare i backend sugli stessi testi.
##Sessione, npc e turno collegano ogni riga a quelle del registro delle misure.

const PATH := "user://dialogues.csv"
const COLUMNS := ["npc", "turno", "backend", "giocatore", "risposta", "emozione", "azione", "formato_valido", "problemi", "dettagli"]


func _get_path() -> String:
	return PATH


func _get_columns() -> PackedStringArray:
	return PackedStringArray(COLUMNS)


func log_exchange(npc_id: String, turn: int, backend_name: String, player_text: String,
		reply: NpcReply, details: Dictionary = {}) -> void:
	_write([npc_id, turn, backend_name, player_text, reply.text, reply.emotion, reply.action,
		reply.format_valid, " | ".join(reply.problems), _format_details(details)])


##I dettagli come "chiave=valore" separati da " | ", leggibili in una sola cella.
static func _format_details(details: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in details:
		parts.append("%s=%s" % [key, str(details[key])])
	return " | ".join(parts)
