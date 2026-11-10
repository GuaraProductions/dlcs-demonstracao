class_name DlcManifest
extends Resource
## Contrato de um DLC: o arquivo res://dlc/<id>/manifest.json que vai DENTRO do pacote.
## Os nomes das chaves do JSON são o formato publicado (em português); os campos desta
## classe são a versão tipada, já validada.
##
## Exemplo de manifest.json:
##   {"id": "ilha_de_gelo", "nome": "Ilha de Gelo", "versao": "1.0.0",
##    "jogo_minimo": "1.2.0", "fases": ["res://dlc/ilha_de_gelo/fase_01.tscn"]}

const KEY_ID := "id"
const KEY_NAME := "nome"
const KEY_VERSION := "versao"
const KEY_MIN_GAME_VERSION := "jogo_minimo"
const KEY_LEVELS := "fases"
const REQUIRED_KEYS := [KEY_NAME, KEY_VERSION, KEY_MIN_GAME_VERSION, KEY_LEVELS]
const MAX_NAME_LENGTH := 40

@export var id := ""
@export var display_name := ""
@export var version := ""
## Menor versão do jogo em que este DLC funciona.
@export var min_game_version := ""
## Caminhos res:// das cenas de fase; todos dentro de res://dlc/<id>/.
@export var levels := PackedStringArray()
## De onde veio: caminho do .pck ou DlcManager.PROJECT_FOLDER_LABEL.
var source := ""


## Só chame depois de validate() devolver "".
static func from_dictionary(data: Dictionary) -> DlcManifest:
	var manifest := DlcManifest.new()
	manifest.id = data[KEY_ID]
	manifest.display_name = data[KEY_NAME]
	manifest.version = str(data[KEY_VERSION])
	manifest.min_game_version = str(data[KEY_MIN_GAME_VERSION])
	manifest.levels = PackedStringArray(data[KEY_LEVELS])
	return manifest


## Devolve "" se o manifesto respeita o contrato, ou o motivo da recusa.
static func validate(data: Dictionary, expected_id: String, game_version: String) -> String:
	if data.is_empty():
		return "manifest.json ausente ou inválido dentro do pacote"
	if data.get(KEY_ID) != expected_id:
		return "o id do manifesto é diferente do nome do arquivo"
	for key in REQUIRED_KEYS:
		if not data.has(key):
			return "campo '%s' ausente no manifesto" % key
	if typeof(data[KEY_NAME]) != TYPE_STRING or str(data[KEY_NAME]).length() > MAX_NAME_LENGTH:
		return "nome inválido"
	if typeof(data[KEY_LEVELS]) != TYPE_ARRAY:
		return "'fases' precisa ser uma lista"
	if not version_at_least(game_version, str(data[KEY_MIN_GAME_VERSION])):
		return "exige o jogo %s ou mais novo (instalado: %s)" % [data[KEY_MIN_GAME_VERSION], game_version]
	var allowed_prefix := DlcPaths.level_prefix(expected_id)
	for level_path in data[KEY_LEVELS]:
		if typeof(level_path) != TYPE_STRING or not str(level_path).begins_with(allowed_prefix):
			return "fase fora da pasta do DLC: %s" % str(level_path)
		if not ResourceLoader.exists(level_path):
			return "fase não encontrada no pacote: %s" % level_path
	return ""


## Compara "1.2.0" com "1.10.0" número a número (não como texto).
static func version_at_least(version: String, minimum: String) -> bool:
	var a := version.split(".")
	var b := minimum.split(".")
	for i in 3:
		var x := int(a[i]) if i < a.size() else 0
		var y := int(b[i]) if i < b.size() else 0
		if x != y:
			return x > y
	return true
