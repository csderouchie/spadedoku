@abstract
class_name Card extends Node
@onready var label = $Label
@export var value : int
@export var card_name : String

func set_display():
	label.text = card_name
