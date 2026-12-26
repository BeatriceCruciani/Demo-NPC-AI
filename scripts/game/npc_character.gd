class_name NpcCharacter
extends StaticBody3D
##Corpo di un NPC nella scena 3D: modello con animazione di riposo e nome sopra la testa.
##Scheda, modello e backend si scelgono per ogni istanza dall'Inspector, così la stessa scena
##serve per tutti gli NPC. Segnala quando il giocatore è vicino per parlare;
##la conversazione è gestita dal componente Npc figlio.

signal player_in_range(character: NpcCharacter)
signal player_out_of_range(character: NpcCharacter)

const GROUP := "npc_characters"

@export_file("*.json") var profile_path: String  #scheda dell'NPC in data/npc/
@export var model_scene: PackedScene              #modello 3D (.glb) del personaggio
@export var backend_name := "cloud"               #sezione di backends.cfg usata da questo NPC

@onready var npc: Npc = $Npc
@onready var _label: Label3D = $NameLabel
@onready var _area: Area3D = $InteractionArea
@onready var _model_root: Node3D = $ModelRoot


##Scheda e backend vanno passati al componente Npc prima che si prepari: _enter_tree del
##padre viene eseguito prima del _ready dei figli.
func _enter_tree() -> void:
	add_to_group(GROUP)
	var child := $Npc as Npc
	child.profile_path = profile_path
	child.backend_name = backend_name


##Senza una scheda valida l'NPC resta in scena ma non diventa interagibile:
##l'area si collega solo dopo il controllo, così il DialogueController non lo vede mai.
func _ready() -> void:
	_add_model()
	if npc.profile == null:
		return
	_label.text = npc.profile.name
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)


##Crea il modello scelto nell'Inspector e avvia l'animazione di riposo.
func _add_model() -> void:
	if model_scene == null:
		push_error("NpcCharacter %s: modello non impostato" % name)
		return
	var model := model_scene.instantiate()
	_model_root.add_child(model)
	var animation := CharacterAnimation.player_of(model)
	if animation != null:
		animation.play(CharacterAnimation.IDLE)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		player_in_range.emit(self)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		player_out_of_range.emit(self)
