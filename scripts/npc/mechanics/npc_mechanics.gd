class_name NpcMechanic
extends RefCounted
##Meccanica di gioco opzionale di un NPC, come il commercio o l'offesa.
##Estende il comportamento generico dell'NPC senza modificarlo: aggiunge azioni, sezioni
##al prompt e campi alla risposta, controlla le azioni proposte dal modello prima di eseguirle.
##Ogni meccanica concreta offre static func applies_to(profile) e _init(profile, state),
##così MechanicFactory le crea tutte allo stesso modo.


##Tutte le azioni che un NPC può proporre, "nessuna" più quelle delle sue meccaniche.
static func actions_of(mechanics: Array[NpcMechanic]) -> PackedStringArray:
	var result := PackedStringArray([NpcReply.NO_ACTION])
	for mechanic in mechanics:
		result.append_array(mechanic.actions())
	return result


##Azioni che la meccanica aggiunge a quelle dell'NPC.
func actions() -> PackedStringArray:
	return PackedStringArray()


##Sezioni da aggiungere al system prompt.
func prompt_sections(_state: GameState) -> PackedStringArray:
	return PackedStringArray()


##Campi aggiuntivi del JSON di risposta.
func format_fields() -> Dictionary:
	return {}


##Motivo per cui l'azione proposta non è possibile, oppure una stringa vuota se è ammessa.
func check_action(_reply: NpcReply, _state: GameState) -> String:
	return ""


##Esegue gli effetti di un'azione ammessa e restituisce i dettagli per il registro.
func execute_action(_reply: NpcReply, _state: GameState) -> Dictionary:
	return {}


##Aggiorna lo stato dopo ogni risposta del modello e restituisce i dettagli per il registro.
func after_reply(_reply: NpcReply, _state: GameState) -> Dictionary:
	return {}
