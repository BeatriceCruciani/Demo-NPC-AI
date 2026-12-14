class_name ChatMessage
extends RefCounted
##Unico punto che conosce il formato dei messaggi delle API di chat
##dizionario con "role" e "content". 

const ROLE_SYSTEM := "system"
const ROLE_USER := "user"
const ROLE_ASSISTANT := "assistant"


##Istruzioni per il modello (personalità, regole, riassunti).
static func system(text: String) -> Dictionary:
	return _create(ROLE_SYSTEM, text)


##Messaggio del giocatore.
static func user(text: String) -> Dictionary:
	return _create(ROLE_USER, text)


##Risposta del modello, cioè dell'NPC.
static func assistant(text: String) -> Dictionary:
	return _create(ROLE_ASSISTANT, text)


static func role_of(message: Dictionary) -> String:
	return message["role"]


static func content_of(message: Dictionary) -> String:
	return message["content"]


static func _create(role: String, text: String) -> Dictionary:
	return {"role": role, "content": text}
