## Tests for the non-native parts of the embedded web player.
extends "res://Tests/test_suite.gd"

const VCR_SCRIPT = preload("res://Scripts/Objects/media/vcr_player.gd")
const WEB_SURFACE_SCRIPT = preload("res://Scripts/Objects/tv/tv_web_surface.gd")
const SPATIAL_EMITTER_SCRIPT = preload("res://Scripts/Audio/spatial_audio_emitter.gd")


func _ready() -> void:
	suite_tag = "web_player"
	quiet_passes = true
	_run()


func _run() -> void:
	_eq(VCR_SCRIPT.normalize_web_url("https://example.com"),
		"https://example.com", "url/accepts HTTPS")
	_eq(VCR_SCRIPT.normalize_web_url("http://example.com/watch?v=1"),
		"http://example.com/watch?v=1", "url/accepts HTTP")
	_eq(VCR_SCRIPT.normalize_web_url("youtube.com/watch?v=1"),
		"https://youtube.com/watch?v=1", "url/adds HTTPS to a bare hostname")
	_eq(VCR_SCRIPT.normalize_web_url(""),
		"", "url/rejects empty input")
	_eq(VCR_SCRIPT.normalize_web_url("javascript:alert(1)"),
		"", "url/rejects script schemes")
	_eq(VCR_SCRIPT.normalize_web_url("file:///C:/video.mp4"),
		"", "url/rejects local files")
	_eq(VCR_SCRIPT.normalize_web_url("https://user:pass@example.com"),
		"", "url/rejects embedded credentials")
	_eq(VCR_SCRIPT.normalize_web_url("https://example.com/my page"),
		"", "url/rejects unescaped whitespace")

	var screen := Vector2(1.0, 1.0)
	var texture := Vector2i(1280, 720)
	_eq(WEB_SURFACE_SCRIPT.screen_to_pixel(Vector2.ZERO, screen, texture),
		Vector2(640.0, 360.0), "pointer/maps the screen centre")
	_eq(WEB_SURFACE_SCRIPT.screen_to_pixel(Vector2(-0.5, 0.5), screen, texture),
		Vector2(0.0, 0.0), "pointer/maps the top-left corner")
	_eq(WEB_SURFACE_SCRIPT.screen_to_pixel(Vector2(0.5, -0.5), screen, texture),
		Vector2(1279.0, 719.0), "pointer/maps the bottom-right pixel")
	_eq(WEB_SURFACE_SCRIPT.screen_to_pixel(Vector2(0.51, 0.0), screen, texture),
		Vector2(-1.0, -1.0), "pointer/rejects points outside the screen")
	_eq(WEB_SURFACE_SCRIPT.screen_to_pixel(Vector2.ZERO, Vector2.ZERO, texture),
		Vector2(-1.0, -1.0), "pointer/rejects zero-sized screens")
	_ok(ClassDB.class_exists("CefTexture2D"),
		"cef/native CefTexture2D class is loaded by the configured runtime")
	_ok(bool(ProjectSettings.get_setting("godot_cef/audio/enable_audio_capture", false)),
		"cef/audio capture is enabled for spatial playback")
	await _test_browser_audio_generator()
	_finish()


func _test_browser_audio_generator() -> void:
	var emitter := SPATIAL_EMITTER_SCRIPT.new() as SpatialAudioEmitter
	emitter.force_builtin_backend = true
	add_child(emitter)
	await get_tree().process_frame
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = float(AudioServer.get_mix_rate())
	stream.buffer_length = 0.25
	_ok(emitter.set_generator_stream(stream),
		"audio/installs a browser-owned generator stream")
	_ok(emitter.get_generator_playback() != null,
		"audio/exposes the active generator playback ring")
	emitter.queue_free()
	await get_tree().process_frame
