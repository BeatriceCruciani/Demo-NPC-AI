class_name NpcReply
extends RefCounted
##Risposta strutturata di un NPC, letta dal JSON prodotto dal modello:
##testo da mostrare, emozione e azione proposta.
##Controlla solo il formato (campi presenti, valori ammessi).

const FIELD_TEXT := "risposta"
const FIELD_EMOTION := "emozione"
const FIELD_ACTION := "azione"
const EMOTIONS := ["neutrale", "felice", "triste", "arrabbiato", "sorpreso", "diffidente"]
const DEFAULT_EMOTION := "neutrale"
const NO_ACTION := "nessuna"

var text: String = ""
var emotion: String = DEFAULT_EMOTION
var action: String = NO_ACTION
var format_valid: bool = true
var is_fallback: bool = false
var problems := PackedStringArray()


##Legge il contenuto restituito dal modello.
static func parse(content: String, allowed_actions: PackedStringArray) -> NpcReply:
	var reply := NpcReply.new()
	var data = JSON.parse_string(content)
	if typeof(data) != TYPE_DICTIONARY:
		reply.text = content.strip_edges()
		reply._flag("JSON non valido: testo usato così com'è")
		return reply

	reply.text = str(data.get(FIELD_TEXT, "")).strip_edges()
	if reply.text.is_empty():
		reply._flag("campo '%s' mancante o vuoto" % FIELD_TEXT)
	reply.emotion = reply._pick(data, FIELD_EMOTION, PackedStringArray(EMOTIONS), DEFAULT_EMOTION)
	reply.action = reply._pick(data, FIELD_ACTION, allowed_actions, NO_ACTION)
	return reply

##Risposta di riserva, usata quando la richiesta fallisce o il modello non produce testo.
static func fallback(fallback_text: String, reason: String) -> NpcReply:
	var reply := NpcReply.new()
	reply.text = fallback_text
	reply.is_fallback = true
	reply._flag("risposta di riserva: " + reason)
	return reply

##Legge un campo e controlla che il valore sia tra quelli ammessi.
func _pick(data: Dictionary, field: String, allowed: PackedStringArray, fallback_value: String) -> String:
	var value := str(data.get(field, fallback_value)).strip_edges().to_lower()
	if allowed.has(value):
		return value
	_flag("%s '%s' non ammessa, usato '%s'" % [field, value, fallback_value])
	return fallback_value


func _flag(problem: String) -> void:
	format_valid = false
	problems.append(problem)
