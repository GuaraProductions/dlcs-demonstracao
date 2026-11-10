extends Node
## Teste automático sem interface. Rodado por tools/dlc.py com o jogo base exportado (sem a
## pasta dlc) e GUARA_DLC_DIR / GUARA_PACOTES_DIR apontando para os arquivos de teste.
## Sai com código 0 se tudo passou.

const OFFICIAL_DLC := "ilha_de_gelo"
const FUTURE_DLC := "ilha_do_futuro"
const TAMPERED_DLC := "gelo_adulterado"
const UNSIGNED_DLC := "sem_assinatura"
const GOOD_ZIP := "bom.zip"
const BAD_ZIPS := ["com_script.zip", "caminho_suspeito.zip", "barra_invertida.zip", "imagem_enorme.zip", "id_invalido.zip", "mapa_invalido.zip", "sem_manifesto.zip", "nao_e_zip.zip"]

## Mesmos ids das pastas em mods/ (exemplos para quem quer criar um pacote).
const EXAMPLE_MODS := ["mapa_do_ze", "labirinto_simples", "sala_em_cruz", "mapa_da_raposa"]

var _failures := 0


func _ready() -> void:
	_test_official_dlcs()
	_test_community_packs()
	_test_settings()
	print("\n=== %s ===" % ("TUDO CERTO" if _failures == 0 else "%d FALHA(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _test_official_dlcs() -> void:
	_check("DLC assinado foi instalado", DlcManager.installed.has(OFFICIAL_DLC))
	_check("DLC que exige jogo 9.0.0 foi recusado", not DlcManager.installed.has(FUTURE_DLC) and _was_rejected(FUTURE_DLC, "exige o jogo"))
	_check("pacote adulterado foi recusado", _was_rejected(TAMPERED_DLC, "assinatura"))
	_check("pacote sem assinatura foi recusado", _was_rejected(UNSIGNED_DLC, "assinatura"))
	_check("pacote adulterado não foi montado", not DlcManager.installed.has(TAMPERED_DLC))
	var rejected := _find_record(TAMPERED_DLC)
	_check("o registro mostra a falha no passo da assinatura", rejected != null and rejected.step_results[DlcRecord.Step.SIGNATURE] == DlcRecord.StepResult.FAILED and rejected.rejected_before_mount())

	var level_path := _level_of_dlc(OFFICIAL_DLC)
	_check("fase do DLC está em get_available_levels()", level_path != "")
	if level_path != "":
		var scene: Control = load(level_path).instantiate()
		add_child(scene)
		_check("cena do DLC instancia e o script do pacote roda", scene.title == "Ilha de Gelo 1")
		_check("script herdado do jogo base funcionou", scene.background_color == Color("#3F6F88"))


func _test_community_packs() -> void:
	var folder := OS.get_environment(DlcPaths.ENV_COMMUNITY_FOLDER)
	var good := CommunityPackReader.read(folder.path_join(GOOD_ZIP))
	_check("zip válido foi aceito", good.is_accepted())
	_check("mapa e ícone foram lidos", good.map_rows.size() == 3 and good.icon != null)
	for mod_id in EXAMPLE_MODS:
		var mod := CommunityPackReader.read(folder.path_join(mod_id + ".zip"))
		_check("mod de exemplo %s foi aceito (%s)" % [mod_id, mod.error], mod.is_accepted())
	for file_name in BAD_ZIPS:
		var result := CommunityPackReader.read(folder.path_join(file_name))
		_check("%s foi recusado (%s)" % [file_name, result.error], not result.is_accepted())


func _test_settings() -> void:
	var good_zip := OS.get_environment(DlcPaths.ENV_COMMUNITY_FOLDER).path_join(GOOD_ZIP)
	_with_setting(DlcConfig.SECTION + DlcConfig.MAX_FILES, 2, func():
		_check("max_files baixo recusa o zip bom", CommunityPackReader.inspect(good_zip) == "arquivos demais"))
	_with_setting(DlcConfig.SECTION + DlcConfig.ALLOWED_EXTENSIONS, PackedStringArray(["json"]), func():
		_check("allowed_extensions sem png recusa o zip bom", "tipo de arquivo não permitido" in CommunityPackReader.inspect(good_zip)))
	_check("com as settings de volta ao padrão o zip bom passa", CommunityPackReader.inspect(good_zip) == "")

	var future_raw: Dictionary = DlcManager._read_manifest(FUTURE_DLC)
	_with_setting(DlcConfig.GAME_VERSION_SETTING, "9.0.0", func():
		_check("versão do jogo vem de application/config/version", DlcManifest.validate(future_raw, FUTURE_DLC, DlcConfig.game_version()) == ""))
	_check("base_levels vem da setting", DlcConfig.base_levels()[0].path == "res://levels/base_level_01.tscn")

	_with_setting(DlcConfig.SECTION + DlcConfig.REQUIRE_SIGNATURE, false, func():
		DlcManager._load_dlc(OS.get_environment(DlcPaths.ENV_EXTRA_DLC_FOLDER).path_join(UNSIGNED_DLC + ".pck"))
		var record: DlcRecord = DlcManager.records[-1]
		_check("require_signature desligado pula o passo da assinatura (editor)", record.step_results[DlcRecord.Step.SIGNATURE] == DlcRecord.StepResult.SKIPPED))


## Troca uma setting só enquanto `test` roda, e restaura em seguida.
func _with_setting(setting_path: String, value, test: Callable) -> void:
	var previous = ProjectSettings.get_setting(setting_path)
	ProjectSettings.set_setting(setting_path, value)
	test.call()
	ProjectSettings.set_setting(setting_path, previous)


func _check(description: String, condition: bool) -> void:
	print("%s  %s" % ["[ok]  " if condition else "[FALHOU]", description])
	if not condition:
		_failures += 1


func _find_record(id: String) -> DlcRecord:
	for record in DlcManager.records:
		if record.id == id:
			return record
	return null


func _was_rejected(id: String, reason_fragment: String) -> bool:
	for record in DlcManager.records:
		if record.id == id and not record.installed and reason_fragment in record.reason:
			return true
	return false


func _level_of_dlc(id: String) -> String:
	for level in DlcManager.get_available_levels():
		if level.dlc_id == id:
			return level.path
	return ""
