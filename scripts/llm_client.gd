extends Node
##LLMClient: unico punto di contatto tra il gioco e il modello linguistico.
##Il resto del gioco chiama solo chat() e non sa quale provider venga usato.

const CONFIG_PATH := "res://secrets.cfg"
const URL := "https://api.groq.com/openai/v1/chat/completions"
const MODEL := "openai/gpt-oss-120b"
const TIMEOUT_SEC := 15.0

var _api_key := ""


func _ready() -> void:
	_api_key = _load_api_key()

##Invia i messaggi e registra l'esito nel log.
##npc_id indica quale NPC ha fatto la richiesta (colonna "npc" del CSV).
func chat(messages: Array, npc_id: String = "test") -> Dictionary:
	var result := await _send(messages)
	MetricsLogger.log_request(npc_id, MODEL, result)
	return result
	
##Legge la chiave da secrets.cfg
func _load_api_key() -> String:
	if not FileAccess.file_exists(CONFIG_PATH):
		push_error("LLMClient: file %s mancante" % CONFIG_PATH)
		return ""
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		push_error("LLMClient: %s non è nel formato atteso" % CONFIG_PATH)
		return ""
	var key: String = config.get_value("groq", "api_key", "")
	if key.is_empty():
		push_error("LLMClient: api_key mancante nella sezione [groq]")
	return key



##Esegue la richiesta HTTP e restituisce un dizionario con l'esito
func _send(messages: Array) -> Dictionary:
	var result := {"ok": false, "content": "", "error": "", "elapsed_ms": 0, "tokens": 0}
	if _api_key.is_empty():
		result["error"] = "chiave API mancante"
		return result

	#Un nodo HTTPRequest nuovo per ogni richiesta, eliminato alla fine
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT_SEC
	add_child(http)

	var headers := PackedStringArray([
		"Content-Type: application/json",
		"Authorization: Bearer " + _api_key,
	])
	var body := {"model": MODEL, "messages": messages}

	var start := Time.get_ticks_msec()
	var err := http.request(URL, headers, HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		http.queue_free()
		result["error"] = "richiesta non inviata (%d)" % err
		return result

	var response: Array = await http.request_completed
	http.queue_free()
	result["elapsed_ms"] = Time.get_ticks_msec() - start

	var status: int = response[0]   
	var code: int = response[1]
	var text: String = response[3].get_string_from_utf8()

	#Errori distinti
	if status != HTTPRequest.RESULT_SUCCESS:
		result["error"] = "rete assente o timeout (%d)" % status
		return result
	if code == 429:
		result["error"] = "limite di richieste superato"
		return result
	if code != 200:
		result["error"] = "errore HTTP %d" % code
		return result

	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY or not data.has("choices"):
		result["error"] = "risposta del server non valida"
		return result

	result["ok"] = true
	result["content"] = data["choices"][0]["message"]["content"]
	result["tokens"] = int(data.get("usage", {}).get("total_tokens", 0))
	return result
