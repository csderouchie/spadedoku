@abstract
class_name Card extends Node
@onready var label = $Label
@export var value : int
var base_value : int
@export var card_name : String

func set_display():
	label.text = card_name

func update_display():
	if ["K", "Q", "J"].has(card_name):
		if value == 10:
			set_display()
			return
	elif card_name == "A":
		if value == 11:
			set_display()
			return
	label.text = str(value)

func increment_value():
	value += 1
	if value <= 10:
		update_display()
