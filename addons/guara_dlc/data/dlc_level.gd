class_name DlcLevel
extends Resource
## Uma fase que o menu pode mostrar, vinda do jogo base ou de um DLC instalado.

@export var title := ""
@export var path := ""
## Id do DLC que oferece a fase. Vazio = fase do jogo base.
@export var dlc_id := ""


func is_base_game() -> bool:
	return dlc_id == ""
