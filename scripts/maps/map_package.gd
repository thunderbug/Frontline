extends RefCounted
class_name MapPackage

const MAX_PACKAGE_BYTES: int = 512 * 1024 * 1024
const SHA256_LENGTH: int = 64

var map_id: String = ""
var display_name: String = ""
var version: String = ""
var package_url: String = ""
var sha256: String = ""
var entry_scene: String = ""


static func from_dictionary(data: Dictionary) -> MapPackage:
	var package := MapPackage.new()
	package.map_id = str(data.get("map_id", ""))
	package.display_name = str(data.get("display_name", ""))
	package.version = str(data.get("version", ""))
	package.package_url = str(data.get("package_url", ""))
	package.sha256 = str(data.get("sha256", "")).to_lower()
	package.entry_scene = str(data.get("entry_scene", ""))
	return package


func to_dictionary() -> Dictionary:
	return {
		"map_id": map_id, "display_name": display_name, "version": version,
		"package_url": package_url, "sha256": sha256, "entry_scene": entry_scene,
	}


func validate() -> String:
	if not _safe_token(map_id) or not _safe_token(version):
		return "Map ID and version may contain only letters, numbers, dots, dashes and underscores."
	if display_name.is_empty() or display_name.length() > 80:
		return "Map display name is invalid."
	if not (package_url.begins_with("https://") or package_url.begins_with("http://")):
		return "Map package URL must use HTTP or HTTPS."
	if sha256.length() != SHA256_LENGTH or not sha256.is_valid_hex_number():
		return "Map package SHA-256 is invalid."
	if not entry_scene.begins_with("res://") and not entry_scene.begins_with("user://"):
		return "Map entry scene must use res:// or user://."
	return ""


func _safe_token(value: String) -> bool:
	if value.is_empty() or value.length() > 64:
		return false
	var expression := RegEx.new()
	if expression.compile("^[A-Za-z0-9._-]+$") != OK:
		return false
	return expression.search(value) != null
