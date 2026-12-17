#version 150

in vec3 Position;
in vec2 UV0;

out vec2 at;

void main() {
    // the whole screen, corner to corner. nothing to project
    gl_Position = vec4(Position.xy * 2.0 - 1.0, 0.0, 1.0);
    at = UV0;
}
