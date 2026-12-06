shader_type spatial;
// Superficie emisiva de la decoración (llamas, cristales, relieves).
// Color por vértice; el alfa guarda la energía de emisión / 4.

void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = 1.0;
    EMISSION = COLOR.rgb * COLOR.a * 4.0;
}
