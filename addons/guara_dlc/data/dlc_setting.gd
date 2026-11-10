class_name DlcSetting
extends Resource
## Descreve UMA configuração do plugin nas Project Settings (guara_dlc/<key>).
## O plugin usa estas descrições para registrar os campos no editor; o jogo lê o valor
## salvo e, se não houver, o valor padrão daqui.

## Caminho relativo a "guara_dlc/", por exemplo "core/id_regex".
@export var key := ""
@export var default_value: Variant
## Um dos valores de Variant.Type (TYPE_STRING, TYPE_BOOL, ...).
@export var type := TYPE_NIL
@export var hint := PROPERTY_HINT_NONE
@export var hint_string := ""


static func create(p_key: String, p_default: Variant, p_type: int, p_hint := PROPERTY_HINT_NONE, p_hint_string := "") -> DlcSetting:
	var setting := DlcSetting.new()
	setting.key = p_key
	setting.default_value = p_default
	setting.type = p_type
	setting.hint = p_hint
	setting.hint_string = p_hint_string
	return setting
