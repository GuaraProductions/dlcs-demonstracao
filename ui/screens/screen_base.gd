class_name ScreenBase
extends Control
## Base das telas de UI: liga o botão "Voltar" (%BackButton) e guarda os caminhos das telas.
## O visual vem do tema (ui/theme/brand.tres), configurado em cada cena.

const MENU_SCENE := "res://menu/menu.tscn"
const LIBRARY_SCENE := "res://ui/screens/library.tscn"
const COMMUNITY_SCENE := "res://ui/screens/community.tscn"
const LEVELS_SCENE := "res://ui/screens/levels.tscn"


func _ready() -> void:
	var back := get_node_or_null("%BackButton") as Button
	if back:
		back.pressed.connect(go_to.bind(MENU_SCENE))


func go_to(scene_path: String) -> void:
	get_tree().change_scene_to_file(scene_path)


## Etiqueta (borda colorida + texto) dentro de um PanelContainer com um Label filho "Text".
func set_chip(chip: PanelContainer, text: String, tone: BrandTone.Tone) -> void:
	chip.theme_type_variation = BrandTone.variation("Chip", tone)
	var label := chip.get_node("Text") as Label
	label.text = text
	label.theme_type_variation = BrandTone.variation("ChipText", tone)


func clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


## "assinatura ausente" -> "Assinatura ausente"
func capitalize_first(text: String) -> String:
	return text.substr(0, 1).to_upper() + text.substr(1)
