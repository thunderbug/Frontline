extends SceneTree
## Convert a trimmed, forward-facing humanoid take to two hand tracks in metres.
## godot --headless --script res://tools/import_reload.gd -- ridge take.fbx
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[0].to_upper() in WeaponDefinition.Slot.keys().slice(0,-1):
		printerr("Expected a weapon slot name and one trimmed humanoid FBX or GLB")
		quit(1)
		return
	var fbx := args[1].get_extension().to_lower() == "fbx"
	var doc: GLTFDocument = FBXDocument.new() if fbx else GLTFDocument.new()
	var state: GLTFState = FBXState.new() if fbx else GLTFState.new()
	if doc.append_from_buffer(FileAccess.get_file_as_bytes(args[1]),args[1].get_base_dir(),state) != OK:
		printerr("Unable to read capture")
		quit(1)
		return
	var scene := doc.generate_scene(state,60)
	root.add_child(scene)
	var rigs := scene.find_children("*","Skeleton3D",true,false)
	var players := scene.find_children("*","AnimationPlayer",true,false)
	if rigs.size() != 1 or players.size() != 1:
		printerr("Expected one animated skeleton")
		quit(1)
		return
	var rig := rigs[0] as Skeleton3D
	var player := players[0] as AnimationPlayer
	var takes := player.get_animation_list()
	if takes.has("RESET"):
		takes.remove_at(takes.find("RESET"))
	var hips := _bone(rig,"Hips")
	var right := _bone(rig,"RightHand")
	var left := _bone(rig,"LeftHand")
	if takes.size() != 1 or mini(hips,mini(right,left)) < 0:
		printerr("Expected one take with Hips, LeftHand and RightHand")
		quit(1)
		return
	player.play(takes[0])
	var frames := ceili(player.current_animation_length * 60)
	var hold: Array[Vector3] = []
	var reach: Array[Vector3] = []
	var facing := Basis.IDENTITY
	for i in frames + 1:
		player.seek(i * player.current_animation_length / frames,true)
		var origin := rig.get_bone_global_pose(hips)
		if i == 0:
			facing = origin.basis.orthonormalized().inverse()
		var trigger := rig.get_bone_global_pose(right).origin
		hold.append(facing * (trigger - origin.origin))
		reach.append(facing * (rig.get_bone_global_pose(left).origin - trigger))
	var clip := Animation.new()
	clip.length = 1.0
	clip.loop_mode = Animation.LOOP_NONE
	_track(clip,hold,"Weapon")
	_track(clip,reach,"Support")
	if ResourceSaver.save(clip,"res://resources/art/reload_%s.res" % args[0].to_lower()) != OK:
		quit(1)
		return
	print("Baked ",frames+1," samples for ",args[0])
	quit()


func _bone(rig: Skeleton3D, suffix: String) -> int:
	for i in rig.get_bone_count():
		if rig.get_bone_name(i).ends_with(suffix):
			return i
	return -1


func _track(clip: Animation, points: Array[Vector3], path: String) -> void:
	var index := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(index,NodePath(path))
	for i in points.size():
		var t := float(i)/(points.size()-1)
		# Remove endpoint drift to blend back into the procedural grip.
		var offset: Vector3 = points[i] - points.front().lerp(points.back(),t)
		clip.position_track_insert_key(index,t,offset)

