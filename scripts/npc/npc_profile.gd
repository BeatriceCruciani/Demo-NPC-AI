class_name NpcProfile
extends RefCounted
##Scheda di un personaggio, letta da file JSON in data/npc/.
##Contiene solo dati statici: ciò che cambia durante la partita sta in GameState.

const REQUIRED_FIELDS := ["id", "nome", "ruolo", "stile"]
const DEFAULT_GREETING := "Ciao. Posso aiutarti?"
const DEFAULT_FALLBACK := "Scusa, non ho capito bene. Puoi ripetere?"
const DEFAULT_REFUSAL := "Mi dispiace, questo non posso farlo."

var id: String
var name: String
var role: String
var style: String
var greeting_text: String  #saluto usato quando il modello non riesce a generarlo
var fallback_text: String  #frase detta quando la richiesta al modello fallisce
var refusal_text: String   #frase detta quando il gioco rifiuta l'azione proposta dal modello
var traits := PackedStringArray()
var knowledge := PackedStringArray()
var data: Dictionary = {}  #scheda completa: le meccaniche ne leggono i propri campi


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
	profile.greeting_text = parsed.get("saluto", DEFAULT_GREETING)
	profile.fallback_text = parsed.get("risposta_di_riserva", DEFAULT_FALLBACK)
	profile.refusal_text = parsed.get("risposta_di_rifiuto", DEFAULT_REFUSAL)
	profile.traits = PackedStringArray(parsed.get("carattere", []))
	profile.knowledge = PackedStringArray(parsed.get("conoscenze", []))
	return profile
