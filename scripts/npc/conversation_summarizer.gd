class_name ConversationSummarizer
extends RefCounted
##Condensa i messaggi usciti dalla finestra di una ConversationMemory in un riassunto breve,
## È separato dalla memoria per singola responsabilità.

const INSTRUCTIONS := "Sei la memoria di %s. Aggiorna ciò che %s ricorda della conversazione con il giocatore. Scrivi in italiano, al massimo 50 parole, solo i fatti utili da ricordare: il nome e le informazioni date dal giocatore, ciò che %s ha detto di sé, le richieste e gli accordi. Indica sempre chi ha detto cosa. Non descrivere i saluti e non aggiungere nulla che non sia stato detto."
const PLAYER_LABEL := "Giocatore"
const LOG_SUFFIX := "_riassunto"


##Se la finestra è piena, unisce il riassunto precedente e i messaggi in eccesso in un nuovo riassunto.
##Usa lo stesso backend dell'NPC, così dialogo e riassunti dipendono dallo stesso modello.
##Il turno è quello della battuta che ha riempito la finestra: nei registri lega il riassunto a quello scambio.
static func compact(memory: ConversationMemory, profile: NpcProfile, turn: int,
		backend_name: String = LLMClient.DEFAULT_BACKEND) -> void:
	if not memory.is_over_limit():
		return
	var overflow := memory.take_overflow()
	var messages: Array = [
		ChatMessage.system(INSTRUCTIONS % [profile.name, profile.name, profile.name]),
		ChatMessage.user(_format(memory.summary, overflow, profile.name)),
	]
	var result := await LLMClient.chat(messages, profile.id + LOG_SUFFIX, turn, false, backend_name)
	if result.ok:
		memory.summary = result.content
	else:
		memory.restore_overflow(overflow)


##Trasforma riassunto precedente e messaggi in un testo da riassumere.
static func _format(previous_summary: String, messages: Array[Dictionary], npc_name: String) -> String:
	var lines := PackedStringArray()
	if not previous_summary.is_empty():
		lines.append("Ricordi precedenti: " + previous_summary)
	for message in messages:
		var is_player := ChatMessage.role_of(message) == ChatMessage.ROLE_USER
		var speaker := PLAYER_LABEL if is_player else npc_name
		lines.append("%s: %s" % [speaker, ChatMessage.content_of(message)])
	return "\n".join(lines)
