extends Node
class_name MapDownloader

const MapPackageScript := preload("res://scripts/maps/map_package.gd")

signal completed(package: MapPackage, entry_scene: String)
signal failed(reason: String)

var _request: HTTPRequest
var _package: MapPackage
var _archive_path: String


func download(package: MapPackage) -> Error:
	var reason := package.validate()
	if not reason.is_empty():
		failed.emit(reason)
		return ERR_INVALID_DATA
	if _request != null:
		return ERR_BUSY
	_package = package
	var root := "user://maps/%s/%s" % [package.map_id, package.version]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root))
	_archive_path = root.path_join("package.zip")
	_request = HTTPRequest.new()
	_request.download_file = _archive_path
	_request.timeout = 0.0
	_request.request_completed.connect(_on_download_completed)
	add_child(_request)
	var result := _request.request(package.package_url)
	if result != OK:
		_request.queue_free()
		_request = null
		failed.emit("Could not start map download: %s" % error_string(result))
	return result


func _on_download_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_request.queue_free()
	_request = null
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		failed.emit("Map download failed with HTTP status %d." % response_code)
		return
	var absolute := ProjectSettings.globalize_path(_archive_path)
	var file := FileAccess.open(absolute, FileAccess.READ)
	if file == null or file.get_length() > MapPackage.MAX_PACKAGE_BYTES:
		failed.emit("Map package is missing or too large.")
		return
	file.close()
	if FileAccess.get_sha256(absolute).to_lower() != _package.sha256:
		failed.emit("Map package hash does not match the server manifest.")
		return
	var reader := ZIPReader.new()
	if reader.open(absolute) != OK:
		failed.emit("Map package is not a readable ZIP archive.")
		return
	var root := "user://maps/%s/%s/content" % [_package.map_id, _package.version]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root))
	for entry in reader.get_files():
		if entry.ends_with("/"):
			continue
		if not _safe_zip_path(entry):
			reader.close()
			failed.emit("Map package contains an unsafe path.")
			return
		var destination := root.path_join(entry)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination.get_base_dir()))
		var output := FileAccess.open(destination, FileAccess.WRITE)
		if output == null:
			reader.close()
			failed.emit("Could not extract map package.")
			return
		output.store_buffer(reader.read_file(entry))
	reader.close()
	var entry_scene := root.path_join(_package.entry_scene.get_file())
	completed.emit(_package, entry_scene)


func _safe_zip_path(path: String) -> bool:
	if path.is_empty() or path.begins_with("/") or path.contains("\\"):
		return false
	for part in path.split("/"):
		if part.is_empty() or part == "." or part == ".." or part.contains(":"):
			return false
	return true
