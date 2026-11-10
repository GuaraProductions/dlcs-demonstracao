class_name StepRow
extends HBoxContainer
## Uma linha "círculo de estado + texto" da lista do que o jogo fez com um pacote.

const SKIPPED_ALPHA := 0.7

@onready var _icon: StatusIcon = $Icon
@onready var _text: Label = $Text


## font_size: 0 mantém o tamanho do tema.
func configure(text: String, state: DlcRecord.StepResult, font_size := 0) -> void:
	_icon.state = state
	_text.text = text
	if font_size > 0:
		_text.add_theme_font_size_override("font_size", font_size)
	var skipped := state == DlcRecord.StepResult.SKIPPED
	_text.theme_type_variation = &"StepTextSkipped" if skipped else &"StepText"
	modulate.a = SKIPPED_ALPHA if skipped else 1.0
