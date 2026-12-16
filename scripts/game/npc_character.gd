class_name NpcCharacter
extends StaticBody3D
##Corpo di un NPC nella scena 3D: mostra nome ed emozione sopra la testa.

@onready var npc: Npc = $Npc
@onready var _label: Label3D = $NameLabel


func _ready() -> void:
	if npc.profile == null:
		return
	_label.text = npc.profile.name
	npc.reply_ready.connect(_on_reply_ready)


##A ogni risposta, l'emozione compare sotto il nome.
func _on_reply_ready(reply: NpcReply) -> void:
	_label.text = "%s\n(%s)" % [npc.profile.name, reply.emotion]
