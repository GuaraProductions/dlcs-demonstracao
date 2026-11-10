extends Node
## Autoload "DlcManager". Procura .pck de DLC, confere a assinatura, monta o pacote
## e registra o que ele oferece lendo o manifest.json (veja DlcManifest).
##
## O jogo base não conhece o conteúdo dos DLCs, só o contrato:
##   res://dlc/<id>/manifest.json  (id, nome, versao, jogo_minimo, fases[])
## Configuração: Project Settings > guara_dlc (veja DlcConfig).

signal dlc_installed(id: String)

## Texto no lugar do caminho do .pck para DLCs lidos direto da pasta do projeto (só no editor).
const PROJECT_FOLDER_LABEL := "(pasta do projeto)"

## Os DLCs instalados, por id.
var installed: Dictionary[String, DlcManifest] = {}
## Um registro por pacote encontrado (instalado ou recusado), na ordem em que foram lidos.
var records: Array[DlcRecord] = []

var _id_regex := RegEx.create_from_string(DlcConfig.id_regex())


## Visão geral do carregamento (cada pacote .pck passa por estes passos, nesta ordem):
##
##   _init()
##     ├─ _register_project_dlcs()   só no editor: lê res://dlc/<id>/ direto da pasta do projeto
##     └─ para cada pasta de search_folders():
##          _load_folder() ─► _load_dlc(<id>.pck)
##                              1. valida o nome do arquivo (vira o id do DLC)
##                              2. confere a assinatura   (DlcSignature)  ─ falhou: recusa
##                              3. monta o pacote         (load_resource_pack) ─ falhou: recusa
##                              4. lê e valida o manifest (DlcManifest)   ─ falhou: recusa
##                              5. _accept(): registra em `installed` e emite dlc_installed
##
## A ordem importa: a assinatura vem ANTES da montagem porque um .pck montado pode trazer
## scripts, e eles passam a existir no jogo assim que o pacote é montado.
## Toda recusa e todo aceite geram um DlcRecord em `records` (a tela de DLCs usa isso).

## Montar no _init() do autoload, antes de qualquer outra coisa do jogo.
## Isso garante que as fases dos DLCs já existam quando o menu for montado.
func _init() -> void:
	_register_project_dlcs()  # antes de montar pacotes: o DirAccess não enxerga o res://dlc depois
	for folder in search_folders():
		_load_folder(folder)


## As pastas onde procurar arquivos .pck: as das configurações do plugin (DlcConfig)
## mais, se existir, a pasta extra da variável de ambiente (os testes usam para
## apontar para DLCs de teste sem mexer nas configurações).
func search_folders() -> Array[String]:
	var folders := DlcConfig.search_folders()
	var extra := OS.get_environment(DlcPaths.ENV_EXTRA_DLC_FOLDER)  # usado pelos testes
	if extra != "":
		folders.append(extra)
	return folders


## Todas as fases que o menu pode mostrar: as do jogo base + as que os DLCs ofereceram.
func get_available_levels() -> Array[DlcLevel]:
	var levels := DlcConfig.base_levels()
	for id in installed:
		var manifest := installed[id]
		for path in manifest.levels:
			var level := DlcLevel.new()
			level.title = "%s: %s" % [manifest.display_name, path.get_file().get_basename()]
			level.path = path
			level.dlc_id = id
			levels.append(level)
	return levels


## Baixa um DLC (e a assinatura dele) para a pasta de download e monta. É o caminho usado na Web.
## Passos: valida o id → baixa <id>.pck → baixa <id>.pck.sig → _load_dlc() (que confere a
## assinatura e monta, como em qualquer outro pacote). O download em si não confia em nada:
## quem decide se o pacote entra é a assinatura, conferida depois, em _load_dlc().
## Devolve true só se o DLC terminou instalado.
func download(base_url: String, id: String) -> bool:
	if not _id_regex.search(id):
		return false
	var folder := DlcConfig.download_folder()
	DirAccess.make_dir_recursive_absolute(folder)
	var file_name := id + "." + DlcPaths.PACK_EXTENSION
	var target := folder.path_join(file_name)
	var url := base_url.path_join(file_name)
	if not await _download_file(url, target) or not await _download_file(DlcPaths.signature_path(url), DlcPaths.signature_path(target)):
		_reject(id, "falha no download")
		return false
	_load_dlc(target)
	return installed.has(id)


func _download_file(url: String, target: String) -> bool:
	var request := HTTPRequest.new()
	add_child(request)
	request.download_file = target
	if request.request(url) != OK:
		request.queue_free()
		return false
	var response: Array = await request.request_completed
	request.queue_free()
	return response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200


## Procura os .pck de uma pasta e tenta carregar cada um. Uma pasta que não existe
## é normal (o jogador pode não ter baixado nenhum DLC) e é ignorada sem aviso.
## Só olha a pasta em si, não as subpastas.
func _load_folder(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file_name in DirAccess.get_files_at(folder):
		if file_name.get_extension() == DlcPaths.PACK_EXTENSION:
			_load_dlc(folder.path_join(file_name))


## Carrega UM pacote. O nome do arquivo (sem a extensão) é o id do DLC, e o mesmo id
## é o nome da pasta dentro do pacote (res://dlc/<id>/). Cada passo que falha chama
## _reject() com o passo em que parou e sai; o jogo continua sem esse DLC.
func _load_dlc(pack_path: String) -> void:
	var id := pack_path.get_file().get_basename()
	# Passo 0: o id vira caminho (res://dlc/<id>/manifest.json), então só aceita
	# caracteres seguros (veja DlcConfig.id_regex). Evita nomes como "../algo".
	if not _id_regex.search(id):
		_reject(id, "nome de arquivo inválido", pack_path, DlcRecord.Step.SIGNATURE)
		return
	# O mesmo DLC pode estar em duas pastas (ex.: instalado e baixado). Vale o primeiro.
	if installed.has(id):
		return
	# Passo 1 - assinatura. Primeiro a origem, depois a montagem: um PCK montado pode trazer scripts.
	# `skipped` lista os passos que NÃO rodaram, para a tela mostrar como "pulado" em vez de "ok".
	var skipped: Array[int] = [DlcRecord.Step.SIGNATURE]  # só acontece com require_signature desligado, no editor
	if DlcConfig.require_signature():
		# Confere o <id>.pck.sig contra a chave pública do jogo. Só quem tem a chave
		# privada (o autor do jogo) consegue gerar uma assinatura que passa aqui.
		if not DlcSignature.is_trusted(pack_path, DlcConfig.public_key_path()):
			_reject(id, "assinatura ausente ou inválida", pack_path, DlcRecord.Step.SIGNATURE)
			return
		skipped.clear()
	# Passo 2 - montagem. Os arquivos do pacote passam a aparecer em res://.
	# Por padrão replace_files = false: o DLC não consegue sobrescrever arquivos do jogo base.
	if not ProjectSettings.load_resource_pack(pack_path, DlcConfig.allow_overwrite()):
		_reject(id, "o pacote não pôde ser montado", pack_path, DlcRecord.Step.MOUNT, {}, skipped)
		return
	# Passo 3 - manifesto. Só agora dá para ler res://dlc/<id>/manifest.json, porque ele vive
	# dentro do pacote. validate() confere os campos, se o id bate com o nome do arquivo
	# e se a versão do jogo atende ao `jogo_minimo` do DLC.
	var raw := _read_manifest(id)
	var error := DlcManifest.validate(raw, id, DlcConfig.game_version())
	if error != "":
		# Atenção: o pacote já está montado e não dá para desmontar na Godot. A recusa
		# apenas impede que o jogo registre as fases dele (elas não entram no menu).
		_reject(id, error, pack_path, DlcRecord.Step.MANIFEST, raw, skipped)
		return
	# Passo 4 - registro: o DLC passa a valer para o resto do jogo.
	_accept(id, pack_path, DlcManifest.from_dictionary(raw), skipped)
	print("[DlcManager] DLC '%s' %s instalado." % [id, installed[id].version])


## Só para desenvolver: no editor, as pastas res://dlc/<id>/ existem de verdade.
## Não há .pck para montar nem assinatura para conferir, então esses dois passos
## ficam como "pulados" no registro. Roda só no editor (`OS.has_feature("editor")`);
## numa exportação o DLC só entra por .pck assinado.
func _register_project_dlcs() -> void:
	if not OS.has_feature("editor") or not DirAccess.dir_exists_absolute(DlcPaths.CONTRACT_ROOT):
		return
	var skipped: Array[int] = [DlcRecord.Step.SIGNATURE, DlcRecord.Step.MOUNT]
	for id in DirAccess.get_directories_at(DlcPaths.CONTRACT_ROOT):
		if installed.has(id):
			continue
		var raw := _read_manifest(id)
		var error := DlcManifest.validate(raw, id, DlcConfig.game_version())
		if error != "":
			_reject(id, error, PROJECT_FOLDER_LABEL, DlcRecord.Step.MANIFEST, raw, skipped)
			continue
		_accept(id, PROJECT_FOLDER_LABEL, DlcManifest.from_dictionary(raw), skipped)


## Lê res://dlc/<id>/manifest.json. Devolve {} se o arquivo não existe ou não é um
## objeto JSON; assim o validate() recusa com uma mensagem em vez de quebrar aqui.
func _read_manifest(id: String) -> Dictionary:
	var path := DlcPaths.manifest_path(id)
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if typeof(data) == TYPE_DICTIONARY else {}


## Último passo: guarda o manifesto em `installed` (de onde get_available_levels() lê as
## fases), cria o registro para a tela de DLCs e avisa os ouvintes com dlc_installed.
## `skipped` marca os passos que não rodaram; os demais contam como concluídos.
func _accept(id: String, source: String, manifest: DlcManifest, skipped: Array[int]) -> void:
	manifest.source = source
	installed[id] = manifest
	var record := _make_record(id, source, manifest.display_name, "v" + manifest.version, manifest.levels)
	record.installed = true
	record.fill_steps(DlcRecord.Step.size(), skipped)
	records.append(record)
	dlc_installed.emit(id)


## failed_at: o passo em que a recusa aconteceu. raw: o manifesto lido, mesmo inválido,
## só para a tela mostrar o nome e as fases quando existirem.
func _reject(id: String, reason: String, source := "", failed_at := DlcRecord.Step.SIGNATURE, raw := {}, skipped: Array[int] = []) -> void:
	push_warning("[DlcManager] DLC recusado -> %s: %s" % [id, reason])
	if source == "":
		return
	var has_name := typeof(raw.get(DlcManifest.KEY_NAME)) == TYPE_STRING
	var levels := PackedStringArray()
	if typeof(raw.get(DlcManifest.KEY_LEVELS)) == TYPE_ARRAY:
		for level_path in raw[DlcManifest.KEY_LEVELS]:
			levels.append(str(level_path))
	var record := _make_record(
		id, source,
		raw[DlcManifest.KEY_NAME] if has_name else "Pacote desconhecido",
		"v%s" % raw.get(DlcManifest.KEY_VERSION, "?") if has_name else "sem manifesto",
		levels,
	)
	record.reason = reason
	record.fill_steps(failed_at, skipped)
	records.append(record)


func _make_record(id: String, source: String, display_name: String, version_label: String, levels: PackedStringArray) -> DlcRecord:
	var record := DlcRecord.new()
	record.id = id
	record.file_name = id if source == PROJECT_FOLDER_LABEL else source.get_file()
	record.display_name = display_name
	record.version_label = version_label
	record.levels = levels
	return record
