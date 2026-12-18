class_name Player
extends CharacterBody3D
##Giocatore in terza persona: si muove con WASD rispetto alla telecamera e
##ruota la visuale con il mouse. Il modello si gira verso la direzione di marcia
##e alterna le animazioni di riposo e camminata.
##Esc libera il mouse per uscire dalla finestra; un clic lo cattura di nuovo.

const SPEED := 5.0
const MOUSE_SENSITIVITY := 0.003
const PITCH_MIN := deg_to_rad(-60.0)
const PITCH_MAX := deg_to_rad(10.0)
const TURN_SPEED := 10.0                        #velocità con cui il modello si gira
const IDLE_ANIMATION := "idle"
const WALK_ANIMATION := "walk"

var _controls_enabled := true

@onready var _spring_arm: SpringArm3D = $SpringArm3D
@onready var _model: Node3D = $Model
@onready var _animation := _model.find_child("AnimationPlayer") as AnimationPlayer


func _ready() -> void:
	# Il braccio della telecamera non deve "urtare" la capsula del giocatore stesso
	_spring_arm.add_excluded_object(get_rid())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


##Attiva o blocca movimento e visuale.
func set_controls_enabled(enabled: bool) -> void:
	_controls_enabled = enabled
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE


##Esc libera il mouse, un clic lo riprende; il mouse catturato ruota la visuale.
func _unhandled_input(event: InputEvent) -> void:
	if not _controls_enabled:
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_spring_arm.rotation.y -= event.relative.x * MOUSE_SENSITIVITY
		_spring_arm.rotation.x = clamp(
			_spring_arm.rotation.x - event.relative.y * MOUSE_SENSITIVITY, PITCH_MIN, PITCH_MAX)


##Movimento
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := Vector2.ZERO
	if _controls_enabled:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	#La direzione dei tasti viene ruotata come la telecamera.
	var direction := _spring_arm.global_transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
	direction.y = 0.0
	direction = direction.normalized()

	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		_face(direction, delta)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
	_play(WALK_ANIMATION if direction else IDLE_ANIMATION)

	move_and_slide()


##Gira gradualmente il modello verso la direzione di marcia (il modello importato guarda verso +Z).
func _face(direction: Vector3, delta: float) -> void:
	var target := atan2(direction.x, direction.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, target, TURN_SPEED * delta)


##Avvia un'animazione solo se non è già quella in corso, così non riparte da capo a ogni frame.
func _play(animation_name: String) -> void:
	if _animation.current_animation != animation_name:
		_animation.play(animation_name)
