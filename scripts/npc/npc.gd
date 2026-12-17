class_name Npc
extends Node
##Componente che rende un nodo un personaggio conversazionale.
##Collega scheda, stato, meccaniche di gioco, memoria, prompt, client, risposta, riassunto e registri

signal thinking_started
signal reply_ready(reply: NpcReply)
signal action_performed(action_id: String)
signal turn_finished

@export_file("*.json") var profile_path: String
@export var backend_name: String = "cloud"
@export var window_size: int = 8

var profile: NpcProfile
var state: GameState
var _mechanics: Array[NpcMechanic] = []
var _actions := PackedStringArray()  #azioni che il modello può proporre
var _memory: ConversationMemory
var _busy := false
var _turn := 0  #numero della battuta corrente: lega le righe dei due registri


func _ready() -> void:
	profile = NpcProfile.load_from_file(profile_path)
	_memory = ConversationMemory.new(window_size)
	state = GameState.new()
	if profile == null:
		return
	_mechanics = MechanicFactory.create_for(profile, state)
	_actions = NpcMechanic.actions_of(_mechanics)


func is_busy() -> bool:
	return _busy


##Gestisce una battuta del giocatore e restituisce la risposta dell'NPC.
func talk(player_text: String) -> NpcReply:
	if _busy or profile == null:
		return null
	_busy = true
	_turn += 1
	thinking_started.emit()

	_memory.add_player_message(player_text)
	var messages := PromptBuilder.build_messages(profile, _memory, state, _mechanics)
	var result := await LLMClient.chat(messages, profile.id, _turn, true, backend_name)
	var reply := _to_reply(result)
	var details := {}
	if reply.is_fallback:
		# La risposta di riserva chiede di ripetere: la battuta non resta in memoria senza risposta.
		_memory.discard_last_player_message()
	else:
		_memory.add_npc_message(reply.text)
		details = _resolve_action(reply)
		for mechanic in _mechanics:
			details.merge(mechanic.after_reply(reply, state))
	DialogueLogger.log_exchange(profile.id, _turn, backend_name, player_text, reply, details)
	reply_ready.emit(reply)
	if reply.action != NpcReply.NO_ACTION:
		action_performed.emit(reply.action)

	await ConversationSummarizer.compact(_memory, profile, _turn, backend_name)
	_busy = false
	turn_finished.emit()
	return reply


func system_prompt() -> String:
	return PromptBuilder.build_system_prompt(profile, state, _mechanics)


##Controlla l'azione proposta e, se è ammessa, la esegue. Se viene rifiutata, la risposta
##resta senza azione e il motivo finisce nel registro dei dialoghi.
func _resolve_action(reply: NpcReply) -> Dictionary:
	if reply.action == NpcReply.NO_ACTION:
		return {}
	var proposed := reply.action
	var reason := _rejection_reason(reply)
	if not reason.is_empty():
		reply.action = NpcReply.NO_ACTION
		return {"azione_proposta": proposed, "azione_accettata": false, "motivo_rifiuto": reason}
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


##Converte l'esito della richiesta in una risposta.
func _to_reply(result: LLMResult) -> NpcReply:
	if not result.ok:
		return NpcReply.fallback(profile.fallback_text, result.error)
	var reply := NpcReply.parse(result.content, _actions)
	if reply.text.is_empty():
		return NpcReply.fallback(profile.fallback_text, "risposta senza testo")
	return reply
