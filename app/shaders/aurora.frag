#version 460 core
// Aurore boréale MyFakt — même dessin que le ciel du site myfakt.fr :
// rideaux de lumière verte qui ondulent, rayons verticaux, étoiles.
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uBoost;

out vec4 fragColor;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float n(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
  float v = 0.0, a = 0.5;
  for (int i = 0; i < 5; i++) { v += a * n(p); p *= 2.03; a *= 0.5; }
  return v;
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 uv = vec2(frag.x / uSize.x, 1.0 - frag.y / uSize.y);
  float as = uSize.x / uSize.y;
  vec2 p = vec2(uv.x * as, uv.y);
  float t = uTime;
  vec3 col = vec3(0.0);
  for (int i = 0; i < 4; i++) {
    float fi = float(i);
    float sp = t * (0.018 + 0.006 * fi);
    float base = 0.70 - 0.085 * fi + 0.16 * (fbm(vec2(p.x * 0.9 + sp + fi * 4.1, t * 0.04 + fi * 1.7)) - 0.5)
      + 0.05 * sin(p.x * 2.2 + t * 0.12 + fi);
    float d = uv.y - base;
    float edge = smoothstep(-0.012, 0.004, d);
    float tail = exp(-max(d, 0.0) * (3.0 + fi * 1.1));
    float rays = 0.35 + 0.65 * pow(n(vec2(p.x * 48.0 + fi * 13.0, t * 0.25 + fi)), 1.6);
    rays *= 0.55 + 0.45 * n(vec2(p.x * 9.0 + t * 0.15, fi));
    float a = edge * tail * rays;
    vec3 c = mix(vec3(0.10, 1.0, 0.55), vec3(0.18, 0.90, 0.84), clamp(d * 3.2, 0.0, 1.0));
    c = mix(c, vec3(0.02, 0.62, 0.38), fi * 0.22);
    col += c * a * (1.05 - fi * 0.2);
    col += vec3(0.45, 1.0, 0.75) * edge * exp(-abs(d) * 90.0) * rays * 0.35 * (1.0 - fi * 0.2);
  }
  float st = step(0.9975, h(floor(frag / 2.0))) * smoothstep(0.25, 0.9, uv.y);
  col += vec3(st) * (0.5 + 0.5 * sin(t * 2.0 + h(floor(frag)) * 40.0)) * 0.7;
  col += vec3(0.0, 0.16, 0.09) * pow(1.0 - uv.y, 2.5) * 0.5;
  col *= uBoost;
  col *= smoothstep(1.35, 0.25, length((uv - vec2(0.5, 0.62)) * vec2(1.0, 1.2)));
  col = 1.0 - exp(-col * 1.25);
  fragColor = vec4(col, 1.0);
}
