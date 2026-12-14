extends Node

const SYSTEM_PROMPT := "Sei un mercante di un villaggio. Rispondi in italiano, in massimo due frasi."
const PLAYER_LINES := [
	"Ciao, mi chiamo Bea.",
	"Cosa vendi?",
	"Quanto costa il miele?",
	"Hai anche delle candele?",
	"Ti ricordi come mi chiamo?",
]
const WINDOW_SIZE := 4  
var _memory := ConversationMemory.new(WINDOW_SIZE)


func _ready() -> void:
	for line in PLAYER_LINES:
		await _say(line)

##Invia una battuta del giocatore, salva la risposta e compatta la memoria se serve.
func _say(text: String) -> void:
	_memory.add_player_message(text)
	var messages: Array = [ChatMessage.system(SYSTEM_PROMPT)]
	messages.append_array(_memory.get_context())

	var result := await LLMClient.chat(messages)
	if not result.ok:
		print("Errore: %s" % result.error)
		return
	_memory.add_npc_message(result.content)
	print("Giocatore: %s\nNPC (%d ms, %d token): %s" % [text, result.elapsed_ms, result.tokens, result.content])

	var previous_summary := _memory.summary
	await ConversationSummarizer.compact(_memory, "test")
	if _memory.summary != previous_summary:
		print(">> Nuovo riassunto: %s" % _memory.summary)
	print("")
