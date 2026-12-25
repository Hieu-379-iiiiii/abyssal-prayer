extends RefCounted

const COLUMNS: int = 6
const ROWS: int = 4
const FRAMES_PER_ROW: int = 6

# Change these row values to reorder the spritesheet mapping in one place.
const ROW_MAP: Dictionary = {
	"Attack-down": 0,
	"Attack-left": 1,
	"Attack-top": 2,
	"Attack-right": 3,
}

static func create_attack_frames(texture: Texture2D) -> SpriteFrames:
	var result := SpriteFrames.new()
	if texture == null:
		return result

	var frame_width := float(texture.get_width()) / COLUMNS
	var frame_height := float(texture.get_height()) / ROWS
	for animation_name: String in ROW_MAP:
		var row: int = ROW_MAP[animation_name]
		if row < 0 or row >= ROWS:
			continue
		result.add_animation(animation_name)
		result.set_animation_loop(animation_name, false)
		result.set_animation_speed(animation_name, 12.0)
		for column in range(FRAMES_PER_ROW):
			var frame := AtlasTexture.new()
			frame.atlas = texture
			frame.region = Rect2(
				column * frame_width,
				row * frame_height,
				frame_width,
				frame_height
			)
			result.add_frame(animation_name, frame)
	return result
