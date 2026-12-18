extends Node2D
@onready var card_layer: TileMapLayer = $CardLayer
@onready var highlight: TileMapLayer = $Highlight
@onready var background: TileMapLayer = $Background
@onready var indicator_layer: TileMapLayer = $Indicator
@onready var selection: Vector2i = Vector2i(-10, -10)
var hand_coords = _get_hand_coords()
var base_board_coords : Array
var board_coords : Array
var board_card_coords = []
var queen_tiles : Array[Vector2i]
var king_tiles := {}
var game_active : bool
signal game_won
signal click

func _ready():
	base_board_coords = _get_board_coords()

func _input(event: InputEvent) -> void:
	var tile_pos = card_layer.local_to_map(get_global_mouse_position())
	if event.is_action_pressed("Select"):
		if game_active:
			process_select_click(tile_pos)
		else:
			click.emit()
	# Pausing support for drag and drop because supporting both got buggy
	#TODO: Add setting to choose selection style
	#elif event.is_action_released("Select"):
	#	process_select_release(tile_pos)
		
func process_select_click(tile_pos : Vector2i): # Card selection and movement logic
	#print(tile_pos) # debug 
	highlight.clear()
	var selected_card = get_card_at(selection)
	if tile_pos in hand_coords or tile_pos in board_coords:
		if tile_pos not in board_card_coords:
			if selection != Vector2i(-10,-10) and card_layer.get_cell_source_id(tile_pos) == -1:
				if selected_card.card_name != "K":
					place_card(tile_pos)
				else:
					place_king(tile_pos)
			elif card_layer.get_cell_source_id(tile_pos) != -1:
				selection = tile_pos
				highlight.set_cell(selection, 0, Vector2i.ZERO, 1)
		elif selected_card != null:
			if selected_card.card_name == "K": # King placement logic
				place_king(tile_pos)
			else:
				invalid_selection(tile_pos)
		else:
			invalid_selection(tile_pos)
	else:
		selection = Vector2i(-10,-10)

func process_select_release(tile_pos): #currently not supported
	var selected_card = get_card_at(selection)
	if tile_pos in hand_coords or tile_pos in board_coords and tile_pos != selection:
		if selection != Vector2i(-10,-10) and card_layer.get_cell_source_id(tile_pos) == -1 and selected_card.card_name == "K":
			place_king(tile_pos)
		if selection != Vector2i(-10,-10) and card_layer.get_cell_source_id(tile_pos) == -1:
			place_card(tile_pos)
			highlight.clear()
		elif selected_card != null and tile_pos != selection:
			if selected_card.card_name == "K": # King placement logic
				place_king(tile_pos)
				highlight.clear()

func invalid_selection(tile_pos):
	selection = Vector2i(-10,-10)
	highlight.set_cell(tile_pos, 1, Vector2i.ZERO, 1)
	await get_tree().create_timer(0.25).timeout
	highlight.erase_cell(tile_pos)

func get_card_at(tile_pos : Vector2i): # Returns card node at passed position
	for node in card_layer.get_children():
		if tile_pos == card_layer.local_to_map(node.position):
			return node

func place_card(tile_pos : Vector2i):
	var selected_tile = card_layer.get_cell_source_id(selection)
	var alt_tile = get_alt_tile(selected_tile)
	var card = get_card_at(selection)
	if card == null:
		return
	
	check_king_replaced_tiles(tile_pos)
	
	if card.card_name == "Q":
		if card.surrounding_tiles.is_empty() == false:
			remove_queen(card)
	
	# Move selected tile
	card_layer.erase_cell(selection)
	card_layer.set_cell(tile_pos, selected_tile, Vector2i.ZERO, alt_tile)

	card_layer.update_internals()
	var placed_card = get_card_at(tile_pos)
	if placed_card.card_name == "Q" and board_coords.has(tile_pos):
		place_queen(tile_pos)
		
	if queen_tiles.has(tile_pos):
		for tile in queen_tiles:
			if tile_pos == tile:
				placed_card.value -= 1
			
	placed_card.update_display()
	#Maintain game state
	update_indicator_tiles()
	check_game_won()
	selection = Vector2i(-10,-10)

func place_king(tile_pos : Vector2i):
	if tile_pos in board_card_coords and king_tiles.has(str(selection)):
		var selection_tile = selection
		var replaced_card = card_layer.get_cell_source_id(tile_pos)
		var return_card_selection = Vector2i(king_tiles[str(selection)])
		background.set_cell(tile_pos, 1, Vector2i.ZERO, 1)
		board_card_coords.erase(tile_pos)
		king_tiles.erase(str(selection))
		place_card(tile_pos)
		await get_tree().create_timer(0.1).timeout
		king_tiles[str(tile_pos)] = add_to_hand(replaced_card)
		
		tile_pos = selection_tile
		selection = return_card_selection
		await get_tree().create_timer(0.1).timeout
		place_card(tile_pos) #place board card
		background.set_cell(tile_pos, 3, Vector2i.ZERO, 1)
		board_card_coords.append(tile_pos)
		king_tiles.erase(str(tile_pos))
		get_card_at(tile_pos).update_display()
	elif tile_pos in board_card_coords: #place on gray tile
		var replaced_card = card_layer.get_cell_source_id(tile_pos)
		background.set_cell(tile_pos, 1, Vector2i.ZERO, 1)
		board_card_coords.erase(tile_pos)
		king_tiles.erase(str(selection))
		place_card(tile_pos)
		king_tiles[str(tile_pos)] = add_to_hand(replaced_card)
	elif king_tiles.has(str(selection)): #move gray tile back
		var selection_tile = selection
		place_card(tile_pos) #place king
		tile_pos = selection_tile
		selection = Vector2i(king_tiles[str(tile_pos)])
		place_card(tile_pos) #place board card
		background.set_cell(tile_pos, 3, Vector2i.ZERO, 1)
		board_card_coords.append(tile_pos)
		king_tiles.erase(str(tile_pos))
		var card_to_update = get_card_at(tile_pos)
		if card_to_update != null:
			card_to_update.update_display()
	else:
		place_card(tile_pos)

func add_to_hand(added_card : int):
	for tile in hand_coords:
		if get_card_at(tile) == null:
			card_layer.set_cell(tile, added_card, Vector2i.ZERO, 1)
			return tile

func check_king_replaced_tiles(tile_pos):
	for i in king_tiles:
		if king_tiles[i] == selection:
			king_tiles[i] = tile_pos

func get_level_data(level_num : int):
	return Level.levels.get(str(level_num))

signal level_exists
func load_level(level_num : int): # Load full level from its number
	var level = get_level_data(level_num)
	if level != null:
		level_exists.emit()
		reset_board()
		board_coords = []
		load_board(level["board_tiles"])
		load_hand(level["hand"])
		load_board_cards(level["board_cards"])
		place_indicator_tiles()

func load_board(board_tiles : Array):
	for i in len(base_board_coords):
		if board_tiles[i] == 1:
			background.set_cell(base_board_coords[i], 1, Vector2i.ZERO, 1)
			board_coords.append(base_board_coords[i])
		elif board_tiles[i] == 2:
			background.set_cell(base_board_coords[i], 4, Vector2i.ZERO, 1)
		else:
			background.set_cell(base_board_coords[i], 0, Vector2i.ZERO, 1)

func load_hand(hand : Array):
	for i in range(len(hand)):
		var alt_tile := get_alt_tile(hand[i])
		card_layer.set_cell(hand_coords[i], hand[i], Vector2i.ZERO, alt_tile)

func load_board_cards(board_cards : Array):
	for i in range(len(board_cards)):
		var board_card = board_cards[i]
		var coords := Vector2i(board_card["x"] - 2, board_card["y"] - 5) # Adjust data to actual grid
		board_card_coords.append(coords)
		var alt_tile := get_alt_tile(board_card["card"])
		card_layer.set_cell(coords, board_card["card"], Vector2i.ZERO, alt_tile)
	set_gray_tiles()

func get_alt_tile(num : int) -> int: # Work around for alt tile bug
		if num == 2:
			return 2
		else:
			return 1

func set_gray_tiles():
	card_layer.update_internals()
	for i in range(len(board_card_coords)):
		background.set_cell(board_card_coords[i], 3, Vector2i.ZERO, 1)

func place_indicator_tiles():
	var prev_coords := Vector2i(-99, -99)
	var prev_prev_coords := Vector2i(-99, -99)
	var final_coord = board_coords[len(board_coords) - 1]
	var x_indicators = {
		"-5": [],
		"-4": [],
		"-3": [],
		"-2": [],
		"-1": []
	}
	for coord in board_coords:
		if prev_coords.x == -99 or prev_prev_coords.x == -99:
			pass
		elif coord.x != prev_coords.x and prev_coords.y == prev_prev_coords.y + 1:
			indicator_layer.set_cell(Vector2i(prev_coords.x, prev_coords.y + 1), 0, Vector2i.ZERO, 1)
		elif coord == final_coord:
			indicator_layer.set_cell(Vector2i(coord.x, coord.y + 1), 0, Vector2i.ZERO, 1)
		#if coord.x == final_coord.x:
			indicator_layer.set_cell(Vector2i(coord.x + 1, coord.y), 0, Vector2i.ZERO, 1)
		prev_prev_coords = prev_coords
		prev_coords = coord
		x_indicators[str(coord.y)].append(coord)
		
	for array in x_indicators:
		var x_set = x_indicators[array]
		if len(x_set) < 2:
			continue
		else:
			if x_set[len(x_set) -1].x == x_set[len(x_set) - 2].x + 1:
				indicator_layer.set_cell(Vector2i(x_set[len(x_set) - 1].x + 1, x_set[len(x_set) - 1].y), 0, Vector2i.ZERO, 1)
			
		
	set_indicator_watched_tiles()
	update_indicator_tiles()

func set_indicator_watched_tiles():
	indicator_layer.update_internals()
	for indicator in indicator_layer.get_children():
		var indicator_pos = indicator_layer.local_to_map(indicator.global_position)
		var seen_x = []
		var seen_y = []
		for tile in board_coords:
			if tile.x == indicator_pos.x:
				seen_x.append(tile)
			if tile.y == indicator_pos.y:
				seen_y.append(tile)
		if len(seen_x) > len(seen_y):
			indicator.watched_tiles.assign(seen_x)
		else:
			indicator.watched_tiles.assign(seen_y)

func update_indicator_tiles():
	await get_tree().create_timer(0.01).timeout
	for indicator in indicator_layer.get_children():
		indicator.display_value = sum_watched_tiles(indicator.watched_tiles)
		indicator.update_display()
	
func sum_watched_tiles(watched_tiles : Array) -> int:
	card_layer.update_internals()
	var sum := 0
	var ace_count := 0
	var jack_count := 0
	for tile in watched_tiles:
		var card = get_card_at(tile)
		if card != null:
			if card.card_name == "A":
				ace_count += 1
			elif card.card_name == "J":
				jack_count += 1
			sum += card.value
	while sum > 21 and ace_count > 0: # recalculate aces
		sum -= 10
		ace_count -= 1
	while sum > 21 and jack_count > 0: # recalculate jacks
		var diff = sum - 21
		if diff > 10:
			diff = 10
		sum -= diff
		jack_count -= 1
	return sum

func place_queen(queen_tile : Vector2i):
	card_layer.update_internals()
	var queen = get_card_at(queen_tile)
	queen.surrounding_tiles = get_surrounding_tiles(queen_tile)
	for tile in queen.surrounding_tiles:
		queen_tiles.append(tile)
		var card = get_card_at(tile)
		if card != null:
			card.value -= 1
			card.update_display()

func remove_queen(queen):
	for tile in queen.surrounding_tiles:
		var card = get_card_at(tile)
		queen_tiles.erase(tile)
		if card != null:
			card.increment_value()
			card.update_display()

func get_queen_adjacent_tiles():
	queen_tiles = []
	for card in card_layer.get_children():
		if card.card_name == "Q" and card_layer.local_to_map(card.position) in board_coords:
			queen_tiles.append(card.surrounding_tiles)
	
func get_surrounding_tiles(current_tile : Vector2i):
	var surrounding_tiles = []
	var target_tile
	for y in 3:
		for x in 3:
			target_tile = current_tile + Vector2i(x - 1, y - 1)
			if current_tile == target_tile:
				continue
			surrounding_tiles.append(target_tile)
	return surrounding_tiles

func check_game_won():
	await get_tree().create_timer(0.01).timeout
	for indicator in indicator_layer.get_children():
		if indicator.display_value == 21:
			continue
		else:
			return
	resolve_game_won()

func resolve_game_won():
	game_won.emit()
	game_active = false

func reset_board():
	card_layer.clear()
	indicator_layer.clear()
	board_card_coords = []
	queen_tiles = []

# Active game tiles array builders
func _get_hand_coords() -> Array:
	var coords = []
	for y in range(2, 4):
		for x in range(-2, 3):
			coords.append(Vector2i(x, y))
	return coords

func _get_board_coords() -> Array:
	var coords = []
	for x in range(-2, 3):
		for y in range(-5, 0):
			coords.append(Vector2i(x, y))
	return coords
