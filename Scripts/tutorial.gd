extends Node2D
var label_count : int
var current_label : int
var labels : Array

func _ready() -> void:
	current_label = -1
	labels = []
	label_count = len(get_children())
	for child in get_children():
		labels.append(child)

func show_next():
	if current_label != -1:
		labels[current_label].visible = false
	current_label += 1
	if current_label != label_count:
		labels[current_label]. visible = true
		return false
	else:
		return true
