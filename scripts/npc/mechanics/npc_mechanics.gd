class_name NpcMechanic
extends RefCounted
##Meccanica di gioco opzionale di un NPC, come il commercio.
##Estende il comportamento generico dell'NPC senza modificarlo: aggiunge azioni, sezioni
##al prompt e campi alla risposta, e controlla le azioni proposte dal modello prima di eseguirle.


##Tutte le azioni che un NPC può proporre: "nessuna" più quelle delle sue meccaniche.
static func actions_of(mechanics: Array[NpcMechanic]) -> PackedStringArray:
	var result := PackedStringArray([NpcReply.NO_ACTION])
	for mechanic in mechanics:
		result.append_array(mechanic.actions())
	return result


##Azioni che la meccanica aggiunge a quelle dell'NPC.
func actions() -> PackedStringArray:
	return PackedStringArray()


## Sezioni da aggiungere al system prompt.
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
