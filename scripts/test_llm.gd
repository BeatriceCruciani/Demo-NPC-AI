extends Node

const URL := "https://api.groq.com/openai/v1/chat/completions"
const MODEL := "openai/gpt-oss-120b"

func _ready() -> void:
	#Legge chiave dal file escluso da Git
	var config := ConfigFile.new()
	if config.load("res://secrets.cfg") != OK:
		push_error("secrets.cfg non trovato")
		return
	var api_key: String = config.get_value("groq", "api_key", "")

	#Crea il nodo che fa la richiesta HTTP
	var http := HTTPRequest.new()
	add_child(http)

	#corpo della richiesta (formato OpenAI)
	var headers := PackedStringArray([
		"Content-Type: application/json",
		"Authorization: Bearer " + api_key,
	])
	var body := {
		"model": MODEL,
		"messages": [
			{"role": "system", "content": "Sei un mercante di un villaggio. Rispondi in italiano, in massimo due frasi."},
			{"role": "user", "content": "Ciao, cosa vendi?"},
		],
	}

	var start := Time.get_ticks_msec()
	var err := http.request(URL, headers, HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		push_error("Richiesta non inviata, errore %d" % err)
		return

	#Aspetta la risposta senza bloccare il gioco
	var result: Array = await http.request_completed
	var elapsed := Time.get_ticks_msec() - start
	var code: int = result[1]
	var text: String = result[3].get_string_from_utf8()

	if code != 200:
		push_error("Errore HTTP %d: %s" % [code, text])
		return

	#Estrae il testo della risposta dal JSON
	var data = JSON.parse_string(text)
	print("Risposta in %d ms: %s" % [elapsed, data["choices"][0]["message"]["content"]])
