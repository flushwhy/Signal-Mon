#version 330
in vec2 fragTexCoord;
out vec4 finalColor;
uniform sampler2D texture0;
uniform float time;

void main() {
    vec4 texel = texture(texture0, fragTexCoord);
    float scanline = sin(fragTexCoord.y * 800.0) * 0.03; // 3% opacity lines
    float noise = (fract(sin(dot(fragTexCoord + time, vec2(12.9898, 78.233))) * 43758.5453)) * 0.01;
    finalColor = texel - scanline + noise;
}
