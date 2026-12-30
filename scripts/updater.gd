extends Node
const K := preload("res://ui/kit.gd")

const API := "https://api.github.com/repos/aicommands79-debug/ShiftEnd/releases/latest"
const DOWNLOADS := "https://github.com/aicommands79-debug/ShiftEnd/releases/download/"
const HEADERS := ["User-Agent: ShiftEnd-Updater", "Accept: application/vnd.github+json"]
const LIMIT := 512 * 1024 * 1024
var current: String = ProjectSettings.get_setting("application/config/version")
var android := OS.has_feature("android")
var offer: Dictionary = {}
var menu: CanvasLayer
var request: HTTPRequest
var temporary := ""
var progress: Label
var manual := false

static func version_parts(value: String) -> PackedInt32Array:
	var parts := value.split(".")
	if parts.size() != 3:
		return []
	var numbers := PackedInt32Array()
	for part in parts:
		if part.length() > 6 or not part.is_valid_int() or str(part.to_int()) != part or part.to_int() < 0:
			return []
		numbers.append(part.to_int())
	return numbers

static func newer(candidate: String, installed: String) -> bool:
	var a := version_parts(candidate)
	var b := version_parts(installed)
	if a.is_empty() or b.is_empty():
		return false
	for i in 3:
		if a[i] != b[i]:
			return a[i] > b[i]
	return false

static func select_asset(data: Dictionary, installed: String, mobile: bool) -> Dictionary:
	var tag := str(data.get("tag_name", ""))
	var version := tag.trim_prefix("v")
	if data.get("draft", true) or data.get("prerelease", true) or not tag.begins_with("v") or not newer(version, installed):
		return {}
	var filename := "ShiftEnd-" + version + ("-Android.apk" if mobile else "-Windows-x64.exe")
	var url := DOWNLOADS + tag + "/" + filename
	if not data.get("assets") is Array:
		return {}
	for asset in data.assets:
		if not asset is Dictionary or asset.get("name") != filename or asset.get("browser_download_url") != url:
			continue
		var digest := str(asset.get("digest", ""))
		var size := str(asset.get("size", 0)).to_int()
		if size <= 0 or size > LIMIT or not digest.begins_with("sha256:") or digest.length() != 71:
			continue
		var hash := digest.substr(7)
		if hash.is_valid_hex_number(false):
			return {"version":version, "url":url, "hash":hash.to_lower(), "size":size}
	return {}

func check(by_player := false) -> void:
	manual = by_player
	if not offer.is_empty():
		_prompt()
		return
	if manual:
		menu._error.text = "Checking for updates..."
	if request:
		return
	request = HTTPRequest.new()
	add_child(request)
	request.timeout = 10
	request.body_size_limit = 1024 * 1024
	request.request_completed.connect(_checked)
	if request.request(API, HEADERS) != OK:
		_checked(-1, 0, [], [])

func _checked(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	request.queue_free()
	request = null
	var message := "Could not check for updates. Try again later."
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var data: Variant = JSON.parse_string(body.get_string_from_utf8())
		if data is Dictionary:
			offer = select_asset(data, current, android)
			var latest := str(data.get("tag_name", "")).trim_prefix("v")
			if latest == current or newer(current, latest):
				message = "You have the latest version."
	if menu.page == "home":
		if not offer.is_empty():
			_prompt()
		elif manual:
			menu._error.text = message

func _panel(title: String) -> void:
	menu._reset("update")
	menu._section(title, "SHIFT END   /   " + current + "   >   " + offer.version)

func _prompt() -> void:
	_panel("UPDATE AVAILABLE")
	var detail := "Open the downloaded APK and confirm installation in Android." if android else "The game will verify the download and apply it on restart."
	K.label(menu._screen, Rect2(104,260,1240,60), "Download version %s (%.1f MB) from GitHub?" % [offer.version,offer.size / 1000000.0], K.HEAD, 36)
	K.label(menu._screen, Rect2(104,334,1240,50), detail, K.MONO, 22)
	menu._button(104,450,320,"DOWNLOAD","download",true,64)
	menu._button(450,450,260,"LATER","cancel_update",false,64)

func download() -> void:
	if menu.page != "update" or offer.is_empty() or request:
		return
	if android or OS.has_feature("editor"):
		_browser()
		return
	temporary = OS.get_executable_path() + ".%d.part" % OS.get_process_id()
	_panel("DOWNLOADING")
	progress = K.label(menu._screen, Rect2(104,270,1120,60), "Connecting...", K.HEAD, 32)
	menu._button(104,450,260,"CANCEL","cancel_update",false,64)
	request = HTTPRequest.new()
	add_child(request)
	request.use_threads = true
	request.timeout = 600
	request.download_file = temporary
	request.body_size_limit = offer.size
	request.accept_gzip = false
	request.request_completed.connect(_downloaded)
	if request.request(offer.url, ["User-Agent: ShiftEnd-Updater"]) != OK:
		_failed()

func _process(_delta: float) -> void:
	if request and not temporary.is_empty() and is_instance_valid(progress):
		progress.text = "%.1f / %.1f MB" % [request.get_downloaded_bytes()/1000000.0, offer.size/1000000.0]

static func install(path: String, source: String, backup: String, expected: String) -> bool:
	if FileAccess.get_sha256(source) != expected or FileAccess.file_exists(backup):
		return false
	if DirAccess.rename_absolute(path, backup) != OK:
		return false
	if DirAccess.rename_absolute(source, path) == OK:
		return true
	if DirAccess.rename_absolute(backup, path) != OK:
		push_error("Restore the previous executable from " + backup)
	return false

func _downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var path := OS.get_executable_path()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not install(path, temporary, path + "." + current + ".bak", offer.hash):
		_failed()
		return
	temporary = ""
	request.queue_free()
	request = null
	_panel("UPDATE READY")
	K.label(menu._screen, Rect2(104,260,1200,60), "Restart Shift End to play the new version.", K.HEAD, 32)
	menu._button(104,450,320,"RESTART","restart_update",true,64)
	menu._button(450,450,260,"QUIT","quit",false,64)
	menu.page = "updated"

func _browser() -> void:
	var opened := OS.shell_open(offer.url) == OK
	menu.home("Open the downloaded file to install the update." if opened else "Could not open browser. Try again later.")

func _cleanup() -> void:
	if request:
		request.cancel_request()
		request.queue_free()
		request = null
	if not temporary.is_empty() and FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	temporary = ""

func cancel() -> void:
	_cleanup()
	menu.home()

func _failed() -> void:
	_cleanup()
	_panel("UPDATE FAILED")
	K.label(menu._screen, Rect2(104,260,1200,60), "Could not download, verify or replace the game. Try again or download manually.", K.MONO, 21)
	menu._button(104,450,360,"OPEN IN BROWSER","browser_update",true,64)
	menu._button(490,450,260,"BACK","cancel_update",false,64)

func _exit_tree() -> void:
	if not temporary.is_empty() and FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)

