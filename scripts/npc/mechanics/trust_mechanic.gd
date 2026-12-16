class_name TrustMechanic
extends NpcMechanic
##Fiducia dell'NPC verso il giocatore. Dopo ogni battuta il modello propone una variazione,
##che viene limitata e applicata allo stato. Superate le soglie si raggiungono i livelli di
##rivelazione, che aggiungono al prompt parti del segreto: sotto soglia il modello non lo conosce.

const CONFIG_KEY := "fiducia"
const REVELATIONS_KEY := "rivelazioni"
const FIELD := "fiducia"
const STATE_TRUST := "fiducia"
const STATE_LEVEL := "livello_rivelazione"

var _max_change: int
var _min: int
var _max: int
var _rises := PackedStringArray()
var _falls := PackedStringArray()
var _guide := PackedStringArray()
var _revelations: Array[Dictionary] = []
var min_value: int:
	get: return _min
var max_value: int:
	get: return _max


func _init(profile: NpcProfile) -> void:
	var config: Dictionary = profile.data.get(CONFIG_KEY, {})
	_max_change = int(config.get("variazione_massima", 10))
	_min = int(config.get("minimo", 0))
	_max = int(config.get("massimo", 100))
	_rises = PackedStringArray(config.get("sale", []))
	_falls = PackedStringArray(config.get("scende", []))
	_guide = PackedStringArray(config.get("guida", []))
	for revelation in profile.data.get(REVELATIONS_KEY, []):
		_revelations.append({"soglia": int(revelation["soglia"]), "testo": str(revelation["testo"])})
	_revelations.sort_custom(func(a, b): return a["soglia"] < b["soglia"])


##La meccanica si attiva solo per gli NPC la cui scheda ha sezione della fiducia.
static func applies_to(profile: NpcProfile) -> bool:
	return profile.data.has(CONFIG_KEY)


##Criteri della fiducia e testi del segreto dei livelli già raggiunti.
func prompt_sections(state: NpcState) -> PackedStringArray:
	var sections := PackedStringArray([_trust_section()])
	var level: int = state.get_value(STATE_LEVEL, 0)
	for i in range(mini(level, _revelations.size())):
		sections.append("Segreto: " + _revelations[i]["testo"])
	return sections


func format_fields() -> Dictionary:
	return {FIELD: "un numero intero tra -%d e %d: di quanto cambia la tua fiducia dopo l'ultima battuta del giocatore, secondo la guida" % [_max_change, _max_change]}


##Limita la variazione proposta, aggiorna la fiducia e il livello di rivelazione.
func apply(reply: NpcReply, state: NpcState) -> Dictionary:
	var proposed := _read_proposed(reply)
	var applied := clampi(proposed, -_max_change, _max_change)
	var trust := clampi(int(state.get_value(STATE_TRUST, _min)) + applied, _min, _max)
	state.set_value(STATE_TRUST, trust)
	var level := maxi(int(state.get_value(STATE_LEVEL, 0)), _level_for(trust))
	state.set_value(STATE_LEVEL, level)
	return {"fiducia_proposta": proposed, "fiducia_applicata": applied, "fiducia": trust, "livello": level}


##La variazione proposta dal modello
func _read_proposed(reply: NpcReply) -> int:
	var value = reply.data.get(FIELD)
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		reply.add_problem("campo '%s' mancante o non numerico, usato 0" % FIELD)
		return 0
	return int(value)


##Il livello corrispondente a un valore di fiducia.
func _level_for(trust: int) -> int:
	var level := 0
	for i in _revelations.size():
		if trust >= _revelations[i]["soglia"]:
			level = i + 1
	return level


func _trust_section() -> String:
	return "\n\n".join(PackedStringArray([
		"Fiducia verso il giocatore: va da %d (nessuna) a %d (piena). Più è bassa, più mantieni le distanze." % [_min, _max],
		PromptBuilder.list_section("La fiducia aumenta quando", _rises),
		PromptBuilder.list_section("La fiducia diminuisce quando", _falls),
		PromptBuilder.list_section("Come scegliere la variazione", _guide),
	]))
