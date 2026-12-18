class_name JsonFile
extends RefCounted
##Lettura dei file JSON del progetto
##unico punto che apre il file, ne controlla il formato e segnala gli errori.


##Contenuto del file se è del tipo TYPE_DICTIONARY o TYPE_ARRAY, altrimenti null.
static func read(path: String, expected_type: int) -> Variant:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		push_error("JsonFile: impossibile leggere %s" % path)
		return null
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != expected_type:
		push_error("JsonFile: %s non è nel formato atteso" % path)
		return null
	return parsed
