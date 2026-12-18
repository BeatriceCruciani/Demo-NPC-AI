class_name CharacterAnimation
extends RefCounted
##Animazioni dei modelli dei personaggio. Usata sia dagli NPC sia dal giocatore.

const IDLE := "idle"
const WALK := "walk"


##Il lettore di animazioni contenuto in un modello importato.
static func player_of(model: Node) -> AnimationPlayer:
	return model.find_child("AnimationPlayer") as AnimationPlayer
