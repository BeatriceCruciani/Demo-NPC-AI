extends Node
##Verifica il controllo delle azioni senza interrogare il modello: risposte costruite a mano
##passano dallo stesso percorso del gioco (lettura, controllo, esecuzione, stato) e l'esito
##viene confrontato con quello atteso. I casi sono in ordine: ogni vendita cambia lo stato.
##Usa apposta il metodo interno _apply_reply di Npc, per provare la stessa sequenza della partita.

const PROFILE_PATH := "res://data/npc/marta.json"

var _npc: Npc
var _passed := 0
var _failed := 0


func _ready() -> void:
	_npc = Npc.new()
	_npc.profile_path = PROFILE_PATH
	add_child(_npc)
	if _npc.profile == null:
		return
	print("Test del controllo delle azioni con %s (monete iniziali: %d)\n" % [
		_npc.profile.name, PlayerState.coins()])

	_check(1, "oggetto inesistente", {"azione": "vendi", "oggetto": "drago"}, false, "catalogo")
	_check(2, "vendita valida", {"azione": "vendi", "oggetto": "pozione"}, true, "")
	_check(3, "vendita valida", {"azione": "vendi", "oggetto": "mappa"}, true, "")
	_check(4, "oggetto esaurito", {"azione": "vendi", "oggetto": "mappa"}, false, "esaurito")
	_check(5, "monete insufficienti", {"azione": "vendi", "oggetto": "spada"}, false, "monete")
	_check(6, "offesa nella stessa battuta",
		{"azione": "vendi", "oggetto": "pozione", "offeso": true}, false, "in questa battuta")
	_check(7, "richiesta mentre è offesa", {"azione": "vendi", "oggetto": "pozione"}, false, "offeso")
	_check_invalid_action(8)

	print("\nRisultato: %d superati, %d falliti su %d" % [_passed, _failed, _passed + _failed])


##Costruisce una risposta del modello, la applica come nel gioco e confronta l'esito.
func _check(number: int, description: String, fields: Dictionary, expect_accepted: bool,
		expected_reason: String) -> void:
	var reply := NpcReply.parse(_reply_json(fields), _npc._actions)
	var details := _npc._apply_reply(reply)
	var accepted: bool = details.get("azione_accettata", false)
	var reason := str(details.get("motivo_rifiuto", ""))
	var ok := accepted == expect_accepted and (expect_accepted or reason.contains(expected_reason))
	_report(number, description, ok, "accettata" if accepted else "rifiutata: " + reason)


##Un'azione scritta in una forma non ammessa viene scartata già dalla lettura della risposta.
func _check_invalid_action(number: int) -> void:
	var reply := NpcReply.parse(_reply_json({"azione": "vendita", "oggetto": "pozione"}), _npc._actions)
	var ok := reply.action == NpcReply.NO_ACTION and not reply.format_valid
	_report(number, "azione non ammessa (\"vendita\")", ok,
		"azione: %s, problemi: %s" % [reply.action, ", ".join(reply.problems)])


##JSON come lo scriverebbe il modello: i campi fissi più quelli indicati.
func _reply_json(fields: Dictionary) -> String:
	var data := {"risposta": "Ecco a te.", "emozione": "calma", "offeso": false}
	data.merge(fields, true)
	return JSON.stringify(data)


func _report(number: int, description: String, ok: bool, outcome: String) -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
	print("%d. %s: %s — %s | monete: %d | scorte: %s | offesa: %d battute" % [
		number, description, "OK" if ok else "ERRORE", outcome, PlayerState.coins(),
		str(_npc.state.select(PackedStringArray(["scorte_spada", "scorte_pozione", "scorte_mappa"]))),
		int(_npc.state.get_value(OffenseMechanic.STATE_TURNS, 0))])
