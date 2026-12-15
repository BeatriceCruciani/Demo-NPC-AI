class_name OpenAIBackend
extends LLMBackend
##Backend per i servizi con API in formato OpenAI
const TYPE := "openai"
const TIMEOUT_SEC := 15.0
const JSON_FORMAT := {"type": "json_object"}

var _url: String
var _api_key: String
var _options: Dictionary


func _init(url: String, model_name: String, api_key: String = "", options: Dictionary = {}) -> void:
	_url = url
	model = model_name
	_api_key = api_key
	_options = options


func send(messages: Array, json_output: bool = false) -> LLMResult:
	#Un nodo HTTPRequest nuovo per ogni richiesta
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT_SEC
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


##La chiave si aggiunge solo se presente.
func _build_headers() -> PackedStringArray:
	var headers := PackedStringArray(["Content-Type: application/json"])
	if not _api_key.is_empty():
		headers.append("Authorization: Bearer " + _api_key)
	return headers


##Corpo della richiesta
func _build_body(messages: Array, json_output: bool) -> String:
	var body := {"model": model, "messages": messages}
	body.merge(_options)
	if json_output:
		body["response_format"] = JSON_FORMAT
	return JSON.stringify(body)


##Traduce la risposta HTTP in un LLMResult
func _parse_response(response: Array, elapsed: int) -> LLMResult:
	var status: int = response[0]
	var code: int = response[1]
	if status != HTTPRequest.RESULT_SUCCESS:
		return LLMResult.failure("rete assente o timeout (%d)" % status, model, elapsed)
	if code == 429:
		return LLMResult.failure("limite di richieste superato", model, elapsed)
	if code != 200:
		return LLMResult.failure("errore HTTP %d" % code, model, elapsed)

	var data = JSON.parse_string(response[3].get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY or not data.has("choices"):
		return LLMResult.failure("risposta del server non valida", model, elapsed)

	var text: String = data["choices"][0]["message"]["content"]
	var tokens := int(data.get("usage", {}).get("total_tokens", 0))
	return LLMResult.success(text, model, elapsed, tokens)
