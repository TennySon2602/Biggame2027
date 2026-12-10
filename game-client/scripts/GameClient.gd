extends Node2D
## Chronos Realm 2D — Godot 4 Web Client (GDScript)
## Kết nối REST Auth + WebSocket Real-time tới Kotlin Game Server (Server-Authoritative).

@export var api_base_url: String = "http://localhost:8081"
@export var ws_base_url: String = "ws://localhost:8081/ws/game"

var ws := WebSocketPeer.new()
var jwt_token: String = ""
var current_character: Dictionary = {}
var player_pos := Vector2(120, 340)
var move_speed: float = 240.0

@onready var http: HTTPRequest = $HTTPRequest

func _ready() -> void:
	print("[Chronos Godot Client] Ready. API=", api_base_url)

func login(email: String, password: String) -> void:
	var headers := PackedStringArray(["Content-Type: application/json"])
	var body := JSON.stringify({"email": email, "password": password})
	http.request_completed.connect(_on_login_completed, CONNECT_ONE_SHOT)
	http.request(api_base_url + "/api/auth/login", headers, HTTPClient.METHOD_POST, body)

func _on_login_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code != 200:
		push_warning("[Auth] Login failed with HTTP " + str(response_code))
		return
	var data: Dictionary = JSON.parse_string(body.get_string_from_utf8())
	if data.get("success", false):
		jwt_token = str(data.get("token", ""))
		connect_game_ws()

func connect_game_ws() -> void:
	var err := ws.connect_to_url(ws_base_url)
	if err != OK:
		push_error("[WS] Failed to connect: " + str(err))

func _process(delta: float) -> void:
	ws.poll()
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		while ws.get_available_packet_count() > 0:
			var msg := ws.get_packet().get_string_from_utf8()
			_handle_ws_message(msg)

		var dir := Input.get_axis("ui_left", "ui_right")
		if dir != 0.0:
			player_pos.x = clamp(player_pos.x + dir * move_speed * delta, 20.0, 1240.0)
			var payload := JSON.stringify({
				"type": "MOVE",
				"sender": current_character.get("name", "Hero"),
				"zoneId": current_character.get("currentZoneId", "Z1"),
				"x": int(player_pos.x),
				"y": int(player_pos.y),
				"classCode": current_character.get("classCode", "ASSASSIN")
			})
			ws.send_text(payload)

func _handle_ws_message(raw: String) -> void:
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) == TYPE_DICTIONARY:
		print("[WS Event] ", parsed.get("type", ""), ": ", parsed.get("text", ""))
