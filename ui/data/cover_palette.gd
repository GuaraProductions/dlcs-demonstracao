class_name CoverPalette
extends Resource
## Capa de um DLC ou fase (placeholder de arte): duas cores chapadas e uma forma. Cada DLC
## tem um arquivo .tres em ui/data/covers/ com o mesmo nome do id dele; sem arquivo, vale default.tres.

enum Shape { RIDGE, CRYSTALS, DOTS }

const COVERS_FOLDER := "res://ui/data/covers/"
const DEFAULT_COVER := "default"

@export var background := Color("#1A2860")
@export var accent := Color("#2A3A7A")
@export var shape := Shape.RIDGE


## Paleta da capa do DLC com esse id, ou a padrão.
static func for_id(id: String) -> CoverPalette:
	var path := COVERS_FOLDER + id + ".tres"
	if not ResourceLoader.exists(path):
		path = COVERS_FOLDER + DEFAULT_COVER + ".tres"
	return load(path)
