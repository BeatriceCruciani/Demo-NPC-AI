class_name NpcProfile
extends RefCounted
##Scheda di un personaggio, letta da file JSON in data/npc/.
##Contiene solo dati statici.
## Lo stato durante la partita è gestito da NpcState.

const REQUIRED_FIELDS := ["id", "tipo", "nome", "ruolo", "stile"]
const DEFAULT_FALLBACK := "Scusa, non ho capito bene. Puoi ripetere?"

var id: String
var type: String
var name: String
var role: String
var style: String
var fallback_text: String
var traits := PackedStringArray()
var knowledge := PackedStringArray()
var actions := PackedStringArray()
var action_rules: Dictionary = {}
var initial_state: Dictionary = {}
var prompt_state_keys := PackedStringArray()
var data: Dictionary = {}


##Legge e controlla una scheda.
static func load_from_file(path: String) -> NpcProfile:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("NpcProfile: impossibile leggere %s" % path)
		return null
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("NpcProfile: %s non è un JSON valido" % path)
		return null
	for field in REQUIRED_FIELDS:
		if not parsed.has(field):
			push_error("NpcProfile: campo '%s' mancante in %s" % [field, path])
			return null

	var profile := NpcProfile.new()
	profile.data = parsed
	profile.id = parsed["id"]
	profile.type = parsed["tipo"]
	profile.name = parsed["nome"]
	profile.role = parsed["ruolo"]
	profile.style = parsed["stile"]
	profile.fallback_text = parsed.get("risposta_di_riserva", DEFAULT_FALLBACK)
	profile.traits = PackedStringArray(parsed.get("carattere", []))
	profile.knowledge = PackedStringArray(parsed.get("conoscenze", []))
	profile._read_actions(parsed.get("azioni", []))

	var state_data: Dictionary = parsed.get("stato", {})
	profile.initial_state = state_data.get("iniziale", {})
	profile.prompt_state_keys = PackedStringArray(state_data.get("nel_prompt", []))
	return profile
	
##Ogni azione può essere solo un nome o un oggetto con id e regole.
func _read_actions(entries: Array) -> void:
	actions = PackedStringArray([NpcReply.NO_ACTION])
	for entry in entries:
		var action_id: String = entry["id"] if typeof(entry) == TYPE_DICTIONARY else str(entry)
		if not actions.has(action_id):
			actions.append(action_id)
		if typeof(entry) == TYPE_DICTIONARY:
			action_rules[action_id] = entry
