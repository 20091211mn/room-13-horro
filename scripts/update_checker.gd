extends Node

# Installed version in the Android export preset: 1.0
const CURRENT_VERSION := "1.1.0"
const VERSION_URL := "https://raw.githubusercontent.com/20091211mn/room-13-horro/main/version.json"
const FALLBACK_RELEASES_URL := "https://github.com/20091211mn/room-13-horro/releases/latest"

var download_page := FALLBACK_RELEASES_URL
var request_node: HTTPRequest
var update_button: Button
var status_label: Label
var notice_panel: PanelContainer

func _ready() -> void:
	_build_update_notice()
	request_node = HTTPRequest.new()
	request_node.timeout = 12.0
	request_node.use_threads = true
	add_child(request_node)
	request_node.request_completed.connect(_on_version_response)
	var url := VERSION_URL + "?check=" + str(Time.get_unix_time_from_system())
	var error := request_node.request(url, ["Cache-Control: no-cache"])
	if error != OK:
		status_label.text = "تعذّر الاتصال بخادم التحديث"

func _build_update_notice() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)

	notice_panel = PanelContainer.new()
	var panel := notice_panel
	panel.anchor_left = 0.04
	panel.anchor_right = 0.96
	panel.anchor_top = 0.03
	panel.offset_left = 0
	panel.offset_right = 0
	panel.offset_top = 0
	panel.offset_bottom = 115
	layer.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	panel.add_child(layout)

	status_label = Label.new()
	status_label.text = "جارٍ التحقق من تحديثات ROOM 13..."
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	layout.add_child(status_label)

	update_button = Button.new()
	update_button.text = "تنزيل الإصدار الجديد"
	update_button.visible = false
	update_button.pressed.connect(_open_download_page)
	layout.add_child(update_button)

func _on_version_response(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		status_label.text = "لا يوجد اتصال بالتحديثات — استمر في اللعب."
		notice_panel.hide()
		return

	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not parsed is Dictionary or not parsed.has("version"):
		status_label.text = "ملف التحديث غير صالح."
		notice_panel.hide()
		return

	var latest := str(parsed.get("version", CURRENT_VERSION))
	download_page = str(parsed.get("download_url", FALLBACK_RELEASES_URL))
	if _is_newer(latest, CURRENT_VERSION):
		status_label.text = "تحديث جديد متوفر: " + latest
		update_button.visible = true
	else:
		status_label.text = "ROOM 13 — الإصدار " + CURRENT_VERSION
		notice_panel.hide()

func _is_newer(remote: String, local: String) -> bool:
	var remote_parts := remote.split(".")
	var local_parts := local.split(".")
	for index in range(3):
		var remote_number := int(remote_parts[index]) if index < remote_parts.size() else 0
		var local_number := int(local_parts[index]) if index < local_parts.size() else 0
		if remote_number > local_number:
			return true
		if remote_number < local_number:
			return false
	return false

func _open_download_page() -> void:
	OS.shell_open(download_page)
