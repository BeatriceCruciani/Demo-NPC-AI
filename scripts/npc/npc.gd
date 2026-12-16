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
var state: NpcState
var mechanics: Array[NpcMechanic] = []
var memory: ConversationMemory
var _busy := false
var _turn := 0  #numero della battuta corrente: lega le righe dei due registri


func _ready() -> void:
	profile = NpcProfile.load_from_file(profile_path)
	memory = ConversationMemory.new(window_size)
	if profile == null:
		state = NpcState.new()
		return
	state = NpcState.new(profile.initial_state)
	mechanics = MechanicFactory.create_for(profile)


func is_busy() -> bool:
	return _busy


##Gestisce una battuta del giocatore e restituisce la risposta dell'NPC.
func talk(player_text: String) -> NpcReply:
	if _busy or profile == null:
		return null
	_busy = true
	_turn += 1
	thinking_started.emit()

	memory.add_player_message(player_text)
	var messages := PromptBuilder.build_messages(profile, memory, state, mechanics)
	var result := await LLMClient.chat(messages, profile.id, _turn, true, backend_name)
	var reply := _to_reply(result)
	var details := {}
	if reply.is_fallback:
		# La risposta di riserva chiede di ripetere: la battuta non resta in memoria senza risposta.
		memory.discard_last_player_message()
	else:
		memory.add_npc_message(reply.text)
		# L'azione si controlla prima delle meccaniche, sullo stesso stato con cui è stato
		# costruito il prompt: il modello ha potuto proporre solo le azioni che vedeva.
		details.merge(_resolve_action(reply))
		for mechanic in mechanics:
			details.merge(mechanic.apply(reply, state))
	DialogueLogger.log_exchange(profile.id, _turn, backend_name, player_text, reply, details)
	reply_ready.emit(reply)
	if reply.action != NpcReply.NO_ACTION:
		action_performed.emit(reply.action)

	await ConversationSummarizer.compact(memory, profile, _turn, backend_name)
	_busy = false
	turn_finished.emit()
	return reply


func system_prompt() -> String:
	return PromptBuilder.build_system_prompt(profile, state, mechanics)

##Controlla l'azione proposta. Se è ammessa la esegue.
func _resolve_action(reply: NpcReply) -> Dictionary:
	if reply.action == NpcReply.NO_ACTION:
		return {}
	var proposed := reply.action
	var reason := ActionValidator.check(proposed, profile.action_rules, state)
	if reason.is_empty():
		ActionValidator.execute(proposed, profile.action_rules, state)
		return {"azione_proposta": proposed, "azione_accettata": true}
	reply.action = NpcReply.NO_ACTION
	return {"azione_proposta": proposed, "azione_accettata": false, "motivo_rifiuto": reason}

##Converte l'esito della richiesta in una risposta.
func _to_reply(result: LLMResult) -> NpcReply:
	if not result.ok:
		return NpcReply.fallback(profile.fallback_text, result.error)
	var reply := NpcReply.parse(result.content, profile.actions)
	if reply.text.is_empty():
		return NpcReply.fallback(profile.fallback_text, "risposta senza testo")
	return reply
