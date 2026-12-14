@abstract
class_name LLMBackend
extends Node
##Astrazione di un servizio che esegue un modello linguistico.
##LLMClient dipende solo da questa classe e non dalle implementazioni concrete
##per aggiungere un nuovo servizio si crea una nuova sottoclasse


##Modello usato da questo backend, riportato nei risultati e nel log.
var model: String = ""


##Invia i messaggi al modello e restituisce sempre un LLMResult, anche in caso di errore.
##Ogni sottoclasse deve implementarlo.
@abstract func send(messages: Array) -> LLMResult
