class_name LevelGroup
extends VBoxContainer
## Um grupo da seleção de fases: título + etiqueta de estado + linha de cartões.

const LevelCardScene := preload("res://ui/components/level_card.tscn")

@onready var _title: Label = $Header/Title
@onready var _tag: PanelContainer = $Header/Tag
@onready var _tag_text: Label = $Header/Tag/Text
@onready var _cards: HBoxContainer = $Cards


func configure(title: String, caption: String, tone: BrandTone.Tone) -> void:
	_title.text = title
	_tag.theme_type_variation = BrandTone.variation("GroupTag", tone)
	_tag_text.text = caption
	_tag_text.theme_type_variation = BrandTone.variation("GroupTagText", tone)


## Cria o cartão, adiciona ao grupo e já o configura.
func add_card(title: String, note: String, palette: CoverPalette, path: String, active: bool, highlight: bool) -> LevelCard:
	var card := LevelCardScene.instantiate() as LevelCard
	_cards.add_child(card)
	card.configure(title, note, palette, path, active, highlight)
	return card
