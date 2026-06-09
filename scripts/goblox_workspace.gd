class_name GobloxWorkspace
extends Node2D

@export var grid_color := Color(0.18, 0.22, 0.27, 0.35)
@export var major_grid_color := Color(0.26, 0.32, 0.38, 0.5)
@export var grid_size := 64
@export var grid_extent := 2048


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	for x in range(-grid_extent, grid_extent + grid_size, grid_size):
		var color := major_grid_color if x % (grid_size * 4) == 0 else grid_color
		draw_line(Vector2(x, -grid_extent), Vector2(x, grid_extent), color, 1.0)

	for y in range(-grid_extent, grid_extent + grid_size, grid_size):
		var color := major_grid_color if y % (grid_size * 4) == 0 else grid_color
		draw_line(Vector2(-grid_extent, y), Vector2(grid_extent, y), color, 1.0)

