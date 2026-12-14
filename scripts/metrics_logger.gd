extends Node
##MetricsLogger: registra ogni richiesta al modello in un unico file CSV.
##Ogni avvio del gioco è una sessione, identificata da data e ora.
##Serve alla valutazione del prototipo (requisito R1).

const LOG_PATH := "user://metrics.csv"
const SEP := ";"
const HEADER := ["sessione", "ora", "npc", "modello", "esito", "errore", "tempo_ms", "token"]

var _file: FileAccess
var _session := ""


func _ready() -> void:
	_session = Time.get_datetime_string_from_system()

	if FileAccess.file_exists(LOG_PATH):
		# Il file esiste già: lo apre e si posiziona in fondo per aggiungere righe
		_file = FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
		if _file != null:
			_file.seek_end()
	else:
		# Primo avvio: crea il file e scrive l'intestazione
		_file = FileAccess.open(LOG_PATH, FileAccess.WRITE)
		if _file != null:
			_file.store_csv_line(PackedStringArray(HEADER), SEP)

	if _file == null:
		push_error("MetricsLogger: impossibile aprire %s" % LOG_PATH)
		return
	_file.flush()
	print("MetricsLogger: log in ", ProjectSettings.globalize_path(LOG_PATH))


##Aggiunge una riga per ogni richiesta, riuscita o fallita.
func log_request(npc_id: String, model: String, result: Dictionary) -> void:
	if _file == null:
		return
	_file.store_csv_line(PackedStringArray([
		_session,
		Time.get_time_string_from_system(),
		npc_id,
		model,
		"ok" if result["ok"] else "errore",
		result["error"],
		str(result["elapsed_ms"]),
		str(result["tokens"]),
	]), SEP)
	_file.flush()

func _exit_tree() -> void:
	if _file != null:
		_file.close()
