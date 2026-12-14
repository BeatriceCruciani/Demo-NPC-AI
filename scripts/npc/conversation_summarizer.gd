class_name ConversationSummarizer
extends RefCounted
##Condensa i messaggi usciti dalla finestra di una ConversationMemory in un riassunto breve,
##È separato dalla memoria per singola responsabilità:
##la memoria conserva i messaggi, il riassuntore li elabora.

const INSTRUCTIONS := "Riassumi in italiano, in massimo tre frasi, i fatti importanti di questa conversazione tra un giocatore e un personaggio: nomi, richieste, accordi e promesse. Non aggiungere nulla che non sia stato detto."
const LOG_SUFFIX := "_riassunto"  # distingue nel CSV le richieste di riassunto da quelle di dialogo


##Se la finestra è piena, unisce il riassunto precedente e i messaggi in eccesso
static func compact(memory: ConversationMemory, npc_id: String) -> void:
	if not memory.is_over_limit():
		return
	var overflow := memory.take_overflow()
	var messages: Array = [
		ChatMessage.system(INSTRUCTIONS),
		ChatMessage.user(_format(memory.summary, overflow)),
	]
	var result := await LLMClient.chat(messages, npc_id + LOG_SUFFIX)
	if result.ok:
		memory.summary = result.content
	else:
		memory.restore_overflow(overflow)


##Trasforma riassunto precedente e messaggi in un testo leggibile da riassumere.
static func _format(previous_summary: String, messages: Array[Dictionary]) -> String:
	var lines := PackedStringArray()
	if not previous_summary.is_empty():
		lines.append("Riassunto precedente: " + previous_summary)
	for message in messages:
		var is_player := ChatMessage.role_of(message) == ChatMessage.ROLE_USER
		var speaker := "Giocatore" if is_player else "Personaggio"
		lines.append("%s: %s" % [speaker, ChatMessage.content_of(message)])
	return "\n".join(lines)
