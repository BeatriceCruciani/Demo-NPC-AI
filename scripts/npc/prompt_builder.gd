class_name PromptBuilder
extends RefCounted
##Costruisce i messaggi da inviare al modello per un NPC.
##system prompt seguito dal contesto della memoria.

const GENERAL_RULES := [
	"Resta sempre nel personaggio.",
	"Se non sai qualcosa, dillo invece di inventare.",
	"Parla solo di ciò che il personaggio può sapere.",
	"Non promettere di fare cose che non rientrano tra le tue azioni: puoi solo parlare e compiere le azioni indicate nel formato.",
]


##Messaggi completi per una richiesta
static func build_messages(profile: NpcProfile, memory: ConversationMemory, game_state: Dictionary = {}) -> Array:
	var messages: Array = [ChatMessage.system(build_system_prompt(profile, game_state))]
	messages.append_array(memory.get_context())
	return messages


##Testo delle istruzioni per il modello.
static func build_system_prompt(profile: NpcProfile, game_state: Dictionary = {}) -> String:
	var sections := [
		"Sei %s, %s." % [profile.name, profile.role],
		_list_section("Carattere", profile.traits),
		"Stile: " + profile.style,
		_list_section("Cosa sai", profile.knowledge),
		_state_section(game_state),
		_list_section("Regole", PackedStringArray(GENERAL_RULES)),
		_format_section(profile),
	]
	var filled := PackedStringArray()
	for section in sections:
		if not section.is_empty():
			filled.append(section)
	return "\n\n".join(filled)



##Una sezione con titolo ed elenco puntato
static func _list_section(title: String, items: PackedStringArray) -> String:
	if items.is_empty():
		return ""
	var lines := PackedStringArray([title + ":"])
	for item in items:
		lines.append("- " + item)
	return "\n".join(lines)


##Lo stato attuale del gioco come elenco "chiave: valore"
static func _state_section(game_state: Dictionary) -> String:
	if game_state.is_empty():
		return ""
	var lines := PackedStringArray(["Situazione attuale:"])
	for key in game_state:
		lines.append("- %s: %s" % [key, str(game_state[key])])
	return "\n".join(lines)

##Descrive il formato JSON della risposta, con i valori ammessi presi da NpcReply e dalla scheda.
static func _format_section(profile: NpcProfile) -> String:
	return "\n".join(PackedStringArray([
		"Formato: rispondi solo con un oggetto JSON con questi campi:",
		"- \"%s\": ciò che dici al giocatore" % NpcReply.FIELD_TEXT,
		"- \"%s\": una tra %s" % [NpcReply.FIELD_EMOTION, ", ".join(PackedStringArray(NpcReply.EMOTIONS))],
		"- \"%s\": una tra %s" % [NpcReply.FIELD_ACTION, ", ".join(profile.actions)],
	]))
