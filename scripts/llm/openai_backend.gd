class_name OpenAIBackend
extends LLMBackend
##Backend per i servizi con API in formato OpenAI (servizi in cloud o server locali come Ollama).

const TYPE := "openai"
const DEFAULT_TIMEOUT_SEC := 15.0
const JSON_FORMAT := {"type": "json_object"}

var _url: String
var _api_key: String
var _options: Dictionary
var _timeout: float


func _init(url: String, model_name: String, api_key: String, options: Dictionary,
		timeout: float) -> void:
	_url = url
	model = model_name
	_api_key = api_key
	_options = options
	_timeout = timeout


func send(messages: Array, json_output: bool = false) -> LLMResult:
	# Un nodo HTTPRequest nuovo per ogni richiesta, eliminato alla fine
	var http := HTTPRequest.new()
	http.timeout = _timeout
	add_child(http)

	var start := Time.get_ticks_msec()
	var body := _build_body(messages, json_output)
	var err := http.request(_url, _build_headers(), HTTPClient.METHOD_POST, body)
	if err != OK:
		http.queue_free()
		return LLMResult.failure("richiesta non inviata (%d)" % err, model)

	var response: Array = await http.request_completed
	http.queue_free()
	return _parse_response(response, Time.get_ticks_msec() - start)


##La chiave si aggiunge solo se presente: i server locali non la richiedono.
func _build_headers() -> PackedStringArray:
	var headers := PackedStringArray(["Content-Type: application/json"])
	if not _api_key.is_empty():
		headers.append("Authorization: Bearer " + _api_key)
	return headers


##Corpo della richiesta: modello, messaggi, parametri del backend ed eventuale formato JSON.
func _build_body(messages: Array, json_output: bool) -> String:
	var body := {"model": model, "messages": messages}
	body.merge(_options)
	if json_output:
		body["response_format"] = JSON_FORMAT
	return JSON.stringify(body)


##Traduce la risposta HTTP in un LLMResult.
func _parse_response(response: Array, elapsed: int) -> LLMResult:
	var status: int = response[0]
	var code: int = response[1]
	if status != HTTPRequest.RESULT_SUCCESS:
		return LLMResult.failure("rete assente o timeout (%d)" % status, model, elapsed)

	var data = JSON.parse_string(response[3].get_string_from_utf8())
	if code != 200:
		return LLMResult.failure(_describe_http_error(code, data), model, elapsed)

	var text = _extract_text(data)
	if typeof(text) != TYPE_STRING:
		return LLMResult.failure("risposta del server non valida", model, elapsed)
	var usage = data.get("usage")
	var tokens := int(usage.get("total_tokens", 0)) if typeof(usage) == TYPE_DICTIONARY else 0
	return LLMResult.success(text, model, elapsed, tokens)


##Il testo della prima scelta, oppure null se la struttura non è quella attesa
##(per esempio content nullo quando la risposta viene troncata o rifiutata).
static func _extract_text(data: Variant) -> Variant:
	if typeof(data) != TYPE_DICTIONARY:
		return null
	var choices = data.get("choices")
	if typeof(choices) != TYPE_ARRAY or choices.is_empty() or typeof(choices[0]) != TYPE_DICTIONARY:
		return null
	var message = choices[0].get("message")
	if typeof(message) != TYPE_DICTIONARY:
		return null
	return message.get("content")


##Codice HTTP più il messaggio d'errore del servizio, se presente: spiega per esempio
##perché una risposta in formato JSON è stata rifiutata.
static func _describe_http_error(code: int, data: Variant) -> String:
	var description := "limite di richieste superato" if code == 429 else "errore HTTP %d" % code
	if typeof(data) == TYPE_DICTIONARY and typeof(data.get("error")) == TYPE_DICTIONARY:
		var detail := str(data["error"].get("message", ""))
		if not detail.is_empty():
			description += ": " + detail
	return description
