extends Node
##Stato del giocatore per tutta la partita, condiviso da tutti gli NPC: monete e oggetti
##posseduti, uno per chiave con la quantità (ad esempio "spada": 1).
##I valori iniziali vengono da data/giocatore.json.

const DATA_PATH := "res://data/giocatore.json"
const COINS := "monete"

var state: GameState


func _ready() -> void:
	var initial_values = JsonFile.read(DATA_PATH, TYPE_DICTIONARY)
	state = GameState.new(initial_values if initial_values != null else {})


##Monete del giocatore.
func coins() -> int:
	return int(state.get_value(COINS, 0))


##Quanti esemplari di un oggetto possiede il giocatore.
func count_of(item: String) -> int:
	return int(state.get_value(item, 0))


##Il giocatore paga e riceve l'oggetto. Controllare che le monete bastino spetta a chi vende.
func buy(item: String, price: int) -> void:
	state.set_value(COINS, coins() - price)
	state.set_value(item, count_of(item) + 1)
