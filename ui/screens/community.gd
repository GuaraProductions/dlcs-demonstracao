extends ScreenBase
## Tela 2: Pacotes da comunidade. Lê os .zip de jogadores com CommunityPackReader (só dados,
## nada é montado) e mostra o resultado da inspeção.
## O visual vem do tema (ui/theme/brand.tres); aqui só entram dados e estados.

const ListItemScene := preload("res://ui/components/list_item.tscn")
const StepRowScene := preload("res://ui/components/step_row.tscn")
const ZIP_EXTENSION := "zip"
const CHECK_FONT_SIZE := 17
## O que CommunityPackReader.inspect() confere antes de aceitar um zip, em linguagem de gente.
const CHECKS := [
	"Tamanho do zip dentro do limite",
	"Poucos arquivos",
	"manifest.json presente",
	"Nenhum caminho tenta escapar da pasta",
	"Só extensões permitidas (.json, .png)",
	"Ícone dentro de 128 × 128",
]


## Um zip encontrado na pasta e o resultado da leitura dele.
class Entry:
	var file_name := ""
	var result: CommunityPackResult


var _entries: Array[Entry] = []
var _items: Array[ListItem] = []


func _ready() -> void:
	super()
	%Hint.text = "Pasta: " + _packs_folder()
	_read_folder()
	_build_list()


## Escolhe o zip com esse nome (usado pelo script de capturas).
func select_by_file(file_name: String) -> void:
	for i in _entries.size():
		if _entries[i].file_name == file_name:
			_select(i)


func _packs_folder() -> String:
	var folder := OS.get_environment(DlcPaths.ENV_COMMUNITY_FOLDER)  # usado pelos testes
	return folder if folder != "" else DlcConfig.community_folder()


func _read_folder() -> void:
	_entries.clear()
	var folder := _packs_folder()
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file_name in DirAccess.get_files_at(folder):
		if file_name.get_extension() == ZIP_EXTENSION:
			var entry := Entry.new()
			entry.file_name = file_name
			entry.result = CommunityPackReader.read(folder.path_join(file_name))
			_entries.append(entry)


func _build_list() -> void:
	for item in _items:
		item.queue_free()
	_items.clear()
	for i in _entries.size():
		var entry := _entries[i]
		var accepted := entry.result.is_accepted()
		var item := ListItemScene.instantiate() as ListItem
		%List.add_child(item)
		var subtitle := "%s, por %s" % [entry.result.manifest.display_name, entry.result.manifest.author] if accepted else capitalize_first(entry.result.error)
		item.configure(entry.file_name, subtitle, "Aceito" if accepted else "Recusado", BrandTone.Tone.OK if accepted else BrandTone.Tone.DANGER, false, true)
		item.pressed.connect(_select.bind(i))
		_items.append(item)
	%EmptyLabel.text = "Nenhum .zip em %s." % _packs_folder()
	%EmptyLabel.visible = _entries.is_empty()
	_select(0)


func _select(index: int) -> void:
	for i in _items.size():
		_items[i].mark_selected(i == index)
	%Detail.visible = not _entries.is_empty()
	if _entries.is_empty():
		return
	var entry := _entries[index]
	var result := entry.result
	var accepted := result.is_accepted()
	set_chip(%StatusChip, "Aceito" if accepted else "Recusado", BrandTone.Tone.OK if accepted else BrandTone.Tone.DANGER)

	%Middle.visible = accepted
	%Note.visible = accepted
	%RejectionBox.visible = not accepted
	%IconBackground.visible = accepted
	if not accepted:
		%Name.text = entry.file_name
		%Author.text = "Este pacote não foi lido."
		%Reason.text = capitalize_first(result.error)
		return

	%Name.text = result.manifest.display_name
	%Author.text = "por %s · %s" % [result.manifest.author, result.manifest.id]
	%Icon.texture = result.icon
	clear(%Checks)
	for text in CHECKS:
		var row := StepRowScene.instantiate() as StepRow
		%Checks.add_child(row)
		row.configure(text, DlcRecord.StepResult.OK, CHECK_FONT_SIZE)
	%Map.rows = result.map_rows
	var limit := DlcConfig.limit(DlcConfig.MAX_MAP_SIDE)
	%MapInfo.text = "%d × %d · limite %d × %d" % [result.map_rows[0].length(), result.map_rows.size(), limit, limit]
