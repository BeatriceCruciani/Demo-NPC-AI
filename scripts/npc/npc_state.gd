class_name NpcState
extends RefCounted
##Stato di un NPC che cambia durante la partita, la fiducia verso il giocatore.
##È separato dalla scheda e dalla memoria, che contiene la conversazione
##I valori iniziali vengono dalla scheda

signal changed(key: String, value: Variant)

var _initial: Dictionary
var _values: Dictionary = {}


func _init(initial_values: Dictionary = {}) -> void:
	_initial = _normalized(initial_values)
	reset()


## Riporta tutti i valori a quelli iniziali.
func reset() -> void:
	_values = _initial.duplicate(true)


func get_value(key: String, default: Variant = null) -> Variant:
	return _values.get(key, default)


## Aggiorna un valore e avvisa chi ascolta, solo se il valore cambia davvero.
func set_value(key: String, value: Variant) -> void:
	if _values.get(key) == value:
		return
	_values[key] = value
	changed.emit(key, value)


## Restituisce solo i valori indicati: è ciò che il PromptBuilder mostra al modello.
func select(keys: PackedStringArray) -> Dictionary:
	var selected := {}
	for key in keys:
		if _values.has(key):
			selected[key] = _values[key]
	return selected


## Il JSON legge tutti i numeri come decimali (30 diventa 30.0): quelli interi tornano interi.
static func _normalized(values: Dictionary) -> Dictionary:
	var result := {}
	for key in values:
		var value = values[key]
		if typeof(value) == TYPE_FLOAT and value == floorf(value):
			value = int(value)
		result[key] = value
	return result
