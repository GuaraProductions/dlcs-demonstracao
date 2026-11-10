@tool
extends EditorPlugin
## Registra as configurações "guara_dlc/*" nas Project Settings e o autoload DlcManager.

const DlcConfigScript := preload("res://addons/guara_dlc/core/dlc_config.gd")
const AUTOLOAD_NAME := "DlcManager"
const AUTOLOAD_PATH := "res://addons/guara_dlc/core/dlc_manager.gd"


func _enable_plugin() -> void:
	add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD_NAME)


func _enter_tree() -> void:
	DlcConfigScript.register_settings()
