class_name NpcMechanic
extends RefCounted
##Meccanica di gioco opzionale di un NPC, come la fiducia o il commercio.
##Estende il comportamento generico dell'NPC senza modificarlo.

## Sezioni da aggiungere al system prompt.
func prompt_sections(_state: NpcState) -> PackedStringArray:
	return PackedStringArray()


##Campi aggiuntivi del JSON di risposta.
func format_fields() -> Dictionary:
	return {}


##Applica allo stato ciò che il modello ha proposto e restituisce i dettagli per il registro.
func apply(_reply: NpcReply, _state: NpcState) -> Dictionary:
	return {}
