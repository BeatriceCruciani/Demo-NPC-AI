extends Node
##Unico punto di accesso dei personaggi ai modelli linguistici.
##Crea i backend descritti in backends.cfg, inoltra ogni richiesta a quello scelto
##e registra l'esito nel log.

const BACKENDS_PATH := "res://data/backends.cfg"
const SECRETS_PATH := "res://secrets.cfg"
const OPTIONAL_PARAMS := ["reasoning_effort", "temperature"]

var _backends: Dictionary = {}


func _ready() -> void:
	_load_backends()


##Invia i messaggi al backend indicato e registra l'esito.
##npc_id e turn identificano la richiesta nel registro delle misure.
##json_output chiede una risposta in formato JSON.
func chat(messages: Array, npc_id: String, turn: int, json_output: bool,
		backend_name: String) -> LLMResult:
	var backend: LLMBackend = _backends.get(backend_name)
	var result: LLMResult
	if backend == null:
		result = LLMResult.failure("backend '%s' non configurato" % backend_name, "")
	else:
		# Il metodo della classe astratta non contiene attese e l'analizzatore segnala
		# l'await come superfluo, ma viene eseguito quello della sottoclasse, che è asincrono.
		@warning_ignore("redundant_await")
		result = await backend.send(messages, json_output)
	MetricsLogger.log_request(npc_id, turn, result)
	return result


##Crea un backend per ogni sezione di backends.cfg.
func _load_backends() -> void:
	var config := _load_config(BACKENDS_PATH)
	if config == null:
		return
	var secrets := _load_config(SECRETS_PATH)
	for section in config.get_sections():
		var backend := _create_backend(section, config, secrets)
		if backend != null:
			_backends[section] = backend
			add_child(backend)


##Crea il backend di una sezione in base al suo tipo: è l'unico punto da modificare
##per aggiungere un nuovo tipo di servizio. Senza la chiave richiesta il backend non viene creato.
func _create_backend(section: String, config: ConfigFile, secrets: ConfigFile) -> LLMBackend:
	var backend_type: String = config.get_value(section, "type", "")
	match backend_type:
		OpenAIBackend.TYPE:
			var key: String = secrets.get_value(section, "api_key", "") if secrets != null else ""
			if config.get_value(section, "requires_key", false) and key.is_empty():
				push_error("LLMClient: chiave mancante per il backend '%s'" % section)
				return null
			return OpenAIBackend.new(
				config.get_value(section, "url"), config.get_value(section, "model"),
				key, _read_options(section, config),
				float(config.get_value(section, "timeout", OpenAIBackend.DEFAULT_TIMEOUT_SEC)))
		_:
			push_error("LLMClient: tipo di backend sconosciuto '%s' nella sezione '%s'" % [backend_type, section])
			return null


##Raccoglie i parametri facoltativi presenti nella sezione del backend.
func _read_options(section: String, config: ConfigFile) -> Dictionary:
	var options := {}
	for param in OPTIONAL_PARAMS:
		if config.has_section_key(section, param):
			options[param] = config.get_value(section, param)
	return options


##Carica un file di configurazione.
func _load_config(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		push_error("LLMClient: file %s mancante" % path)
		return null
	var config := ConfigFile.new()
	if config.load(path) != OK:
		push_error("LLMClient: %s non è nel formato atteso" % path)
		return null
	return config
