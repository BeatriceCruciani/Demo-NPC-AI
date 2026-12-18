class_name NpcProfile
extends RefCounted
##Scheda di un personaggio, letta da file JSON in data/npc/.
##Contiene solo dati statici: ciò che cambia durante la partita sta in GameState.

const REQUIRED_FIELDS := ["id", "nome", "ruolo", "stile"]
const DEFAULT_FALLBACK := "Scusa, non ho capito bene. Puoi ripetere?"
const DEFAULT_REFUSAL := "Mi dispiace, questo non posso farlo."

var id: String
var name: String
var role: String
var style: String
var fallback_text: String
var refusal_text: String
var traits := PackedStringArray()
var knowledge := PackedStringArray()
var data: Dictionary = {}


##Legge e controlla una scheda.
static func load_from_file(path: String) -> NpcProfile:
	var parsed = JsonFile.read(path, TYPE_DICTIONARY)
	if parsed == null:
		return null
	for field in REQUIRED_FIELDS:
		if not parsed.has(field):
			push_error("NpcProfile: campo '%s' mancante in %s" % [field, path])
			return null

	var profile := NpcProfile.new()
	profile.data = parsed
	profile.id = parsed["id"]
	profile.name = parsed["nome"]
	profile.role = parsed["ruolo"]
	profile.style = parsed["stile"]
	profile.fallback_text = parsed.get("risposta_di_riserva", DEFAULT_FALLBACK)
	profile.refusal_text = parsed.get("risposta_di_rifiuto", DEFAULT_REFUSAL)
	profile.traits = PackedStringArray(parsed.get("carattere", []))
	profile.knowledge = PackedStringArray(parsed.get("conoscenze", []))
	return profile
