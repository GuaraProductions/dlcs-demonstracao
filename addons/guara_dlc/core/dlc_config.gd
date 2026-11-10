class_name DlcConfig
extends RefCounted
## Configurações do plugin nas Project Settings (seção "guara_dlc"). O plugin registra os
## campos no editor; o jogo lê os valores daqui, com o padrão como reserva, porque o jogo
## exportado só tem o que foi salvo no project.godot.

const SECTION := "guara_dlc/"
## A versão do jogo é a setting nativa da Godot, não uma setting do plugin.
const GAME_VERSION_SETTING := "application/config/version"
const FALLBACK_GAME_VERSION := "0.0.0"

const SEARCH_FOLDERS := "core/search_folders"
const DOWNLOAD_FOLDER := "core/download_folder"
const PUBLIC_KEY := "core/public_key"
const BASE_LEVELS := "core/base_levels"
const ID_REGEX := "core/id_regex"
const ALLOW_OVERWRITE := "core/allow_overwrite"
const REQUIRE_SIGNATURE := "core/require_signature"
const DOWNLOAD_URL := "core/download_url"
const COMMUNITY_FOLDER := "community/packs_folder"
const ALLOWED_EXTENSIONS := "community/allowed_extensions"
const MAX_FILES := "community/max_files"
const MAX_ZIP_BYTES := "community/max_zip_bytes"
const MAX_JSON_BYTES := "community/max_json_bytes"
const MAX_IMAGE_BYTES := "community/max_image_bytes"
const MAX_IMAGE_SIDE := "community/max_image_side"
const MAX_MAP_SIDE := "community/max_map_side"


static func definitions() -> Array[DlcSetting]:
	return [
		DlcSetting.create(SEARCH_FOLDERS, PackedStringArray([DlcPaths.EXE_FOLDER_TOKEN + "/dlc", "user://dlc"]), TYPE_PACKED_STRING_ARRAY),
		DlcSetting.create(DOWNLOAD_FOLDER, "user://dlc", TYPE_STRING),
		DlcSetting.create(PUBLIC_KEY, "res://keys/public_key.pub", TYPE_STRING, PROPERTY_HINT_FILE, "*.pub"),
		DlcSetting.create(BASE_LEVELS, {"res://levels/base_level_01.tscn": "Floresta (jogo base)"}, TYPE_DICTIONARY),
		DlcSetting.create(ID_REGEX, "^[a-z0-9_]{3,32}$", TYPE_STRING),
		DlcSetting.create(ALLOW_OVERWRITE, false, TYPE_BOOL),
		DlcSetting.create(REQUIRE_SIGNATURE, true, TYPE_BOOL),
		DlcSetting.create(DOWNLOAD_URL, "http://localhost:8000/", TYPE_STRING),
		DlcSetting.create(COMMUNITY_FOLDER, "user://pacotes", TYPE_STRING),
		DlcSetting.create(ALLOWED_EXTENSIONS, PackedStringArray(["json", "png"]), TYPE_PACKED_STRING_ARRAY),
		DlcSetting.create(MAX_FILES, 20, TYPE_INT, PROPERTY_HINT_RANGE, "1,1000,1"),
		DlcSetting.create(MAX_ZIP_BYTES, 5 * 1024 * 1024, TYPE_INT, PROPERTY_HINT_RANGE, "1,1073741824,1"),
		DlcSetting.create(MAX_JSON_BYTES, 64 * 1024, TYPE_INT, PROPERTY_HINT_RANGE, "1,67108864,1"),
		DlcSetting.create(MAX_IMAGE_BYTES, 512 * 1024, TYPE_INT, PROPERTY_HINT_RANGE, "1,67108864,1"),
		DlcSetting.create(MAX_IMAGE_SIDE, 128, TYPE_INT, PROPERTY_HINT_RANGE, "1,4096,1"),
		DlcSetting.create(MAX_MAP_SIDE, 32, TYPE_INT, PROPERTY_HINT_RANGE, "1,256,1"),
	]


## Chamado pelo plugin (só no editor): cria no editor as settings que ainda não existem.
static func register_settings() -> void:
	for setting in definitions():
		var path := SECTION + setting.key
		if not ProjectSettings.has_setting(path):
			ProjectSettings.set_setting(path, setting.default_value)
		ProjectSettings.set_initial_value(path, setting.default_value)
		ProjectSettings.add_property_info({
			"name": path,
			"type": setting.type,
			"hint": setting.hint,
			"hint_string": setting.hint_string,
		})


## Valor de "guara_dlc/<key>", ou o padrão da definição se não estiver salvo.
static func get_value(key: String) -> Variant:
	for setting in definitions():
		if setting.key == key:
			return ProjectSettings.get_setting(SECTION + key, setting.default_value)
	push_error("[DlcConfig] configuração desconhecida: " + key)
	return null


static func game_version() -> String:
	return str(ProjectSettings.get_setting(GAME_VERSION_SETTING, FALLBACK_GAME_VERSION))


## Pastas onde procurar .pck, já com o token <exe> trocado pela pasta do executável.
static func search_folders() -> Array[String]:
	var folders: Array[String] = []
	for folder in get_value(SEARCH_FOLDERS):
		if folder != "":
			folders.append(str(folder).replace(DlcPaths.EXE_FOLDER_TOKEN, OS.get_executable_path().get_base_dir()))
	return folders


static func download_folder() -> String:
	return get_value(DOWNLOAD_FOLDER)


static func public_key_path() -> String:
	return get_value(PUBLIC_KEY)


static func base_levels() -> Array[DlcLevel]:
	var levels: Array[DlcLevel] = []
	var configured: Dictionary = get_value(BASE_LEVELS)
	for path in configured:
		var level := DlcLevel.new()
		level.path = str(path)
		level.title = str(configured[path])
		levels.append(level)
	return levels


static func id_regex() -> String:
	return get_value(ID_REGEX)


static func allow_overwrite() -> bool:
	return get_value(ALLOW_OVERWRITE)


## Só dá para dispensar a assinatura rodando pelo editor: um jogo exportado sempre exige.
static func require_signature() -> bool:
	return bool(get_value(REQUIRE_SIGNATURE)) or not OS.has_feature("editor")


static func download_url() -> String:
	return get_value(DOWNLOAD_URL)


static func community_folder() -> String:
	return get_value(COMMUNITY_FOLDER)


static func allowed_extensions() -> PackedStringArray:
	return get_value(ALLOWED_EXTENSIONS)


## Para as chaves numéricas (MAX_FILES, MAX_ZIP_BYTES, ...).
static func limit(key: String) -> int:
	return int(get_value(key))
