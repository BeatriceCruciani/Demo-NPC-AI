class_name ConversationMemory
extends RefCounted
##Memoria a breve termine di una conversazione con un NPC.
##Conserva gli ultimi messaggi e un riassunto di quelli precedenti,
##così ogni richiesta al modello resta entro il limite di token.

##Il riassunto è presentato come ricordo dell'NPC: scelta del 15/12 (con "riassunto"
##il modello non usava le informazioni, ad esempio il nome del giocatore).
const SUMMARY_PREFIX := "Ciò che ricordi della conversazione finora: "

var _max_messages: int
var summary: String = ""
var _messages: Array[Dictionary] = []

func _init(window_size: int) -> void:
	_max_messages = window_size


func add_player_message(text: String) -> void:
	_messages.append(ChatMessage.user(text))


func add_npc_message(text: String) -> void:
	_messages.append(ChatMessage.assistant(text))


##Toglie l'ultima battuta del giocatore se è rimasta senza risposta, per esempio quando
##la richiesta fallisce. Così la finestra alterna sempre giocatore e NPC.
func discard_last_player_message() -> void:
	if not _messages.is_empty() and ChatMessage.role_of(_messages.back()) == ChatMessage.ROLE_USER:
		_messages.pop_back()


##Messaggi da inviare al modello: riassunto seguito dalla finestra recente.
func get_context() -> Array[Dictionary]:
	var context: Array[Dictionary] = []
	if not summary.is_empty():
		context.append(ChatMessage.system(SUMMARY_PREFIX + summary))
	context.append_array(_messages)
	return context

func is_over_limit() -> bool:
	return _messages.size() > _max_messages

##Rimuove e restituisce i messaggi in eccesso a partire dal più vecchio.
func take_overflow() -> Array[Dictionary]:
	var overflow: Array[Dictionary] = []
	while _messages.size() > _max_messages:
		overflow.append(_messages.pop_front())
	return overflow

##Rimette in testa i messaggi rimossi, nello stesso ordine
##usato solo se il riassunto non riesce,
##così nessun messaggio va perso.
func restore_overflow(messages: Array[Dictionary]) -> void:
	for i in range(messages.size() - 1, -1, -1):
		_messages.push_front(messages[i])
