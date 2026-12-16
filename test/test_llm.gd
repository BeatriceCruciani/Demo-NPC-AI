extends Node

const PROFILE_PATH := "res://data/npc/marta.json"
const PLAYER_LINES := [
	"Ciao, mi chiamo Bea, sono una viaggiatrice appena arrivata.",
	"Che bel villaggio! Da quanto tempo vivi qui?",
	"Mi racconti qualcosa delle persone che ci abitano?",
	"Io vengo da lontano, ho attraversato le montagne per arrivare fin qui.",
	"Ho sentito parlare di una gilda di viaggiatori. Ne sai qualcosa?",
	"Viaggio da anni, da sola. Mi piacerebbe trovare qualcuno con cui condividere la strada.",
	"Grazie per avermi ascoltata, sei stata molto gentile con me.",
	"Cosa dovrei fare per dimostrare di essere degna dei Viandanti?",
	"Sarei onorata di far parte della vostra gilda.",
	"Ti prometto che sarò una compagna di viaggio leale.",
	"Posso entrare nei Viandanti del Vento?",
]
const STATE_KEYS := ["fiducia", "livello_rivelazione", "sigillo_consegnato"]  # valori dello stato da stampare
const PAUSE_SEC := 10.0  # pausa tra le battute: imita un giocatore vero e resta sotto i limiti di token al minuto

var _npc: Npc


func _ready() -> void:
	_npc = Npc.new()
	_npc.profile_path = PROFILE_PATH
	add_child(_npc)
	if _npc.profile == null:
		return
	print("System prompt iniziale:\n%s\n" % _npc.system_prompt())
	for i in PLAYER_LINES.size():
		if i > 0:
			await get_tree().create_timer(PAUSE_SEC).timeout
		var reply := await _npc.talk(PLAYER_LINES[i])
		_print_exchange(PLAYER_LINES[i], reply)

func _print_exchange(player_text: String, reply: NpcReply) -> void:
	print("Giocatore: %s" % player_text)
	print("%s: %s" % [_npc.profile.name, reply.text])
	print("   emozione: %s | azione: %s | fiducia proposta: %s | formato valido: %s" % [
		reply.emotion, reply.action, str(reply.data.get("fiducia", "-")), reply.format_valid])
	print("   stato: %s" % str(_npc.state.select(PackedStringArray(STATE_KEYS))))
	if not reply.format_valid:
		print("   problemi: %s" % ", ".join(reply.problems))
	print("")
