extends Node
##Scena di prova: verifica che l'NPC ricordi quanto detto nei messaggi precedenti.

const SYSTEM_PROMPT := "Sei un mercante di un villaggio. Rispondi in italiano, in massimo due frasi."
const PLAYER_LINES := ["Ciao, mi chiamo Bea.", "Cosa vendi?", "Ti ricordi come mi chiamo?"]

var _memory := ConversationMemory.new()


func _ready() -> void:
	for line in PLAYER_LINES:
		await _say(line)


##Invia una battuta del giocatore con tutto il contesto e salva la risposta
func _say(text: String) -> void:
	_memory.add_player_message(text)
	var messages: Array = [{"role": "system", "content": SYSTEM_PROMPT}]
	messages.append_array(_memory.get_context())

	var result := await LLMClient.chat(messages)
	if result.ok:
		_memory.add_npc_message(result.content)
		print("Giocatore: %s\nNPC (%d ms, %d token): %s\n" % [text, result.elapsed_ms, result.tokens, result.content])
	else:
		print("Errore: %s" % result.error)
