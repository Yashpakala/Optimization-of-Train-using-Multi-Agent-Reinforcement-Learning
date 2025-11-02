# res://graph.gd
extends Node

# --- Structure ---
var graph = {}  # Dictionary: node_id -> { "type": "station/switch", "pos": Vector2, "station_group_name": "string", "data": {}, "connections": { ... } }
var paths_ref = []
var station_data_ref = []
var switch_data_ref = []
var gps_to_world_func = null

func set_references(main_paths, main_station_data, main_switch_data, main_gps_to_world_func):
	paths_ref = main_paths
	station_data_ref = main_station_data
	switch_data_ref = main_switch_data
	gps_to_world_func = main_gps_to_world_func
	build_detailed_graph()


func build_detailed_graph():
	graph.clear()
	if not paths_ref or not station_data_ref or not switch_data_ref or not gps_to_world_func:
		print("Graph Error: References not set! Cannot build graph.")
		return

	# 1. Add Stations as Nodes
	for i in range(station_data_ref.size()):
		var station_json_entry = station_data_ref[i] # Original JSON entry for this station/platform

		# Use .get() for safety in case "name" or "coordinate" fields are missing
		var specific_station_name = station_json_entry.get("name", "UnnamedStation_" + str(i))
		var graph_node_id = "station_" + specific_station_name.replace(" ", "_")

		var coord = station_json_entry.get("coordinate")
		if typeof(coord) != TYPE_ARRAY or coord.size() != 2:
			printerr("Graph Build Error: Invalid or missing coordinate for station entry: ", station_json_entry)
			continue # Skip this entry if coordinates are bad

		var pos = gps_to_world_func.call(coord[0], coord[1])

		# <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<
		# <<<< CHANGE: Extract and store station_group_name >>>>
		# Get the station_group name from the JSON data.
		# If "station_group" field doesn't exist in JSON, default to using the specific "name".
		# This makes it robust if some older station entries don't have "station_group" defined,
		# or for simple stations where the name and group are effectively the same.
		var group_name = station_json_entry.get("station_group", specific_station_name)
		# <<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<

		graph[graph_node_id] = {
			"type": "station",        # All specific platforms are still "station" type nodes
			"pos": pos,
			"data": station_json_entry, # Store the full original JSON entry
			"station_group_name": group_name, # <<< STORE THE GROUP NAME HERE
			"connections": {}
		}

	# 2. Add Switches as Nodes (No change needed here for Option A station logic)
	for i in range(switch_data_ref.size()):
		var switch_json_entry = switch_data_ref[i]
		# Ensure lat/lon exist
		if not switch_json_entry.has("lat") or not switch_json_entry.has("lon"):
			printerr("Graph Build Error: Switch entry missing lat/lon: ", switch_json_entry)
			continue
		var switch_id_from_data = switch_json_entry.get("id", i) # Use "id" or index
		var graph_node_id = "switch_" + str(switch_id_from_data)
		var pos = gps_to_world_func.call(switch_json_entry["lat"], switch_json_entry["lon"])
		graph[graph_node_id] = {
			"type": "switch",
			"pos": pos,
			"data": switch_json_entry,
			# Switches don't typically have a "station_group_name" unless you define it
			"connections": {}
		}

	# 3. Determine Connections
	# This logic connects graph nodes based on proximity of their 'pos' to path endpoints.
	# Since specific platforms now have their own 'pos', this should correctly connect
	# tracks to the specific platforms they are near.
	# print("Graph Warning: Connection logic is placeholder!") # Keep if still relevant

	# Tune this threshold based on your scale_factor and data density.
	# If platforms are very close, this might need to be smaller to avoid wrong connections.
	var connection_threshold: float = 50.0 # <<< EXAMPLE VALUE, TUNE THIS!

	for path_idx in range(paths_ref.size()):
		var path_node = paths_ref[path_idx] # This is the Path2D node
		if not is_instance_valid(path_node) or not is_instance_valid(path_node.curve):
			# printerr("Graph Build Warning: Path %d has invalid curve." % path_idx) # Can be noisy
			continue
		var curve = path_node.curve
		if curve.get_point_count() < 2:
			# printerr("Graph Build Warning: Path %d curve has < 2 points." % path_idx) # Can be noisy
			continue

		var start_pos = curve.get_point_position(0)
		var end_pos = curve.get_point_position(curve.get_point_count() - 1)
		var path_length = curve.get_baked_length()

		var start_node_id = find_nearest_node(start_pos, connection_threshold)
		var end_node_id = find_nearest_node(end_pos, connection_threshold)
		#print("Path %d: StartPos %s -> Found StartNode '%s' | EndPos %s -> Found EndNode '%s'" % [path_idx, start_pos.round(), start_node_id, end_pos.round(), end_node_id])
		if start_node_id != "" and end_node_id != "" and start_node_id != end_node_id:
			if graph.has(start_node_id) and graph.has(end_node_id):
				graph[start_node_id]["connections"][end_node_id] = {"path_id": path_idx, "distance": path_length}
				graph[end_node_id]["connections"][start_node_id] = {"path_id": path_idx, "distance": path_length} # Assumes bidirectional
			#print("  GRAPH: Connecting %s to %s via Path %d" % [start_node_id, end_node_id, path_idx])
	print("Detailed graph built with %d nodes." % graph.size())
	# Optional: Add a print function for debugging the graph structure if needed
	# print_graph_summary()


# --- Helper Function for Finding Nearest Node ---
# The threshold here determines how close a path endpoint needs to be to a station/switch
# to be considered connected. TUNE THIS based on your data scale.
func find_nearest_node(pos: Vector2, threshold: float = 50.0) -> String: # <<< EXAMPLE DEFAULT, TUNE THIS!
	var nearest_node_id = ""
	var min_dist_sq = threshold * threshold # Use squared distance for efficiency

	for node_id in graph:
		# Ensure the node entry in the graph has a "pos" key
		if not graph[node_id].has("pos"):
			# printerr("find_nearest_node: Node %s missing 'pos' data." % node_id) # Can be noisy
			continue
		var dist_sq = pos.distance_squared_to(graph[node_id]["pos"])
		if dist_sq < min_dist_sq:
			min_dist_sq = dist_sq
			nearest_node_id = node_id
	return nearest_node_id


# --- Dijkstra for Shortest Path Distance (No changes needed) ---
func get_shortest_path_distance(start_node_id: String, end_node_id: String) -> float:
	if not graph.has(start_node_id) or not graph.has(end_node_id):
		return INF

	var distances = {}
	var previous = {}
	var pq = PriorityQueue.new() # Custom PriorityQueue class below

	for node_id in graph:
		distances[node_id] = INF
		previous[node_id] = null
	distances[start_node_id] = 0.0
	pq.push(start_node_id, 0.0) # Store [item, priority]

	while not pq.is_empty():
		var current_node_id = pq.pop()

		if current_node_id == null: # Should not happen if pq.is_empty() is checked
			printerr("Dijkstra Error: Popped null from PriorityQueue.")
			continue

		if current_node_id == end_node_id:
			break # Reached destination

		if distances[current_node_id] == INF: # Should not happen with proper PQ
			continue

		if not graph[current_node_id].has("connections"):
			continue # Node has no outgoing connections

		for neighbor_id in graph[current_node_id]["connections"]:
			var edge_data = graph[current_node_id]["connections"][neighbor_id]
			# Use .get("distance", 1.0) for safety if "distance" key is missing
			var new_dist = distances[current_node_id] + edge_data.get("distance", 1.0)

			if new_dist < distances.get(neighbor_id, INF):
				distances[neighbor_id] = new_dist
				previous[neighbor_id] = current_node_id
				pq.push(neighbor_id, new_dist)

	return distances.get(end_node_id, INF)


# --- PriorityQueue Class (No changes needed) ---
class PriorityQueue:
	var _elements = [] # Stores pairs: [priority, item]

	func push(item, priority: float):
		_elements.append([priority, item])

	func pop():
		if is_empty():
			return null

		var best_item_index = 0
		if _elements.is_empty(): return null # Should be caught by is_empty() already
		var lowest_priority = _elements[0][0]

		for i in range(1, _elements.size()):
			if _elements[i][0] < lowest_priority:
				lowest_priority = _elements[i][0]
				best_item_index = i

		var best_item = _elements[best_item_index][1]
		_elements.remove_at(best_item_index)
		return best_item

	func is_empty() -> bool:
		return _elements.is_empty()

	func clear():
		_elements.clear()
