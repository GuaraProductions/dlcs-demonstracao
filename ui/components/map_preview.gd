@tool
class_name MapPreview
extends Control
## Desenha o mapa de um pacote de jogador: '#' parede, '.' chão e '@' ponto de início.
## Os estilos das células ("floor", "wall", "start") vêm do tema, no tipo "MapPreview".
## Mapas pequenos usam o tamanho cheio das células; mapas grandes encolhem para caber em MAX_SIZE.

const TILE_SIZE := 37.0
const TILE_GAP := 4.0
const MAX_SIZE := Vector2(221, 190)

var rows := PackedStringArray():
	set(value):
		rows = value
		custom_minimum_size = _content_size()
		queue_redraw()


func _columns() -> int:
	var columns := 0
	for row in rows:
		columns = maxi(columns, row.length())
	return columns


## Passo entre células (tamanho + vão). O vão mantém a proporção do tamanho cheio.
func _step() -> float:
	var full_step := TILE_SIZE + TILE_GAP
	var gap_share := TILE_GAP / full_step
	var fit_x := MAX_SIZE.x / (_columns() - gap_share)
	var fit_y := MAX_SIZE.y / (rows.size() - gap_share)
	return minf(full_step, minf(fit_x, fit_y))


func _content_size() -> Vector2:
	if rows.is_empty():
		return Vector2.ZERO
	var step := _step()
	var gap := step * TILE_GAP / (TILE_SIZE + TILE_GAP)
	return Vector2(_columns() * step - gap, rows.size() * step - gap)


func _draw() -> void:
	if rows.is_empty():
		return
	var step := _step()
	var tile := step * TILE_SIZE / (TILE_SIZE + TILE_GAP)
	for y in rows.size():
		for x in rows[y].length():
			var style := "floor"
			match rows[y][x]:
				CommunityPackReader.TILE_WALL:
					style = "wall"
				CommunityPackReader.TILE_START:
					style = "start"
			draw_style_box(get_theme_stylebox(style, "MapPreview"), Rect2(x * step, y * step, tile, tile))
