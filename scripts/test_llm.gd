extends Node
##Verifica che LLMClient funziona
func _ready() -> void:
	var messages := [
		{"role": "system", "content": "Sei un mercante di un villaggio. Rispondi in italiano, in massimo due frasi."},
		{"role": "user", "content": "Ciao, cosa vendi?"},
	]

	var result := await LLMClient.chat(messages)

	if result["ok"]:
		print("Risposta in %d ms (%d token): %s" % [result["elapsed_ms"], result["tokens"], result["content"]])
	else:
		print("Errore dopo %d ms: %s" % [result["elapsed_ms"], result["error"]])
