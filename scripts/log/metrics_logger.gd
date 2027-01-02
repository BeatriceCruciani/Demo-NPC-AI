extends CsvLogger
##Registro delle misure: una riga per ogni richiesta al modello, riuscita o fallita.
##Serve per la valutazione del prototipo
##Un turno può avere più righe: la risposta dell'NPC (npc) e l'eventuale riassunto (npc_riassunto).
const PATH := "user://metrics.csv"
const COLUMNS := ["npc", "turno", "modello", "esito", "errore", "tempo_ms", "tempo_server_ms", "token"]


func _get_path() -> String:
	return PATH


func _get_columns() -> PackedStringArray:
	return PackedStringArray(COLUMNS)


func log_request(npc_id: String, turn: int, result: LLMResult) -> void:
	var server_time: Variant = ""
	if result.server_ms >= 0:
		server_time = result.server_ms
	_write([npc_id, turn, result.model, "ok" if result.ok else "errore", result.error,
		result.elapsed_ms, server_time, result.tokens])
