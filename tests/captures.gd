extends Node
## Tira uma captura PNG de cada tela (precisa de janela, não roda em --headless).
## Pasta de saída: variável GUARA_CAPTURAS. Usado por: python tools/dlc.py capturas

const FRAMES_TO_SETTLE := 4


## Uma captura: nome do arquivo, cena e, opcionalmente, o que selecionar na tela.
class Shot:
	var file_name := ""
	var scene := ""
	var dlc_id := ""  # biblioteca: id do pacote a selecionar
	var zip_name := ""  # comunidade: zip a selecionar

	func _init(p_file_name: String, p_scene: String, p_dlc_id := "", p_zip_name := "") -> void:
		file_name = p_file_name
		scene = p_scene
		dlc_id = p_dlc_id
		zip_name = p_zip_name


func _ready() -> void:
	var output := OS.get_environment(DlcPaths.ENV_CAPTURES_FOLDER)
	DirAccess.make_dir_recursive_absolute(output)
	for shot in _shots():
		var screen: Control = load(shot.scene).instantiate()
		add_child(screen)
		await get_tree().process_frame
		if shot.dlc_id != "":
			screen.select_by_id(shot.dlc_id)
		if shot.zip_name != "":
			screen.select_by_file(shot.zip_name)
		for _frame in FRAMES_TO_SETTLE:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.save_png(output.path_join(shot.file_name + ".png"))
		print("captura: ", shot.file_name, " ", image.get_size())
		remove_child(screen)
		screen.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _shots() -> Array[Shot]:
	return [
		Shot.new("01_menu", ScreenBase.MENU_SCENE),
		Shot.new("02_library_installed", ScreenBase.LIBRARY_SCENE, "ilha_de_gelo"),
		Shot.new("03_library_rejected", ScreenBase.LIBRARY_SCENE, "ilha_do_futuro"),
		Shot.new("04_library_signature", ScreenBase.LIBRARY_SCENE, "gelo_adulterado"),
		Shot.new("05_community_accepted", ScreenBase.COMMUNITY_SCENE, "", "bom.zip"),
		Shot.new("06_community_rejected", ScreenBase.COMMUNITY_SCENE, "", "com_script.zip"),
		Shot.new("07_levels", ScreenBase.LEVELS_SCENE),
	]
