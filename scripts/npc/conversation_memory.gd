class_name ConversationMemory
extends RefCounted
##Memoria a breve termine di una conversazione con un NPC.
##Conserva gli ultimi messaggi e un riassunto di quelli precedenti,
##così ogni richiesta al modello resta entro il limite di token.

const ROLE_USER := "user"
const ROLE_ASSISTANT := "assistant"

var max_messages: int
var summary: String = ""
var _messages: Array[Dictionary] = []


func _init(window_size: int = 8) -> void:
	max_messages = window_size


func add_player_message(text: String) -> void:
	_add(ROLE_USER, text)


func add_npc_message(text: String) -> void:
	_add(ROLE_ASSISTANT, text)


##Messaggi da inviare al modello: riassunto seguito dalla finestra recente.
func get_context() -> Array[Dictionary]:
	var context: Array[Dictionary] = []
	if not summary.is_empty():
		context.append({"role": "system", "content": "Riassunto della conversazione precedente: " + summary})
	context.append_array(_messages)
	return context

func is_over_limit() -> bool:
	return _messages.size() > max_messages


##Rimuove e restituisce i messaggi in eccesso a partire dal più vecchio.
func take_overflow() -> Array[Dictionary]:
	var overflow: Array[Dictionary] = []
	while _messages.size() > max_messages:
		overflow.append(_messages.pop_front())
	return overflow


func clear() -> void:
	_messages.clear()
	summary = ""


func _add(role: String, text: String) -> void:
	_messages.append({"role": role, "content": text})
