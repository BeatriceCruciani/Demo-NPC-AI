extends Node
## Scena di prova: verifica che LLMClient funzioni e mostra l'esito di una richiesta.

const MESSAGES := [
	{"role": "system", "content": "Sei un mercante di un villaggio. Rispondi in italiano, in massimo due frasi."},
	{"role": "user", "content": "Ciao, cosa vendi?"},
]


func _ready() -> void:
	var result := await LLMClient.chat(MESSAGES)
	if result.ok:
		print("[%s] Risposta in %d ms (%d token): %s" % [result.model, result.elapsed_ms, result.tokens, result.content])
	else:
		print("[%s] Errore dopo %d ms: %s" % [result.model, result.elapsed_ms, result.error])
