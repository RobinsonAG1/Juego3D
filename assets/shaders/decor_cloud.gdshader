shader_type spatial;
// Nubes en MultiMesh: cada instancia deriva despacio con su propia fase.
// El movimiento va en el shader para no gastar CPU por nube.

uniform float drift_amplitude = 0.6;
uniform float drift_speed = 0.04;
uniform float self_light = 0.18;

void vertex() {
    float phase = float(INSTANCE_ID) * 1.7;
    VERTEX.x += sin(TIME * drift_speed * 6.2832 + phase) * drift_amplitude;
}

void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = 1.0;
    EMISSION = COLOR.rgb * self_light;
}
