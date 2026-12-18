class_name DialoguePanel
extends PanelContainer
##Pannello di dialogo con un NPC: mostra nome, cronologia e stato, e raccoglie il testo del giocatore.
##Si chiude con Esc o con il pulsante Chiudi, ma non mentre si aspetta una risposta.

signal closed

const PLAYER_LABEL := "Tu"
const REJECTION_NOTE := "(Azione non eseguita: %s)"

var _npc: Npc
var _last_npc_id := 0          #NPC dell'ultima conversazione: se cambia, la cronologia riparte da zero
var _awaiting_reply := false   #vero dalla battuta del giocatore all'arrivo della risposta

@onready var _name_label: Label = %NameLabel
@onready var _close_button: Button = %CloseButton
@onready var _history: RichTextLabel = %History
@onready var _status: Label = %StatusLabel
@onready var _text_field: LineEdit = %Input


func _ready() -> void:
	_text_field.text_submitted.connect(_on_text_submitted)
	_close_button.pressed.connect(_request_close)
	hide()


## Apre il pannello per parlare con l'NPC indicato.
func open(npc: Npc) -> void:
	if npc.get_instance_id() != _last_npc_id:
		_history.clear()
		_last_npc_id = npc.get_instance_id()
	_npc = npc
	_name_label.text = npc.profile.name
	_npc.thinking_started.connect(_on_thinking_started)
	_npc.reply_ready.connect(_on_reply_ready)
	_npc.turn_finished.connect(_on_turn_finished)
	_set_waiting(_npc.is_busy())
	show()
	_text_field.grab_focus()


##Esc viene letto in _input, prima del campo di testo: altrimenti il campo lo userebbe
##per togliersi il focus e il pannello non lo riceverebbe mai.
func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_request_close()


##Chiude il pannello, ma non mentre si aspetta una risposta:
##chiudendo ora la risposta finirebbe in memoria senza essere mai mostrata.
func _request_close() -> void:
	if not _awaiting_reply:
		_close()


##Chiude il pannello e si scollega dall'NPC.
func _close() -> void:
	if _npc != null:
		_npc.thinking_started.disconnect(_on_thinking_started)
		_npc.reply_ready.disconnect(_on_reply_ready)
		_npc.turn_finished.disconnect(_on_turn_finished)
		_npc = null
	_awaiting_reply = false
	hide()
	closed.emit()


##Il giocatore ha premuto Invio nel campo di testo.
func _on_text_submitted(text: String) -> void:
	var line := text.strip_edges()
	if line.is_empty() or _npc == null or _npc.is_busy():
		return
	_text_field.clear()
	_append(PLAYER_LABEL, line)
	_npc.talk(line)  # la risposta arriva tramite il segnale reply_ready


func _on_thinking_started() -> void:
	_awaiting_reply = true
	_close_button.disabled = true
	_set_waiting(true)


func _on_reply_ready(reply: NpcReply) -> void:
	_awaiting_reply = false
	_close_button.disabled = false
	_status.hide()
	_append("%s (%s)" % [_npc.profile.name, reply.emotion], reply.text)
	if not reply.rejection.is_empty():
		_append_note(REJECTION_NOTE % reply.rejection)


##Il turno è finito. Il giocatore può scrivere
func _on_turn_finished() -> void:
	_set_waiting(false)
	_text_field.grab_focus()


##Durante l'attesa mostra lo stato e blocca il campo di testo.
func _set_waiting(waiting: bool) -> void:
	_status.text = "%s sta pensando…" % _npc.profile.name
	_status.visible = waiting
	_text_field.editable = not waiting


##Aggiunge una riga alla cronologia, con il nome di chi parla in grassetto.
func _append(speaker: String, text: String) -> void:
	_history.push_bold()
	_history.add_text(speaker + ": ")
	_history.pop()
	_history.add_text(text + "\n\n")


##Aggiunge una nota di sistema in corsivo.
func _append_note(text: String) -> void:
	_history.push_italics()
	_history.add_text(text + "\n\n")
	_history.pop()
