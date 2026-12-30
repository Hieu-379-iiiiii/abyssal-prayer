shader_type canvas_item;

// Void & Mist Colors
uniform vec4 void_color : source_color = vec4(0.03, 0.02, 0.05, 1.0);
uniform vec4 mist_color : source_color = vec4(0.08, 0.06, 0.14, 1.0);

// Divine Vein / Bioluminescence Colors
uniform vec4 vein_color : source_color = vec4(0.35, 0.12, 0.45, 1.0);
uniform vec4 spore_color : source_color = vec4(0.2, 0.85, 0.75, 1.0);

// Controls
uniform float mist_speed = 0.03;
uniform float pulse_speed = 1.2;
uniform float pixel_size : hint_range(1.0, 16.0) = 4.0;
// Lower = faster (e.g. 12.0–24.0 for retro/animated backgrounds; 0.0 = uncapped)
uniform float anim_fps : hint_range(0.0, 60.0) = 15.0;

// Fast, sin-free hash (much cheaper than sin(dot(...)) on most GPUs)
float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

// Bilinear value noise (1 hash per corner)
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// 2-octave fBM (down from 4 octaves; still looks good behind pixel art)
float fbm2(vec2 p) {
	float v = 0.55 * noise(p);
	v += 0.30 * noise(p * 2.03 + vec2(17.1, 31.7));
	return v / 0.85;
}

void fragment() {
	float t = anim_fps > 0.0 ? floor(TIME * anim_fps) / anim_fps : TIME;

	// 1. Pixelation Snap (branchless-friendly grid)
	vec2 uv = UV;
	if (pixel_size > 1.001) {
		vec2 grid = (1.0 / SCREEN_PIXEL_SIZE) / pixel_size;
		uv = floor(UV * grid) / grid;
	}

	// 2. Drifting Mist
	vec2 mist_uv = uv * 4.0 + vec2(t * mist_speed, t * mist_speed * 0.5);
	float mist = fbm2(mist_uv);
	vec3 col = mix(void_color.rgb, mist_color.rgb, mist);

	// 3. Pulsing Divine Veins (cheaper than pow(ridge, 10.0))
	float vein_n = noise(uv * 6.0 + vec2(mist * 0.4));
	float ridge = 1.0 - abs(vein_n * 2.0 - 1.0);
	float r2 = ridge * ridge;
	float veins = r2 * r2 * ridge; // ridge^5 approximation; raise to r2*r2*r2*r2 if you want thinner lines
	float heartbeat = 0.55 + 0.45 * sin(t * pulse_speed + mist * 3.0);
	col += vein_color.rgb * veins * heartbeat * 0.65;

	// 4. Bioluminescent Spores (early-out before distance/trig)
	vec2 spore_uv = uv * 25.0 + vec2(sin(t * 0.2) * 0.5, -t * 0.15);
	vec2 spore_id = floor(spore_uv);
	float rand_val = hash21(spore_id);
	if (rand_val > 0.92) {
		vec2 spore_local = fract(spore_uv) - 0.5;
		float d2 = dot(spore_local, spore_local); // squared distance avoids sqrt
		float glow = clamp((0.0625 - d2) * 16.0, 0.0, 1.0);
		float twinkle = 0.6 + 0.4 * sin(t * 2.0 + rand_val * 20.0);
		col += spore_color.rgb * glow * twinkle * 0.8;
	}

	COLOR = vec4(col, 1.0);
}