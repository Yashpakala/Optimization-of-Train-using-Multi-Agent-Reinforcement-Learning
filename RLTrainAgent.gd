#2--------------------------------------------------------------------------------------------------------------------

# res://RLTrainAgent.gd
extends Node

# --- RL Parameters ---
@export var learning_rate: float = 0.1
@export var discount_factor: float = 0.95
@export var exploration_rate: float = 1.0 # Initial value, will be set in setup
@export var exploration_decay: float = 0.9995
@export var min_epsilon: float = 0.05

# --- Q-Table (Shared) ---
var q_table: Dictionary = {}
var q_table_path = "res://q_table_Prabhadevi_Mahim.json"

# --- Agent State ---
var current_node_id: String = ""
var destination_node_id: String = ""      # SPECIFIC platform node for Q-learning state
var target_destination_group_name: String = "" # <<<< For general group success check >>>>
var current_path_id: int = -1
var previous_path_id: int = -1
var next_node_id: String = ""
var is_active: bool = false
var episode_steps: int = 0
var max_episode_steps: int = 2000 # Adjusted

# --- References ---
var train_visual: PathFollow2D = null
var graph_script = null
var main_scene = null

# --- Track Highlighting ---
var highlighted_path_id: int = -1

# --- Constants ---
const DECISION_THRESHOLD = 5.0
const REWARD_DESTINATION = 100.0
const PENALTY_TIMEOUT = -50.0
const PENALTY_STEP = -0.1
const PENALTY_STUCK = -100.0
const PENALTY_INVALID_ACTION = -100.0
const PENALTY_INVALID_PATH_DATA = -100.0
const PENALTY_WAIT = -0.2
const REWARD_CLOSER = 1.0
const PENALTY_FURTHER = -5.0

# =============================================================================
#  INITIALIZATION
# =============================================================================
func setup_initial_state(start_logical_node: String, specific_dest_node_for_q_table: String, general_dest_group_name: String, pf: PathFollow2D, path_idx: int, first_target_node: String, graph_ref, main_ref):
	graph_script = graph_ref
	main_scene = main_ref
	train_visual = pf

	current_node_id = start_logical_node
	self.destination_node_id = specific_dest_node_for_q_table # For Q-table state
	self.target_destination_group_name = general_dest_group_name # For success check

	current_path_id = path_idx
	previous_path_id = -1
	next_node_id = first_target_node
	episode_steps = 0
	highlighted_path_id = -1
	is_active = false # Start inactive until validated

	# Validations
	if not is_instance_valid(main_scene) or not is_instance_valid(graph_script) or not is_instance_valid(train_visual):
		printerr("Agent %s Setup Error: Invalid references." % name); return
	if not graph_script.graph.has(current_node_id) or \
	   not graph_script.graph.has(next_node_id) or \
	   not graph_script.graph.has(self.destination_node_id): # Check specific target
		printerr("Agent %s Setup Error: Critical nodes not found (current: %s, next: %s, q_dest: %s)" % [name, current_node_id, next_node_id, self.destination_node_id]); return
	if current_path_id < 0 or current_path_id >= main_scene.paths.size():
		printerr("Agent %s Setup Error: Invalid initial current_path_id %d" % [name, current_path_id]); return
	if self.target_destination_group_name == "":
		printerr("Agent %s Setup Error: General destination group name not provided." % name); return

	# Attempt Initial Path Reservation & Activation
	if not main_scene.reserve_path(self, current_path_id):
		# printerr("Agent %s Setup Warning: Could not reserve initial path %d! Waiting at %s." % [name, current_path_id, current_node_id]) # Reduce noise
		current_path_id = -1 # Indicate waiting at node
	else:
		set_active_highlight(current_path_id)
		# print("Agent %s reserved initial path %d." % [name, current_path_id]) # Reduce noise

	is_active = true # Agent is active, even if waiting initially

	# Set Exploration Rate
	if main_scene.training_mode:
		if not q_table.is_empty(): exploration_rate = 0.6 # Tweak this
		else: exploration_rate = 1.0
	else: exploration_rate = 0.0
	# print("Agent %s exploration_rate set to %.2f" % [name, exploration_rate]) # Reduce noise

# =============================================================================
#  CORE LOGIC
# =============================================================================
func step(delta):
	if is_active and current_path_id == -1 and current_node_id != "":
		handle_decision_point(); return

	if not is_active or not is_instance_valid(train_visual) or current_path_id < 0:
		return

	if current_path_id >= main_scene.paths.size():
		handle_critical_error(current_node_id, next_node_id, PENALTY_INVALID_PATH_DATA); return
	var path_node : Path2D = main_scene.paths[current_path_id]
	if not is_instance_valid(path_node) or not is_instance_valid(path_node.curve):
		handle_critical_error(current_node_id, next_node_id, PENALTY_INVALID_PATH_DATA); return

	var curve = path_node.curve
	var path_length = curve.get_baked_length()

	if path_length <= 0.01: handle_decision_point(); return

	train_visual.progress += main_scene.train_speed * delta
	main_scene.align_train_to_curve(train_visual)

	if train_visual.progress >= path_length:
		train_visual.progress = path_length
		if next_node_id == "": printerr("Agent %s Error: Reached end path %d but next_node_id empty!" % [name, current_path_id]); is_active = false; return
		handle_decision_point()

# Called when the agent reaches a node (end of a path or while waiting).
func handle_decision_point():
	var previous_node_id = current_node_id
	var path_just_finished = current_path_id
	if next_node_id != "" and next_node_id != current_node_id:
		current_node_id = next_node_id
	next_node_id = ""
	current_path_id = -1
	previous_path_id = path_just_finished

	if previous_path_id != -1:
		main_scene.release_path(self, previous_path_id)
		reset_track_highlight()

	episode_steps += 1
	var reward = PENALTY_STEP

	if not graph_script.graph.has(current_node_id):
		printerr("Agent %s Decision Error: Arrived node '%s' not in graph!" % [name, current_node_id])
		if previous_node_id != "": learn(previous_node_id, null, PENALTY_STUCK, previous_node_id, true)
		is_active = false; return

	# --- Check Terminal States ---
	var is_terminal = false
	var reached_destination_group_flag = false # Clearer flag name

	var current_node_data = graph_script.graph.get(current_node_id)
	var current_node_station_group = ""
	if current_node_data and current_node_data.has("station_group_name"):
		current_node_station_group = current_node_data["station_group_name"]

	# 1. Did we reach the DESTINATION GROUP? (Success)
	if self.target_destination_group_name != "" and current_node_station_group == self.target_destination_group_name:
		print(">>> Agent %s reached DESTINATION GROUP: %s (at specific node: %s)! <<<" % [name, self.target_destination_group_name, current_node_id])
		reward += REWARD_DESTINATION
		is_terminal = true
		reached_destination_group_flag = true
	# 2. Did we run out of steps? (Failure)
	elif episode_steps >= max_episode_steps:
		print(">>> Agent %s timed out (%d steps)! <<<" % [name, episode_steps])
		reward += PENALTY_TIMEOUT
		is_terminal = true

	if is_terminal:
		is_active = false; return

	# If NOT Terminal: Choose Next Action
	var state_hash = get_state_representation() # Uses self.destination_node_id (specific)
	var action = choose_action(state_hash)

	if action == null: # Stuck
		print("Agent %s stuck at %s." % [name, current_node_id])
		reward += PENALTY_STUCK; learn(current_node_id, null, reward, current_node_id, true)
		is_active = false; reset_track_highlight(); return

	# Validate Action and Connection Data
	if not graph_script.graph[current_node_id].connections.has(action):
		printerr("Agent %s Error: Action '%s' invalid from '%s'." % [name, action, current_node_id])
		reward += PENALTY_INVALID_ACTION; learn(current_node_id, action, reward, current_node_id, true)
		is_active = false; reset_track_highlight(); return
	var chosen_connection = graph_script.graph[current_node_id]["connections"][action]
	if not chosen_connection.has("path_id"):
		printerr("Agent %s Error: Connection to '%s' missing 'path_id'." % [name, action])
		reward += PENALTY_INVALID_PATH_DATA; learn(current_node_id, action, reward, current_node_id, true)
		is_active = false; reset_track_highlight(); return
	var chosen_path_id = chosen_connection["path_id"]

	# Check Path Availability
	if not main_scene.is_path_available(chosen_path_id, self):
		reward += PENALTY_WAIT - PENALTY_STEP
		learn(current_node_id, action, reward, current_node_id, false)
		next_node_id = current_node_id
		current_path_id = -1
		reset_track_highlight(); return

	# Path is Available: Reserve
	if not main_scene.reserve_path(self, chosen_path_id):
		printerr("Agent %s Error: Failed to reserve available path %d!" % [name, chosen_path_id])
		reward += PENALTY_STUCK; learn(current_node_id, action, reward, current_node_id, true)
		is_active = false; reset_track_highlight(); return

	# Reward Shaping (uses self.destination_node_id - specific)
	var dist_before = graph_script.get_shortest_path_distance(current_node_id, self.destination_node_id)
	var dist_after = graph_script.get_shortest_path_distance(action, self.destination_node_id)
	if dist_after < dist_before and dist_before != INF: reward += REWARD_CLOSER
	elif dist_after > dist_before and dist_before != INF: reward += PENALTY_FURTHER

	# Learn
	learn(current_node_id, action, reward, action, false)

	# Execute Transition
	switch_to_path(chosen_path_id, current_node_id, action)


# =============================================================================
#  Q-LEARNING & ACTIONS 
# =============================================================================
func get_state_representation() -> String:
	# Uses the SPECIFIC self.destination_node_id for Q-table state
	return "%s;%s" % [current_node_id, self.destination_node_id]


func get_possible_actions() -> Array:
	if graph_script.graph.has(current_node_id) and graph_script.graph[current_node_id].has("connections"):
		return graph_script.graph[current_node_id]["connections"].keys()
	return []


func choose_action(state_hash: String) -> Variant:
	if not q_table.has(state_hash):
		q_table[state_hash] = {}

	var possible_actions = get_possible_actions()
	if possible_actions.is_empty():
		return null

	for act in possible_actions:
		if not q_table[state_hash].has(act):
			q_table[state_hash][act] = 0.0 # Initialize to neutral

	var chosen_action = null
	if randf() < exploration_rate and main_scene.training_mode: # Explore only in training
		chosen_action = possible_actions[randi() % possible_actions.size()]
		# print("  Agent %s Action (Explore): -> %s" % [name, chosen_action]) # Reduce noise
	else:
		# Exploit: Choose the best known action
		var best_q = -INF
		var best_actions = [] # Handle ties
		for act in possible_actions:
			var current_q = q_table[state_hash].get(act, 0.0) # Default to 0
			if current_q > best_q:
				best_q = current_q
				best_actions = [act] # Start new list of best actions
			elif abs(current_q - best_q) < 0.0001: # Check for ties
				best_actions.append(act)

		if not best_actions.is_empty():
			chosen_action = best_actions[randi() % best_actions.size()] # Choose randomly among best
			# print("  Agent %s Action (Exploit): -> %s (Q=%.2f, %d ties)" % [name, chosen_action, best_q, best_actions.size()]) # Reduce noise
		else:
			# Should not happen if possible_actions is not empty
			printerr("Agent %s Choose Action Warning: No best action found despite possible actions. Choosing random." % name)
			chosen_action = possible_actions[randi() % possible_actions.size()]

	return chosen_action


func learn(state_node: String, action_taken: Variant, reward: float, next_state_node: String, is_terminal: bool):
	if not main_scene.training_mode or state_node == "" or next_state_node == "":
		return

	# Uses the SPECIFIC self.destination_node_id for state hashing
	var state_hash = "%s;%s" % [state_node, self.destination_node_id]
	var next_state_hash = "%s;%s" % [next_state_node, self.destination_node_id]

	if not q_table.has(state_hash): q_table[state_hash] = {}
	if not q_table.has(next_state_hash): q_table[next_state_hash] = {}

	var old_q = 0.0
	if action_taken != null: # If action_taken is null (e.g. for stuck state), old_q remains 0
		old_q = q_table[state_hash].get(action_taken, 0.0)

	var max_next_q = 0.0
	if not is_terminal:
		var next_possible_actions = []
		if graph_script.graph.has(next_state_node) and graph_script.graph[next_state_node].has("connections"):
			next_possible_actions = graph_script.graph[next_state_node].connections.keys()

		if not next_possible_actions.is_empty():
			var max_q_found = -INF # Important to start from -INF
			for next_act in next_possible_actions:
				max_q_found = max(max_q_found, q_table[next_state_hash].get(next_act, 0.0)) # Default to 0 if new
			# Only assign if we found a valid Q-value (i.e., not all were uninitialized and stayed -INF)
			if max_q_found > -INF: # This means at least one action had a Q-value (even if 0.0)
				max_next_q = max_q_found

	var new_q = old_q + learning_rate * (reward + discount_factor * max_next_q - old_q)

	if action_taken != null:
		q_table[state_hash][action_taken] = new_q
		# Optional detailed print for debugging learning steps:
		# print("    Learn: Q(%s, %s) = %.2f -> %.2f (R=%.1f, max_next_Q=%.2f, term=%s)" % [state_node.substr(state_node.length()-4), str(action_taken).substr(str(action_taken).length()-4), old_q, new_q, reward, max_next_q, str(is_terminal)])

	# Epsilon Decay should happen for every learning step
	if main_scene.training_mode and exploration_rate > min_epsilon:
		exploration_rate *= exploration_decay
		exploration_rate = max(exploration_rate, min_epsilon)

# =============================================================================
#  MOVEMENT & STATE TRANSITION
# =============================================================================
func switch_to_path(new_path_idx: int, from_node: String, to_node: String):
	# Validations
	if new_path_idx < 0 or new_path_idx >= main_scene.paths.size(): handle_critical_error(from_node, to_node, PENALTY_INVALID_PATH_DATA); return
	var new_path_node : Path2D = main_scene.paths[new_path_idx]
	if not is_instance_valid(new_path_node) or not is_instance_valid(new_path_node.curve): handle_critical_error(from_node, to_node, PENALTY_INVALID_PATH_DATA); return
	var curve = new_path_node.curve
	if curve.get_point_count() < 2: handle_critical_error(from_node, to_node, PENALTY_INVALID_PATH_DATA); return

	# Update visual parent
	if is_instance_valid(train_visual):
		if is_instance_valid(train_visual.get_parent()) and train_visual.get_parent() != new_path_node:
			train_visual.get_parent().remove_child(train_visual); new_path_node.add_child(train_visual)
		elif not is_instance_valid(train_visual.get_parent()): new_path_node.add_child(train_visual)
	else: handle_critical_error(from_node, to_node, PENALTY_STUCK); return

	# Determine start progress
	if not graph_script.graph.has(from_node): handle_critical_error(from_node, to_node, PENALTY_STUCK); return
	var node_pos = graph_script.graph[from_node]["pos"]; var start_pos = curve.get_point_position(0); var end_pos = curve.get_point_position(curve.get_point_count() - 1)
	var dist_start_sq = start_pos.distance_squared_to(node_pos); var dist_end_sq = end_pos.distance_squared_to(node_pos); var prox_sq = 150.0 * 150.0
	if dist_start_sq <= dist_end_sq and dist_start_sq < prox_sq : train_visual.progress = 0.0
	elif dist_end_sq < dist_start_sq and dist_end_sq < prox_sq: train_visual.progress = curve.get_baked_length()
	else:
		printerr("Agent %s Switch Error: Node %s pos %s mismatch endpoints path %d." % [name, from_node, node_pos.round(), new_path_idx])
		handle_critical_error(from_node, to_node, PENALTY_INVALID_PATH_DATA); return

	# Update Agent State
	current_path_id = new_path_idx
	next_node_id = to_node

	# Highlight and Align
	set_active_highlight(current_path_id)
	main_scene.align_train_to_curve(train_visual)


func handle_critical_error(from_node: String, to_node_attempt: String, penalty: float):
	printerr("Agent %s Critical Error. Stopping." % name)
	if from_node != "" and to_node_attempt != "": learn(from_node, to_node_attempt, penalty, from_node, true)
	is_active = false
	main_scene.release_path(self, current_path_id) # Release path on error
	reset_track_highlight()
	current_path_id = -1


# =============================================================================
#  TRACK HIGHLIGHTING
# =============================================================================
func set_active_highlight(path_idx: int):
	if path_idx == highlighted_path_id: return
	reset_track_highlight()
	if is_instance_valid(main_scene): main_scene.highlight_track(path_idx); highlighted_path_id = path_idx

func reset_track_highlight():
	if highlighted_path_id != -1 and is_instance_valid(main_scene): main_scene.reset_track_highlight(highlighted_path_id)
	highlighted_path_id = -1

# =============================================================================
#  SAVE/LOAD Q-TABLE
# =============================================================================
func save_q_table(file_path=q_table_path):
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file:
		if q_table.is_empty(): file.close(); return
		var json_string = JSON.stringify(q_table, "\t", true)
		if json_string.is_empty(): printerr("Error stringifying Q-Table.")
		else: file.store_string(json_string)
		file.close()
		# print("SHARED Q-Table saved to %s (%d states)" % [file_path, q_table.size()]) # Reduce noise
	else: printerr("Error saving Q-Table to %s: %s" % [file_path, FileAccess.get_open_error()])

func load_q_table(file_path=q_table_path):
	if not FileAccess.file_exists(file_path): q_table = {}; return
	var file = FileAccess.open(file_path, FileAccess.READ)
	if not file: printerr("Error loading Q-Table: %s" % FileAccess.get_open_error()); q_table = {}; return
	var json_string = file.get_as_text(); file.close()
	if json_string.is_empty(): q_table = {}; return
	var json = JSON.new(); var error = json.parse(json_string)
	if error == OK and typeof(json.data) == TYPE_DICTIONARY: q_table = json.data
	else: printerr("Error parsing Q-Table JSON or data not Dict: %s (Line %d)" % [json.get_error_message(), json.get_error_line()]); q_table = {}
