class_name NpcReply
extends RefCounted
##Risposta strutturata di un NPC, letta dal JSON prodotto dal modello:
## testo da mostrare, emozione e azione proposta.

const FIELD_TEXT := "risposta"
const FIELD_EMOTION := "emozione"
const FIELD_ACTION := "azione"
const EMOTIONS := ["calma", "gioia", "tristezza", "rabbia", "sorpresa", "diffidenza"]
const DEFAULT_EMOTION := "calma"
const NO_ACTION := "nessuna"

var text: String = ""
var emotion: String = DEFAULT_EMOTION
var action: String = NO_ACTION
var data: Dictionary = {}
var format_valid: bool = true
var is_fallback: bool = false
var problems := PackedStringArray()
var rejection: String = ""

##Legge il contenuto restituito dal modello.
static func parse(content: String, allowed_actions: PackedStringArray) -> NpcReply:
	var reply := NpcReply.new()
	var parsed = JSON.parse_string(content)
	if typeof(parsed) != TYPE_DICTIONARY:
		reply.text = content.strip_edges()
		reply._add_problem("JSON non valido: testo usato così com'è")
		return reply

	reply.data = parsed
	reply.text = str(parsed.get(FIELD_TEXT, "")).strip_edges()
	if reply.text.is_empty():
		reply._add_problem("campo '%s' mancante o vuoto" % FIELD_TEXT)
	reply.emotion = reply._pick(FIELD_EMOTION, PackedStringArray(EMOTIONS), DEFAULT_EMOTION)
	reply.action = reply._pick(FIELD_ACTION, allowed_actions, NO_ACTION)
	return reply


##Risposta di riserva, usata quando la richiesta fallisce.
static func fallback(fallback_text: String, reason: String) -> NpcReply:
	var reply := NpcReply.new()
	reply.text = fallback_text
	reply.is_fallback = true
	reply._add_problem("risposta di riserva: " + reason)
	return reply


##Scarta l'azione proposta dal modello perché il gioco non la permette, conservandone il motivo.
func reject_action(reason: String) -> void:
	action = NO_ACTION
	rejection = reason


##Annota un problema di formato.
func _add_problem(problem: String) -> void:
	format_valid = false
	problems.append(problem)


##Legge un campo e controlla che il valore sia tra quelli ammessi.
func _pick(field: String, allowed: PackedStringArray, fallback_value: String) -> String:
	var value := str(data.get(field, fallback_value)).strip_edges().to_lower()
	if allowed.has(value):
		return value
	_add_problem("%s '%s' non ammessa, usato '%s'" % [field, value, fallback_value])
	return fallback_value
