@abstract
class_name CsvLogger
extends Node
##Classe base dei registri: aggiunge righe a un file CSV, creandolo con l'intestazione
##al primo avvio. Ogni riga inizia con sessione e ora. Le sottoclassi indicano solo
##il file e le proprie colonne
const SEP := ";"  # punto e virgola: Excel in italiano apre il file già diviso in colonne
const COMMON_COLUMNS := ["sessione", "ora"]

var _file: FileAccess
var _session := ""


func _ready() -> void:
	_session = Time.get_datetime_string_from_system()
	_open()


##Percorso del file CSV della sottoclasse.
@abstract func _get_path() -> String


##Colonne specifiche della sottoclasse, dopo sessione e ora.
@abstract func _get_columns() -> PackedStringArray

func _write(values: Array) -> void:
	if _file == null:
		return
	var row := PackedStringArray([_session, Time.get_time_string_from_system()])
	for value in values:
		row.append(str(value))
	_file.store_csv_line(row, SEP)
	_file.flush()  # scrive subito su disco: se il gioco si chiude male, i dati restano


func _open() -> void:
	var path := _get_path()
	if FileAccess.file_exists(path):
		# Il file esiste già: lo apre e si posiziona in fondo per aggiungere righe
		_file = FileAccess.open(path, FileAccess.READ_WRITE)
		if _file != null:
			_file.seek_end()
	else:
		_file = FileAccess.open(path, FileAccess.WRITE)
		if _file != null:
			var header := PackedStringArray(COMMON_COLUMNS)
			header.append_array(_get_columns())
			_file.store_csv_line(header, SEP)

	if _file == null:
		push_error("%s: impossibile aprire %s (è aperto in Excel?)" % [get_script().resource_path.get_file(), path])
		return
	_file.flush()
	print("Log in ", ProjectSettings.globalize_path(path))


func _exit_tree() -> void:
	if _file != null:
		_file.close()
