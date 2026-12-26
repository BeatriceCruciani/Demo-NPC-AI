class_name DialoguePanel
extends PanelContainer
##Pannello di dialogo con un NPC: mostra nome, cronologia e stato, e raccoglie il testo del giocatore.
##Si chiude con Esc o con il pulsante Chiudi, ma non mentre si aspetta una risposta.
##Se nessun modello risponde, offre una via d'uscita: riprovare la stessa battuta o salutare.

signal closed

const PLAYER_LABEL := "Tu"
const THINKING_TEXT := "%s sta pensando…"
const REJECTION_NOTE := "(Azione non eseguita: %s)"
const NO_MODEL_NOTE := "(Nessun modello disponibile: puoi riprovare o salutare)"
const RETRY_TEXT := "Riprova"
const GOODBYE_TEXT := "Arrivederci"

var _npc: Npc
var _last_npc_id := 0          #NPC dell'ultima conversazione: se cambia, la cronologia riparte da zero
var _awaiting_reply := false   #vero dalla battuta del giocatore all'arrivo della risposta
var _last_line := ""           #ultima battuta inviata; vuota se l'ultima richiesta era il saluto
var _choices: HBoxContainer    #via d'uscita mostrata quando nessun modello risponde

@onready var _name_label: Label = %NameLabel
@onready var _close_button: Button = %CloseButton
@onready var _history: RichTextLabel = %History
@onready var _status: Label = %StatusLabel
@onready var _text_field: LineEdit = %Input


func _ready() -> void:
	_text_field.text_submitted.connect(_on_text_submitted)
	_close_button.pressed.connect(_request_close)
	_create_choices()
	hide()


##Apre il pannello per parlare con l'NPC indicato; l'NPC saluta per primo.
##Se sta ancora finendo il turno precedente (riassunto in corso), non saluta di nuovo.
func open(npc: Npc) -> void:
	if npc.get_instance_id() != _last_npc_id:
		_history.clear()
		_last_npc_id = npc.get_instance_id()
	_npc = npc
	_name_label.text = npc.profile.name
	_npc.thinking_started.connect(_on_thinking_started)
	_npc.reply_ready.connect(_on_reply_ready)
	_npc.turn_finished.connect(_on_turn_finished)
	_choices.hide()
	_set_waiting(_npc.is_busy())
	show()
	_text_field.grab_focus()
	if not _npc.is_busy():
		_last_line = ""
		_npc.greet()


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
	_set_awaiting(false)
	_choices.hide()
	hide()
	closed.emit()


##Il giocatore ha premuto Invio nel campo di testo.
func _on_text_submitted(text: String) -> void:
	var line := text.strip_edges()
	if line.is_empty() or _npc == null or _npc.is_busy():
		return
	_text_field.clear()
	_append(PLAYER_LABEL, line)
	_last_line = line
	_npc.talk(line)  # la risposta arriva tramite il segnale reply_ready


##Reinvia l'ultima richiesta: la stessa battuta, già visibile nella cronologia, oppure il saluto.
func _retry() -> void:
	if _npc == null or _npc.is_busy():
		return
	if _last_line.is_empty():
		_npc.greet()
	else:
		_npc.talk(_last_line)


##L'NPC ha ricevuto la battuta o sta preparando il saluto: da qui alla risposta
##il pannello non si può chiudere.
func _on_thinking_started() -> void:
	_choices.hide()
	_set_awaiting(true)
	_set_waiting(true)


##Mostra la risposta e l'eventuale azione rifiutata. Se è una risposta di riserva, nessun
##modello ha risposto: compare la via d'uscita. Il campo resta bloccato fino a
##turn_finished, perché l'NPC può ancora star riassumendo la conversazione.
func _on_reply_ready(reply: NpcReply) -> void:
	_set_awaiting(false)
	_status.hide()
	_append("%s (%s)" % [_npc.profile.name, reply.emotion], reply.text)
	if not reply.rejection.is_empty():
		_append_note(REJECTION_NOTE % reply.rejection)
	if reply.is_fallback:
		_append_note(NO_MODEL_NOTE)
		_choices.show()


##Il turno è finito: il giocatore può scrivere di nuovo.
func _on_turn_finished() -> void:
	_set_waiting(false)
	_text_field.grab_focus()


##In attesa della risposta il pannello non si può chiudere, né con Esc né con il pulsante.
func _set_awaiting(awaiting: bool) -> void:
	_awaiting_reply = awaiting
	_close_button.disabled = awaiting


##Durante l'attesa mostra lo stato e blocca il campo di testo.
func _set_waiting(waiting: bool) -> void:
	_status.text = THINKING_TEXT % _npc.profile.name
	_status.visible = waiting
	_text_field.editable = not waiting


##Crea i pulsanti della via d'uscita sopra il campo di testo, nascosti finché non servono.
func _create_choices() -> void:
	_choices = HBoxContainer.new()
	_choices.add_child(_create_button(RETRY_TEXT, _retry))
	_choices.add_child(_create_button(GOODBYE_TEXT, _request_close))
	var container := _text_field.get_parent()
	container.add_child(_choices)
	container.move_child(_choices, _text_field.get_index())
	_choices.hide()


func _create_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	return button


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
