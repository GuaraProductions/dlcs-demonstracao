@tool
class_name Cover
extends Control
## Capa de um DLC ou de uma fase: fundo chapado e uma forma geométrica. Placeholder de arte.

@export var background := Color("#1A2860"):
	set(value):
		background = value
		queue_redraw()
@export var accent := Color("#2A3A7A"):
	set(value):
		accent = value
		queue_redraw()
@export var shape := CoverPalette.Shape.RIDGE:
	set(value):
		shape = value
		queue_redraw()

## Cada ponto é (fração da largura, fração da altura); fechado pelos cantos de baixo.
const RIDGE := [
	Vector2(0.0, 1.0), Vector2(0.0, 0.62), Vector2(0.22, 0.40), Vector2(0.375, 0.74), Vector2(0.575, 0.30),
	Vector2(0.775, 0.78), Vector2(1.0, 0.50), Vector2(1.0, 1.0),
]
const CRYSTAL_BASES := [0.12, 0.34, 0.58, 0.80]
const CRYSTAL_HEIGHTS := [0.45, 0.78, 0.55, 0.30]
const CRYSTAL_HALF_WIDTH := 0.07
const DOT_COLUMNS := 12
const DOT_ROWS := 4
const DOT_SIZE := 0.75


func apply_palette(palette: CoverPalette) -> void:
	background = palette.background
	accent = palette.accent
	shape = palette.shape


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), background)
	match shape:
		CoverPalette.Shape.RIDGE:
			draw_colored_polygon(_scaled(RIDGE), accent)
		CoverPalette.Shape.CRYSTALS:
			_draw_crystals()
		CoverPalette.Shape.DOTS:
			_draw_dots()


## Losangos esticados saindo da base, de alturas diferentes.
func _draw_crystals() -> void:
	for i in CRYSTAL_BASES.size():
		var x: float = CRYSTAL_BASES[i]
		var top: float = 1.0 - CRYSTAL_HEIGHTS[i]
		draw_colored_polygon(_scaled([
			Vector2(x - CRYSTAL_HALF_WIDTH, 1.0), Vector2(x - CRYSTAL_HALF_WIDTH * 0.6, top + 0.18),
			Vector2(x, top), Vector2(x + CRYSTAL_HALF_WIDTH * 0.6, top + 0.18), Vector2(x + CRYSTAL_HALF_WIDTH, 1.0),
		]), accent)


## Grade de quadrados que some para o alto da capa.
func _draw_dots() -> void:
	var cell := Vector2(size.x / DOT_COLUMNS, size.y * 0.5 / DOT_ROWS)
	for row in DOT_ROWS:
		for column in DOT_COLUMNS:
			var side := cell.y * DOT_SIZE * (row + 1) / DOT_ROWS
			var center := Vector2((column + 0.5) * cell.x, size.y - (DOT_ROWS - row - 0.5) * cell.y)
			draw_rect(Rect2(center - Vector2(side, side) / 2.0, Vector2(side, side)), accent)


func _scaled(relative_points: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for point in relative_points:
		points.append(Vector2(point.x * size.x, point.y * size.y))
	return points
