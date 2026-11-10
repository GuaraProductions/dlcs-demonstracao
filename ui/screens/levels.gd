extends ScreenBase
## Tela 3: Seleção de fases. O jogo base e cada DLC viram um grupo. Fases de DLC
## recusado aparecem bloqueadas.

const LevelGroupScene := preload("res://ui/components/level_group.tscn")
## Id usado para achar a capa (ui/data/covers/base_game.tres) das fases do jogo base.
const BASE_COVER_ID := "base_game"


func _ready() -> void:
	super()
	clear(%Groups)

	var base := _add_group("Jogo base", "Sempre disponível", BrandTone.Tone.GODOT)
	for level in DlcConfig.base_levels():
		base.add_card(level.title, "Fase inicial do jogo.", CoverPalette.for_id(BASE_COVER_ID), level.path, true, true).chosen.connect(go_to)

	for record in DlcManager.records:
		if record.levels.is_empty():
			continue
		var group := _add_group(
			record.display_name,
			"DLC instalado" if record.installed else "Recusado",
			BrandTone.Tone.OK if record.installed else BrandTone.Tone.DANGER,
		)
		var palette := CoverPalette.for_id(record.id)
		for i in record.levels.size():
			var note := "Vem do pacote %s." % record.file_name if record.installed else _blocked_note(record.reason)
			group.add_card("%s %d" % [record.display_name, i + 1], note, palette, record.levels[i], record.installed, false).chosen.connect(go_to)


func _add_group(title: String, caption: String, tone: BrandTone.Tone) -> LevelGroup:
	var group := LevelGroupScene.instantiate() as LevelGroup
	%Groups.add_child(group)
	group.configure(title, caption, tone)
	return group


func _blocked_note(reason: String) -> String:
	return capitalize_first(reason) + ("" if reason.ends_with(".") else ".")
