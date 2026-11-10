extends ScreenBase
## Tela 1: Biblioteca de DLCs. Lista os pacotes encontrados e mostra, para o escolhido,
## o que o jogo fez com ele (assinatura, montagem, manifesto, fases).
## O visual vem do tema (ui/theme/brand.tres); aqui só entram dados e estados.

const ListItemScene := preload("res://ui/components/list_item.tscn")
const StepRowScene := preload("res://ui/components/step_row.tscn")
## Um texto por DlcRecord.Step, na mesma ordem.
const STEP_LABELS := [
	"Origem verificada (assinatura)", "Pacote montado", "Manifesto válido", "Fases registradas",
]
## DLC baixado pelo botão de teste (o servidor local serve os .pck gerados por tools/dlc.py).
const DEMO_DOWNLOAD_ID := "ilha_de_gelo"

var _items: Array[ListItem] = []
var _selected := 0


func _ready() -> void:
	super()
	%Hint.text = "Pasta: " + " · ".join(DlcConfig.get_value(DlcConfig.SEARCH_FOLDERS)).replace(DlcPaths.EXE_FOLDER_TOKEN, ".")
	%LevelsButton.pressed.connect(go_to.bind(LEVELS_SCENE))
	%DownloadButton.pressed.connect(_download)

	var installed_count := 0
	for record in DlcManager.records:
		if record.installed:
			installed_count += 1
	set_chip(%VersionChip, "Jogo %s" % DlcConfig.game_version(), BrandTone.Tone.DIM)
	set_chip(%CountChip, "%d instalado(s) · %d recusado(s)" % [installed_count, DlcManager.records.size() - installed_count], BrandTone.Tone.GODOT)
	_build_list()


## Escolhe o pacote com esse id (usado pelo script de capturas).
func select_by_id(id: String) -> void:
	for i in DlcManager.records.size():
		if DlcManager.records[i].id == id:
			_select(i)


func _build_list() -> void:
	for item in _items:
		item.queue_free()
	_items.clear()
	for i in DlcManager.records.size():
		var record := DlcManager.records[i]
		var item := ListItemScene.instantiate() as ListItem
		%List.add_child(item)
		item.configure(record.display_name, record.file_name, "Instalado" if record.installed else "Recusado", BrandTone.Tone.OK if record.installed else BrandTone.Tone.DANGER, true)
		item.pressed.connect(_select.bind(i))
		_items.append(item)
	%EmptyLabel.visible = DlcManager.records.is_empty()
	_select(clampi(_selected, 0, maxi(DlcManager.records.size() - 1, 0)))


func _select(index: int) -> void:
	_selected = index
	for i in _items.size():
		_items[i].mark_selected(i == index)
	var empty := DlcManager.records.is_empty()
	%Detail.visible = not empty
	if empty:
		return
	var record := DlcManager.records[index]
	%Cover.apply_palette(CoverPalette.for_id(record.id))
	%FileChip.get_node("Text").text = record.file_name
	%Name.text = record.display_name
	%Version.text = record.version_label

	clear(%Steps)
	for step in STEP_LABELS.size():
		var row := StepRowScene.instantiate() as StepRow
		%Steps.add_child(row)
		row.configure(STEP_LABELS[step], record.step_results[step])

	%AcceptedFooter.visible = record.installed
	%RejectionBox.visible = not record.installed
	if record.installed:
		%LevelsText.text = "Fases oferecidas: %d" % record.levels.size()
		%LevelsButton.disabled = record.levels.is_empty()
	else:
		%Reason.text = _rejection_sentence(record)


## "assinatura ausente ou inválida" -> "Assinatura ausente ou inválida. O pacote nem chegou a ser montado."
func _rejection_sentence(record: DlcRecord) -> String:
	var text := capitalize_first(record.reason)
	if record.rejected_before_mount():
		text += ". O pacote nem chegou a ser montado."
	elif not text.ends_with("."):
		text += "."
	return text


func _download() -> void:
	var url := OS.get_environment(DlcPaths.ENV_DOWNLOAD_URL)
	if url == "":
		url = DlcConfig.download_url()
	%DownloadButton.disabled = true
	%DownloadButton.text = "Baixando..."
	var ok: bool = await DlcManager.download(url, DEMO_DOWNLOAD_ID)
	print("[Library] download de '%s': %s" % [DEMO_DOWNLOAD_ID, "ok" if ok else "falhou"])
	get_tree().reload_current_scene()
