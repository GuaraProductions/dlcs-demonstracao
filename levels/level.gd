extends Control
class_name LevelBase
## Fase genérica do jogo base (cena: level.tscn). As fases dos DLCs são cenas herdadas dela
## e este script vai junto nas dependências do pacote do DLC (com replace_files = false,
## a cópia do jogo base vence).

@export var title := "Fase"
@export var background_color := Color("#2C5A3C")


func _ready() -> void:
	%TitleLabel.text = title
	%Background.color = background_color
	%BackButton.pressed.connect(func(): get_tree().change_scene_to_file(ScreenBase.MENU_SCENE))
