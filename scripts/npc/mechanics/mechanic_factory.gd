class_name MechanicFactory
extends RefCounted
##Crea le meccaniche di gioco previste dalla scheda di un NPC.

static func create_for(profile: NpcProfile) -> Array[NpcMechanic]:
	var mechanics: Array[NpcMechanic] = []
	if TrustMechanic.applies_to(profile):
		mechanics.append(TrustMechanic.new(profile))
	return mechanics
