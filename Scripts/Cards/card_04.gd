extends Card

func _ready():
	base_value = 4
	value = base_value
	card_name = str(value)
	set_display()
