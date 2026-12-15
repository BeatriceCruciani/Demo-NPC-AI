@abstract
class_name LLMBackend
extends Node
##Astrazione di un servizio che esegue un modello linguistico.

##Modello usato da questo backend, riportato nei risultati e nel log.
var model: String = ""


##Invia i messaggi al modello e restituisce sempre un LLMResult, anche in caso di errore.
##Con json_output = true chiede al servizio una risposta in formato JSON
##ogni sottoclasse traduce la richiesta nel meccanismo del proprio servizio.
@abstract func send(messages: Array, json_output: bool = false) -> LLMResult
