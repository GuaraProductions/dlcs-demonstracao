extends LevelBase
## Script que mora DENTRO do pacote do DLC. Quando a fase abre, este código roda com as
## mesmas permissões do jogo: é exatamente por isso que o pacote precisa ser assinado.


func _ready() -> void:
	background_color = Color("#3F6F88")
	super()
	print("[ilha_de_gelo] script do DLC executando (veio do .pck)")
