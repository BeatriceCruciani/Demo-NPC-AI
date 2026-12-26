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
##Didascalie per il saluto iniziale, inviate come messaggio del giocatore: così il modello
##risponde a una situazione nuova invece di continuare la sua ultima battuta.
const GREETING_FIRST := "[Il giocatore si avvicina per la prima volta. Salutalo tu per primo, in personaggio. In questa risposta non compiere azioni: usa l'azione nessuna.]"
const GREETING_RETURN := "[Il giocatore si era allontanato e ora torna a parlarti. Salutalo di nuovo, in personaggio e tenendo conto di ciò che ricordi di lui, con una frase nuova: non ripetere frasi già dette. In questa risposta non compiere azioni: usa l'azione nessuna.]"
##Ricorda al modello che emozione e azione accettano solo i valori elencati, scritti così come sono.
const EXACT_VALUES_NOTE := "Per emozione e azione scrivi esattamente una delle parole elencate, senza modificarla: ogni altro valore viene ignorato."


##Messaggi completi per una richiesta.
static func build_messages(profile: NpcProfile, memory: ConversationMemory, state: GameState,
		mechanics: Array[NpcMechanic]) -> Array:
	var messages: Array = [ChatMessage.system(build_system_prompt(profile, state, mechanics))]
	messages.append_array(memory.get_context())
	return messages


##Messaggi per il saluto: gli stessi di una richiesta normale, più la didascalia della
##situazione (primo incontro o ritorno). La didascalia non entra in memoria.
static func build_greeting_messages(profile: NpcProfile, memory: ConversationMemory,
		state: GameState, mechanics: Array[NpcMechanic]) -> Array:
	var messages := build_messages(profile, memory, state, mechanics)
	var first_meeting := messages.size() == 1  #solo il system prompt: la memoria è vuota
	messages.append(ChatMessage.user(GREETING_FIRST if first_meeting else GREETING_RETURN))
	return messages


##Testo delle istruzioni per il modello, diviso in sezioni: quelle generali vengono dalla
##scheda, quelle specifiche dalle meccaniche dell'NPC.
static func build_system_prompt(profile: NpcProfile, state: GameState,
		mechanics: Array[NpcMechanic]) -> String:
	var sections := PackedStringArray([
		"Sei %s, %s." % [profile.name, profile.role],
		list_section("Carattere", profile.traits),
		"Stile: " + profile.style,
		list_section("Cosa sai", profile.knowledge),
	])
	for mechanic in mechanics:
		sections.append_array(mechanic.prompt_sections(state))
	sections.append(list_section("Regole", PackedStringArray(GENERAL_RULES)))
	sections.append(_format_section(mechanics))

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


##Formato JSON della risposta, con le azioni e i campi aggiunti dalle meccaniche.
##I valori ammessi sono tra virgolette, come vanno scritti nel JSON.
static func _format_section(mechanics: Array[NpcMechanic]) -> String:
	var lines := PackedStringArray([
		"Formato: rispondi solo con un oggetto JSON con questi campi:",
		"- \"%s\": ciò che dici al giocatore" % NpcReply.FIELD_TEXT,
		"- \"%s\": esattamente una tra %s" % [NpcReply.FIELD_EMOTION, _quoted(PackedStringArray(NpcReply.EMOTIONS))],
		"- \"%s\": esattamente una tra %s" % [NpcReply.FIELD_ACTION, _quoted(NpcMechanic.actions_of(mechanics))],
	])
	for mechanic in mechanics:
		var fields := mechanic.format_fields()
		for field in fields:
			lines.append("- \"%s\": %s" % [field, fields[field]])
	lines.append(EXACT_VALUES_NOTE)
	return "\n".join(lines)


##Valori ammessi tra virgolette e separati da virgole: "nessuna", "vendi".
static func _quoted(values: PackedStringArray) -> String:
	var quoted := PackedStringArray()
	for value in values:
		quoted.append("\"%s\"" % value)
	return ", ".join(quoted)
