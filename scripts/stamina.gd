# FILE: stamina.gd
# PURPOSE: Araw-araw na Stamina para sa mining, fishing at farming; reset base sa oras ng server.
# DEPENDS: wala (kailangan ng internet; sa Android: Export > Permissions > Internet)
# VERSION: v1 | 2026-12-31 | bago
extends Node

# Walang sariling server ang laro: ang "Date" header ng mga site na ito ang pinagkukunan ng oras.
const SOURCES := ["https://www.google.com", "https://www.cloudflare.com"]
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const RESET_UTC_OFFSET := 8 * 3600  # hatinggabi sa UTC+8 (PH/SG)
const BASE := 100  # sa job Lv 1; +1 kada job level
const RESYNC := 300.0  # segundo bago kumuha ulit ng oras
const RETRY := 30.0  # segundo bago sumubok ulit kapag walang sagot

var day := 0  # araw (ayon sa server) ng huling reset
var spent := 0  # nagamit na ngayong araw
var synced := false  # may sagot na ba ang server sa session na ito
var skew := 0  # agwat ng oras ng server at ng phone
var http := HTTPRequest.new()
var source := 0
var wait := 0.0
var asking := false


func load_state(save: ConfigFile) -> void:
	day = save.get_value("mine", "stamina_day", 0)
	spent = save.get_value("mine", "stamina_spent", 0)


func store(save: ConfigFile) -> void:
	save.set_value("mine", "stamina_day", day)
	save.set_value("mine", "stamina_spent", spent)


# Oras ng server (oras ng phone habang wala pang sagot).
func server_now() -> int:
	return int(Time.get_unix_time_from_system()) + skew


func most(level: int) -> int:
	return BASE + level - 1


func left(level: int) -> int:
	return maxi(most(level) - spent, 0)


func spend(cost: int) -> void:
	spent += cost


func _ready() -> void:
	http.timeout = 10.0
	add_child(http)
	http.request_completed.connect(_answered)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		wait = 0.0  # baka lumipas na ang hatinggabi habang naka-minimize


func _process(delta: float) -> void:
	wait -= delta
	if wait > 0 or asking:
		return
	wait = RETRY
	asking = http.request(SOURCES[source], PackedStringArray(), HTTPClient.METHOD_HEAD) == OK


func _answered(_result: int, _code: int, headers: PackedStringArray, _body: PackedByteArray) -> void:
	asking = false
	for header in headers:
		if header.to_lower().begins_with("date:"):
			var now := _parse(header.substr(5).strip_edges())
			if now > 0:
				synced = true
				wait = RESYNC
				skew = now - int(Time.get_unix_time_from_system())
				_check_day(now)
				return
	source = (source + 1) % SOURCES.size()


# Halimbawa: "Thu, 31 Dec 2026 01:24:00 GMT"
func _parse(text: String) -> int:
	var parts := text.split(" ", false)
	if parts.size() < 5 or not MONTHS.has(parts[2]):
		return 0
	var clock := parts[4].split(":")
	if clock.size() < 3:
		return 0
	return Time.get_unix_time_from_datetime_dict({"year": parts[3].to_int(), "month": MONTHS.find(parts[2]) + 1,
		"day": parts[1].to_int(), "hour": clock[0].to_int(), "minute": clock[1].to_int(), "second": clock[2].to_int()})


# Pasulong lang ang reset, kaya walang epekto ang pagbabago ng oras ng phone.
func _check_day(now: int) -> void:
	var today := int((now + RESET_UTC_OFFSET) / 86400.0)
	if today > day:
		day = today
		spent = 0
