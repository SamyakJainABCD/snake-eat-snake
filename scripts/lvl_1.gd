extends Node2D

# Game Constants
const GRID_SIZE := 16
const MAP_SIZE := 64
var global_input_direction := Vector2.RIGHT

# Game State
var snakes: Array = []
var score := 0

@onready var timer = $Timer
@onready var tile_map = $TileMapLayer # Make sure this matches your node name
@onready var label = $CanvasLayer/Label

func _ready() -> void:
	label.text = str(score)
	var start_body: Array[Vector2] = []
	for i in range(30):
		start_body.append(Vector2(30 - i, 10))
		
	snakes.append({
		"body": start_body,
		"dir": Vector2.RIGHT,
		"color": Color.CHARTREUSE
	})
	
	timer.wait_time = 0.1
	timer.timeout.connect(_on_timer_timeout)

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_up"): global_input_direction = Vector2.UP
	if Input.is_action_just_pressed("ui_down"): global_input_direction = Vector2.DOWN
	if Input.is_action_just_pressed("ui_left"): global_input_direction = Vector2.LEFT
	if Input.is_action_just_pressed("ui_right"): global_input_direction = Vector2.RIGHT

func _on_timer_timeout() -> void:
	# --- 1. Movement & Collision Logic (Same as before) ---
	var head_counts = {} 
	for snake in snakes:
		if global_input_direction != Vector2.ZERO and global_input_direction != -snake.dir:
			snake.dir = global_input_direction
		var raw_head = snake.body[0] + snake.dir
		snake["next_head"] = Vector2(posmod(int(raw_head.x), MAP_SIZE), posmod(int(raw_head.y), MAP_SIZE))
		var pos_key = str(snake["next_head"])
		head_counts[pos_key] = head_counts.get(pos_key, 0) + 1

	var snakes_to_kill = []
	for i in range(snakes.size()):
		var s1 = snakes[i]
		if head_counts[str(s1["next_head"])] > 1:
			snakes_to_kill.append(i)
			continue
		for j in range(i + 1, snakes.size()):
			var s2 = snakes[j]
			if s1["next_head"] == s2.body[0] and s2["next_head"] == s1.body[0]:
				snakes_to_kill.append(i); snakes_to_kill.append(j)

	snakes_to_kill.sort(); snakes_to_kill.reverse()
	var unique_kills = []
	for idx in snakes_to_kill:
		if not idx in unique_kills:
			unique_kills.append(idx); snakes.remove_at(idx)

	# --- 2. Process Bites & Final Movement ---
	var new_snakes_born = []
	for snake in snakes:
		var head = snake["next_head"]
		for target in snakes:
			var bite_index = target.body.find(head)
			if bite_index != -1:
				var cut_off = target.body.slice(bite_index)
				target.body = target.body.slice(0, bite_index)
				if cut_off.size() >= 2:
					var new_body = cut_off
					new_body.reverse()
					new_snakes_born.append({
						"body": new_body,
						"dir": (new_body[0] - new_body[1]).normalized(),
						"color": Color(randf(), randf(), randf())
					})
				break
		
		if snake.body.size() > 0:
			snake.body.push_front(head)
			snake.body.pop_back()

	snakes.append_array(new_snakes_born)
	
	# --- 3. THE EXIT TILE LOGIC ---
	# We check survivors to see if they are fully inside the exit zone
	for i in range(snakes.size() - 1, -1, -1):
		if is_snake_in_exit(snakes[i]):
			score += snakes[i].body.size() # Add snake length to score
			label.text = str(score)
			print("Snake Extracted! Score: ", score)
			snakes.remove_at(i)

	snakes = snakes.filter(func(s): return s.body.size() >= 2)
	queue_redraw()

# Helper function to check if all segments are on "Exit" tiles
func is_snake_in_exit(snake: Dictionary) -> bool:
	for segment in snake.body:
		# Convert float Vector2 to integer Vector2i for TileMap lookup
		var cell_coords = Vector2i(int(segment.x), int(segment.y))
		var tile_data = tile_map.get_cell_tile_data(cell_coords)
		
		# If there's no tile, or the tile doesn't have the 'is_exit' flag, it's not in exit
		if tile_data == null or not tile_data.get_custom_data("is_exit"):
			return false
			
	return true # All segments passed the check!

func _draw() -> void:
	for snake in snakes:
		for i in range(snake.body.size()):
			var color = snake.color if i > 0 else Color.WHITE
			draw_rect(Rect2(snake.body[i] * GRID_SIZE, Vector2(GRID_SIZE-2, GRID_SIZE-2)), color)
