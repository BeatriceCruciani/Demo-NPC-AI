extends Node
##Unico punto di accesso dei personaggi ai modelli linguistici.
##Crea i backend descritti in backends.cfg, inoltra ogni richiesta a quello scelto
##e registra l'esito nel log.

const BACKENDS_PATH := "res://data/backends.cfg"
const SECRETS_PATH := "res://secrets.cfg"
const DEFAULT_BACKEND := "cloud"

var _backends: Dictionary = {}  #nome del backend -> LLMBackend


func _ready() -> void:
	_load_backends()


##Invia i messaggi al backend indicato e registra l'esito
func chat(messages: Array, npc_id: String = "test", backend_name: String = DEFAULT_BACKEND) -> LLMResult:
	var backend: LLMBackend = _backends.get(backend_name)
	var result: LLMResult
	if backend == null:
		result = LLMResult.failure("backend '%s' non configurato" % backend_name, "")
	else:
		@warning_ignore("redundant_await")
		result = await backend.send(messages)
	MetricsLogger.log_request(npc_id, result)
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


##Factory backend
func _create_backend(section: String, config: ConfigFile, secrets: ConfigFile) -> LLMBackend:
	var backend_type: String = config.get_value(section, "type", "")
	match backend_type:
		OpenAIBackend.TYPE:
			var key: String = secrets.get_value(section, "api_key", "") if secrets != null else ""
			if config.get_value(section, "requires_key", false) and key.is_empty():
				push_error("LLMClient: chiave mancante per il backend '%s'" % section)
				return null
			return OpenAIBackend.new(
				config.get_value(section, "url"), config.get_value(section, "model"), key)
		_:
			push_error("LLMClient: tipo di backend sconosciuto '%s' nella sezione '%s'" % [backend_type, section])
			return null


##Carica un file di configurazione
func _load_config(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		push_error("LLMClient: file %s mancante" % path)
		return null
	var config := ConfigFile.new()
	if config.load(path) != OK:
		push_error("LLMClient: %s non è nel formato atteso" % path)
		return null
	return config
