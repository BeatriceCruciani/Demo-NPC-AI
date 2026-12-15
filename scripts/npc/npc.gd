class_name Npc
extends Node
##Componente che rende un nodo un personaggio conversazionale.
##Collega scheda, memoria, prompt, client, lettura della risposta, riassunto e registri

signal thinking_started              
signal reply_ready(reply: NpcReply)
signal turn_finished

@export_file("*.json") var profile_path: String
@export var backend_name: String = "cloud"
@export var window_size: int = 8

var profile: NpcProfile
var memory: ConversationMemory
var _busy := false


func _ready() -> void:
	profile = NpcProfile.load_from_file(profile_path)
	memory = ConversationMemory.new(window_size)


func is_busy() -> bool:
	return _busy


##Gestisce una battuta del giocatore e restituisce la risposta dell'NPC.
func talk(player_text: String) -> NpcReply:
	if _busy or profile == null:
		return null
	_busy = true
	thinking_started.emit()

	memory.add_player_message(player_text)
	var messages := PromptBuilder.build_messages(profile, memory)
	var result := await LLMClient.chat(messages, profile.id, true, backend_name)
	var reply := _to_reply(result)
	if not reply.is_fallback:
		memory.add_npc_message(reply.text)
	DialogueLogger.log_exchange(profile.id, backend_name, player_text, reply)
	reply_ready.emit(reply)

	#Il riassunto avviene dopo aver mostrato la risposta
	await ConversationSummarizer.compact(memory, profile, backend_name)
	_busy = false
	turn_finished.emit()
	return reply


##Converte l'esito della richiesta in una risposta
func _to_reply(result: LLMResult) -> NpcReply:
	if not result.ok:
		return NpcReply.fallback(profile.fallback_text, result.error)
	var reply := NpcReply.parse(result.content, profile.actions)
	if reply.text.is_empty():
		return NpcReply.fallback(profile.fallback_text, "risposta senza testo")
	return reply
