class_name LLMResult
extends RefCounted
##Esito di una richiesta a un modello linguistico.
var ok: bool = false
var content: String = ""
var error: String = ""
var model: String = ""
var elapsed_ms: int = 0
var server_ms: int = -1
var tokens: int = 0


##Crea un esito riuscito. server_time è facoltativo: solo alcuni servizi lo forniscono.
static func success(text: String, model_name: String, elapsed: int, used_tokens: int,
		server_time: int = -1) -> LLMResult:
	var result := LLMResult.new()
	result.ok = true
	result.content = text
	result.model = model_name
	result.elapsed_ms = elapsed
	result.tokens = used_tokens
	result.server_ms = server_time
	return result


##Crea un esito fallito con il motivo dell'errore.
static func failure(message: String, model_name: String, elapsed: int = 0) -> LLMResult:
	var result := LLMResult.new()
	result.error = message
	result.model = model_name
	result.elapsed_ms = elapsed
	return result
