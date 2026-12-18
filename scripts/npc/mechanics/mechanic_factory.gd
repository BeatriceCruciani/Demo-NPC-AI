class_name MechanicFactory
extends RefCounted
##Crea le meccaniche di gioco previste dalla scheda di un NPC.
##Ogni meccanica dichiara da sola se si applica alla scheda e si crea con
##gli stessi parametri.


static func create_for(profile: NpcProfile, state: GameState) -> Array[NpcMechanic]:
	var mechanics: Array[NpcMechanic] = []
	for mechanic in _available():
		if mechanic.applies_to(profile):
			mechanics.append(mechanic.new(profile, state))
	return mechanics


##Meccaniche disponibili, nell'ordine in cui controllano le azioni.
##L'offesa è la prima, se l'NPC è offeso il rifiuto riporta il motivo.
static func _available() -> Array:
	return [OffenseMechanic, TradeMechanic]
