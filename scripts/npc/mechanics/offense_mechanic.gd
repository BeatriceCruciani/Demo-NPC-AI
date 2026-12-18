class_name OffenseMechanic
extends NpcMechanic
##Offesa: se il giocatore lo offende, l'NPC per alcune battute rifiuta qualsiasi azione.
##Il modello segnala l'offesa con un campo della risposta. Durata e rifiuto sono gestiti dal
##codice, così l'NPC non cambia idea alla battuta successiva. Il conteggio sta nello stato
##dell'NPC e scala solo quando gli si parla. Allontanarsi e tornare non lo azzera.
##Che cosa lo offende e per quanto sono scelti nella scheda.

const CONFIG_KEY := "offesa"
const FIELD := "offeso"
const STATE_TURNS := "turni_offeso"
const DEFAULT_TURNS := 3
const DEFAULT_TRIGGER := "un insulto, una minaccia o una grave scortesia"

var _turns: int
var _trigger: String

func _init(profile: NpcProfile, _state: GameState) -> void:
	var config: Dictionary = profile.data[CONFIG_KEY]
	_turns = int(config.get("turni", DEFAULT_TURNS))
	_trigger = str(config.get("quando", DEFAULT_TRIGGER))


##La meccanica si attiva solo per gli NPC la cui scheda ha la sezione "offesa".
static func applies_to(profile: NpcProfile) -> bool:
	return profile.data.has(CONFIG_KEY)


##Finché è offeso, il modello sa che deve rifiutare.
func prompt_sections(state: GameState) -> PackedStringArray:
	var left := _left(state)
	if left == 0:
		return PackedStringArray()
	return PackedStringArray([
		"Il giocatore ti ha offeso: per altre %d battute non gli vendi e non gli dai nulla, anche se si scusa." % left])


##Campo con cui il modello segnala se l'ultima battuta del giocatore è un'offesa.
func format_fields() -> Dictionary:
	return {FIELD: "true solo se l'ultima battuta del giocatore è %s; altrimenti false" % _trigger}


##Rifiuta qualsiasi azione se l'NPC è già offeso o se viene offeso proprio in questa battuta.
func check_action(reply: NpcReply, state: GameState) -> String:
	if reply.action == NpcReply.NO_ACTION:
		return ""
	if _is_offended(reply):
		return "NPC offeso dal giocatore in questa battuta"
	var left := _left(state)
	if left > 0:
		return "NPC offeso: rifiuta le azioni per altre %d battute" % left
	return ""


##Una nuova offesa fa ripartire il conteggio, altrimenti scala di una battuta.
func after_reply(reply: NpcReply, state: GameState) -> Dictionary:
	var offended := _is_offended(reply)
	var left := _turns if offended else maxi(_left(state) - 1, 0)
	state.set_value(STATE_TURNS, left)
	return {FIELD: offended, STATE_TURNS: left}


##Vero se il modello ha segnalato un'offesa.
static func _is_offended(reply: NpcReply) -> bool:
	return str(reply.data.get(FIELD, false)).to_lower() == "true"


##Battute in cui l'NPC rifiuterà ancora le azioni.
static func _left(state: GameState) -> int:
	return int(state.get_value(STATE_TURNS, 0))
