class_name CommunityPackResult
extends Resource
## Resultado da leitura de um pacote de jogador. Se error não estiver vazio, o pacote foi
## recusado e os outros campos ficam vazios.

@export var error := ""
@export var manifest: CommunityPackManifest
## Uma linha por entrada, '#' parede, '.' chão e '@' início.
@export var map_rows := PackedStringArray()
@export var icon: Texture2D


func is_accepted() -> bool:
	return error == ""


static func rejected(reason: String) -> CommunityPackResult:
	var result := CommunityPackResult.new()
	result.error = reason
	return result
