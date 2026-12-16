class_name PromptBuilder
extends RefCounted
##Costruisce i messaggi da inviare al modello per un NPC,
##system prompt seguito dal contesto della memoria.

const GENERAL_RULES := [
	"Resta sempre nel personaggio.",
	"Se non sai qualcosa, dillo invece di inventare.",
	"Parla solo di ciò che il personaggio può sapere.",
	"Non promettere di fare cose che non rientrano tra le tue azioni: puoi solo parlare e compiere le azioni indicate nel formato.",
	"Non affidare al giocatore prove, compiti o missioni: nel gioco non esistono.",
]


##Messaggi completi per una richiesta.
static func build_messages(profile: NpcProfile, memory: ConversationMemory, state: NpcState,
		mechanics: Array[NpcMechanic] = []) -> Array:
	var messages: Array = [ChatMessage.system(build_system_prompt(profile, state, mechanics))]
	messages.append_array(memory.get_context())
	return messages


##Testo delle istruzioni per il modello, diviso in sezioni.
static func build_system_prompt(profile: NpcProfile, state: NpcState,
		mechanics: Array[NpcMechanic] = []) -> String:
	var sections := PackedStringArray([
		"Sei %s, %s." % [profile.name, profile.role],
		list_section("Carattere", profile.traits),
		"Stile: " + profile.style,
		list_section("Cosa sai", profile.knowledge),
		_state_section(state.select(profile.prompt_state_keys)),
	])
	for mechanic in mechanics:
		sections.append_array(mechanic.prompt_sections(state))
	sections.append(list_section("Regole", PackedStringArray(GENERAL_RULES)))
	sections.append(_format_section(profile, state, mechanics))

	var filled := PackedStringArray()
	for section in sections:
		if not section.is_empty():
			filled.append(section)
	return "\n\n".join(filled)


##Una sezione con titolo ed elenco puntato.
static func list_section(title: String, items: PackedStringArray) -> String:
	if items.is_empty():
		return ""
	var lines := PackedStringArray([title + ":"])
	for item in items:
		lines.append("- " + item)
	return "\n".join(lines)


##Lo stato visibile al modello come elenco "chiave: valore".
static func _state_section(visible_state: Dictionary) -> String:
	if visible_state.is_empty():
		return ""
	var lines := PackedStringArray(["Situazione attuale:"])
	for key in visible_state:
		lines.append("- %s: %s" % [key, str(visible_state[key])])
	return "\n".join(lines)


##Formato JSON della risposta. Tra le azioni compaiono solo quelle che lo stato
##attuale permette, valutate sullo stesso stato usato poi dall'ActionValidator.
static func _format_section(profile: NpcProfile, state: NpcState, mechanics: Array[NpcMechanic]) -> String:
	var actions := ActionValidator.available(profile.actions, profile.action_rules, state)
	var lines := PackedStringArray([
		"Formato: rispondi solo con un oggetto JSON con questi campi:",
		"- \"%s\": ciò che dici al giocatore" % NpcReply.FIELD_TEXT,
		"- \"%s\": una tra %s" % [NpcReply.FIELD_EMOTION, ", ".join(PackedStringArray(NpcReply.EMOTIONS))],
		"- \"%s\": una tra %s" % [NpcReply.FIELD_ACTION, ", ".join(actions)],
	])
	for mechanic in mechanics:
		var fields := mechanic.format_fields()
		for field in fields:
			lines.append("- \"%s\": %s" % [field, fields[field]])
	return "\n".join(lines)
