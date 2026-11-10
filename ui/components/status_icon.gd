@tool
class_name StatusIcon
extends Control
## Círculo de estado de um passo: OK (check), FAILED (x) ou SKIPPED (vazio).
## Cores: tema (ui/theme/brand.tres), tipo "Brand".

const SIZE := Vector2(27, 27)
const RING_WIDTH := 2.0
const MARK_WIDTH := 2.5

@export var state := DlcRecord.StepResult.SKIPPED:
	set(value):
		state = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = SIZE


func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - 2.0
	if state == DlcRecord.StepResult.SKIPPED:
		draw_arc(center, radius, 0.0, TAU, 48, get_theme_color("dim", "Brand"), RING_WIDTH, true)
		return
	var ok := state == DlcRecord.StepResult.OK
	draw_circle(center, radius, get_theme_color("ok" if ok else "danger", "Brand"))
	var mark := get_theme_color("bg", "Brand")
	var unit := radius / 10.0
	if ok:
		draw_polyline(PackedVector2Array([
			center + Vector2(-4.5, 0.5) * unit, center + Vector2(-1.5, 3.5) * unit, center + Vector2(4.5, -3.0) * unit,
		]), mark, MARK_WIDTH, true)
	else:
		draw_line(center + Vector2(-3.5, -3.5) * unit, center + Vector2(3.5, 3.5) * unit, mark, MARK_WIDTH, true)
		draw_line(center + Vector2(3.5, -3.5) * unit, center + Vector2(-3.5, 3.5) * unit, mark, MARK_WIDTH, true)
