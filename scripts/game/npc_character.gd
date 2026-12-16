class_name NpcCharacter
extends StaticBody3D
##Corpo di un NPC nella scena 3D, segnala quando il giocatore è vicino per parlare.
##La conversazione è gestita dal componente Npc figlio.

signal player_in_range(character: NpcCharacter)
signal player_out_of_range(character: NpcCharacter)

const GROUP := "npc_characters"

@onready var npc: Npc = $Npc
@onready var _label: Label3D = $NameLabel
@onready var _area: Area3D = $InteractionArea
@onready var _trust_bar: TrustBar = $TrustBar


func _enter_tree() -> void:
	add_to_group(GROUP)


##Senza una scheda valida l'NPC resta in scena ma non diventa interagibile:
##l'area si collega solo dopo il controllo, così il DialogueController non lo vede mai.
func _ready() -> void:
	if npc.profile == null:
		return
	_label.text = npc.profile.name
	_trust_bar.bind(npc)
	npc.reply_ready.connect(_on_reply_ready)
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)


##A ogni risposta, l'emozione compare sotto il nome.
func _on_reply_ready(reply: NpcReply) -> void:
	_label.text = "%s\n(%s)" % [npc.profile.name, reply.emotion]


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		player_in_range.emit(self)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		player_out_of_range.emit(self)
