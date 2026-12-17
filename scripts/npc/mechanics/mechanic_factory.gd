class_name MechanicFactory
extends RefCounted
##Crea le meccaniche di gioco previste dalla scheda di un NPC.

static func create_for(profile: NpcProfile, state: GameState) -> Array[NpcMechanic]:
	var mechanics: Array[NpcMechanic] = []
	if OffenseMechanic.applies_to(profile):
		mechanics.append(OffenseMechanic.new(profile))
	if TradeMechanic.applies_to(profile):
		mechanics.append(TradeMechanic.new(profile, state))
	return mechanics
