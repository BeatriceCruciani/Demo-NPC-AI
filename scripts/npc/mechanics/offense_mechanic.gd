class_name OffenseMechanic
extends NpcMechanic
##Offesa: se il giocatore lo offende, l'NPC per alcune battute rifiuta qualsiasi azione.
##Il modello segnala l'offesa con un campo della risposta; durata e rifiuto sono gestiti dal
##codice, così l'NPC non cambia idea alla battuta successiva. Il conteggio sta nello stato
##dell'NPC e scala solo quando gli si parla: allontanarsi e tornare non lo azzera.
##Che cosa lo offende e per quanto si scelgono nella scheda.

const CONFIG_KEY := "offesa"
const FIELD := "offeso"
const STATE_TURNS := "turni_offeso"
const DEFAULT_TURNS := 3
const DEFAULT_TRIGGER := "un insulto, una minaccia o una grave scortesia"

var _turns: int      #battute in cui l'NPC rifiuta le azioni dopo un'offesa
var _trigger: String #che cosa offende l'NPC: decide quanto è permaloso


func _init(profile: NpcProfile) -> void:
	var config: Dictionary = profile.data[CONFIG_KEY]
	_turns = int(config.get("turni", DEFAULT_TURNS))
	_trigger = str(config.get("quando", DEFAULT_TRIGGER))


##La meccanica si attiva solo per gli NPC la cui scheda ha la sezione "offesa".
static func applies_to(profile: NpcProfile) -> bool:
	return profile.data.has(CONFIG_KEY)


##Finché è offeso, il modello sa che deve rifiutare: così il testo resta coerente con il controllo.
func prompt_sections(state: GameState) -> PackedStringArray:
	var left := _left(state)
	if left == 0:
		return PackedStringArray()
	return PackedStringArray([
		"Sei offeso con il giocatore per come ti ha trattato: per altre %d battute non gli vendi e non gli dai nulla, anche se si scusa." % left])


func format_fields() -> Dictionary:
	return {FIELD: "true solo se l'ultima battuta del giocatore è %s; altrimenti false" % _trigger}


func check_action(reply: NpcReply, state: GameState) -> String:
	if reply.action != NpcReply.NO_ACTION and _left(state) > 0:
		return "NPC offeso: rifiuta le azioni per altre %d battute" % _left(state)
	return ""


##Una nuova offesa fa ripartire il conteggio, altrimenti scala di una battuta.
func after_reply(reply: NpcReply, state: GameState) -> Dictionary:
	var offended := str(reply.data.get(FIELD, false)).to_lower() == "true"
	var left := _turns if offended else maxi(_left(state) - 1, 0)
	state.set_value(STATE_TURNS, left)
	return {FIELD: offended, STATE_TURNS: left}


static func _left(state: GameState) -> int:
	return int(state.get_value(STATE_TURNS, 0))
