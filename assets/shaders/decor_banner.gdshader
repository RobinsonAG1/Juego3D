shader_type spatial;
render_mode cull_disabled;
// Tela de los banderines: ondula más cuanto más lejos del mástil (X local).

uniform float amplitude = 0.14;
uniform float speed = 2.2;
uniform float frequency = 4.0;

void vertex() {
    float weight = max(VERTEX.x, 0.0);
    VERTEX.z += sin(TIME * speed + VERTEX.x * frequency + NODE_POSITION_WORLD.x) * amplitude * weight;
}

void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = 1.0;
}
