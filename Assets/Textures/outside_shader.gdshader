shader_type canvas_item;

// Void & Mist Colors
uniform vec4 void_color : source_color = vec4(0.03, 0.02, 0.05, 1.0);
uniform vec4 mist_color : source_color = vec4(0.08, 0.06, 0.14, 1.0);

// Divine Vein / Bioluminescence Colors
uniform vec4 vein_color : source_color = vec4(0.35, 0.12, 0.45, 1.0); // Faint bruised violet/gold
uniform vec4 spore_color : source_color = vec4(0.2, 0.85, 0.75, 1.0); // Cyan bioluminescence

// Controls
uniform float mist_speed = 0.03;
uniform float pulse_speed = 1.2;
uniform float pixel_size : hint_range(1.0, 16.0) = 4.0; // Set to 1.0 for smooth, >1.0 for pixel art snap

// Simple procedural hash and noise functions (no external texture required)
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
        u.y
    );
}

// Layered noise for organic clouds/flesh patterns
float fbm(vec2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < 4; i++) {
        value += amplitude * noise(p);
        p *= 2.0;
        amplitude *= 0.5;
    }
    return value;
}

void fragment() {
    // 1. Optional Pixelation Snap (keeps it cohesive with 16x16 or 32x32 pixel art)
    vec2 resolution = 1.0 / SCREEN_PIXEL_SIZE;
    vec2 uv = UV;
    if (pixel_size > 1.0) {
        vec2 grid = resolution / pixel_size;
        uv = floor(UV * grid) / grid;
    }

    // 2. Drifting Heavy Mist / Shadow Underbelly
    vec2 mist_uv = uv * 4.0 + vec2(TIME * mist_speed, TIME * mist_speed * 0.5);
    float mist = fbm(mist_uv);
    vec3 col = mix(void_color.rgb, mist_color.rgb, mist);

    // 3. Faint Pulsing Divine Veins (Ridge noise)
    vec2 vein_uv = uv * 6.0 + vec2(mist * 0.4);
    float ridge = 1.0 - abs(noise(vein_uv) * 2.0 - 1.0);
    ridge = pow(ridge, 10.0); // Sharpens into thin veins
    float heartbeat = 0.5 + 0.5 * sin(TIME * pulse_speed + mist * 3.0);
    col += vein_color.rgb * ridge * heartbeat * 0.6;

    // 4. Drifting Bioluminescent Spores
    vec2 spore_uv = uv * 25.0 + vec2(sin(TIME * 0.2) * 0.5, -TIME * 0.15);
    vec2 spore_id = floor(spore_uv);
    vec2 spore_local = fract(spore_uv) - 0.5;
    float rand_val = hash(spore_id);
    
    // Only spawn spores in ~8% of grid cells
    if (rand_val > 0.92) {
        float dist = length(spore_local);
        float twinkle = 0.5 + 0.5 * sin(TIME * 2.0 + rand_val * 20.0);
        float glow = smoothstep(0.25, 0.0, dist) * twinkle;
        col += spore_color.rgb * glow * 0.8;
    }

    COLOR = vec4(col, 1.0);
}
