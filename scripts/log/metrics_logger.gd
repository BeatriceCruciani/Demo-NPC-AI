extends CsvLogger
##Registro delle misure: una riga per ogni richiesta al modello, riuscita o fallita.
##Serve per la valutazione del prototipo
##Un turno può avere più righe: la risposta dell'NPC (npc) e l'eventuale riassunto (npc_riassunto).
const PATH := "user://metrics.csv"
const COLUMNS := ["npc", "turno", "modello", "esito", "errore", "tempo_ms", "token"]


func _get_path() -> String:
	return PATH


func _get_columns() -> PackedStringArray:
	return PackedStringArray(COLUMNS)


func log_request(npc_id: String, turn: int, result: LLMResult) -> void:
	_write([npc_id, turn, result.model, "ok" if result.ok else "errore", result.error, result.elapsed_ms, result.tokens])
