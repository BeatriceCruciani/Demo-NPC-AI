extends Node

const PROFILE_PATH := "res://data/npc/test.json"
const PLAYER_LINES := [
	"Ciao, mi chiamo Bea.",
	"Da quanto tempo vivi qui?",
	"Ho perso il mio cane stamattina, sono preoccupata.",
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

	var result := await LLMClient.chat(messages, _profile.id, true)
	if not result.ok:
		print("Errore: %s" % result.error)
		return

	var reply := NpcReply.parse(result.content, _profile.actions)
	_memory.add_npc_message(reply.text)
	print("Giocatore: %s" % text)
	print("%s (%d ms, %d token): %s" % [_profile.name, result.elapsed_ms, result.tokens, reply.text])
	print("   emozione: %s | azione: %s | formato valido: %s" % [reply.emotion, reply.action, reply.format_valid])
	if not reply.format_valid:
		print("   problemi: %s" % ", ".join(reply.problems))

	await ConversationSummarizer.compact(_memory, _profile)
	print("")
