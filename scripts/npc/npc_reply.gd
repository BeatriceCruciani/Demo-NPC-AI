class_name NpcReply
extends RefCounted
##Risposta strutturata di un NPC, letta dal JSON prodotto dal modello:
##testo da mostrare, emozione e azione proposta. I campi aggiunti dalle meccaniche
##(ad esempio l'oggetto da vendere) restano in data, dove ogni meccanica legge i propri.

const FIELD_TEXT := "risposta"
const FIELD_EMOTION := "emozione"
const FIELD_ACTION := "azione"
const EMOTIONS := ["calma", "gioia", "tristezza", "rabbia", "sorpresa", "diffidenza"]
const DEFAULT_EMOTION := "calma"
const NO_ACTION := "nessuna"

var text: String = ""
var emotion: String = DEFAULT_EMOTION
var action: String = NO_ACTION
var data: Dictionary = {}           #JSON completo restituito dal modello
var format_valid: bool = true
var is_fallback: bool = false
var problems := PackedStringArray() #problemi di formato trovati, per il registro
var rejection: String = ""          #motivo per cui il gioco ha rifiutato l'azione, se rifiutata
var model_text: String = ""         #testo scritto dal modello, se sostituito dal rifiuto


##Legge il contenuto restituito dal modello. Un JSON non valido è un caso previsto:
##JSON.new().parse() lo segnala con un codice d'errore, senza stampare errori nel debugger,
##e il problema viene annotato nella risposta per il registro.
static func parse(content: String, allowed_actions: PackedStringArray) -> NpcReply:
	var reply := NpcReply.new()
	var json := JSON.new()
	if json.parse(content) != OK or typeof(json.data) != TYPE_DICTIONARY:
		reply.text = content.strip_edges()
		reply._add_problem("JSON non valido: testo usato così com'è")
		return reply

	var parsed: Dictionary = json.data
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


##Scarta l'azione proposta dal modello perché il gioco non la permette: la risposta diventa
##la frase di rifiuto, così il testo non contraddice lo stato. Il testo originale resta in
##model_text per il registro.
func reject_action(reason: String, refusal_text: String) -> void:
	model_text = text
	text = refusal_text
	action = NO_ACTION
	rejection = reason


##Annota un problema di formato.
func _add_problem(problem: String) -> void:
	format_valid = false
	problems.append(problem)


##Legge un campo e controlla che ci sia e che il valore sia tra quelli ammessi;
##altrimenti annota il problema e usa il valore predefinito.
func _pick(field: String, allowed: PackedStringArray, fallback_value: String) -> String:
	if not data.has(field):
		_add_problem("campo '%s' mancante, usato '%s'" % [field, fallback_value])
		return fallback_value
	var value := str(data[field]).strip_edges().to_lower()
	if allowed.has(value):
		return value
	_add_problem("%s '%s' non ammessa, usato '%s'" % [field, value, fallback_value])
	return fallback_value
