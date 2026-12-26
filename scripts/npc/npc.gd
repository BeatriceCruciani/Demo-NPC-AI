class_name Npc
extends Node
##Componente che rende un nodo un personaggio conversazionale.
##Collega scheda, stato, meccaniche di gioco, memoria, prompt, client, risposta, riassunto e registri.

signal thinking_started
signal reply_ready(reply: NpcReply)
signal turn_finished

##Testo registrato al posto della battuta del giocatore quando è l'NPC a salutare per primo.
const GREETING_LOG := "(il giocatore si avvicina)"

var profile_path: String  #scheda da caricare: la imposta chi crea l'NPC (NpcCharacter o un test)
@export var backend_name: String = "cloud"
@export var window_size: int = 8

var profile: NpcProfile
var state: GameState
var _mechanics: Array[NpcMechanic] = []
var _actions := PackedStringArray()
var _memory: ConversationMemory
var _busy := false
var _turn := 0


func _ready() -> void:
	profile = NpcProfile.load_from_file(profile_path)
	_memory = ConversationMemory.new(window_size)
	state = GameState.new()
	if profile == null:
		return
	_mechanics = MechanicFactory.create_for(profile, state)
	_actions = NpcMechanic.actions_of(_mechanics)


##Vero mentre l'NPC sta elaborando una battuta: nel frattempo non ne accetta altre.
func is_busy() -> bool:
	return _busy


##Gestisce una battuta del giocatore e restituisce la risposta dell'NPC.
func talk(player_text: String) -> NpcReply:
	if not _can_start():
		return null
	_memory.add_player_message(player_text)
	var messages := PromptBuilder.build_messages(profile, _memory, state, _mechanics)
	return await _run_turn(player_text, messages, false)


##L'NPC inizia la conversazione con un saluto generato dal modello.
func greet() -> NpcReply:
	if not _can_start():
		return null
	var messages := PromptBuilder.build_greeting_messages(profile, _memory, state, _mechanics)
	return await _run_turn(GREETING_LOG, messages, true)


##System prompt attuale dell'NPC, usato dai test per controllare cosa riceve il modello.
func system_prompt() -> String:
	return PromptBuilder.build_system_prompt(profile, state, _mechanics)


func _can_start() -> bool:
	return not _busy and profile != null


##Sequenza comune a battuta e saluto: richiesta al modello, risposta, registro e riassunto.
func _run_turn(player_text: String, messages: Array, is_greeting: bool) -> NpcReply:
	_busy = true
	_turn += 1
	thinking_started.emit()

	var result := await LLMClient.chat(messages, profile.id, _turn, true, backend_name)
	var reply := _to_reply(result, profile.greeting_text if is_greeting else profile.fallback_text)
	var details := _apply_greeting(reply) if is_greeting else _apply_reply(reply)
	DialogueLogger.log_exchange(profile.id, _turn, backend_name, player_text, reply, details)
	reply_ready.emit(reply)

	await ConversationSummarizer.compact(_memory, profile, _turn, backend_name)
	_busy = false
	turn_finished.emit()
	return reply


##Applica la risposta: una risposta di riserva non entra in memoria e la battuta del giocatore
##viene scartata, così si può ripetere; altrimenti l'azione viene controllata, le meccaniche
##aggiornano lo stato e in memoria entra il testo definitivo. Restituisce i dettagli per il registro.
func _apply_reply(reply: NpcReply) -> Dictionary:
	if reply.is_fallback:
		_memory.discard_last_player_message()
		return {}
	var details := _resolve_action(reply)
	for mechanic in _mechanics:
		details.merge(mechanic.after_reply(reply, state))
	_memory.add_npc_message(reply.text)
	return details


##Il saluto entra in memoria ma non passa dalle meccaniche: non esegue azioni e non fa
##scalare il conteggio dell'offesa, che deve scendere solo quando il giocatore parla.
func _apply_greeting(reply: NpcReply) -> Dictionary:
	var details := {"saluto": true}
	if reply.is_fallback:
		return details
	if reply.action != NpcReply.NO_ACTION:
		details["azione_ignorata"] = reply.action
	_memory.add_npc_message(reply.text)
	return details


##Controlla l'azione proposta e, se è ammessa, la esegue. Se viene rifiutata, l'NPC dice la
##frase di rifiuto della scheda; motivo e testo originale del modello finiscono nel registro.
func _resolve_action(reply: NpcReply) -> Dictionary:
	if reply.action == NpcReply.NO_ACTION:
		return {}
	var proposed := reply.action
	var reason := _rejection_reason(reply)
	if not reason.is_empty():
		reply.reject_action(reason, profile.refusal_text)
		return {"azione_proposta": proposed, "azione_accettata": false,
			"motivo_rifiuto": reason, "testo_modello": reply.model_text}
	var details := {"azione_proposta": proposed, "azione_accettata": true}
	for mechanic in _mechanics:
		details.merge(mechanic.execute_action(reply, state))
	return details


##Chiede a ogni meccanica se l'azione è possibile: vuota se tutte la ammettono.
func _rejection_reason(reply: NpcReply) -> String:
	for mechanic in _mechanics:
		var reason := mechanic.check_action(reply, state)
		if not reason.is_empty():
			return reason
	return ""


##Converte l'esito della richiesta in una risposta; se la richiesta fallisce usa il testo indicato.
func _to_reply(result: LLMResult, fallback_text: String) -> NpcReply:
	if not result.ok:
		return NpcReply.fallback(fallback_text, result.error)
	var reply := NpcReply.parse(result.content, _actions)
	if reply.text.is_empty():
		return NpcReply.fallback(fallback_text, "risposta senza testo")
	return reply
