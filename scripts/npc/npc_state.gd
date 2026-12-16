class_name NpcState
extends RefCounted
##Stato di un NPC che cambia durante la partita, la fiducia verso il giocatore.
##È separato dalla scheda e dalla memoria, che contiene la conversazione
##I valori iniziali vengono dalla scheda

signal changed(key: String, value: Variant)

var _initial: Dictionary
var _values: Dictionary = {}


func _init(initial_values: Dictionary = {}) -> void:
	_initial = {}
	for key in initial_values:
		_initial[key] = _normalized(initial_values[key])
	reset()


##Riporta tutti i valori a quelli iniziali.
func reset() -> void:
	_values = _initial.duplicate(true)


func get_value(key: String, default: Variant = null) -> Variant:
	return _values.get(key, default)


##Aggiorna un valore e avvisa chi ascolta, solo se il valore cambia davvero.
func set_value(key: String, value: Variant) -> void:
	value = _normalized(value)
	if _values.has(key) and typeof(_values[key]) == typeof(value) and _values[key] == value:
		return
	_values[key] = value
	changed.emit(key, value)


##Restituisce solo i valori indicati
func select(keys: PackedStringArray) -> Dictionary:
	var selected := {}
	for key in keys:
		if _values.has(key):
			selected[key] = _values[key]
	return selected


##Il JSON legge tutti i numeri come decimali
static func _normalized(value: Variant) -> Variant:
	if typeof(value) == TYPE_FLOAT and value == floorf(value):
		return int(value)
	return value
