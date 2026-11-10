class_name ListItem
extends Button
## Linha clicável das listas (DLCs e zips): ponto de estado, título, subtítulo e etiqueta.
## Estilos: variações de tipo do tema (ui/theme/brand.tres).

@onready var _dot: Panel = $Margin/Row/Dot
@onready var _title: Label = $Margin/Row/Texts/Title
@onready var _subtitle: Label = $Margin/Row/Texts/Subtitle
@onready var _chip: PanelContainer = $Margin/Row/Chip
@onready var _caption: Label = $Margin/Row/Chip/Caption


func configure(title: String, subtitle: String, caption: String, tone: BrandTone.Tone, mono_subtitle := false, mono_title := false) -> void:
	_title.text = title
	_title.theme_type_variation = &"ListTitleMono" if mono_title else &"ListTitle"
	_subtitle.text = subtitle
	_subtitle.theme_type_variation = &"ListSubtitleMono" if mono_subtitle else &"ListSubtitle"
	_dot.theme_type_variation = BrandTone.variation("Dot", tone)
	_chip.theme_type_variation = BrandTone.variation("Tag", tone)
	_caption.text = caption
	_caption.theme_type_variation = BrandTone.variation("TagText", tone)
	mark_selected(false)


func mark_selected(selected: bool) -> void:
	theme_type_variation = &"ListItemSelected" if selected else &"ListItem"
