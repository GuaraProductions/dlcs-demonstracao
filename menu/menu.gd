extends ScreenBase
## Menu principal: leva para as três telas do sistema de DLCs.


func _ready() -> void:
	super()
	%Version.text = "Jogo %s · %d DLC(s) instalado(s)" % [DlcConfig.game_version(), DlcManager.installed.size()]
	%PlayButton.pressed.connect(go_to.bind(LEVELS_SCENE))
	%LibraryButton.pressed.connect(go_to.bind(LIBRARY_SCENE))
	%CommunityButton.pressed.connect(go_to.bind(COMMUNITY_SCENE))
