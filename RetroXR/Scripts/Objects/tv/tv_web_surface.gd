## TVWebSurface — maps a VR/desktop pointer on a TV's glass to a Godot CEF
## texture. It is created only while the selected AV source is a web-enabled
## MediaTransport; it never replaces the TV's normal screen material or CRT stage.
class_name TVWebSurface
extends StaticBody3D

const POINTER_LAYER := VRSlider.POINTABLE_LAYER

var _browser: Object = null
var _screen_size := Vector2.ZERO
var _texture_size := Vector2i(1280, 720)
var _last_pixel := Vector2.ZERO
var _left_down := false
var _focused := false


## Attach to the TV's screen mesh. The Area3D inherits its transform and scale.
func setup(browser: Object, screen_mesh: MeshInstance3D) -> void:
	_browser = browser
	collision_layer |= POINTER_LAYER
	collision_mask = 0
	if screen_mesh == null or screen_mesh.mesh == null:
		push_warning("[TVWebSurface] no screen mesh; browser input is unavailable")
		return
	var bounds := screen_mesh.mesh.get_aabb()
	_screen_size = Vector2(bounds.size.x, bounds.size.y)
	if screen_mesh.mesh is QuadMesh:
		_screen_size = (screen_mesh.mesh as QuadMesh).size
	if _screen_size.x <= 0.0 or _screen_size.y <= 0.0:
		push_warning("[TVWebSurface] screen mesh has no usable 2D extent")
		return
	if _browser != null:
		var texture_size: Variant = _browser.get("texture_size")
		if texture_size is Vector2i:
			_texture_size = texture_size
	var shape := BoxShape3D.new()
	shape.size = Vector3(_screen_size.x, _screen_size.y, 0.008)
	var collision := CollisionShape3D.new()
	collision.name = "WebPointerShape"
	collision.shape = shape
	add_child(collision)


## Convert screen-local metres to CEF texture pixels. Returns (-1, -1) outside
## the visible rectangle, which keeps clicks on the bezel out of the web page.
static func screen_to_pixel(local: Vector2, screen_size: Vector2,
		texture_size: Vector2i) -> Vector2:
	if screen_size.x <= 0.0 or screen_size.y <= 0.0 \
			or texture_size.x <= 0 or texture_size.y <= 0:
		return Vector2(-1.0, -1.0)
	var u := local.x / screen_size.x + 0.5
	var v := 0.5 - local.y / screen_size.y
	if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0:
		return Vector2(-1.0, -1.0)
	return Vector2(minf(u * float(texture_size.x), float(texture_size.x - 1)), \
		minf(v * float(texture_size.y), float(texture_size.y - 1)))


func pointer_event(event: XRToolsPointerEvent) -> void:
	if _browser == null or not _browser.has_method("forward_mouse_motion_event"):
		return
	var local := to_local(event.position)
	var pixel := screen_to_pixel(Vector2(local.x, local.y), _screen_size, _texture_size)
	if pixel.x < 0.0:
		if event.event_type == XRToolsPointerEvent.Type.EXITED:
			_release_left(pixel)
		return

	match event.event_type:
		XRToolsPointerEvent.Type.PRESSED:
			_focused = true
			_left_down = true
			_send_button(pixel, true)
		XRToolsPointerEvent.Type.MOVED:
			_send_motion(pixel)
		XRToolsPointerEvent.Type.RELEASED, XRToolsPointerEvent.Type.EXITED:
			if _left_down:
				_release_left(pixel)
			else:
				_send_motion(pixel)


func _send_motion(pixel: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pixel
	motion.global_position = pixel
	motion.relative = pixel - _last_pixel
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if _left_down else 0
	_browser.call("forward_mouse_motion_event", motion, 1.0, 1.0)
	_last_pixel = pixel


func _send_button(pixel: Vector2, pressed: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.position = pixel
	mouse.global_position = pixel
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = pressed
	mouse.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	_browser.call("forward_mouse_button_event", mouse, 1.0, 1.0)
	_last_pixel = pixel


func _release_left(pixel: Vector2) -> void:
	_send_button(_last_pixel if pixel.x < 0.0 else pixel, false)
	_left_down = false


## After clicking the glass, keyboard events go to the page unless a Godot UI
## control (for example the VCR URL field) currently owns keyboard focus.
func _unhandled_input(event: InputEvent) -> void:
	if not _focused or _browser == null or not _browser.has_method("forward_key_event"):
		return
	if get_viewport().gui_get_focus_owner() != null:
		return
	if event is InputEventKey:
		_browser.call("forward_key_event", event, false)
		get_viewport().set_input_as_handled()
