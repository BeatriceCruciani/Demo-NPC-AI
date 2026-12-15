extends CsvLogger
##Registro delle misure: una riga per ogni richiesta al modello, riuscita o fallita.
##Serve per la valutazione del prototipo
const PATH := "user://metrics.csv"
const COLUMNS := ["npc", "modello", "esito", "errore", "tempo_ms", "token"]


func _get_path() -> String:
	return PATH


func _get_columns() -> PackedStringArray:
	return PackedStringArray(COLUMNS)


func log_request(npc_id: String, result: LLMResult) -> void:
	_write([npc_id, result.model, "ok" if result.ok else "errore", result.error, result.elapsed_ms, result.tokens])
