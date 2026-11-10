class_name LevelCard
extends Button
## Cartão de uma fase na seleção de fases. Bloqueado = DLC recusado (não clicável).

signal chosen(path: String)

const DISABLED_ALPHA := 0.8

var _path := ""


func _ready() -> void:
	# A capa e os textos cobrem a borda do botão; o Frame desenha a borda por cima.
	%Frame.draw.connect(_draw_frame)
	for state_signal in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_down, button_up]:
		state_signal.connect(%Frame.queue_redraw)


## Redesenha só as bordas (sem preenchimento) do estilo atual e do foco.
func _draw_frame() -> void:
	var names: Array[StringName] = [_state_style()]
	if has_focus():
		names.append(&"focus")
	for style_name in names:
		var style := get_theme_stylebox(style_name).duplicate() as StyleBoxFlat
		style.draw_center = false
		%Frame.draw_style_box(style, Rect2(Vector2.ZERO, %Frame.size))


func _state_style() -> StringName:
	match get_draw_mode():
		DRAW_PRESSED, DRAW_HOVER_PRESSED:
			return &"pressed"
		DRAW_HOVER:
			return &"hover"
		DRAW_DISABLED:
			return &"disabled"
	return &"normal"


## Chame depois de adicionar o cartão à árvore (usa nós com %).
func configure(title: String, note: String, palette: CoverPalette, path: String, active: bool, highlight := false) -> void:
	_path = path
	%Name.text = title
	%Note.text = note
	%Cover.apply_palette(palette)
	%LockLabel.visible = not active
	disabled = not active
	modulate.a = 1.0 if active else DISABLED_ALPHA
	theme_type_variation = &"LevelCardHighlight" if highlight else &"LevelCard"
	# Cartão destacado é um bloco de papel (creme): textos em tinta.
	%Name.theme_type_variation = &"CardNameInk" if highlight else &"CardName"
	%Note.theme_type_variation = &"CardNoteInk" if highlight else &"CardNote"
	if active:
		pressed.connect(func(): chosen.emit(_path))
