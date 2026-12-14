class_name LLMResult
extends RefCounted
##Esito di una richiesta a un modello linguistico.
var ok: bool = false
var content: String = ""      #testo della risposta del modello
var error: String = ""        #motivo del fallimento, vuoto se ok
var model: String = ""        #modello che ha gestito la richiesta
var elapsed_ms: int = 0       #tempo totale della richiesta
var tokens: int = 0           #token consumati (prompt + risposta)


##Crea un esito riuscito.
static func success(text: String, model_name: String, elapsed: int, used_tokens: int) -> LLMResult:
	var result := LLMResult.new()
	result.ok = true
	result.content = text
	result.model = model_name
	result.elapsed_ms = elapsed
	result.tokens = used_tokens
	return result


##Crea un esito fallito con il motivo dell'errore.
static func failure(message: String, model_name: String, elapsed: int = 0) -> LLMResult:
	var result := LLMResult.new()
	result.error = message
	result.model = model_name
	result.elapsed_ms = elapsed
	return result
