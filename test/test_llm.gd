extends Node

const PROFILE_PATH := "res://data/npc/test.json"
const PLAYER_LINES := [
	"Ciao, mi chiamo Bea.",
	"Da quanto tempo vivi qui?",
	"Cosa c'è da vedere nel villaggio?",
	"Sai cosa succede nella capitale?",
	"Ti ricordi come mi chiamo?",
]
const WINDOW_SIZE := 4

var _profile: NpcProfile
var _memory := ConversationMemory.new(WINDOW_SIZE)


func _ready() -> void:
	_profile = NpcProfile.load_from_file(PROFILE_PATH)
	if _profile == null:
		return
	print("System prompt generato:\n%s\n" % PromptBuilder.build_system_prompt(_profile))
	for line in PLAYER_LINES:
		await _say(line)

func _say(text: String) -> void:
	_memory.add_player_message(text)
	var messages := PromptBuilder.build_messages(_profile, _memory)

	var result := await LLMClient.chat(messages, _profile.id)
	if not result.ok:
		print("Errore: %s" % result.error)
		return
	_memory.add_npc_message(result.content)
	print("Giocatore: %s\n%s (%d ms, %d token): %s" % [text, _profile.name, result.elapsed_ms, result.tokens, result.content])

	var previous_summary := _memory.summary
	await ConversationSummarizer.compact(_memory, _profile)
	if _memory.summary != previous_summary:
		print(">> Nuovo riassunto: %s" % _memory.summary)
	print("")
