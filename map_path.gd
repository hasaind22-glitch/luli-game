extends Control
## Draws the winding path behind the level-map nodes.

var points: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if points.size() < 2:
		return
	var pts := PackedVector2Array()
	for p in points:
		pts.append(p)
	draw_polyline(pts, Color(0.85, 0.64, 0.2, 0.28), 10.0, true)
	draw_polyline(pts, Color(0.95, 0.8, 0.4, 0.55), 3.0, true)
	for p in points:
		draw_circle(p, 5.0, Color(0.95, 0.8, 0.4, 0.5))
