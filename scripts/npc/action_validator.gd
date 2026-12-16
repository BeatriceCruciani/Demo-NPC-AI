class_name ActionValidator
extends RefCounted
##Controlla le azioni proposte dal modello sulle condizioni dichiarate nella scheda
##ed esegue gli effetti di quelle approvate.
const KEY_REQUIRES := "richiede"
const KEY_EFFECTS := "effetti"
const KEY_MIN := "min"


##Azioni che lo stato attuale permette: il PromptBuilder mostra al modello solo queste,
##così un'azione legata a un segreto non compare prima della rivelazione.
static func available(actions: PackedStringArray, rules: Dictionary, state: NpcState) -> PackedStringArray:
	var result := PackedStringArray()
	for action_id in actions:
		if check(action_id, rules, state).is_empty():
			result.append(action_id)
	return result


##Restituisce una stringa vuota se l'azione è ammessa, altrimenti il motivo del rifiuto.
static func check(action_id: String, rules: Dictionary, state: NpcState) -> String:
	if action_id == NpcReply.NO_ACTION:
		return ""
	var requires: Dictionary = rules.get(action_id, {}).get(KEY_REQUIRES, {})
	for key in requires:
		var reason := _check_condition(key, requires[key], state.get_value(key))
		if not reason.is_empty():
			return reason
	return ""


##Applica allo stato gli effetti di un'azione approvata.
static func execute(action_id: String, rules: Dictionary, state: NpcState) -> void:
	var effects: Dictionary = rules.get(action_id, {}).get(KEY_EFFECTS, {})
	for key in effects:
		state.set_value(key, effects[key])


##Una condizione è un valore da eguagliare o una soglia minima.
static func _check_condition(key: String, condition: Variant, value: Variant) -> String:
	if typeof(condition) == TYPE_DICTIONARY and condition.has(KEY_MIN):
		if value == null or value < condition[KEY_MIN]:
			return "%s è %s, serve almeno %s" % [key, str(value), str(condition[KEY_MIN])]
		return ""
	if value != condition:
		return "%s è %s, serve %s" % [key, str(value), str(condition)]
	return ""
