extends Card
@export var surrounding_tiles : Array

func _ready():
	base_value = 10
	value = base_value
	card_name = "Q"
	set_display()
	surrounding_tiles = []
