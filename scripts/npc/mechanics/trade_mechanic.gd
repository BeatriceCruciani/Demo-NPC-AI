class_name TradeMechanic
extends NpcMechanic
##Commercio: l'NPC vende gli oggetti del proprio catalogo. Il modello propone l'azione "vendi"
##e l'oggetto; la vendita avviene solo se l'oggetto è nel catalogo, è ancora disponibile
##e il giocatore ha abbastanza monete. Le scorte stanno nello stato dell'NPC,
##monete e oggetti acquistati nello stato del giocatore.

const CATALOG_KEY := "catalogo"
const ACTION := "vendi"
const FIELD_ITEM := "oggetto"
const STOCK_PREFIX := "scorte_"
##La vendita deve essere voluta dal giocatore, non solo possibile: il controllo nel codice
##verifica che si possa fare, questa regola chiede al modello di aspettare la conferma.
const SALE_RULE := "Usa l'azione vendi solo quando il giocatore conferma di voler comprare un oggetto al prezzo indicato: se chiede informazioni, tratta sul prezzo o è indeciso, rispondi senza vendere."

var _prices: Dictionary = {}  #oggetto -> prezzo


##Legge il catalogo e mette nello stato dell'NPC le scorte iniziali di ogni oggetto.
func _init(profile: NpcProfile, state: GameState) -> void:
	for entry in profile.data.get(CATALOG_KEY, []):
		var item := str(entry["oggetto"])
		_prices[item] = int(entry["prezzo"])
		state.set_value(STOCK_PREFIX + item, int(entry["scorte"]))


##La meccanica si attiva solo per gli NPC la cui scheda ha un catalogo.
static func applies_to(profile: NpcProfile) -> bool:
	return profile.data.has(CATALOG_KEY)


func actions() -> PackedStringArray:
	return PackedStringArray([ACTION])


##Catalogo con prezzi e scorte aggiornati, monete e oggetti del giocatore, regola di vendita.
func prompt_sections(state: GameState) -> PackedStringArray:
	var lines := PackedStringArray()
	for item in _prices:
		lines.append("%s: %d monete (disponibili: %d)" % [item, _prices[item], _stock(item, state)])
	return PackedStringArray([
		PromptBuilder.list_section("Catalogo", lines),
			"Il giocatore ha %d monete. Oggetti che il giocatore ha già comprato: %s." % [_coins(), _owned_items()],
		SALE_RULE,
	])


func format_fields() -> Dictionary:
	return {FIELD_ITEM: "se l'azione è %s, l'oggetto venduto, uno tra %s; altrimenti nessuno" % [
		ACTION, ", ".join(PackedStringArray(_prices.keys()))]}


func check_action(reply: NpcReply, state: GameState) -> String:
	if reply.action != ACTION:
		return ""
	var item := _item_of(reply)
	if not _prices.has(item):
		return "oggetto '%s' non presente nel catalogo" % item
	if _stock(item, state) <= 0:
		return "%s esaurito" % item
	if _coins() < _prices[item]:
		return "il giocatore ha %d monete, %s costa %d" % [_coins(), item, _prices[item]]
	return ""


##Toglie le monete al giocatore, scala le scorte e aggiunge l'oggetto al giocatore.
func execute_action(reply: NpcReply, state: GameState) -> Dictionary:
	if reply.action != ACTION:
		return {}
	var item := _item_of(reply)
	var player := PlayerState.state
	state.set_value(STOCK_PREFIX + item, _stock(item, state) - 1)
	player.set_value(PlayerState.COINS, _coins() - _prices[item])
	player.set_value(item, int(player.get_value(item, 0)) + 1)
	return {FIELD_ITEM: item, "prezzo": _prices[item]}


##Oggetti del catalogo che il giocatore ha già comprato, con la quantità.
func _owned_items() -> String:
	var owned := PackedStringArray()
	for item in _prices:
		var count := int(PlayerState.state.get_value(item, 0))
		if count > 0:
			owned.append("%s (%d)" % [item, count])
	return ", ".join(owned) if not owned.is_empty() else "nessun oggetto"


static func _item_of(reply: NpcReply) -> String:
	return str(reply.data.get(FIELD_ITEM, "")).strip_edges().to_lower()


static func _stock(item: String, state: GameState) -> int:
	return int(state.get_value(STOCK_PREFIX + item, 0))


static func _coins() -> int:
	return int(PlayerState.state.get_value(PlayerState.COINS, 0))
