class_name CommunityPackReader
extends RefCounted
## Pacote de conteúdo criado por um jogador: um .zip só de DADOS.
## O jogo NUNCA monta esse zip (nada de load_resource_pack). Ele inspeciona a lista de
## arquivos com ZIPReader, aceita só o que está na lista de permitidos e lê os bytes.
## Os limites vêm das Project Settings guara_dlc/community/* (veja DlcConfig).
##
## Conteúdo do zip:
##   manifest.json  (veja CommunityPackManifest)
##   mapa.json      {"linhas": ["#####", "#.@.#", ...]}
##   icone.png      PNG de até max_image_side pixels de lado

const MANIFEST_FILE := "manifest.json"
const MAP_KEY_ROWS := "linhas"
const TILE_WALL := "#"
const TILE_FLOOR := "."
const TILE_START := "@"
const TILES := [TILE_WALL, TILE_FLOOR, TILE_START]
## No cabeçalho de um PNG, largura e altura são inteiros de 4 bytes (big-endian) nestes offsets.
const PNG_WIDTH_OFFSET := 16
const PNG_HEIGHT_OFFSET := 20
const PNG_HEADER_SIZE := 24


static func read(zip_path: String) -> CommunityPackResult:
	var error := inspect(zip_path)
	if error != "":
		return CommunityPackResult.rejected(error)

	var zip := ZIPReader.new()
	if zip.open(zip_path) != OK:
		return CommunityPackResult.rejected("não foi possível abrir o zip")

	var manifest_data = _read_json(zip, MANIFEST_FILE)
	var manifest_error := CommunityPackManifest.validate(manifest_data, zip.get_files())
	if manifest_error != "":
		zip.close()
		return CommunityPackResult.rejected(manifest_error)
	var manifest := CommunityPackManifest.from_dictionary(manifest_data)

	var map_data = _read_json(zip, manifest.map_file)
	var map_error := _validate_map(map_data)
	if map_error != "":
		zip.close()
		return CommunityPackResult.rejected(map_error)

	var icon := _read_icon(zip, manifest.icon_file)
	zip.close()
	if icon == null:
		return CommunityPackResult.rejected("ícone inválido ou grande demais")

	var result := CommunityPackResult.new()
	result.manifest = manifest
	result.map_rows = PackedStringArray(map_data[MAP_KEY_ROWS])
	result.icon = icon
	return result


## Lista de PERMITIDOS: o que não foi previsto é recusado por padrão. "" = passou.
static func inspect(zip_path: String) -> String:
	var file := FileAccess.open(zip_path, FileAccess.READ)
	if file == null:
		return "arquivo não encontrado"
	if file.get_length() > DlcConfig.limit(DlcConfig.MAX_ZIP_BYTES):
		return "zip grande demais"
	file.close()

	var zip := ZIPReader.new()
	if zip.open(zip_path) != OK:
		return "não é um zip válido"
	var names := zip.get_files()
	zip.close()

	if names.size() > DlcConfig.limit(DlcConfig.MAX_FILES):
		return "arquivos demais"
	if not MANIFEST_FILE in names:
		return "manifest.json ausente"
	var allowed := DlcConfig.allowed_extensions()
	for entry in names:
		if entry.ends_with("/"):
			continue
		if _is_suspicious_path(entry):
			return "caminho suspeito: " + entry
		if entry.get_extension().to_lower() not in allowed:
			return "tipo de arquivo não permitido: " + entry
	return ""


## Caminho absoluto, com "\", com ":" (letra de unidade) ou com ".." tentaria sair da pasta.
static func _is_suspicious_path(entry: String) -> bool:
	return entry.begins_with("/") or "\\" in entry or ":" in entry or ".." in entry.split("/")


static func _read_json(zip: ZIPReader, entry: String):
	var bytes := zip.read_file(entry)
	if bytes.is_empty() or bytes.size() > DlcConfig.limit(DlcConfig.MAX_JSON_BYTES):
		return null
	return JSON.parse_string(bytes.get_string_from_utf8())


static func _validate_map(data) -> String:
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get(MAP_KEY_ROWS)) != TYPE_ARRAY:
		return "mapa.json inválido"
	var max_side := DlcConfig.limit(DlcConfig.MAX_MAP_SIDE)
	var rows: Array = data[MAP_KEY_ROWS]
	if rows.is_empty() or rows.size() > max_side:
		return "mapa com altura fora do limite (1 a %d)" % max_side
	for row in rows:
		if typeof(row) != TYPE_STRING or row.length() == 0 or row.length() > max_side:
			return "mapa com largura fora do limite (1 a %d)" % max_side
		for tile in row:
			if tile not in TILES:
				return "caractere inválido no mapa: '%s'" % tile
	return ""


## Confere o tamanho no cabeçalho do PNG ANTES de decodificar (uma imagem pequena em bytes
## pode declarar milhares de pixels e estourar a memória ao abrir).
static func _read_icon(zip: ZIPReader, entry: String) -> Texture2D:
	var bytes := zip.read_file(entry)
	if bytes.size() < PNG_HEADER_SIZE or bytes.size() > DlcConfig.limit(DlcConfig.MAX_IMAGE_BYTES):
		return null
	var max_side := DlcConfig.limit(DlcConfig.MAX_IMAGE_SIDE)
	if _u32_be(bytes, PNG_WIDTH_OFFSET) > max_side or _u32_be(bytes, PNG_HEIGHT_OFFSET) > max_side:
		return null
	var image := Image.new()
	if image.load_png_from_buffer(bytes) != OK:
		return null
	return ImageTexture.create_from_image(image)


static func _u32_be(bytes: PackedByteArray, position: int) -> int:
	return (bytes[position] << 24) | (bytes[position + 1] << 16) | (bytes[position + 2] << 8) | bytes[position + 3]
