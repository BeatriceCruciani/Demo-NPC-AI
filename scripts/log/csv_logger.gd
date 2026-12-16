@abstract
class_name CsvLogger
extends Node
##Classe base dei registri: aggiunge righe a un file CSV, creandolo con l'intestazione
##al primo avvio. Ogni riga inizia con sessione e ora. Le sottoclassi indicano solo
##il file e le proprie colonne
const SEP := ";"  # punto e virgola: Excel in italiano apre il file già diviso in colonne
const COMMON_COLUMNS := ["sessione", "ora"]
const UTF8_BOM := [0xEF, 0xBB, 0xBF]  # senza BOM Excel legge il file come ANSI e rovina le lettere accentate

##Identificativo della partita, unico per tutti i registri: permette di incrociare i file.
static var session_id := ""

var _file: FileAccess


func _ready() -> void:
	if session_id.is_empty():
		session_id = Time.get_datetime_string_from_system()
	_open()


##Percorso del file CSV della sottoclasse.
@abstract func _get_path() -> String


##Colonne specifiche della sottoclasse, dopo sessione e ora.
@abstract func _get_columns() -> PackedStringArray

func _write(values: Array) -> void:
	if _file == null:
		return
	var row := PackedStringArray([session_id, Time.get_time_string_from_system()])
	for value in values:
		row.append(str(value))
	_file.store_csv_line(row, SEP)
	_file.flush()  # scrive subito su disco: se il gioco si chiude male, i dati restano


func _open() -> void:
	var path := _get_path()
	var header := _header()
	# Se le colonne sono cambiate, il vecchio file viene archiviato invece di mescolare formati diversi
	if FileAccess.file_exists(path) and not _has_header(path, header):
		if not _archive(path):
			return

	if FileAccess.file_exists(path):
		# Il file esiste già: lo apre e si posiziona in fondo per aggiungere righe
		_file = FileAccess.open(path, FileAccess.READ_WRITE)
		if _file != null:
			_file.seek_end()
	else:
		_file = FileAccess.open(path, FileAccess.WRITE)
		if _file != null:
			_file.store_buffer(PackedByteArray(UTF8_BOM))
			_file.store_csv_line(header, SEP)

	if _file == null:
		push_error("%s: impossibile aprire %s (è aperto in Excel?)" % [_name(), path])
		return
	_file.flush()
	print("Log in ", ProjectSettings.globalize_path(path))


##Intestazione completa: colonne comuni seguite da quelle della sottoclasse.
func _header() -> PackedStringArray:
	var header := PackedStringArray(COMMON_COLUMNS)
	header.append_array(_get_columns())
	return header


##Controlla se la prima riga del file coincide con l'intestazione attuale.
func _has_header(path: String, header: PackedStringArray) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return true  # non leggibile: sarà _open a segnalare l'errore
	var first := file.get_csv_line(SEP)
	if not first.is_empty():
		first[0] = first[0].trim_prefix(char(0xFEFF))  # il BOM può comparire come primo carattere
	return first == header


##Rinomina il file aggiungendo data e ora, così i dati raccolti non vanno persi.
func _archive(path: String) -> bool:
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var archived := "%s_%s.%s" % [path.get_basename(), stamp, path.get_extension()]
	if DirAccess.rename_absolute(path, archived) != OK:
		push_error("%s: impossibile archiviare %s (è aperto in Excel?)" % [_name(), path])
		return false
	push_warning("%s: colonne cambiate, vecchio registro salvato in %s" % [_name(), archived])
	return true


func _name() -> String:
	return get_script().resource_path.get_file()


func _exit_tree() -> void:
	if _file != null:
		_file.close()
