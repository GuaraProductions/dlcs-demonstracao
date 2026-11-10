class_name CommunityPackManifest
extends Resource
## Contrato do manifest.json de um pacote de jogador (.zip só de dados). As chaves do JSON
## são o formato publicado (em português); os campos desta classe são a versão tipada.
##
## Exemplo: {"id": "mapa_do_ze", "nome": "Mapa do Zé", "autor": "Zé",
##           "mapa": "mapa.json", "icone": "icone.png"}

const KEY_ID := "id"
const KEY_NAME := "nome"
const KEY_AUTHOR := "autor"
const KEY_MAP_FILE := "mapa"
const KEY_ICON_FILE := "icone"
const TEXT_KEYS := [KEY_NAME, KEY_AUTHOR]
const FILE_KEYS := [KEY_MAP_FILE, KEY_ICON_FILE]
const MAX_TEXT_LENGTH := 40

@export var id := ""
@export var display_name := ""
@export var author := ""
## Nome, dentro do zip, do arquivo JSON com as linhas do mapa.
@export var map_file := ""
## Nome, dentro do zip, do PNG do ícone.
@export var icon_file := ""


## Só chame depois de validate() devolver "".
static func from_dictionary(data: Dictionary) -> CommunityPackManifest:
	var manifest := CommunityPackManifest.new()
	manifest.id = data[KEY_ID]
	manifest.display_name = data[KEY_NAME]
	manifest.author = data[KEY_AUTHOR]
	manifest.map_file = data[KEY_MAP_FILE]
	manifest.icon_file = data[KEY_ICON_FILE]
	return manifest


## file_names: tudo que existe dentro do zip. Devolve "" se válido, ou o motivo da recusa.
static func validate(data, file_names: PackedStringArray) -> String:
	if typeof(data) != TYPE_DICTIONARY:
		return "manifest.json inválido"
	var id_regex := RegEx.create_from_string(DlcConfig.id_regex())
	if typeof(data.get(KEY_ID)) != TYPE_STRING or not id_regex.search(data[KEY_ID]):
		return "id inválido (use a-z, 0-9 e _; de 3 a 32 caracteres)"
	for key in TEXT_KEYS:
		if typeof(data.get(key)) != TYPE_STRING or data[key].is_empty() or data[key].length() > MAX_TEXT_LENGTH:
			return "campo '%s' inválido" % key
	for key in FILE_KEYS:
		if typeof(data.get(key)) != TYPE_STRING or not data[key] in file_names:
			return "campo '%s' aponta para um arquivo que não existe no zip" % key
	return ""
