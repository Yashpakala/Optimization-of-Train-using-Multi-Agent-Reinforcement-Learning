#1-------------------------------------------------------------------------------------------
# RailwaySimulation.gd
#extends Node2D
#
## --- Constants ---
#const RLTrainAgent = preload("res://RLTrainAgent.gd")
#const STATION_DATA_PATH = "res://assets/station_data.json"
#const TRACK_DATA_PATH = "res://assets/tracks_only.json"
#const SWITCH_DATA_PATH = "res://assets/stations_switches_only.json"
#const TRAIN_TEXTURE_PATH = "res://assets/train.png"
#const STATION_ICON_PATH = "res://assets/station_icon.png"
#
## --- Configurable Vars ---
#var scale_factor = 100000.0 # Use float for potentially better precision
#var train_speed = 100.0     # Use float
#var track_width = 1.5      # Slightly thicker for visibility
#var highlight_track_width_increase = 1.0 # How much thicker the highlighted track becomes
#var highlight_color = Color.YELLOW
#var default_track_color = Color.WHITE
#
## --- Train Visuals ---
#var train_texture_size = Vector2(812, 74) # Pre-calculate if possible, or load texture later
#var train_scale = Vector2(track_width / train_texture_size.y, track_width / train_texture_size.y) * 2.0
#
## --- Simulation Data ---
#var track_data = []
#var station_data = []
#var switch_data = []
#var paths = [] # Array of Path2D nodes, order matches track_data processing
#var graph_script = preload("res://graph.gd").new()
#
## --- RL State ---
#var agents = [] # List to hold RLTrainAgent instances
#var total_episodes = 0
#var successful_episodes = 0 # Consider implementing logic to track this
#var episodes_to_run = 100
#
## --- Mode Flags ---
#var training_mode = true
#var save_q_table_on_exit = true
#
## --- Specific Route Data (Calculated in _ready) ---
#var specific_start_info = null # Dict: { closest_world_pos, track_data_index, ... }
#var specific_dest_info = null  # Dict: { closest_world_pos, track_data_index, ... }
#var specific_start_station_name = "Lower Parel" # VERIFY THIS NAME MATCHES JSON
#var specific_dest_station_name = "Dadar"     # VERIFY THIS NAME MATCHES JSON
#
## --- Textures (Load once) ---
#var station_texture = load(STATION_ICON_PATH)
#var train_texture = load(TRAIN_TEXTURE_PATH)
#
## =============================================================================
##  INITIALIZATION (_ready)
## =============================================================================
#func _ready():
	## 1. Load Data
	#load_track_data(TRACK_DATA_PATH)
	#load_station_data(STATION_DATA_PATH)
	#load_switch_data(SWITCH_DATA_PATH)
#
	## 2. Find Precise Start/End Points on Tracks (NEW)
	#calculate_specific_route_points()
#
	## 3. Draw Visuals
	#draw_tracks() # Populates 'paths' array in order
	#draw_stations()
	#draw_switches()
#
	## 4. Build Graph
	#graph_script.set_references(paths, station_data, switch_data, convert_gps_to_world)
#
	## 5. Debug Markers (Optional)
	#draw_debug_route_markers()
#
	## 6. Setup Camera
	#setup_camera()
#
	## 7. Start Simulation/Training
	#if training_mode:
		#print("--- Starting Training ---")
		#start_new_episode()
	#else:
		#print("--- Running in Evaluation Mode ---")
		#start_new_episode()
#
## =============================================================================
##  DATA LOADING
## =============================================================================
#func load_track_data(file_path):
	#var file = FileAccess.open(file_path, FileAccess.READ)
	#if file:
		#var json = JSON.new()
		#var error = json.parse(file.get_as_text())
		#file.close()
		#if error == OK:
			#if typeof(json.data) == TYPE_ARRAY:
				#track_data = json.data
				#print("Railway track data loaded successfully!")
			#else: printerr("Error: Track data JSON is not an array.")
		#else: printerr("Error parsing track JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])
	#else: printerr("Failed to load track data: %s" % FileAccess.get_open_error())
#
#func load_station_data(file_path):
	#var file = FileAccess.open(file_path, FileAccess.READ)
	#if file:
		#var json = JSON.new()
		#var error = json.parse(file.get_as_text())
		#file.close()
		#if error == OK:
			#if typeof(json.data) == TYPE_ARRAY:
				#station_data = json.data
				#print("Station data loaded successfully!")
			#else: printerr("Error: Station data JSON is not an array.")
		#else: printerr("Error parsing station JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])
	#else: printerr("Failed to load station data: %s" % FileAccess.get_open_error())
#
#func load_switch_data(file_path):
	#var file = FileAccess.open(file_path, FileAccess.READ)
	#if file:
		#var json = JSON.new()
		#var error = json.parse(file.get_as_text())
		#file.close()
		#if error == OK:
			#if typeof(json.data) == TYPE_ARRAY:
				#switch_data = json.data
				#print("Switch data loaded successfully!")
			#else: printerr("Error: Switch data JSON is not an array.")
		#else: printerr("Error parsing switch JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])
	#else: printerr("Failed to load switch data: %s" % FileAccess.get_open_error())
#
## =============================================================================
##  PRECISE POINT CALCULATION (NEW)
## =============================================================================
#func calculate_specific_route_points():
	#var start_gps = null
	#var dest_gps = null
#
	## Find the GPS coordinates from the station data
	#for station in station_data:
		#if station.get("name") == specific_start_station_name:
			#start_gps = station.get("coordinate")
		#if station.get("name") == specific_dest_station_name:
			#dest_gps = station.get("coordinate")
#
	## Check if we found the GPS coordinates
	#if start_gps and dest_gps:
		## Validate the format of the found GPS coordinates
		#if typeof(start_gps) != TYPE_ARRAY or start_gps.size() != 2 or \
		   #typeof(dest_gps) != TYPE_ARRAY or dest_gps.size() != 2:
			#printerr("Error: Invalid GPS coordinate format for specified stations.")
			#specific_start_info = null # Ensure these are null on error
			#specific_dest_info = null
			#return # Stop further processing
#
		## --- Calculate Start Point ---
		#print("Finding closest track point for start: ", specific_start_station_name)
		#var start_result = find_closest_point_on_raw_tracks(start_gps[0], start_gps[1]) # Call the function (returns Variant)
#
		## Check if the result is a valid Dictionary before assigning
		#if typeof(start_result) == TYPE_DICTIONARY:
			#specific_start_info = start_result # Assign the valid dictionary
			## Print the found information
			#print("  Found Start Track Point: World=", specific_start_info["closest_world_pos"].round(), ", GPS=", [round(specific_start_info["closest_gps_pos"][0]*10000)/10000.0, round(specific_start_info["closest_gps_pos"][1]*10000)/10000.0], ", Dist=", snapped(specific_start_info["distance"], 0.01))
		#else:
			#specific_start_info = null # Explicitly set to null if the function failed
			#printerr("  Failed to find track point for start station!")
#
#
		## --- Calculate Destination Point ---
		#print("Finding closest track point for destination: ", specific_dest_station_name)
		#var dest_result = find_closest_point_on_raw_tracks(dest_gps[0], dest_gps[1]) # Call the function (returns Variant)
#
		## Check if the result is a valid Dictionary before assigning
		#if typeof(dest_result) == TYPE_DICTIONARY:
			#specific_dest_info = dest_result # Assign the valid dictionary
			## Print the found information
			#print("  Found Dest Track Point: World=", specific_dest_info["closest_world_pos"].round(), ", GPS=", [round(specific_dest_info["closest_gps_pos"][0]*10000)/10000.0, round(specific_dest_info["closest_gps_pos"][1]*10000)/10000.0], ", Dist=", snapped(specific_dest_info["distance"], 0.01))
		#else:
			#specific_dest_info = null # Explicitly set to null if the function failed
			#printerr("  Failed to find track point for destination station!")
#
	## Handle case where GPS coordinates weren't found in the first place
	#else:
		#printerr("Could not find GPS coordinates for '%s' or '%s' in station_data." % [specific_start_station_name, specific_dest_station_name])
		#specific_start_info = null # Ensure these are null
		#specific_dest_info = null
#
## =============================================================================
##  DRAWING FUNCTIONS
## =============================================================================
#func draw_tracks():
	#paths.clear() # Ensure paths array is empty before drawing
	#for i in range(track_data.size()):
		#var track = track_data[i]
		#var path = Path2D.new()
		#path.name = "TrackPath_%d" % i # Give it a useful name
		#var curve = Curve2D.new()
		#path.curve = curve
		#add_child(path)
		#paths.append(path) # Add to paths array IN ORDER
#
		#if not track.has("coordinates") or typeof(track["coordinates"]) != TYPE_ARRAY:
			#printerr("Track data index %d missing or invalid 'coordinates' array." % i)
			#continue
#
		#for coord in track["coordinates"]:
			#if typeof(coord) == TYPE_ARRAY and coord.size() == 2:
				#var point = convert_gps_to_world(coord[0], coord[1])
				#curve.add_point(point)
			#else:
				#printerr("Invalid coordinate format in track data index %d: " % i, coord)
#
		#if curve.get_point_count() < 2:
			#printerr("Warning: Track %d has less than 2 valid points, skipping Line2D." % i)
			#continue # Path2D exists but no line drawn
#
		## Apply smoothing BEFORE getting baked points
		#curve.bake_interval = 5.0
#
		## Add Line2D for track visualization
		#var line = Line2D.new()
		#line.name = "TrackLine_%d" % i # Give it a useful name
		#line.width = track_width
		#line.default_color = default_track_color # Use variable
		## Use baked points for better performance and smoothness
		#line.points = curve.get_baked_points()
		## Set anti-aliasing if desired
		#line.antialiased = true
		#path.add_child(line) # Add Line2D as child of Path2D
#
#func draw_stations():
	#for station in station_data:
		#if typeof(station.get("coordinate")) != TYPE_ARRAY or station["coordinate"].size() != 2:
			#printerr("Invalid coordinate for station: ", station.get("name", "N/A"))
			#continue
#
		#var position = convert_gps_to_world(station["coordinate"][0], station["coordinate"][1])
		#var station_name = station.get("name", "Unknown Station")
#
		## Station marker
		#var station_sprite = Sprite2D.new()
		#station_sprite.texture = station_texture
		#station_sprite.modulate = Color(1, 1, 1, 0.7)
		#station_sprite.position = position
		#station_sprite.scale = Vector2(0.2, 0.2)
		#station_sprite.name = "StationSprite_" + station_name.replace(" ", "_")
		#add_child(station_sprite)
#
		## Station label
		#var station_label = Label.new()
		#station_label.text = station_name
		#station_label.modulate = Color(1, 1, 1)
		#station_label.position = position + Vector2(15, -15) # Adjusted offset
		#station_label.name = "StationLabel_" + station_name.replace(" ", "_")
		## Optional: Add font settings
		## station_label.add_theme_font_size_override("font_size", 12)
		#add_child(station_label)
#
#func draw_switches():
	#for i in range(switch_data.size()):
		#var switch = switch_data[i]
		## Check for required lat/lon keys
		#if not switch.has("lat") or not switch.has("lon"):
			#printerr("Switch data index %d missing lat/lon." % i)
			#continue
#
		#var position = convert_gps_to_world(switch["lat"], switch["lon"])
#
		## Draw a simple marker (e.g., a small red square outline)
		#var size = 4
		#var border = Line2D.new()
		#border.width = 1
		#border.default_color = Color(1, 0, 0) # Red
		#border.points = PackedVector2Array([
			#position + Vector2(-size, -size), position + Vector2(size, -size),
			#position + Vector2(size, size), position + Vector2(-size, size),
			#position + Vector2(-size, -size) # Close the square
		#])
		#border.name = "SwitchMarker_%d" % i
		#add_child(border)
#
#func draw_debug_route_markers():
	## Optional: Draw markers at the calculated start/end track points
	#if specific_start_info:
		#var marker1 = ColorRect.new()
		#marker1.color = Color.YELLOW
		#marker1.size = Vector2(10, 10)
		#marker1.position = specific_start_info["closest_world_pos"] - marker1.size/2.0
		#marker1.name = "DEBUG_StartPointMarker"
		#add_child(marker1)
		#print("Debug: Added YELLOW marker for calculated start point.")
	#if specific_dest_info:
		#var marker2 = ColorRect.new()
		#marker2.color = Color.CYAN
		#marker2.size = Vector2(10, 10)
		#marker2.position = specific_dest_info["closest_world_pos"] - marker2.size/2.0
		#marker2.name = "DEBUG_DestPointMarker"
		#add_child(marker2)
		#print("Debug: Added CYAN marker for calculated destination point.")
#
## =============================================================================
##  HELPER FUNCTIONS
## =============================================================================
#
## Convert GPS coordinates to world coordinates
#func convert_gps_to_world(lat: float, lon: float) -> Vector2:
	## Ensure track_data is loaded and has a base coordinate
	#if track_data.is_empty() or not track_data[0].has("coordinates") or track_data[0]["coordinates"].is_empty():
		#printerr("Cannot convert GPS to world: Track data empty or invalid.")
		#return Vector2.ZERO # Return origin as fallback
#
	## Check format of base coordinate
	#var base_coord = track_data[0]["coordinates"][0]
	#if typeof(base_coord) != TYPE_ARRAY or base_coord.size() != 2:
		#printerr("Cannot convert GPS to world: Invalid base coordinate format.")
		#return Vector2.ZERO
#
	#var offset_lat = base_coord[0]  # Base latitude
	#var offset_lon = base_coord[1]  # Base longitude
	## Y is inverted because latitude increases upwards, but screen Y increases downwards
	#return Vector2((lon - offset_lon) * scale_factor, (offset_lat - lat) * scale_factor)
#
## Finds the closest point on any track segment (defined in track_data)
## to the given target GPS coordinate.
## Returns a dictionary with info, or null if no tracks exist.
#func find_closest_point_on_raw_tracks(target_lat: float, target_lon: float) -> Variant:
	#if track_data.is_empty():
		#printerr("Error: track_data is empty, cannot find closest point.")
		#return null
#
	#var target_world_pos := convert_gps_to_world(target_lat, target_lon)
	#var min_dist_sq := INF
	#var closest_info := {
		#"target_gps": [target_lat, target_lon],
		#"target_world": target_world_pos,
		#"closest_world_pos": Vector2.ZERO,
		#"closest_gps_pos": [0.0, 0.0],
		#"distance": INF,
		#"track_data_index": -1,  # Index in the main track_data array
		#"segment_start_index": -1 # Index of the start point of the closest segment within that track's coordinate list
	#}
#
	#for track_idx in range(track_data.size()):
		#var current_track = track_data[track_idx]
		#if not current_track.has("coordinates") or typeof(current_track["coordinates"]) != TYPE_ARRAY:
			#continue
		#var coordinates = current_track["coordinates"]
		#if coordinates.size() < 2: continue
#
		#for i in range(coordinates.size() - 1):
			#var p1_gps = coordinates[i]
			#var p2_gps = coordinates[i+1]
#
			#if typeof(p1_gps) != TYPE_ARRAY or p1_gps.size() != 2 or \
				#typeof(p2_gps) != TYPE_ARRAY or p2_gps.size() != 2:
				#printerr("Skipping invalid coordinate format in track_data index ", track_idx, ", segment index ", i)
				#continue
#
			#var p1_world := convert_gps_to_world(p1_gps[0], p1_gps[1])
			#var p2_world := convert_gps_to_world(p2_gps[0], p2_gps[1])
#
			## Handle zero-length segments
			#if p1_world.is_equal_approx(p2_world): continue
#
			#var point_on_segment := Geometry2D.get_closest_point_to_segment(target_world_pos, p1_world, p2_world)
			#var dist_sq = target_world_pos.distance_squared_to(point_on_segment)
#
			#if dist_sq < min_dist_sq:
				#min_dist_sq = dist_sq
				#closest_info["closest_world_pos"] = point_on_segment
				#closest_info["distance"] = sqrt(dist_sq)
				#closest_info["track_data_index"] = track_idx
				#closest_info["segment_start_index"] = i
#
				## Interpolate GPS coordinates using clamped t value
				#var segment_vec_world = p2_world - p1_world
				## Use dot product and segment length squared for projection factor 't'
				#var t = clamp( (point_on_segment - p1_world).dot(segment_vec_world) / segment_vec_world.length_squared(), 0.0, 1.0)
#
				#var closest_lat = lerp(p1_gps[0], p2_gps[0], t)
				#var closest_lon = lerp(p1_gps[1], p2_gps[1], t)
				#closest_info["closest_gps_pos"] = [closest_lat, closest_lon]
#
	#if closest_info["track_data_index"] == -1:
		#printerr("Warning: Could not find any valid track segments close to target GPS.")
		#return null
#
	#return closest_info
#
#
## Align train's rotation - Called by agent
#func align_train_to_curve(train_visual: PathFollow2D):
	#if not is_instance_valid(train_visual): return
	#var path_node = train_visual.get_parent()
	#if not path_node is Path2D or not is_instance_valid(path_node.curve): return
#
	#var curve = path_node.curve
	#var curve_length = curve.get_baked_length()
	#if curve_length < 0.01 : return # Avoid issues with zero-length curves
#
	#var current_progress = train_visual.progress
#
	## Sample point slightly ahead for direction, handle boundary cases
	#var look_ahead_delta = 1.0 # Look ahead distance in progress units
	#var look_ahead_progress = clamp(current_progress + look_ahead_delta, 0.0, curve_length)
	## If very close to end, sample slightly behind instead
	#if curve_length - current_progress < look_ahead_delta and current_progress > look_ahead_delta:
		#look_ahead_progress = clamp(current_progress - look_ahead_delta, 0.0, curve_length)
#
#
	## Use sample_baked for position (more accurate on baked curves)
	#var current_point = curve.sample_baked(current_progress, true)
	#var next_point = curve.sample_baked(look_ahead_progress, true)
#
	#if current_point.distance_squared_to(next_point) > 0.0001: # Check points are distinct
		#var direction = (next_point - current_point).normalized()
		#if train_visual.get_child_count() > 0:
			#var sprite = train_visual.get_child(0)
			#if sprite is Sprite2D:
				## Rotate the sprite relative to PathFollow2D's own rotation (which is often 0)
				#sprite.rotation = direction.angle() # Direct angle assignment usually works if PathFollow rotates=false
				## If PathFollow rotates=true, might need: sprite.rotation = direction.angle() - train_visual.rotation
	##else:
		## Optional: Handle case where points are too close (e.g., keep previous rotation)
#
#
## =============================================================================
##  AGENT SPAWNING (Using Specific Route)
## =============================================================================
#func spawn_new_agent():
	## --- Check if we have pre-calculated specific start/end points ---
	#if specific_start_info == null or specific_dest_info == null:
		#printerr("Cannot spawn specific agent: Start/Destination track point info not calculated in _ready.")
		## --- Placeholder: Fallback to random spawning ---
		## print("Falling back to random agent spawning...")
		## return spawn_random_agent() # You would need to create this function
		## --- For now, just fail: ---
		#return null
#
	## --- Get the relevant Path2D node based on track_data_index ---
	#var start_track_idx = specific_start_info["track_data_index"]
#
	#if start_track_idx < 0 or start_track_idx >= paths.size():
		#printerr("Agent Spawn Error: Invalid track index %d from specific_start_info." % start_track_idx)
		#return null
#
	#var start_path_node : Path2D = paths[start_track_idx]
	#if not is_instance_valid(start_path_node) or not is_instance_valid(start_path_node.curve):
		#printerr("Agent Spawn Error: Invalid Path2D or Curve for start track index %d." % start_track_idx)
		#return null
#
	#var start_curve = start_path_node.curve
	#if start_curve.get_point_count() < 2:
		#printerr("Agent Spawn Error: Start path curve has < 2 points.")
		#return null
#
	## --- Calculate initial progress ---
	## Use get_closest_offset which returns the progress value on the curve closest to the point
	#var start_progress = start_curve.get_closest_offset(specific_start_info["closest_world_pos"])
#
	## --- Find closest GRAPH nodes for agent's logical start/end ---
	## The agent needs node IDs from the graph for its planning. Find nodes near the calculated track points.
	## Threshold value might need tuning based on your scale and graph accuracy.
	#var graph_proximity_threshold = 150.0
	#var logical_start_node_id = graph_script.find_nearest_node(specific_start_info["closest_world_pos"], graph_proximity_threshold)
	#var logical_dest_node_id = graph_script.find_nearest_node(specific_dest_info["closest_world_pos"], graph_proximity_threshold)
#
	#if logical_start_node_id == "" or logical_dest_node_id == "":
		#printerr("Agent Spawn Error: Could not find valid graph nodes near calculated track points.")
		#printerr("  Start Node Found: '%s' near ", logical_start_node_id, specific_start_info["closest_world_pos"].round())
		#printerr("  Dest Node Found: '%s' near ", logical_dest_node_id, specific_dest_info["closest_world_pos"].round())
		#print("Available graph nodes: ", graph_script.graph.keys())
		#return null
	#if logical_start_node_id == logical_dest_node_id:
		#printerr("Agent Spawn Error: Calculated start and destination points map to the same graph node: '%s'" % logical_start_node_id)
		#return null
#
#
	## --- Create Train Visuals ---
	#var path_follow = PathFollow2D.new()
	#path_follow.loop = false
	#path_follow.rotates = false # Rotation handled by align_train_to_curve on the sprite
#
	#var train_sprite = Sprite2D.new()
	#train_sprite.texture = train_texture # Use preloaded texture
	#train_sprite.scale = train_scale
	#path_follow.add_child(train_sprite)
#
	## --- Add visual to the correct path and set initial state ---
	#start_path_node.add_child(path_follow)
	#path_follow.progress = start_progress
	#align_train_to_curve(path_follow) # Initial alignment
#
#
	## --- Determine the NEXT node the agent is heading towards on this initial path ---
	#var start_curve_p1 = start_curve.get_point_position(0)
	#var start_curve_p2 = start_curve.get_point_position(start_curve.get_point_count() - 1)
#
	#var node_at_curve_start = graph_script.find_nearest_node(start_curve_p1, graph_proximity_threshold)
	#var node_at_curve_end = graph_script.find_nearest_node(start_curve_p2, graph_proximity_threshold)
#
	#var initial_heading_towards_node_id = ""
#
	## If the calculated start point is closer to the curve's geometric start,
	## assume the agent is heading towards the node associated with the curve's geometric end.
	#if specific_start_info["closest_world_pos"].distance_squared_to(start_curve_p1) < specific_start_info["closest_world_pos"].distance_squared_to(start_curve_p2):
		#initial_heading_towards_node_id = node_at_curve_end
	#else: # Otherwise, heading towards the node associated with the curve's geometric start
		#initial_heading_towards_node_id = node_at_curve_start
#
	## Validate the determined 'heading towards' node
	#if initial_heading_towards_node_id == "" or initial_heading_towards_node_id == logical_start_node_id:
		#printerr("Agent Spawn Error: Could not determine a valid distinct 'heading towards' node for path %d." % start_track_idx)
		#printerr("  Node at curve start: '%s', Node at curve end: '%s', Logical start node: '%s'" % [node_at_curve_start, node_at_curve_end, logical_start_node_id])
		#path_follow.queue_free() # Clean up visual
		#return null
#
	## --- Create and Initialize Agent ---
	#var agent = RLTrainAgent.new()
	#agent.name = "Agent_" + str(agents.size())
	#add_child(agent) # Add agent node BEFORE calling setup
#
	## Call the new setup function in the agent
	#agent.setup_initial_state(
		#logical_start_node_id,          # The graph node 'behind' the train
		#logical_dest_node_id,           # The ultimate destination graph node
		#path_follow,                    # The visual node
		#start_track_idx,                # The index of the current Path2D
		#initial_heading_towards_node_id,# The graph node the train is moving towards
		#graph_script,                   # Reference to graph logic
		#self                            # Reference to this main scene
	#)
#
	## --- Load Q-table ---
	#if not training_mode:
		## Evaluation Mode: Load table, disable exploration
		#agent.load_q_table() # Load the final learned policy
		#print("Agent loading Q-table for evaluation.")
		## Agent's exploration rate will be set later if needed based on loaded state,
		## but for pure evaluation, typically 0.0
		## agent.exploration_rate = 0.0 # Set exploration_rate in agent if not loaded
		#print("Agent exploration_rate defaults to loaded/initial (should be 0 for eval).")
#
	#elif training_mode:
		## <<<< START NEW CODE BLOCK >>>>
		## Training Mode: Optionally load to continue previous training
		## Check if the file exists before attempting to load
		#if FileAccess.file_exists(agent.q_table_path): # Use path defined in agent
			#print("Continuing training. Loading existing Q-Table from: %s" % agent.q_table_path)
			#agent.load_q_table()
			## NOTE: Exploration rate will be handled inside the agent's
			## setup_initial_state or a dedicated parameter loading function
			## based on whether the q_table is empty after loading.
		#else:
			#print("Starting new training session. Q-Table file not found at: %s" % agent.q_table_path)
			## Agent will start with an empty q_table dictionary (default)
		## <<<< END NEW CODE BLOCK >>>>
#
	#agents.append(agent)
	#print("Spawned Agent (Track Start): LogicalStart=%s -> Dest=%s (Heading towards %s on Path %d)" % [logical_start_node_id, logical_dest_node_id, initial_heading_towards_node_id, start_track_idx])
	#return agent
#
#
## =============================================================================
##  EPISODE MANAGEMENT
## =============================================================================
#func start_new_episode():
	#total_episodes += 1
	#print("\n--- Starting Episode %d ---" % total_episodes)
#
	## --- Clean up previous agents and reset track highlights ---
	#for agent in agents:
		#if is_instance_valid(agent):
			## Reset the highlight of the agent's last track (needs agent method)
			#agent.reset_track_highlight()
			## Clean up the train visual node
			#if is_instance_valid(agent.train_visual):
				#agent.train_visual.queue_free()
			#agent.queue_free() # Remove agent node
	#agents.clear() # Clear the list
#
	## Spawn a new agent for the new episode
	#var new_agent = spawn_new_agent() # Uses the specific route spawn logic now
	#if new_agent == null:
		#printerr("Failed to spawn agent for new episode. Stopping simulation potentially.")
		## Consider get_tree().quit() or other error handling
#
## =============================================================================
##  MAIN LOOP (_process)
## =============================================================================
#func _process(delta):
	#var all_agents_done = true
	## Use indices to avoid issues if agent removes itself during step (unlikely here)
	#for i in range(agents.size()):
		#var agent = agents[i]
		#if is_instance_valid(agent) and agent.is_active:
			#agent.step(delta) # Update agent's state, learning, and movement
			#all_agents_done = false # At least one agent is still running
#
	## Check if episode(s) finished
	#if all_agents_done:
		#if training_mode and total_episodes < episodes_to_run:
			#start_new_episode() # Start the next training episode
		#elif total_episodes >= episodes_to_run:
			#if training_mode: # Check flag to prevent multiple saves/quits
				#print("--- Training Complete (%d episodes) ---" % total_episodes)
				#if save_q_table_on_exit and not agents.is_empty():
					## Save from the last agent (assuming shared Q-table logic if multiple agents ran)
					## If agents have separate Q-tables, you need different save logic.
					## For now, assume first agent's Q-table is representative or the one to save.
					#if is_instance_valid(agents[0]): # Check instance validity before saving
						#agents[0].save_q_table()
				#training_mode = false # Stop training loop
				#get_tree().quit() # Exit after training complete
			## If not training mode, just wait or implement different behavior
#
#
## =============================================================================
##  CAMERA & INPUT
## =============================================================================
#func setup_camera():
	## Check if Camera2D already exists (e.g., added in editor)
	#var camera = get_node_or_null("Camera2D")
	#if camera == null:
		#print("Creating Camera2D.")
		#camera = Camera2D.new()
		#camera.name = "Camera2D"
		#add_child(camera)
	#else:
		#print("Using existing Camera2D.")
#
	## Center camera (optional, can be set manually)
	## var track_center = find_track_center()
	## camera.position = track_center
	#camera.make_current()# Ensure this camera is active
#
	## Set zoom and limits (adjust as needed)
	#camera.zoom = Vector2(0.5, 0.5) # Start more zoomed out maybe
	## camera.limit_left = ...
	## camera.limit_right = ...
	## camera.limit_top = ...
	## camera.limit_bottom = ...
#
	## Enable input processing for camera controls
	#camera.set_process_input(true)
#
#func _input(event):
	#if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		#$Camera2D.position -= event.relative * 2
	#
	#if event is InputEventMagnifyGesture:
		#if event.factor > 1.0:
			#$Camera2D.zoom += Vector2(0.1, 0.1)
		#elif event.factor < 1.0:
			#$Camera2D.zoom -= Vector2(0.1, 0.1)
	#
	#if event is InputEventPanGesture:
		#$Camera2D.position -= event.delta * 2
#
##func _input(event):
	##if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		##$Camera2D.position -= event.relative * 2
	##
	##if event is InputEventMagnifyGesture:
		##if event.factor > 1.0:
			##$Camera2D.zoom += Vector2(0.1, 0.1)
		##elif event.factor < 1.0:
			##$Camera2D.zoom -= Vector2(0.1, 0.1)
	##
	##if event is InputEventPanGesture:
		##$Camera2D.position -= event.delta * 2
		## Clamp zoom levels if desired
		## camera.zoom = camera.zoom.clamp(Vector2(0.1, 0.1), Vector2(5, 5))
#
	## Touch gestures (uncomment/adapt if needed for mobile)
	## if event is InputEventMagnifyGesture:
	##     camera.zoom *= event.factor
	## if event is InputEventPanGesture:
	##     camera.position -= event.delta / camera.zoom
#
#
## Optional: Find geometric center of tracks
#func find_track_center() -> Vector2:
	#var min_coord = Vector2(INF, INF)
	#var max_coord = Vector2(-INF, -INF)
	#var point_count = 0
#
	#for path_node in paths:
		#if is_instance_valid(path_node) and is_instance_valid(path_node.curve):
			#for i in range(path_node.curve.get_point_count()):
				#var point = path_node.curve.get_point_position(i)
				#min_coord.x = min(min_coord.x, point.x)
				#min_coord.y = min(min_coord.y, point.y)
				#max_coord.x = max(max_coord.x, point.x)
				#max_coord.y = max(max_coord.y, point.y)
				#point_count += 1
#
	#if point_count > 0:
		#return (min_coord + max_coord) / 2.0
	#else:
		#return Vector2.ZERO # Fallback
#
#
## =============================================================================
##  CLEANUP (_notification)
## =============================================================================
#func _notification(what):
	#if what == NOTIFICATION_WM_CLOSE_REQUEST:
		#print("Close request received.")
		#if training_mode and save_q_table_on_exit:
			## Try saving from the first valid agent in the list
			#var saved = false
			#for agent in agents:
				#if is_instance_valid(agent):
					#print("Saving Q-Table on exit...")
					#agent.save_q_table()
					#saved = true
					#break # Save only once
			#if not saved:
				#print("No valid agent found to save Q-Table from.")
#
		#get_tree().quit() # Ensure the application closes
#
#
## =============================================================================
##  TRACK HIGHLIGHTING INTERFACE (Called by Agent)
## =============================================================================
#func highlight_track(path_index: int):
	#if path_index >= 0 and path_index < paths.size():
		#var path_node = paths[path_index]
		#if is_instance_valid(path_node) and path_node.get_child_count() > 0:
			## Assume Line2D is the first child added in draw_tracks
			#var line : Line2D = path_node.get_child(0) if path_node.get_child(0) is Line2D else null
			#if is_instance_valid(line):
				#line.default_color = highlight_color
				#line.width = track_width + highlight_track_width_increase
				## print("Highlighted track: ", path_index) # Debug
			##else: printerr("Highlight Error: No Line2D found for path ", path_index)
	##else: printerr("Highlight Error: Invalid path index ", path_index)
#
#
#func reset_track_highlight(path_index: int):
	#if path_index >= 0 and path_index < paths.size():
		#var path_node = paths[path_index]
		#if is_instance_valid(path_node) and path_node.get_child_count() > 0:
			#var line : Line2D = path_node.get_child(0) if path_node.get_child(0) is Line2D else null
			#if is_instance_valid(line):
				#line.default_color = default_track_color
				#line.width = track_width
				## print("Reset highlight track: ", path_index) # Debug
			##else: printerr("Reset Highlight Error: No Line2D found for path ", path_index)
	##else: printerr("Reset Highlight Error: Invalid path index ", path_index)

#1-----------------------------------------------------------------------------------------------

#2---------------------------------------------------------------------------------------------------

## RailwaySimulation.gd
#extends Node2D
#
## --- Constants ---
#const RLTrainAgent = preload("res://RLTrainAgent.gd")
#const STATION_DATA_PATH = "res://assets/Prabhadevi_Mahim_station.json"
#const TRACK_DATA_PATH = "res://assets/Prabhadevi_Mahim_tracks.json"
#const SWITCH_DATA_PATH = "res://assets/Prabhadevi_Mahim_switches.json" # Verify path
#const TRAIN_TEXTURE_PATH = "res://assets/train.png"
#const STATION_ICON_PATH = "res://assets/station_icon.png"
#
## --- Agent Configuration (MODIFIED FOR IDENTICAL AGENTS) ---
#const NUM_IDENTICAL_AGENTS = 3 # << SET how many identical agents
#const FIXED_START_STATION = "Prabhadevi Track 1" # << SET fixed start station name
#const FIXED_DEST_STATION = "Mahim Junction"      # << SET fixed destination name
#
## --- Configurable Vars ---
#var scale_factor = 100000.0
#var train_speed = 100.0 # Speed per agent
#var track_width = 1.5
#var highlight_track_width_increase = 1.0
#var highlight_color = Color.YELLOW_GREEN
#var default_track_color = Color.WHITE
#
## --- Train Visuals ---
#var train_texture_size = Vector2(812, 74)
#var train_scale = Vector2(track_width / train_texture_size.y, track_width / train_texture_size.y) * 2.0
#
## --- Simulation Data ---
#var track_data = []
#var station_data = []
#var switch_data = []
#var paths = [] # Array of Path2D nodes
#var graph_script = preload("res://graph.gd").new()
#
## --- RL State ---
#var agents = [] # List to hold RLTrainAgent instances
#var total_episodes = 0
#var successful_episodes = 0 # TODO: Implement tracking
#var episodes_to_run = 1000 # Total episodes for the entire multi-agent run
#
## --- Mode Flags ---
#var training_mode = true
#var save_q_table_on_exit = true # Saves the SHARED Q-table
#
## --- Multi-Agent State ---
#var occupied_paths = {} # Dictionary: { path_id: agent_instance } - Tracks path reservations
#
## --- Textures ---
#var station_texture = load(STATION_ICON_PATH)
#var train_texture = load(TRAIN_TEXTURE_PATH)
#
## =============================================================================
##  INITIALIZATION (_ready)
## =============================================================================
#func _ready():
	#print("=== Initializing Multi-Agent Simulation (Identical Routes) ===")
	## 1. Load Data
	#load_track_data(TRACK_DATA_PATH)
	#load_station_data(STATION_DATA_PATH)
	#load_switch_data(SWITCH_DATA_PATH)
#
	## 2. Draw Visuals (Paths must be drawn first for indices)
	#draw_tracks()
	#draw_stations()
	#draw_switches()
#
	## 3. Build Graph (Requires paths array)
	#graph_script.set_references(paths, station_data, switch_data, convert_gps_to_world)
#
	## 4. Setup Camera
	#setup_camera()
#
	## 5. Start First Episode
	#if training_mode:
		#print("--- Starting Training ---")
		#start_new_episode()
	#else:
		#print("--- Running in Evaluation Mode ---")
		#start_new_episode()
#
## =============================================================================
##  DATA LOADING
## =============================================================================
#func load_track_data(file_path):
	#var file = FileAccess.open(file_path, FileAccess.READ)
	#if file:
		#var json = JSON.new()
		#var error = json.parse(file.get_as_text())
		#file.close()
		#if error == OK:
			#if typeof(json.data) == TYPE_ARRAY:
				#track_data = json.data
				#print("Railway track data loaded successfully!")
			#else:
				#printerr("Error: Track data JSON is not an array.")
		#else:
			#printerr("Error parsing track JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])
	#else:
		#printerr("Failed to load track data: %s" % FileAccess.get_open_error())
#
#func load_station_data(file_path):
	#var file = FileAccess.open(file_path, FileAccess.READ)
	#if file:
		#var json = JSON.new()
		#var error = json.parse(file.get_as_text())
		#file.close()
		#if error == OK:
			#if typeof(json.data) == TYPE_ARRAY:
				#station_data = json.data
				#print("Station data loaded successfully!")
			#else:
				#printerr("Error: Station data JSON is not an array.")
		#else:
			#printerr("Error parsing station JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])
	#else:
		#printerr("Failed to load station data: %s" % FileAccess.get_open_error())
#
#func load_switch_data(file_path):
	#var file = FileAccess.open(file_path, FileAccess.READ)
	#if file:
		#var json = JSON.new()
		#var error = json.parse(file.get_as_text())
		#file.close()
		#if error == OK:
			#if typeof(json.data) == TYPE_ARRAY:
				#switch_data = json.data
				#print("Switch data loaded successfully!")
			#else:
				#printerr("Error: Switch data JSON is not an array.")
		#else:
			#printerr("Error parsing switch JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])
	#else:
		#printerr("Failed to load switch data: %s" % FileAccess.get_open_error())
#
## =============================================================================
##  PRECISE POINT CALCULATION
## =============================================================================
#func find_closest_point_on_raw_tracks(target_lat: float, target_lon: float) -> Variant:
	#if track_data.is_empty():
		#printerr("Error: track_data is empty, cannot find closest point.")
		#return null
#
	#var target_world_pos := convert_gps_to_world(target_lat, target_lon)
	#var min_dist_sq := INF
	#var closest_info := {
		#"target_gps": [target_lat, target_lon],
		#"target_world": target_world_pos,
		#"closest_world_pos": Vector2.ZERO,
		#"closest_gps_pos": [0.0, 0.0],
		#"distance": INF,
		#"track_data_index": -1,  # Index in the main track_data array
		#"segment_start_index": -1 # Index of the start point of the closest segment
	#}
#
	#for track_idx in range(track_data.size()):
		#var current_track = track_data[track_idx]
		#if not current_track.has("coordinates") or typeof(current_track["coordinates"]) != TYPE_ARRAY:
			#continue
		#var coordinates = current_track["coordinates"]
		#if coordinates.size() < 2:
			#continue
#
		#for i in range(coordinates.size() - 1):
			#var p1_gps = coordinates[i]
			#var p2_gps = coordinates[i+1]
#
			#if typeof(p1_gps) != TYPE_ARRAY or p1_gps.size() != 2 or \
			   #typeof(p2_gps) != TYPE_ARRAY or p2_gps.size() != 2:
				#printerr("Skipping invalid coordinate format in track_data index %d, segment %d" % [track_idx, i])
				#continue
#
			#var p1_world := convert_gps_to_world(p1_gps[0], p1_gps[1])
			#var p2_world := convert_gps_to_world(p2_gps[0], p2_gps[1])
			#if p1_world.is_equal_approx(p2_world):
				#continue
#
			#var point_on_segment := Geometry2D.get_closest_point_to_segment(target_world_pos, p1_world, p2_world)
			#var dist_sq = target_world_pos.distance_squared_to(point_on_segment)
#
			#if dist_sq < min_dist_sq:
				#min_dist_sq = dist_sq
				#closest_info["closest_world_pos"] = point_on_segment
				#closest_info["distance"] = sqrt(dist_sq)
				#closest_info["track_data_index"] = track_idx
				#closest_info["segment_start_index"] = i
#
				#var segment_vec_world = p2_world - p1_world
				#var t = 0.0
				## Avoid division by zero if segment length is tiny
				#if segment_vec_world.length_squared() > 0.0001:
					#t = clamp( (point_on_segment - p1_world).dot(segment_vec_world) / segment_vec_world.length_squared(), 0.0, 1.0)
				#closest_info["closest_gps_pos"] = [lerp(p1_gps[0], p2_gps[0], t), lerp(p1_gps[1], p2_gps[1], t)]
#
	#if closest_info["track_data_index"] == -1:
		#printerr("Warning: Could not find any valid track segments close to target GPS.")
		#return null
#
	#return closest_info
#
## =============================================================================
##  DRAWING FUNCTIONS
## =============================================================================
#func draw_tracks():
	#paths.clear()
	#for i in range(track_data.size()):
		#var track = track_data[i]
		#var path = Path2D.new()
		#path.name = "TrackPath_%d" % i
		#var curve = Curve2D.new()
		#path.curve = curve
		#add_child(path)
		#paths.append(path) # Add to paths array IN ORDER
		#if not track.has("coordinates") or typeof(track["coordinates"]) != TYPE_ARRAY:
			## printerr("Track data index %d missing or invalid 'coordinates' array." % i) # Reduce noise
			#continue
		#for coord in track["coordinates"]:
			#if typeof(coord) == TYPE_ARRAY and coord.size() == 2:
				#curve.add_point(convert_gps_to_world(coord[0], coord[1]))
			#else:
				#printerr("Invalid coord format in track %d: %s" % [i, str(coord)])
		#if curve.get_point_count() < 2:
			#continue # No line if not enough points
		#curve.bake_interval = 5.0
		#var line = Line2D.new()
		#line.name = "TrackLine_%d" % i
		#line.width = track_width
		#line.default_color = default_track_color
		#line.points = curve.get_baked_points()
		#line.antialiased = true
		#path.add_child(line) # Add Line2D as child of Path2D
#
#func draw_stations():
	#for station in station_data:
		#if typeof(station.get("coordinate")) != TYPE_ARRAY or station["coordinate"].size() != 2:
			#continue
		#var position = convert_gps_to_world(station["coordinate"][0], station["coordinate"][1])
		#var station_name = station.get("name", "Unknown")
		#var station_sprite = Sprite2D.new()
		#station_sprite.texture = station_texture
		#station_sprite.modulate = Color(1, 1, 1, 0.7)
		#station_sprite.position = position
		#station_sprite.scale = Vector2(0.2, 0.2)
		#station_sprite.name = "StationSprite_" + station_name.replace(" ", "_")
		#add_child(station_sprite)
		#var station_label = Label.new()
		#station_label.text = station_name
		#station_label.modulate = Color(1, 1, 1)
		#station_label.position = position + Vector2(15, -15) # Adjusted offset
		#station_label.name = "StationLabel_" + station_name.replace(" ", "_")
		#add_child(station_label)
#
#func draw_switches():
	#for i in range(switch_data.size()):
		#var switch = switch_data[i]
		#if not switch.has("lat") or not switch.has("lon"):
			#continue
		#var position = convert_gps_to_world(switch["lat"], switch["lon"])
		#var switch_id = switch.get("id", i)
		#var marker = ColorRect.new() # Using ColorRect for visibility
		#marker.size = Vector2(8, 8)
		#marker.color = Color.RED
		#marker.position = position - marker.size / 2.0 # Center it
		#marker.name = "SwitchMarker_%s" % str(switch_id)
		#add_child(marker)
#
#func draw_debug_route_markers():
	#pass # Not used for multi-agent identical route
#
## =============================================================================
##  HELPER FUNCTIONS
## =============================================================================
#func convert_gps_to_world(lat: float, lon: float) -> Vector2:
	#if track_data.is_empty() or not track_data[0].has("coordinates") or track_data[0]["coordinates"].is_empty():
		#printerr("Cannot convert GPS: Track data empty/invalid.")
		#return Vector2.ZERO
	#var base_coord = track_data[0]["coordinates"][0]
	#if typeof(base_coord) != TYPE_ARRAY or base_coord.size() != 2:
		#printerr("Cannot convert GPS: Invalid base coordinate format.")
		#return Vector2.ZERO
	#var offset_lat = base_coord[0]
	#var offset_lon = base_coord[1]
	#return Vector2((lon - offset_lon) * scale_factor, (offset_lat - lat) * scale_factor)
#
#func align_train_to_curve(train_visual: PathFollow2D):
	#if not is_instance_valid(train_visual): return
	#var path_node = train_visual.get_parent()
	#if not path_node is Path2D or not is_instance_valid(path_node.curve): return
	#var curve = path_node.curve
	#var curve_length = curve.get_baked_length()
	#if curve_length < 0.01 : return
#
	#var current_progress = train_visual.progress
	#var look_ahead_delta = 1.0
	#var look_ahead_progress = clamp(current_progress + look_ahead_delta, 0.0, curve_length)
	#if curve_length - current_progress < look_ahead_delta and current_progress > look_ahead_delta:
		#look_ahead_progress = clamp(current_progress - look_ahead_delta, 0.0, curve_length)
#
	#var current_point = curve.sample_baked(current_progress, true)
	#var next_point = curve.sample_baked(look_ahead_progress, true)
#
	#if current_point.distance_squared_to(next_point) > 0.0001:
		#var direction = (next_point - current_point).normalized()
		#if train_visual.get_child_count() > 0:
			#var sprite = train_visual.get_child(0)
			#if sprite is Sprite2D:
				#sprite.rotation = direction.angle()
#
## =============================================================================
##  AGENT SPAWNING (MODIFIED FOR IDENTICAL AGENTS)
## =============================================================================
#func spawn_agents():
	#print("Spawning %d identical agents (Start: '%s' -> Dest Group: '%s')..." % [NUM_IDENTICAL_AGENTS, FIXED_START_STATION, FIXED_DEST_STATION])
	#agents.clear()
#
	## --- 1. Get GPS for the SPECIFIC starting station/platform ---
	#var start_gps_coords = null
	#for station_entry in station_data:
		#if station_entry.get("name") == FIXED_START_STATION: # Uses the specific name
			#start_gps_coords = station_entry.get("coordinate")
			#break
	#if not start_gps_coords:
		#printerr("CRITICAL ERROR: Could not find GPS for fixed start station '%s'." % FIXED_START_STATION); return
#
	## --- 2. Get a REPRESENTATIVE GPS for the DESTINATION GROUP (Option A logic) ---
	#var representative_dest_gps_coords = null
	## First, try to find a general entry matching the destination group name
	#for station_entry in station_data:
		## This looks for an entry like { "name": "Dadar", "station_group": "Dadar", ... }
		#if station_entry.get("name") == FIXED_DEST_STATION and station_entry.get("station_group") == FIXED_DEST_STATION:
			#representative_dest_gps_coords = station_entry.get("coordinate")
			#print("    Using general entry '%s' (name match) for representative destination GPS." % FIXED_DEST_STATION)
			#break
	## Fallback: If no general entry by that specific name, pick the first platform found in that group
	#if representative_dest_gps_coords == null:
		#for station_entry in station_data:
			#if station_entry.get("station_group") == FIXED_DEST_STATION: # Matches any platform in the group
				#representative_dest_gps_coords = station_entry.get("coordinate")
				#print("    Note: General entry '%s' not found by name. Using first platform '%s' from group '%s' for representative destination GPS." % [FIXED_DEST_STATION, station_entry.get("name"), FIXED_DEST_STATION])
				#break
	#if not representative_dest_gps_coords:
		#printerr("CRITICAL ERROR: Could not find any station/platform belonging to destination group '%s'." % FIXED_DEST_STATION); return
#
	## --- 3. Calculate precise track points for start and representative dest ---
	#var start_info = find_closest_point_on_raw_tracks(start_gps_coords[0], start_gps_coords[1])
	#var dest_info_for_q_table_targeting = find_closest_point_on_raw_tracks(representative_dest_gps_coords[0], representative_dest_gps_coords[1])
	#if start_info == null or dest_info_for_q_table_targeting == null:
		#printerr("CRITICAL ERROR: Could not find track points for start or representative destination."); return
#
	## --- 4. Find logical graph nodes ---
	#var graph_proximity_threshold = 150.0 # Tune this!
	#var logical_start_node_id = graph_script.find_nearest_node(start_info["closest_world_pos"], graph_proximity_threshold)
	#var logical_dest_node_id_for_q_table = graph_script.find_nearest_node(dest_info_for_q_table_targeting["closest_world_pos"], graph_proximity_threshold)
#
	#if logical_start_node_id == "" or logical_dest_node_id_for_q_table == "":
		#printerr("CRITICAL ERROR: Could not find valid graph nodes for start or rep. dest."); return
	#if logical_start_node_id == logical_dest_node_id_for_q_table:
		#printerr("CRITICAL ERROR: Start and Q-table target dest map to same node: '%s'." % logical_start_node_id); return
#
	## --- 5. Get common path/curve info for the start ---
	#var start_track_idx = start_info["track_data_index"]
	#if start_track_idx < 0 or start_track_idx >= paths.size(): printerr("CRITICAL ERROR: Invalid start track index %d." % start_track_idx); return
	#var start_path_node : Path2D = paths[start_track_idx]
	#if not is_instance_valid(start_path_node) or not is_instance_valid(start_path_node.curve) or start_path_node.curve.get_point_count() < 2: printerr("CRITICAL ERROR: Invalid Path2D/Curve for start track %d." % start_track_idx); return
	#var start_curve = start_path_node.curve
	#var start_progress = start_curve.get_closest_offset(start_info["closest_world_pos"])
	#var start_curve_p1 = start_curve.get_point_position(0); var start_curve_p2 = start_curve.get_point_position(start_curve.get_point_count() - 1)
	#var node_at_curve_start = graph_script.find_nearest_node(start_curve_p1, graph_proximity_threshold)
	#var node_at_curve_end = graph_script.find_nearest_node(start_curve_p2, graph_proximity_threshold)
	#var initial_heading_towards_node_id = ""
	#if start_info["closest_world_pos"].distance_squared_to(start_curve_p1) < start_info["closest_world_pos"].distance_squared_to(start_curve_p2): initial_heading_towards_node_id = node_at_curve_end
	#else: initial_heading_towards_node_id = node_at_curve_start
	#if initial_heading_towards_node_id == "" or initial_heading_towards_node_id == logical_start_node_id: printerr("CRITICAL ERROR: Could not determine valid distinct heading node for path %d." % start_track_idx); return
#
	## --- 6. Load SHARED Q-table (check once) ---
	#var q_table_file_exists = FileAccess.file_exists(RLTrainAgent.new().q_table_path)
	#if training_mode and q_table_file_exists: print("    Loading SHARED Q-Table...")
	#elif training_mode: print("    SHARED Q-Table file not found. Agents starting fresh.")
#
	## --- 7. Loop to spawn multiple identical agents ---
	#for i in range(NUM_IDENTICAL_AGENTS):
		#var path_follow = PathFollow2D.new(); path_follow.loop=false; path_follow.rotates=false
		#var train_sprite = Sprite2D.new(); train_sprite.texture=train_texture; train_sprite.scale=train_scale
		#path_follow.add_child(train_sprite); start_path_node.add_child(path_follow)
		#path_follow.progress = start_progress; align_train_to_curve(path_follow)
#
		#var agent = RLTrainAgent.new()
		#var start_abbr = FIXED_START_STATION.replace(" ","").substr(0, min(FIXED_START_STATION.length(),4))
		#var dest_abbr = FIXED_DEST_STATION.replace(" ","").substr(0, min(FIXED_DEST_STATION.length(),4))
		#agent.name = "Agent_%d_%sTo%s" % [i, start_abbr, dest_abbr]
		#add_child(agent)
#
		#if q_table_file_exists: agent.load_q_table()
#
		#agent.setup_initial_state(
			#logical_start_node_id,
			#logical_dest_node_id_for_q_table, # Specific platform for Q-table
			#FIXED_DEST_STATION,               # General group name for success check
			#path_follow, start_track_idx, initial_heading_towards_node_id,
			#graph_script, self
		#)
		#if not agent.is_active: print("    Note: Agent %s started inactive." % agent.name)
		#if not training_mode: agent.exploration_rate = 0.0
		#agents.append(agent)
#
	#if agents.is_empty() and NUM_IDENTICAL_AGENTS > 0: printerr("CRITICAL: Failed to spawn any agents.")
#
#
#
#
##func spawn_agents():
	##print("Spawning %d identical agents (%s -> %s)..." % [NUM_IDENTICAL_AGENTS, FIXED_START_STATION, FIXED_DEST_STATION])
	##agents.clear() # Clear previous agents
##
	### --- Find GPS coords ONCE ---
	##var start_gps = null; var dest_gps = null
	##for station in station_data:
		##if station.get("name") == FIXED_START_STATION: start_gps = station.get("coordinate")
		##if station.get("name") == FIXED_DEST_STATION: dest_gps = station.get("coordinate")
	##if not start_gps or not dest_gps:
		##printerr("CRITICAL ERROR: Could not find GPS for fixed stations %s or %s." % [FIXED_START_STATION, FIXED_DEST_STATION]); return
##
	### --- Calculate precise track points ONCE ---
	##var start_info = find_closest_point_on_raw_tracks(start_gps[0], start_gps[1])
	##var dest_info = find_closest_point_on_raw_tracks(dest_gps[0], dest_gps[1])
	##if start_info == null or dest_info == null:
		##printerr("CRITICAL ERROR: Could not find track points for fixed stations %s or %s." % [FIXED_START_STATION, FIXED_DEST_STATION]); return
##
	### --- Find logical graph nodes ONCE ---
	##var graph_proximity_threshold = 40.0 # Needs tuning
	##var logical_start_node_id = graph_script.find_nearest_node(start_info["closest_world_pos"], graph_proximity_threshold)
	##var logical_dest_node_id = graph_script.find_nearest_node(dest_info["closest_world_pos"], graph_proximity_threshold)
	##if logical_start_node_id == "" or logical_dest_node_id == "":
		##printerr("CRITICAL ERROR: Could not find valid graph nodes near fixed track points."); return
	##if logical_start_node_id == logical_dest_node_id:
		##printerr("CRITICAL ERROR: Fixed Start/Destination map to same graph node: %s." % logical_start_node_id); return
##
	### --- Get common path/curve info ONCE ---
	##var start_track_idx = start_info["track_data_index"]
	##if start_track_idx < 0 or start_track_idx >= paths.size():
		##printerr("CRITICAL ERROR: Invalid start track index %d for fixed route." % start_track_idx); return
	##var start_path_node : Path2D = paths[start_track_idx]
	##if not is_instance_valid(start_path_node) or not is_instance_valid(start_path_node.curve) or start_path_node.curve.get_point_count() < 2:
		##printerr("CRITICAL ERROR: Invalid Path2D/Curve for start track index %d." % start_track_idx); return
	##var start_curve = start_path_node.curve
##
	### --- Calculate common initial progress ONCE ---
	##var start_progress = start_curve.get_closest_offset(start_info["closest_world_pos"])
##
	### --- Determine common initial heading ONCE ---
	##var start_curve_p1 = start_curve.get_point_position(0)
	##var start_curve_p2 = start_curve.get_point_position(start_curve.get_point_count() - 1)
	##var node_at_curve_start = graph_script.find_nearest_node(start_curve_p1, graph_proximity_threshold)
	##var node_at_curve_end = graph_script.find_nearest_node(start_curve_p2, graph_proximity_threshold)
	##var initial_heading_towards_node_id = ""
	##if start_info["closest_world_pos"].distance_squared_to(start_curve_p1) < start_info["closest_world_pos"].distance_squared_to(start_curve_p2):
		##initial_heading_towards_node_id = node_at_curve_end
	##else:
		##initial_heading_towards_node_id = node_at_curve_start
	##if initial_heading_towards_node_id == "" or initial_heading_towards_node_id == logical_start_node_id:
		##printerr("CRITICAL ERROR: Could not determine valid distinct heading node for path %d." % start_track_idx); return
##
	### --- Load SHARED Q-table (check once if exists) ---
	##var q_table_file_exists = FileAccess.file_exists(RLTrainAgent.new().q_table_path) # Use path from agent class
	##if training_mode and q_table_file_exists:
		##print("    Loading SHARED Q-Table for continued training...")
	##elif training_mode:
		##print("    SHARED Q-Table file not found. Agents starting fresh.")
##
	### --- Loop to spawn multiple identical agents ---
	##for i in range(NUM_IDENTICAL_AGENTS):
		### --- Create Visuals (Unique per agent) ---
		##var path_follow = PathFollow2D.new()
		##path_follow.loop = false; path_follow.rotates = false
		##var train_sprite = Sprite2D.new()
		##train_sprite.texture = train_texture; train_sprite.scale = train_scale
		##path_follow.add_child(train_sprite)
		##start_path_node.add_child(path_follow)
		##path_follow.progress = start_progress
		##align_train_to_curve(path_follow)
##
		### --- Create Agent ---
		##var agent = RLTrainAgent.new()
		##var start_abbr = FIXED_START_STATION.replace(" ","").substr(0, min(FIXED_START_STATION.length(), 4))
		##var dest_abbr = FIXED_DEST_STATION.replace(" ","").substr(0, min(FIXED_DEST_STATION.length(), 4))
		##agent.name = "Agent_%d_%sTo%s" % [i, start_abbr, dest_abbr] # Unique name
		##add_child(agent)
##
		### --- Load the Q-table data into this agent instance ---
		##if q_table_file_exists:
			##agent.load_q_table() # Load shared table data
##
		### --- Setup Agent State ---
		##agent.setup_initial_state(
			##logical_start_node_id, logical_dest_node_id, path_follow,
			##start_track_idx, initial_heading_towards_node_id,
			##graph_script, self
		##)
		##if not agent.is_active:
			##print("    Note: Agent %s started inactive (likely initial path occupied)." % agent.name)
##
		### --- Set Epsilon for Evaluation ---
		##if not training_mode:
			##agent.exploration_rate = 0.0 # Ensure 0 after setup
##
		### --- Add to list ---
		##agents.append(agent)
		### print("    Spawned %s: ... Active: %s)" % [agent.name, str(agent.is_active)]) # Reduce noise
##
	### --- Final check ---
	##if agents.is_empty() and NUM_IDENTICAL_AGENTS > 0:
		##printerr("CRITICAL ERROR: Failed to spawn any agents for the fixed route.")
#
## =============================================================================
##  EPISODE MANAGEMENT
## =============================================================================
#func start_new_episode():
	#total_episodes += 1
	#print("\n--- Starting Episode %d / %d ---" % [total_episodes, episodes_to_run])
#
	## Clean up previous agents
	#for agent in agents:
		#if is_instance_valid(agent):
			#agent.reset_track_highlight()
			#release_path(agent, agent.current_path_id) # Use self.release_path
			#if is_instance_valid(agent.train_visual): agent.train_visual.queue_free()
			#agent.queue_free()
	#agents.clear()
#
	#occupied_paths.clear() # Clear path reservations
#
	#spawn_agents() # Spawn the group of identical agents
	#if agents.is_empty() and NUM_IDENTICAL_AGENTS > 0:
		#printerr("CRITICAL ERROR: Spawn failed in start_new_episode. Stopping."); get_tree().quit()
#
## =============================================================================
##  MAIN LOOP (_process)
## =============================================================================
#func _process(delta):
	#var active_agent_count = 0
	#var agents_to_process = agents.size() # Process agents present at start of frame
#
	#for i in range(agents_to_process):
		#if i >= agents.size(): break # Agent list might have changed
		#var agent = agents[i]
		#if is_instance_valid(agent) and agent.is_active:
			#agent.step(delta)
			#if agent.is_active: # Re-check after step
				#active_agent_count += 1
#
	## Check if episode finished
	#if active_agent_count == 0 and not agents.is_empty():
		#print("--- Episode %d Finished (All agents inactive) ---" % total_episodes)
#
		## Save Q-table at the end of each episode if training
		#if training_mode and save_q_table_on_exit:
			#var agent_to_save_from = null
			#for ag in agents: # Find first valid agent to save from
				#if is_instance_valid(ag): agent_to_save_from = ag; break
			#if agent_to_save_from:
				## print("    Saving Q-Table...") # Reduce noise
				#agent_to_save_from.save_q_table()
			## else: print("    No valid agents to save Q-Table from.")
#
		## Check if total episodes completed
		#if total_episodes >= episodes_to_run:
			#if training_mode:
				#print("--- Training Complete (%d episodes) ---" % total_episodes)
				#training_mode = false
				#get_tree().quit()
			#else:
				#print("--- Evaluation Episode Complete ---")
				#get_tree().quit() # Exit after evaluation
		#elif training_mode:
			## If training and not done, start next episode after a short delay maybe?
			## await get_tree().create_timer(0.1).timeout # Optional short pause
			#start_new_episode()
#
## =============================================================================
##  CAMERA & INPUT
## =============================================================================
#func setup_camera():
	#var camera = get_node_or_null("Camera2D")
	#if camera == null: print("Creating Camera2D."); camera = Camera2D.new(); camera.name = "Camera2D"; add_child(camera)
	#else: print("Using existing Camera2D.")
	#camera.make_current()
	#camera.zoom = Vector2(0.1, 0.1) # Adjust initial zoom
	#camera.set_process_input(true)
#
#func _input(event):
	#if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		#$Camera2D.position -= event.relative * 2
	#
	#if event is InputEventMagnifyGesture:
		#if event.factor > 1.0:
			#$Camera2D.zoom += Vector2(0.1, 0.1)
		#elif event.factor < 1.0:
			#$Camera2D.zoom -= Vector2(0.1, 0.1)
	#
	#if event is InputEventPanGesture:
		#$Camera2D.position -= event.delta * 2
#
## =============================================================================
##  CLEANUP (_notification)
## =============================================================================
#func _notification(what):
	#if what == NOTIFICATION_WM_CLOSE_REQUEST:
		#print("Close request received.")
		#if training_mode and save_q_table_on_exit:
			#var saved = false; var agent_to_save_from = null
			#for agent in agents:
				#if is_instance_valid(agent): agent_to_save_from = agent; break
			#if agent_to_save_from: print("Saving SHARED Q-Table on exit..."); agent_to_save_from.save_q_table(); saved = true
			#if not saved: print("No valid agent found to save Q-Table from.")
		#get_tree().quit()
#
## =============================================================================
##  TRACK HIGHLIGHTING INTERFACE
## =============================================================================
#func highlight_track(path_index: int):
	#if path_index >= 0 and path_index < paths.size():
		#var path_node = paths[path_index]
		#if is_instance_valid(path_node) and path_node.get_child_count() > 0:
			#var line = path_node.get_child(0) if path_node.get_child(0) is Line2D else null
			#if is_instance_valid(line):
				#line.default_color = highlight_color
				#line.width = track_width + highlight_track_width_increase
#
#func reset_track_highlight(path_index: int):
	#if path_index >= 0 and path_index < paths.size():
		#var path_node = paths[path_index]
		#if is_instance_valid(path_node) and path_node.get_child_count() > 0:
			#var line = path_node.get_child(0) if path_node.get_child(0) is Line2D else null
			#if is_instance_valid(line):
				#line.default_color = default_track_color
				#line.width = track_width
#
## =============================================================================
##  PATH RESERVATION API (NEW - Called by Agent)
## =============================================================================
#func is_path_available(path_idx: int, requesting_agent) -> bool:
	#if path_idx < 0 or path_idx >= paths.size(): return false # Invalid path index
	#if occupied_paths.has(path_idx):
		#return occupied_paths[path_idx] == requesting_agent # True only if requester holds it
	#else:
		#return true # Path is free
#
#func reserve_path(agent, path_idx: int) -> bool:
	#if not is_instance_valid(agent): return false
	## Check availability again before reserving
	#if is_path_available(path_idx, agent):
		#occupied_paths[path_idx] = agent
		#return true
	#else:
		#return false
#
#func release_path(agent, path_idx: int):
	#if not is_instance_valid(agent): return
	#if path_idx < 0 or path_idx >= paths.size(): return
	## Only erase if the requesting agent actually holds the reservation
	#if occupied_paths.has(path_idx) and occupied_paths[path_idx] == agent:
		#occupied_paths.erase(path_idx)


#2----------------------------------------------------------------------------------------------------

#RailwaySimulation.gd
extends Node2D

# --- Constants ---
const RLTrainAgent = preload("res://RLTrainAgent.gd")
const STATION_DATA_PATH = "res://assets/Station_Final_Prabhadevi_Mahim.json" # Ensure this has your Option A setup
const TRACK_DATA_PATH = "res://assets/Prabhadevi_Mahim_tracks.json"
const SWITCH_DATA_PATH = "res://assets/Prabhadevi_Mahim_switches.json"
const TRAIN_TEXTURE_PATH = "res://assets/train.png"
const STATION_ICON_PATH = "res://assets/station_icon.png"

# --- Agent Configuration (FOR OPTION A) ---
const NUM_IDENTICAL_AGENTS = 3 # Set how many agents
const FIXED_START_STATION = "Prabhadevi Track 1" # << SPECIFIC starting platform name from JSON
const FIXED_DEST_STATION = "Mahim Junction"      # << GENERAL destination station_group name

# --- Configurable Vars ---
var scale_factor = 100000.0
var train_speed = 150.0
var track_width = 1.5
var highlight_track_width_increase = 1.0
var highlight_color = Color.YELLOW_GREEN
var default_track_color = Color.WHITE

# --- Train Visuals ---
var train_texture_size = Vector2(812, 74)
var train_scale = Vector2(track_width / train_texture_size.y, track_width / train_texture_size.y) * 2.0

# --- Simulation Data ---
var track_data = []
var station_data = []
var switch_data = []
var paths = []
var graph_script = preload("res://graph.gd").new()

# --- RL State ---
var agents = []
var total_episodes = 0
var successful_episodes = 0
var episodes_to_run = 500

# --- Mode Flags ---
var training_mode = true
var save_q_table_on_exit = true

# --- Multi-Agent State ---
var occupied_paths = {} # { path_id: agent_instance }

# --- Textures ---
var station_texture = load(STATION_ICON_PATH)
var train_texture = load(TRAIN_TEXTURE_PATH)

# =============================================================================
#  INITIALIZATION (_ready)
# =============================================================================
func _ready():
	print("=== Initializing Multi-Agent Simulation (Option A: General Dest + Specific Platforms) ===")
	load_track_data(TRACK_DATA_PATH)
	load_station_data(STATION_DATA_PATH)
	load_switch_data(SWITCH_DATA_PATH)
	draw_tracks()
	draw_stations()
	draw_switches()
	graph_script.set_references(paths, station_data, switch_data, convert_gps_to_world)
	setup_camera()
	if training_mode:
		print("--- Starting Training ---")
		start_new_episode()
	else:
		print("--- Running in Evaluation Mode ---")
		start_new_episode()

# =============================================================================
#  DATA LOADING (No changes needed)
# =============================================================================
func load_track_data(file_path):
	var file = FileAccess.open(file_path, FileAccess.READ); if not file: printerr("Failed to load track data: %s" % FileAccess.get_open_error()); return
	var json = JSON.new(); var error = json.parse(file.get_as_text()); file.close()
	if error == OK and typeof(json.data) == TYPE_ARRAY: track_data = json.data; print("Track data loaded.")
	else: printerr("Error parsing track JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])

func load_station_data(file_path):
	var file = FileAccess.open(file_path, FileAccess.READ); if not file: printerr("Failed to load station data: %s" % FileAccess.get_open_error()); return
	var json = JSON.new(); var error = json.parse(file.get_as_text()); file.close()
	if error == OK and typeof(json.data) == TYPE_ARRAY: station_data = json.data; print("Station data loaded.")
	else: printerr("Error parsing station JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])

func load_switch_data(file_path):
	var file = FileAccess.open(file_path, FileAccess.READ); if not file: printerr("Failed to load switch data: %s" % FileAccess.get_open_error()); return
	var json = JSON.new(); var error = json.parse(file.get_as_text()); file.close()
	if error == OK and typeof(json.data) == TYPE_ARRAY: switch_data = json.data; print("Switch data loaded.")
	else: printerr("Error parsing switch JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])

# =============================================================================
#  PRECISE POINT CALCULATION (No changes needed)
# =============================================================================
func find_closest_point_on_raw_tracks(target_lat: float, target_lon: float) -> Variant:
	if track_data.is_empty(): printerr("Error: track_data empty."); return null
	var target_world_pos := convert_gps_to_world(target_lat, target_lon)
	var min_dist_sq := INF; var closest_info := {"track_data_index": -1} # Simplified init
	for track_idx in range(track_data.size()):
		var current_track = track_data[track_idx]
		if not current_track.has("coordinates") or typeof(current_track["coordinates"]) != TYPE_ARRAY: continue
		var coordinates = current_track["coordinates"]; if coordinates.size() < 2: continue
		for i in range(coordinates.size() - 1):
			var p1_gps = coordinates[i]; var p2_gps = coordinates[i+1]
			if typeof(p1_gps)!=TYPE_ARRAY or p1_gps.size()!=2 or typeof(p2_gps)!=TYPE_ARRAY or p2_gps.size()!=2: continue
			var p1_world := convert_gps_to_world(p1_gps[0], p1_gps[1])
			var p2_world := convert_gps_to_world(p2_gps[0], p2_gps[1])
			if p1_world.is_equal_approx(p2_world): continue
			var point_on_segment := Geometry2D.get_closest_point_to_segment(target_world_pos, p1_world, p2_world)
			var dist_sq = target_world_pos.distance_squared_to(point_on_segment)
			if dist_sq < min_dist_sq:
				min_dist_sq = dist_sq
				closest_info = {
					"target_gps": [target_lat, target_lon], "target_world": target_world_pos,
					"closest_world_pos": point_on_segment, "distance": sqrt(dist_sq),
					"track_data_index": track_idx, "segment_start_index": i
				}
				var segment_vec_world = p2_world - p1_world; var t = 0.0
				if segment_vec_world.length_squared() > 0.0001: t = clamp((point_on_segment - p1_world).dot(segment_vec_world) / segment_vec_world.length_squared(), 0.0, 1.0)
				closest_info["closest_gps_pos"] = [lerp(p1_gps[0], p2_gps[0], t), lerp(p1_gps[1], p2_gps[1], t)]
	if closest_info["track_data_index"] == -1: printerr("Warning: No track segments found near target GPS."); return null
	return closest_info

# =============================================================================
#  DRAWING FUNCTIONS (No changes needed)
# =============================================================================
func draw_tracks():
	paths.clear()
	for i in range(track_data.size()):
		var track = track_data[i]; var path = Path2D.new(); path.name = "TrackPath_%d" % i
		var curve = Curve2D.new(); path.curve = curve; add_child(path); paths.append(path)
		if not track.has("coordinates") or typeof(track["coordinates"]) != TYPE_ARRAY: continue
		for coord in track["coordinates"]:
			if typeof(coord)==TYPE_ARRAY and coord.size()==2: curve.add_point(convert_gps_to_world(coord[0], coord[1]))
		if curve.get_point_count()<2: continue
		curve.bake_interval = 5.0; var line = Line2D.new(); line.name = "TrackLine_%d" % i
		line.width = track_width; line.default_color = default_track_color
		line.points = curve.get_baked_points(); line.antialiased = true; path.add_child(line)

func draw_stations():
	for station in station_data:
		if typeof(station.get("coordinate"))!=TYPE_ARRAY or station["coordinate"].size()!=2: continue
		var position = convert_gps_to_world(station["coordinate"][0], station["coordinate"][1])
		var station_name = station.get("name", "Unknown")
		var station_sprite = Sprite2D.new(); station_sprite.texture = station_texture
		station_sprite.modulate = Color(1,1,1,0.7); station_sprite.position = position
		station_sprite.scale = Vector2(0.2,0.2); station_sprite.name = "StationSprite_"+station_name.replace(" ","_")
		add_child(station_sprite)
		var station_label = Label.new(); station_label.text = station_name
		station_label.modulate = Color(1,1,1); station_label.position = position + Vector2(15,-15)
		station_label.name = "StationLabel_"+station_name.replace(" ","_"); add_child(station_label)

func draw_switches():
	for i in range(switch_data.size()):
		var switch = switch_data[i]; if not switch.has("lat") or not switch.has("lon"): continue
		var position = convert_gps_to_world(switch["lat"], switch["lon"])
		var switch_id = switch.get("id", i); var marker = ColorRect.new()
		marker.size = Vector2(8,8); marker.color = Color.RED
		marker.position = position - marker.size/2.0; marker.name = "SwitchMarker_%s" % str(switch_id)
		add_child(marker)

func draw_debug_route_markers(): pass

# =============================================================================
#  HELPER FUNCTIONS (No changes needed)
# =============================================================================
func convert_gps_to_world(lat: float, lon: float) -> Vector2:
	if track_data.is_empty() or not track_data[0].has("coordinates") or track_data[0]["coordinates"].is_empty(): return Vector2.ZERO
	var base_coord = track_data[0]["coordinates"][0]; if typeof(base_coord)!=TYPE_ARRAY or base_coord.size()!=2: return Vector2.ZERO
	return Vector2((lon-base_coord[1])*scale_factor, (base_coord[0]-lat)*scale_factor)

func align_train_to_curve(train_visual: PathFollow2D):
	if not is_instance_valid(train_visual): return
	var path_node = train_visual.get_parent()
	if not path_node is Path2D or not is_instance_valid(path_node.curve): return
	var curve = path_node.curve
	var curve_length = curve.get_baked_length()
	if curve_length < 0.01 : return

	var current_progress = train_visual.progress
	var look_ahead_delta = 1.0
	var look_ahead_progress = clamp(current_progress + look_ahead_delta, 0.0, curve_length)
	if curve_length - current_progress < look_ahead_delta and current_progress > look_ahead_delta:
		look_ahead_progress = clamp(current_progress - look_ahead_delta, 0.0, curve_length)

	var current_point = curve.sample_baked(current_progress, true)
	var next_point = curve.sample_baked(look_ahead_progress, true)

	if current_point.distance_squared_to(next_point) > 0.0001:
		var direction = (next_point - current_point).normalized()
		if train_visual.get_child_count() > 0:
			var sprite = train_visual.get_child(0)
			if sprite is Sprite2D:
				sprite.rotation = direction.angle()

# =============================================================================
#  AGENT SPAWNING (LOGIC FOR OPTION A)
# =============================================================================
func spawn_agents():
	print("Spawning %d identical agents (Start: '%s' -> Dest Group: '%s')..." % [NUM_IDENTICAL_AGENTS, FIXED_START_STATION, FIXED_DEST_STATION])
	agents.clear()

	# --- 1. Get GPS for the SPECIFIC starting station/platform ---
	var start_gps_coords = null
	for station_entry in station_data:
		if station_entry.get("name") == FIXED_START_STATION: # Uses the specific name
			start_gps_coords = station_entry.get("coordinate")
			break
	if not start_gps_coords:
		printerr("CRITICAL ERROR: Could not find GPS for fixed start station '%s'." % FIXED_START_STATION); return

	# --- 2. Get a REPRESENTATIVE GPS for the DESTINATION GROUP (Option A logic) ---
	var representative_dest_gps_coords = null
	# First, try to find a general entry matching the destination group name
	for station_entry in station_data:
		# This looks for an entry like { "name": "Dadar", "station_group": "Dadar", ... }
		if station_entry.get("name") == FIXED_DEST_STATION and station_entry.get("station_group") == FIXED_DEST_STATION:
			representative_dest_gps_coords = station_entry.get("coordinate")
			print("    Using general entry '%s' (name match) for representative destination GPS." % FIXED_DEST_STATION)
			break
	# Fallback: If no general entry by that specific name, pick the first platform found in that group
	if representative_dest_gps_coords == null:
		for station_entry in station_data:
			if station_entry.get("station_group") == FIXED_DEST_STATION: # Matches any platform in the group
				representative_dest_gps_coords = station_entry.get("coordinate")
				print("    Note: General entry '%s' not found by name. Using first platform '%s' from group '%s' for representative destination GPS." % [FIXED_DEST_STATION, station_entry.get("name"), FIXED_DEST_STATION])
				break
	if not representative_dest_gps_coords:
		printerr("CRITICAL ERROR: Could not find any station/platform belonging to destination group '%s'." % FIXED_DEST_STATION); return

	# --- 3. Calculate precise track points for start and representative dest ---
	var start_info = find_closest_point_on_raw_tracks(start_gps_coords[0], start_gps_coords[1])
	var dest_info_for_q_table_targeting = find_closest_point_on_raw_tracks(representative_dest_gps_coords[0], representative_dest_gps_coords[1])
	if start_info == null or dest_info_for_q_table_targeting == null:
		printerr("CRITICAL ERROR: Could not find track points for start or representative destination."); return

	# --- 4. Find logical graph nodes ---
	var graph_proximity_threshold = 150.0 # Tune this!
	var logical_start_node_id = graph_script.find_nearest_node(start_info["closest_world_pos"], graph_proximity_threshold)
	var logical_dest_node_id_for_q_table = graph_script.find_nearest_node(dest_info_for_q_table_targeting["closest_world_pos"], graph_proximity_threshold)

	if logical_start_node_id == "" or logical_dest_node_id_for_q_table == "":
		printerr("CRITICAL ERROR: Could not find valid graph nodes for start or rep. dest."); return
	if logical_start_node_id == logical_dest_node_id_for_q_table:
		printerr("CRITICAL ERROR: Start and Q-table target dest map to same node: '%s'." % logical_start_node_id); return

	# --- 5. Get common path/curve info for the start ---
	var start_track_idx = start_info["track_data_index"]
	if start_track_idx < 0 or start_track_idx >= paths.size(): printerr("CRITICAL ERROR: Invalid start track index %d." % start_track_idx); return
	var start_path_node : Path2D = paths[start_track_idx]
	if not is_instance_valid(start_path_node) or not is_instance_valid(start_path_node.curve) or start_path_node.curve.get_point_count() < 2: printerr("CRITICAL ERROR: Invalid Path2D/Curve for start track %d." % start_track_idx); return
	var start_curve = start_path_node.curve
	var start_progress = start_curve.get_closest_offset(start_info["closest_world_pos"])
	var start_curve_p1 = start_curve.get_point_position(0); var start_curve_p2 = start_curve.get_point_position(start_curve.get_point_count() - 1)
	var node_at_curve_start = graph_script.find_nearest_node(start_curve_p1, graph_proximity_threshold)
	var node_at_curve_end = graph_script.find_nearest_node(start_curve_p2, graph_proximity_threshold)
	var initial_heading_towards_node_id = ""
	if start_info["closest_world_pos"].distance_squared_to(start_curve_p1) < start_info["closest_world_pos"].distance_squared_to(start_curve_p2): initial_heading_towards_node_id = node_at_curve_end
	else: initial_heading_towards_node_id = node_at_curve_start
	if initial_heading_towards_node_id == "" or initial_heading_towards_node_id == logical_start_node_id: printerr("CRITICAL ERROR: Could not determine valid distinct heading node for path %d." % start_track_idx); return

	# --- 6. Load SHARED Q-table (check once) ---
	var q_table_file_exists = FileAccess.file_exists(RLTrainAgent.new().q_table_path)
	if training_mode and q_table_file_exists: print("    Loading SHARED Q-Table...")
	elif training_mode: print("    SHARED Q-Table file not found. Agents starting fresh.")

	#var progress_offset_increment = 15.0 # <<<< TUNE THIS: Offset in world units.
										##      Ensure it's less than your DECISION_THRESHOLD
										##      and also significantly less than short path lengths.
										##      Might need adjustment based on train_scale.
	#var colors_to_use = [
		#Color.WHITE,
		#Color.LIGHT_BLUE,
		#Color.LIGHT_GREEN,
		#Color.LIGHT_PINK,
		#Color.LIGHT_YELLOW
		#]
	# --- 7. Loop to spawn multiple identical agents ---
	for i in range(NUM_IDENTICAL_AGENTS):
		var path_follow = PathFollow2D.new(); path_follow.loop=false; path_follow.rotates=false
		var train_sprite = Sprite2D.new(); train_sprite.texture=train_texture; train_sprite.scale=train_scale
				## <<<< MODIFICATION: SET UNIQUE COLOR >>>>
		#if i < colors_to_use.size():
			#train_sprite.modulate = colors_to_use[i]
		#else: # Fallback if more agents than colors
			#train_sprite.modulate = Color(randf(), randf(), randf()) # Random color
		## <<<< END MODIFICATION >>>>
		
						# <<<< MODIFICATION: APPLY OFFSET TO PROGRESS >>>>
		#var agent_start_progress = start_progress - (i * progress_offset_increment)
		## Ensure progress doesn't go below zero if many agents and large offset
		#agent_start_progress = max(0.0, agent_start_progress)
		## If starting "backwards" on a path, this offset logic would need to be reversed
		## (e.g., start_progress + (i * progress_offset_increment) and clamped to path_length)
		## Assuming standard 0 -> length progress for the initial path:
		#path_follow.progress = agent_start_progress
		## <<<< END MODIFICATION >>>>
		
		path_follow.add_child(train_sprite); start_path_node.add_child(path_follow)
		path_follow.progress = start_progress; align_train_to_curve(path_follow)
		
		var agent = RLTrainAgent.new()
		var start_abbr = FIXED_START_STATION.replace(" ","").substr(0, min(FIXED_START_STATION.length(),4))
		var dest_abbr = FIXED_DEST_STATION.replace(" ","").substr(0, min(FIXED_DEST_STATION.length(),4))
		agent.name = "Agent_%d_%sTo%s" % [i, start_abbr, dest_abbr]
		add_child(agent)

		if q_table_file_exists: agent.load_q_table()

		agent.setup_initial_state(
			logical_start_node_id,
			logical_dest_node_id_for_q_table, # Specific platform for Q-table
			FIXED_DEST_STATION,               # General group name for success check
			path_follow, start_track_idx, initial_heading_towards_node_id,
			graph_script, self
		)
		if not agent.is_active: print("    Note: Agent %s started inactive." % agent.name)
		if not training_mode: agent.exploration_rate = 0.0
		agents.append(agent)

	if agents.is_empty() and NUM_IDENTICAL_AGENTS > 0: printerr("CRITICAL: Failed to spawn any agents.")


# =============================================================================
#  EPISODE MANAGEMENT (No changes needed from previous multi-agent version)
# =============================================================================
func start_new_episode():
	total_episodes += 1
	print("\n--- Starting Episode %d / %d ---" % [total_episodes, episodes_to_run])
	for agent in agents:
		if is_instance_valid(agent):
			agent.reset_track_highlight()
			release_path(agent, agent.current_path_id) # Use self.release_path
			if is_instance_valid(agent.train_visual): agent.train_visual.queue_free()
			agent.queue_free()
	agents.clear(); occupied_paths.clear()
	spawn_agents()
	if agents.is_empty() and NUM_IDENTICAL_AGENTS > 0:
		printerr("CRITICAL: Spawn failed in start_new_episode. Stopping."); get_tree().quit()

# =============================================================================
#  MAIN LOOP (_process) (No changes needed from previous multi-agent version)
# =============================================================================
func _process(delta):
	var active_agent_count = 0; var agents_to_process = agents.size()
	for i in range(agents_to_process):
		if i >= agents.size(): break
		var agent = agents[i]
		if is_instance_valid(agent) and agent.is_active:
			agent.step(delta)
			if agent.is_active: active_agent_count += 1
	if active_agent_count == 0 and not agents.is_empty():
		print("--- Episode %d Finished ---" % total_episodes)
		if training_mode and save_q_table_on_exit:
			var agent_to_save_from = null
			for ag in agents: if is_instance_valid(ag): agent_to_save_from = ag; break
			if agent_to_save_from: agent_to_save_from.save_q_table()
		if total_episodes >= episodes_to_run:
			if training_mode: print("--- Training Complete ---"); training_mode=false; get_tree().quit()
			else: print("--- Evaluation Complete ---"); get_tree().quit()
		elif training_mode: start_new_episode()

# =============================================================================
#  CAMERA & INPUT (No changes needed)
# =============================================================================
func setup_camera():
	var camera = get_node_or_null("Camera2D")
	if camera==null: camera=Camera2D.new(); camera.name="Camera2D"; add_child(camera)
	camera.make_current(); camera.zoom=Vector2(0.1,0.1); camera.set_process_input(true)

func _input(event):
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		$Camera2D.position -= event.relative * 2
	
	if event is InputEventMagnifyGesture:
		if event.factor > 1.0:
			$Camera2D.zoom += Vector2(0.1, 0.1)
		elif event.factor < 1.0:
			$Camera2D.zoom -= Vector2(0.1, 0.1)
	
	if event is InputEventPanGesture:
		$Camera2D.position -= event.delta * 2

# =============================================================================
#  CLEANUP (_notification) (No changes needed)
# =============================================================================
func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		print("Close request received.")
		if training_mode and save_q_table_on_exit:
			var agent_to_save_from = null
			for agent in agents: if is_instance_valid(agent): agent_to_save_from = agent; break
			if agent_to_save_from: print("Saving SHARED Q-Table on exit..."); agent_to_save_from.save_q_table()
		get_tree().quit()

# =============================================================================
#  TRACK HIGHLIGHTING INTERFACE (No changes needed)
# =============================================================================
func highlight_track(path_index: int):
	if path_index >= 0 and path_index < paths.size():
		var pn = paths[path_index]; if is_instance_valid(pn) and pn.get_child_count()>0:
			var l = pn.get_child(0) if pn.get_child(0) is Line2D else null
			if is_instance_valid(l): l.default_color=highlight_color; l.width=track_width+highlight_track_width_increase

func reset_track_highlight(path_index: int):
	if path_index >= 0 and path_index < paths.size():
		var pn = paths[path_index]; if is_instance_valid(pn) and pn.get_child_count()>0:
			var l = pn.get_child(0) if pn.get_child(0) is Line2D else null
			if is_instance_valid(l): l.default_color=default_track_color; l.width=track_width

# =============================================================================
#  PATH RESERVATION API (No changes needed)
# =============================================================================
func is_path_available(path_idx: int, requesting_agent) -> bool:
	if path_idx<0 or path_idx>=paths.size(): return false
	if occupied_paths.has(path_idx): return occupied_paths[path_idx]==requesting_agent
	return true

func reserve_path(agent, path_idx: int) -> bool:
	if not is_instance_valid(agent): return false
	if is_path_available(path_idx, agent): occupied_paths[path_idx]=agent; return true
	return false

func release_path(agent, path_idx: int):
	if not is_instance_valid(agent) or path_idx<0 or path_idx>=paths.size(): return
	if occupied_paths.has(path_idx) and occupied_paths[path_idx]==agent: occupied_paths.erase(path_idx)

#------------------------------------------------------------------------------------------------------------------------

## RailwaySimulation.gd
#extends Node2D
#
## --- Constants ---
#const RLTrainAgent = preload("res://RLTrainAgent.gd")
#const STATION_DATA_PATH = "res://assets/Station_Final_Prabhadevi_Mahim.json" # Ensure this has your Option A setup
#const TRACK_DATA_PATH = "res://assets/Prabhadevi_Mahim_tracks.json"
#const SWITCH_DATA_PATH = "res://assets/Prabhadevi_Mahim_switches.json"
#const TRAIN_TEXTURE_PATH = "res://assets/train.png"
#const STATION_ICON_PATH = "res://assets/station_icon.png"
#
## --- Agent Configuration (FOR OPTION A) ---
#const NUM_IDENTICAL_AGENTS = 3 # Set how many agents
#const FIXED_START_STATION = "Prabhadevi Track 1" # << SPECIFIC starting platform name from JSON
#const FIXED_DEST_STATION = "Mahim Junction"      # << GENERAL destination station_group name
#
## --- Configurable Vars ---
#var scale_factor = 100000.0
#var train_speed = 500.0 # Increased speed
#var track_width = 1.5
#var highlight_track_width_increase = 1.0
#var highlight_color = Color.YELLOW_GREEN
#var default_track_color = Color.WHITE
#
## --- Train Visuals ---
#var train_texture_size = Vector2(812, 74)
#var train_scale = Vector2(track_width / train_texture_size.y, track_width / train_texture_size.y) * 2.0
#
## --- Simulation Data ---
#var track_data = []
#var station_data = []
#var switch_data = []
#var paths = []
#var graph_script = preload("res://graph.gd").new()
#
## --- RL State ---
#var agents = []
#var total_episodes = 0
#var episodes_to_run = 100 # << SET TO 100 for your metrics logging goal
#
## --- Mode Flags ---
#var training_mode = true # Keep true to collect training metrics as discussed
#var save_q_table_on_exit = true
#
## --- Multi-Agent State ---
#var occupied_paths = {}
#
## --- METRICS COLLECTION VARIABLES ---
#var individual_episode_log: Array = [] # Format: [episode_num, all_agents_succeeded (bool), max_steps_taken, approx_cumulative_reward]
#const METRICS_BLOCK_SIZE: int = 10 # Log metrics every 10 episodes
#var current_block_success_count: int = 0
#var current_block_successful_episode_steps: int = 0
#var current_block_cumulative_reward_sum: float = 0.0
#var current_block_episode_counter: int = 0
#var success_rate_per_block_log: Array = []
#var avg_steps_per_successful_block_log: Array = []
#var avg_reward_per_block_log: Array = []
#var exploration_rate_per_episode_log: Array = []
#
## --- Textures ---
#var station_texture = load(STATION_ICON_PATH)
#var train_texture = load(TRAIN_TEXTURE_PATH)
#
## =============================================================================
##  INITIALIZATION (_ready)
## =============================================================================
#func _ready():
	#print("=== Initializing Multi-Agent Simulation (Metrics Collection Enabled) ===")
	#load_track_data(TRACK_DATA_PATH)
	#load_station_data(STATION_DATA_PATH)
	#load_switch_data(SWITCH_DATA_PATH)
	#draw_tracks()
	#draw_stations()
	#draw_switches()
	#graph_script.set_references(paths, station_data, switch_data, convert_gps_to_world)
	#setup_camera()
#
	#if training_mode:
		#initialize_metrics_files() # Create/clear metrics CSVs with headers
#
	#if training_mode:
		#print("--- Starting Training (Logging Metrics for %d Episodes) ---" % episodes_to_run)
		#start_new_episode()
	#else:
		#print("--- Running in Evaluation Mode (Minimal Logging) ---")
		## For evaluation, you might want a different, simpler metrics collection
		#start_new_episode()
#
## =============================================================================
##  DATA LOADING
## =============================================================================
#func load_track_data(file_path):
	#var file = FileAccess.open(file_path, FileAccess.READ)
	#if not file: printerr("Failed to load track data: %s" % FileAccess.get_open_error()); return
	#var json = JSON.new(); var error = json.parse(file.get_as_text()); file.close()
	#if error == OK and typeof(json.data) == TYPE_ARRAY: track_data = json.data; print("Track data loaded.")
	#else: printerr("Error parsing track JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])
#
#func load_station_data(file_path):
	#var file = FileAccess.open(file_path, FileAccess.READ)
	#if not file: printerr("Failed to load station data: %s" % FileAccess.get_open_error()); return
	#var json = JSON.new(); var error = json.parse(file.get_as_text()); file.close()
	#if error == OK and typeof(json.data) == TYPE_ARRAY: station_data = json.data; print("Station data loaded.")
	#else: printerr("Error parsing station JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])
#
#func load_switch_data(file_path):
	#var file = FileAccess.open(file_path, FileAccess.READ)
	#if not file: printerr("Failed to load switch data: %s" % FileAccess.get_open_error()); return
	#var json = JSON.new(); var error = json.parse(file.get_as_text()); file.close()
	#if error == OK and typeof(json.data) == TYPE_ARRAY: switch_data = json.data; print("Switch data loaded.")
	#else: printerr("Error parsing switch JSON: %s (Line %d)" % [json.get_error_message(), json.get_error_line()])
#
## =============================================================================
##  PRECISE POINT CALCULATION
## =============================================================================
#func find_closest_point_on_raw_tracks(target_lat: float, target_lon: float) -> Variant:
	#if track_data.is_empty(): printerr("Error: track_data empty."); return null
	#var target_world_pos := convert_gps_to_world(target_lat, target_lon)
	#var min_dist_sq := INF; var closest_info := {"track_data_index": -1}
	#for track_idx in range(track_data.size()):
		#var current_track = track_data[track_idx]
		#if not current_track.has("coordinates") or typeof(current_track["coordinates"]) != TYPE_ARRAY: continue
		#var coordinates = current_track["coordinates"]; if coordinates.size() < 2: continue
		#for i in range(coordinates.size() - 1):
			#var p1_gps = coordinates[i]; var p2_gps = coordinates[i+1]
			#if typeof(p1_gps)!=TYPE_ARRAY or p1_gps.size()!=2 or typeof(p2_gps)!=TYPE_ARRAY or p2_gps.size()!=2: continue
			#var p1_world := convert_gps_to_world(p1_gps[0], p1_gps[1])
			#var p2_world := convert_gps_to_world(p2_gps[0], p2_gps[1])
			#if p1_world.is_equal_approx(p2_world): continue
			#var point_on_segment := Geometry2D.get_closest_point_to_segment(target_world_pos, p1_world, p2_world)
			#var dist_sq = target_world_pos.distance_squared_to(point_on_segment)
			#if dist_sq < min_dist_sq:
				#min_dist_sq = dist_sq
				#closest_info = {
					#"target_gps": [target_lat, target_lon], "target_world": target_world_pos,
					#"closest_world_pos": point_on_segment, "distance": sqrt(dist_sq),
					#"track_data_index": track_idx, "segment_start_index": i
				#}
				#var segment_vec_world = p2_world - p1_world; var t = 0.0
				#if segment_vec_world.length_squared() > 0.0001: t = clamp((point_on_segment - p1_world).dot(segment_vec_world) / segment_vec_world.length_squared(), 0.0, 1.0)
				#closest_info["closest_gps_pos"] = [lerp(p1_gps[0], p2_gps[0], t), lerp(p1_gps[1], p2_gps[1], t)]
	#if closest_info["track_data_index"] == -1: printerr("Warning: No track segments found near target GPS for (%f, %f)." % [target_lat, target_lon]); return null
	#return closest_info
#
## =============================================================================
##  DRAWING FUNCTIONS
## =============================================================================
#func draw_tracks():
	#paths.clear()
	#for i in range(track_data.size()):
		#var track = track_data[i]; var path = Path2D.new(); path.name = "TrackPath_%d" % i
		#var curve = Curve2D.new(); path.curve = curve; add_child(path); paths.append(path)
		#if not track.has("coordinates") or typeof(track["coordinates"]) != TYPE_ARRAY: continue
		#for coord in track["coordinates"]:
			#if typeof(coord)==TYPE_ARRAY and coord.size()==2: curve.add_point(convert_gps_to_world(coord[0], coord[1]))
		#if curve.get_point_count()<2: continue
		#curve.bake_interval = 5.0; var line = Line2D.new(); line.name = "TrackLine_%d" % i
		#line.width = track_width; line.default_color = default_track_color
		#line.points = curve.get_baked_points(); line.antialiased = true; path.add_child(line)
#
#func draw_stations(): # Assuming this uses your preferred label drawing logic (e.g., single label per group)
	#var drawn_station_groups = {}
	#for station_info in station_data:
		#if typeof(station_info.get("coordinate"))!=TYPE_ARRAY or station_info["coordinate"].size()!=2: continue
		#var position = convert_gps_to_world(station_info["coordinate"][0], station_info["coordinate"][1])
		#var specific_name = station_info.get("name", "UnknownStation")
		#var station_group = station_info.get("station_group", specific_name) # Default to specific name if group not present
		#if specific_name == station_group: # This is a "main" station entry for the group
			#if not drawn_station_groups.has(station_group):
				#var station_sprite = Sprite2D.new(); station_sprite.texture = station_texture
				#station_sprite.modulate = Color(1,1,1,0.9); station_sprite.position = position
				#station_sprite.scale = Vector2(0.25,0.25); station_sprite.name = "StationIcon_"+station_group.replace(" ","_")
				#add_child(station_sprite)
				#var station_label = Label.new(); station_label.text = station_group
				#station_label.modulate = Color(1,1,1); station_label.position = position + Vector2(20,-25) # Adjust offset
				#station_label.name = "StationLabel_"+station_group.replace(" ","_")
				#station_label.add_theme_font_size_override("font_size", 10) # Set desired small font size
				#add_child(station_label)
				#drawn_station_groups[station_group] = true
		#elif specific_name != station_group: # This is a specific platform within a group
			#var platform_marker = ColorRect.new(); platform_marker.size = Vector2(5,5)
			#platform_marker.color = Color(0.7,0.7,1.0,0.5) # Subtle marker
			#platform_marker.position = position - platform_marker.size/2.0
			#platform_marker.name = "PlatformMarker_"+specific_name.replace(" ","_"); add_child(platform_marker)
#
#func draw_switches():
	#for i in range(switch_data.size()):
		#var switch_info = switch_data[i]; if not switch_info.has("lat") or not switch_info.has("lon"): continue
		#var position = convert_gps_to_world(switch_info["lat"], switch_info["lon"])
		#var switch_id = switch_info.get("id", i); var marker = ColorRect.new()
		#marker.size = Vector2(8,8); marker.color = Color.RED
		#marker.position = position - marker.size/2.0; marker.name = "SwitchMarker_%s" % str(switch_id)
		#add_child(marker)
#
#func draw_debug_route_markers(): pass
#
## =============================================================================
##  HELPER FUNCTIONS
## =============================================================================
#func convert_gps_to_world(lat: float, lon: float) -> Vector2:
	#if track_data.is_empty() or not track_data[0].has("coordinates") or track_data[0]["coordinates"].is_empty(): return Vector2.ZERO
	#var base_coord = track_data[0]["coordinates"][0]; if typeof(base_coord)!=TYPE_ARRAY or base_coord.size()!=2: return Vector2.ZERO
	#return Vector2((lon-base_coord[1])*scale_factor, (base_coord[0]-lat)*scale_factor)
#
#func align_train_to_curve(train_visual: PathFollow2D):
	#if not is_instance_valid(train_visual): return
	#var path_node = train_visual.get_parent()
	#if not path_node is Path2D or not is_instance_valid(path_node.curve): return
	#var curve = path_node.curve
	#var curve_length = curve.get_baked_length()
	#if curve_length < 0.01 : return
#
	#var current_progress = train_visual.progress
	#var look_ahead_delta = 1.0
	#var look_ahead_progress = clamp(current_progress + look_ahead_delta, 0.0, curve_length)
	#if curve_length - current_progress < look_ahead_delta and current_progress > look_ahead_delta:
		#look_ahead_progress = clamp(current_progress - look_ahead_delta, 0.0, curve_length)
#
	#var current_point = curve.sample_baked(current_progress, true)
	#var next_point = curve.sample_baked(look_ahead_progress, true)
#
	#if current_point.distance_squared_to(next_point) > 0.0001:
		#var direction = (next_point - current_point).normalized()
		#if train_visual.get_child_count() > 0:
			#var sprite = train_visual.get_child(0)
			#if sprite is Sprite2D:
				#sprite.rotation = direction.angle()
#
## In RailwaySimulation.gd
#
## =============================================================================
##  AGENT SPAWNING (LOGIC FOR OPTION A - Spawning Identical Agents)
## =============================================================================
#func spawn_agents():
	#print("Spawning %d identical agents (Start: '%s' -> Dest Group: '%s')..." % [NUM_IDENTICAL_AGENTS, FIXED_START_STATION, FIXED_DEST_STATION])
	#agents.clear() # Clear any agents from a previous episode
#
	## --- 1. Get GPS for the SPECIFIC starting station/platform ---
	## This uses the FIXED_START_STATION constant.
	#var start_gps_coords = null
	#for station_entry in station_data:
		#if station_entry.get("name") == FIXED_START_STATION:
			#start_gps_coords = station_entry.get("coordinate")
			#break # Found the specific starting station
	#if not start_gps_coords:
		#printerr("CRITICAL ERROR: Could not find GPS for fixed start station '%s'. Cannot spawn agents." % FIXED_START_STATION)
		#return # Stop spawning if start station GPS is not found
#
	## --- 2. Get a REPRESENTATIVE GPS for the DESTINATION GROUP (Option A logic) ---
	## This uses the FIXED_DEST_STATION constant (which should be the general group name).
	#var representative_dest_gps_coords = null
	## First, try to find a general entry where both 'name' and 'station_group' match FIXED_DEST_STATION
	#for station_entry in station_data:
		#if station_entry.get("name") == FIXED_DEST_STATION and station_entry.get("station_group") == FIXED_DEST_STATION:
			#representative_dest_gps_coords = station_entry.get("coordinate")
			#print("    Using general entry '%s' (name and group match) for representative destination GPS." % FIXED_DEST_STATION)
			#break
	## Fallback: If no such general entry, pick the GPS of the *first specific platform* found in that group.
	#if representative_dest_gps_coords == null:
		#for station_entry in station_data:
			#if station_entry.get("station_group") == FIXED_DEST_STATION: # Matches any platform in the group
				#representative_dest_gps_coords = station_entry.get("coordinate")
				#print("    Note: General entry for '%s' not found by exact name match. Using first platform '%s' from group '%s' for Q-table representative destination GPS." % [FIXED_DEST_STATION, station_entry.get("name"), FIXED_DEST_STATION])
				#break
	#if not representative_dest_gps_coords:
		#printerr("CRITICAL ERROR: Could not find any station/platform belonging to destination group '%s'. Cannot spawn agents." % FIXED_DEST_STATION)
		#return
#
	## --- 3. Calculate precise track points for start and the representative destination ---
	#var start_info = find_closest_point_on_raw_tracks(start_gps_coords[0], start_gps_coords[1])
	#var dest_info_for_q_table_targeting = find_closest_point_on_raw_tracks(representative_dest_gps_coords[0], representative_dest_gps_coords[1])
	#if start_info == null or dest_info_for_q_table_targeting == null:
		#printerr("CRITICAL ERROR: Could not find track points for start or representative destination. Cannot spawn agents.")
		#return
#
	## --- 4. Find logical graph nodes for these on-track points ---
	#var graph_proximity_threshold = 150.0 # Tune this based on your scale_factor and data density!
	#var logical_start_node_id = graph_script.find_nearest_node(start_info["closest_world_pos"], graph_proximity_threshold)
	## This specific platform node will be the target for the Q-learning algorithm's state.
	#var logical_dest_node_id_for_q_table = graph_script.find_nearest_node(dest_info_for_q_table_targeting["closest_world_pos"], graph_proximity_threshold)
#
	## Validate the found logical nodes.
	#if logical_start_node_id == "" or logical_dest_node_id_for_q_table == "":
		#printerr("CRITICAL ERROR: Could not find valid logical graph nodes for start or representative destination. Cannot spawn agents.")
		#return
	#if logical_start_node_id == logical_dest_node_id_for_q_table: # Prevents agent starting at its Q-target.
		#printerr("CRITICAL ERROR: Start and Q-table target destination map to the same graph node: '%s'. Cannot spawn agents." % logical_start_node_id)
		#return
#
	## --- 5. Get common path/curve info for the starting track segment ---
	## All identical agents will start on this same track segment.
	#var start_track_idx = start_info["track_data_index"]
	#if start_track_idx < 0 or start_track_idx >= paths.size():
		#printerr("CRITICAL ERROR: Invalid start track index %d derived from start_info. Cannot spawn agents." % start_track_idx)
		#return
	#var start_path_node : Path2D = paths[start_track_idx]
	#if not is_instance_valid(start_path_node) or not is_instance_valid(start_path_node.curve) or start_path_node.curve.get_point_count() < 2:
		#printerr("CRITICAL ERROR: Invalid Path2D or Curve for start track index %d. Cannot spawn agents." % start_track_idx)
		#return
	#var start_curve = start_path_node.curve
	#var start_progress = start_curve.get_closest_offset(start_info["closest_world_pos"]) # Initial progress on the curve.
#
	## Determine the node at the OTHER end of this initial track segment to know where agents are initially heading.
	#var start_curve_p1 = start_curve.get_point_position(0)
	#var start_curve_p2 = start_curve.get_point_position(start_curve.get_point_count() - 1)
	#var node_at_curve_start = graph_script.find_nearest_node(start_curve_p1, graph_proximity_threshold)
	#var node_at_curve_end = graph_script.find_nearest_node(start_curve_p2, graph_proximity_threshold)
	#var initial_heading_towards_node_id = ""
	## If starting point is closer to curve's geometric start, agent is heading towards node at curve's end.
	#if start_info["closest_world_pos"].distance_squared_to(start_curve_p1) < start_info["closest_world_pos"].distance_squared_to(start_curve_p2):
		#initial_heading_towards_node_id = node_at_curve_end
	#else: # Otherwise, heading towards node at curve's geometric start.
		#initial_heading_towards_node_id = node_at_curve_start
	## Validate that a distinct "next" node was found.
	#if initial_heading_towards_node_id == "" or initial_heading_towards_node_id == logical_start_node_id:
		#printerr("CRITICAL ERROR: Could not determine a valid distinct heading node for initial path %d. Cannot spawn agents." % start_track_idx)
		#return
#
	## --- 6. Load SHARED Q-table (check once if file exists) ---
	## Create a temporary agent instance just to access its q_table_path.
	#var temp_agent_for_path = RLTrainAgent.new()
	#var q_table_file_exists = FileAccess.file_exists(temp_agent_for_path.q_table_path)
	#temp_agent_for_path.queue_free() # Clean up the temporary agent
#
	#if training_mode and q_table_file_exists:
		#print("    Loading SHARED Q-Table for continued training...")
	#elif training_mode: # No Q-table file found
		#print("    SHARED Q-Table file not found. Agents starting fresh.")
#
	## --- 7. Loop to spawn multiple identical agents ---
	#for i in range(NUM_IDENTICAL_AGENTS):
		## Create unique visuals for each agent.
		#var path_follow = PathFollow2D.new()
		#path_follow.loop = false
		#path_follow.rotates = false
		#var train_sprite = Sprite2D.new()
		#train_sprite.texture = train_texture # Use preloaded texture
		#train_sprite.scale = train_scale
		#path_follow.add_child(train_sprite)
		#start_path_node.add_child(path_follow) # All start on the same Path2D node.
		#path_follow.progress = start_progress   # All start at the same progress visually.
		#align_train_to_curve(path_follow)     # Align this specific train.
#
		## Create the agent instance.
		#var agent = RLTrainAgent.new()
		#var start_abbr = FIXED_START_STATION.replace(" ","").substr(0, min(FIXED_START_STATION.length(), 4))
		#var dest_abbr = FIXED_DEST_STATION.replace(" ","").substr(0, min(FIXED_DEST_STATION.length(), 4))
		#agent.name = "Agent_%d_%sTo%s" % [i, start_abbr, dest_abbr] # Give a unique name.
		#add_child(agent) # Add to scene tree.
#
		## Load the Q-table data into this specific agent instance (if file exists).
		#if q_table_file_exists:
			#agent.load_q_table() # Each agent gets its own copy of the loaded Q-table data.
#
		## Setup the agent's initial state.
		#agent.setup_initial_state(
			#logical_start_node_id,                # Specific start platform node for Q-table state.
			#logical_dest_node_id_for_q_table, # Specific platform node in destination group for Q-table targeting.
			#FIXED_DEST_STATION,               # General destination group name for success check.
			#path_follow,                      # This agent's unique visual.
			#start_track_idx,                  # The common starting path index.
			#initial_heading_towards_node_id,  # The common first node to head towards.
			#graph_script,                     # Reference to the graph.
			#self                              # Reference to this main scene.
		#)
		## setup_initial_state will attempt to reserve the initial path.
		## Only one agent will succeed initially; others will start in a 'waiting' state.
		#if not agent.is_active:
			#print("    Note: Agent %s started inactive/waiting (initial path %d likely occupied by another agent)." % [agent.name, start_track_idx])
#
		## For evaluation mode, ensure exploration is off after setup.
		#if not training_mode:
			#agent.exploration_rate = 0.0
#
		#agents.append(agent) # Add to the list of active agents.
		## print("    Spawned %s: ... Active: %s)" % [agent.name, str(agent.is_active)]) # Reduce console noise
#
	## Final check if any agents were actually added to the list.
	#if agents.is_empty() and NUM_IDENTICAL_AGENTS > 0:
		#printerr("CRITICAL ERROR: Failed to spawn any agents after loop. Check for errors in loop.")
#
## =============================================================================
##  EPISODE MANAGEMENT
## =============================================================================
#func start_new_episode():
	#if training_mode and total_episodes > 0:
		#if current_block_episode_counter >= METRICS_BLOCK_SIZE:
			#process_and_log_block_metrics()
#
	#total_episodes += 1
	#print("\n--- Starting Episode %d / %d ---" % [total_episodes, episodes_to_run])
#
	#for agent in agents:
		#if is_instance_valid(agent):
			#agent.reset_track_highlight()
			#release_path(agent, agent.current_path_id)
			#if is_instance_valid(agent.train_visual): agent.train_visual.queue_free()
			#agent.queue_free()
	#agents.clear(); occupied_paths.clear()
#
	#spawn_agents()
#
	#if training_mode and not agents.is_empty() and is_instance_valid(agents[0]):
		#exploration_rate_per_episode_log.append([total_episodes, agents[0].exploration_rate])
#
	#if agents.is_empty() and NUM_IDENTICAL_AGENTS > 0:
		#printerr("CRITICAL: Spawn failed in start_new_episode. Stopping."); get_tree().quit()
#
## =============================================================================
##  MAIN LOOP (_process)
## =============================================================================
#func _process(delta):
	#var active_agent_count = 0; var agents_to_process = agents.size()
	#for i in range(agents_to_process):
		#if i >= agents.size(): break
		#var agent = agents[i]
		#if is_instance_valid(agent) and agent.is_active:
			#agent.step(delta)
			#if agent.is_active: active_agent_count += 1
#
	#if active_agent_count == 0 and not agents.is_empty():
		## print("--- Episode %d Finished (All agents inactive) ---" % total_episodes) # Reduce noise
#
		#if training_mode:
			#collect_individual_episode_data()
#
		#if training_mode and save_q_table_on_exit:
			#var agent_to_save_from = null
			#for ag in agents: if is_instance_valid(ag): agent_to_save_from = ag; break
			#if agent_to_save_from: agent_to_save_from.save_q_table()
#
		#if total_episodes >= episodes_to_run:
			#if training_mode:
				#print("--- Training Complete (%d episodes) ---" % total_episodes)
				#if current_block_episode_counter > 0 : process_and_log_block_metrics()
				#save_all_metrics_to_csv()
				#training_mode = false
				#get_tree().quit()
			#else:
				#print("--- Evaluation Episode Complete ---")
				#get_tree().quit()
		#elif training_mode:
			#start_new_episode()
#
## =============================================================================
##  CAMERA & INPUT
## =============================================================================
#func setup_camera():
	#var camera = get_node_or_null("Camera2D")
	#if camera==null: camera=Camera2D.new(); camera.name="Camera2D"; add_child(camera)
	#camera.make_current(); camera.zoom=Vector2(0.1,0.1); camera.set_process_input(true)
#
#func _input(event):
	#if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		#$Camera2D.position -= event.relative * 2
	#
	#if event is InputEventMagnifyGesture:
		#if event.factor > 1.0:
			#$Camera2D.zoom += Vector2(0.1, 0.1)
		#elif event.factor < 1.0:
			#$Camera2D.zoom -= Vector2(0.1, 0.1)
	#
	#if event is InputEventPanGesture:
		#$Camera2D.position -= event.delta * 2
#
## =============================================================================
##  CLEANUP (_notification)
## =============================================================================
#func _notification(what):
	#if what == NOTIFICATION_WM_CLOSE_REQUEST:
		#print("Close request received.")
		#if training_mode:
			#if current_block_episode_counter > 0:
				#print("Processing final partial metrics block due to exit...")
				#process_and_log_block_metrics()
			#save_all_metrics_to_csv()
#
		#if training_mode and save_q_table_on_exit:
			#var agent_to_save_from = null
			#for agent in agents: if is_instance_valid(agent): agent_to_save_from = agent; break
			#if agent_to_save_from: print("Saving SHARED Q-Table on exit..."); agent_to_save_from.save_q_table()
		#get_tree().quit()
#
## =============================================================================
##  TRACK HIGHLIGHTING INTERFACE
## =============================================================================
#func highlight_track(path_index: int):
	#if path_index >= 0 and path_index < paths.size():
		#var pn = paths[path_index]
		#if is_instance_valid(pn) and pn.get_child_count()>0:
			#var l = pn.get_child(0) if pn.get_child(0) is Line2D else null
			#if is_instance_valid(l): l.default_color=highlight_color; l.width=track_width+highlight_track_width_increase
#
#func reset_track_highlight(path_index: int):
	#if path_index >= 0 and path_index < paths.size():
		#var pn = paths[path_index]
		#if is_instance_valid(pn) and pn.get_child_count()>0:
			#var l = pn.get_child(0) if pn.get_child(0) is Line2D else null
			#if is_instance_valid(l): l.default_color=default_track_color; l.width=track_width
#
## =============================================================================
##  PATH RESERVATION API
## =============================================================================
#func is_path_available(path_idx: int, requesting_agent) -> bool:
	#if path_idx<0 or path_idx>=paths.size(): return false
	#if occupied_paths.has(path_idx): return occupied_paths[path_idx]==requesting_agent
	#return true
#
#func reserve_path(agent, path_idx: int) -> bool:
	#if not is_instance_valid(agent): return false
	#if is_path_available(path_idx, agent): occupied_paths[path_idx]=agent; return true
	#return false
#
#func release_path(agent, path_idx: int):
	#if not is_instance_valid(agent) or path_idx<0 or path_idx>=paths.size(): return
	#if occupied_paths.has(path_idx) and occupied_paths[path_idx]==agent: occupied_paths.erase(path_idx)
#
## =============================================================================
##  NEW METRICS FUNCTIONS
## =============================================================================
#func initialize_metrics_files():
	#var metrics_dir = "res://training_metrics"
	#var dir_access = DirAccess.open("res://")
	#if not dir_access.dir_exists(metrics_dir):
		#var err = dir_access.make_dir_recursive(metrics_dir)
		#if err != OK: printerr("Failed to create metrics dir: %s, Err: %s" % [metrics_dir, error_string(err)]); return
#
	#var headers = {
		#"individual_episodes.csv": "Episode,AllAgentsSucceeded,MaxStepsInEpisode,ApproxEpisodeReward",
		#"block_success_rate.csv": "BlockEndEpisode,SuccessRate",
		#"block_avg_successful_steps.csv": "BlockEndEpisode,AvgStepsForSuccessInBlock",
		#"block_avg_reward.csv": "BlockEndEpisode,AvgRewardInBlock",
		#"exploration_rate_log.csv": "Episode,ExplorationRate"
	#}
	#for filename in headers:
		#var file_path = metrics_dir.path_join(filename)
		#var file = FileAccess.open(file_path, FileAccess.WRITE)
		#if file: file.store_line(headers[filename]); file.close()
		#else: printerr("Failed to create/open metrics file: %s, Err: %s" % [file_path, error_string(FileAccess.get_open_error())])
#
#
#func collect_individual_episode_data():
	#if agents.is_empty(): return
#
	#var all_agents_succeeded_this_episode = true
	#var max_steps_this_episode = 0
	#var approx_cumulative_reward_this_episode = 0.0
#
	#for agent in agents:
		#if not is_instance_valid(agent): continue
		#max_steps_this_episode = max(max_steps_this_episode, agent.episode_steps)
		#var reached_dest_group = false
		#if agent.graph_script and agent.graph_script.graph.has(agent.current_node_id):
			#var agent_node_data = agent.graph_script.graph.get(agent.current_node_id)
			#if agent_node_data and agent_node_data.has("station_group_name"):
				#if agent_node_data["station_group_name"] == agent.target_destination_group_name:
					#reached_dest_group = true
		#if not reached_dest_group: all_agents_succeeded_this_episode = false
#
	#if all_agents_succeeded_this_episode:
		#current_block_success_count += 1
		#current_block_successful_episode_steps += max_steps_this_episode
		#approx_cumulative_reward_this_episode = RLTrainAgent.REWARD_DESTINATION * NUM_IDENTICAL_AGENTS
		## print("    EPISODE %d METRIC: ALL SUCCEEDED. Max Steps: %d" % [total_episodes, max_steps_this_episode]) # Reduce noise
	#else:
		#approx_cumulative_reward_this_episode = RLTrainAgent.PENALTY_TIMEOUT # Simplified failure reward
		## print("    EPISODE %d METRIC: NOT ALL SUCCEEDED. Max Steps: %d" % [total_episodes, max_steps_this_episode]) # Reduce noise
#
	#current_block_cumulative_reward_sum += approx_cumulative_reward_this_episode
	#current_block_episode_counter += 1
#
	#var episode_log_entry_array = [total_episodes, int(all_agents_succeeded_this_episode), max_steps_this_episode, approx_cumulative_reward_this_episode]
	#individual_episode_log.append(episode_log_entry_array)
#
	#var ind_file_path = "res://training_metrics/individual_episodes.csv"
	#var ind_file = FileAccess.open(ind_file_path, FileAccess.READ_WRITE)
	#if ind_file:
		#ind_file.seek_end()
		#var line_to_store = str(episode_log_entry_array[0])
		#for k in range(1, episode_log_entry_array.size()): line_to_store += "," + str(episode_log_entry_array[k])
		#ind_file.store_line(line_to_store); ind_file.close()
	#else: printerr("Failed to append to individual_episodes.csv. Err: %s" % error_string(FileAccess.get_open_error()))
#
#
#func process_and_log_block_metrics():
	#if current_block_episode_counter == 0: return
#
	#var block_end_episode = total_episodes
	#var block_success_rate = float(current_block_success_count) / current_block_episode_counter
	#success_rate_per_block_log.append([block_end_episode, block_success_rate])
	#print("  METRICS Block ending ep %d (%d eps): Success Rate (all) = %.2f%%" % [block_end_episode, current_block_episode_counter, block_success_rate * 100.0])
	#var file_sr = FileAccess.open("res://training_metrics/block_success_rate.csv", FileAccess.READ_WRITE); if file_sr: file_sr.seek_end(); file_sr.store_line("%d,%.4f" % [block_end_episode, block_success_rate]); file_sr.close()
#
	#var block_avg_steps = 0.0
	#if current_block_success_count > 0: block_avg_steps = float(current_block_successful_episode_steps) / current_block_success_count
	#avg_steps_per_successful_block_log.append([block_end_episode, block_avg_steps])
	#print("  METRICS Block ending ep %d: Avg Steps for Full Success = %.1f (for %d successes)" % [block_end_episode, block_avg_steps, current_block_success_count])
	#var file_as = FileAccess.open("res://training_metrics/block_avg_successful_steps.csv", FileAccess.READ_WRITE); if file_as: file_as.seek_end(); file_as.store_line("%d,%.1f" % [block_end_episode, block_avg_steps]); file_as.close()
#
	#var block_avg_reward = current_block_cumulative_reward_sum / current_block_episode_counter
	#avg_reward_per_block_log.append([block_end_episode, block_avg_reward])
	#print("  METRICS Block ending ep %d: Avg Approx. Episode Reward = %.2f" % [block_end_episode, block_avg_reward])
	#var file_ar = FileAccess.open("res://training_metrics/block_avg_reward.csv", FileAccess.READ_WRITE); if file_ar: file_ar.seek_end(); file_ar.store_line("%d,%.2f" % [block_end_episode, block_avg_reward]); file_ar.close()
#
	#current_block_success_count = 0; current_block_successful_episode_steps = 0
	#current_block_cumulative_reward_sum = 0.0; current_block_episode_counter = 0
#
#
#func save_all_metrics_to_csv():
	#var metrics_dir = "res://training_metrics"
	#var dir_access = DirAccess.open("res://"); if not dir_access.dir_exists(metrics_dir): dir_access.make_dir_recursive(metrics_dir)
#
	## print("Saving final exploration rate log...") # Reduce noise
	#var epsilon_file_path = metrics_dir.path_join("exploration_rate_log.csv")
	#var epsilon_file = FileAccess.open(epsilon_file_path, FileAccess.WRITE) # Overwrite with full log
	#if epsilon_file:
		#epsilon_file.store_line("Episode,ExplorationRate")
		#for entry in exploration_rate_per_episode_log: epsilon_file.store_line("%d,%.4f" % [entry[0], entry[1]])
		#epsilon_file.close()
		## print("  Exploration rate log saved/overwritten.") # Reduce noise
	#else: printerr("Failed to open exploration_rate_log.csv. Err: %s" % error_string(FileAccess.get_open_error()))
