extends Node

const PROFILE_PATH := "res://data/npc/marta.json"
const PLAYER_LINES := [
	"Ciao, mi chiamo Bea.",
	"Da quanto tempo vivi qui?",
	"Ho perso il mio cane stamattina, sono preoccupata.",
	"Sai cosa succede nella capitale?",
	"Ti ricordi come mi chiamo?",
]

var _npc: Npc


func _ready() -> void:
	_npc = Npc.new()
	_npc.profile_path = PROFILE_PATH
	_npc.window_size = 4
	add_child(_npc)
	if _npc.profile == null:
		return
	print("System prompt generato:\n%s\n" % PromptBuilder.build_system_prompt(_npc.profile, _npc.prompt_state()))
	for line in PLAYER_LINES:
		var reply := await _npc.talk(line)
		_print_exchange(line, reply)


func _print_exchange(player_text: String, reply: NpcReply) -> void:
	print("Giocatore: %s" % player_text)
	print("%s: %s" % [_npc.profile.name, reply.text])
	print("   emozione: %s | azione: %s | formato valido: %s" % [reply.emotion, reply.action, reply.format_valid])
	if not reply.format_valid:
		print("   problemi: %s" % ", ".join(reply.problems))
	print("")
