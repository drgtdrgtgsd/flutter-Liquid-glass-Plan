#version 460 core
precision highp float;

#include <flutter/runtime_effect.glsl>

// Slot 0-1: populated automatically by Impeller with input texture size
uniform vec2 u_size;
// Slot 2: physical pixel height of the top blur band
uniform float u_band_height_px;
// Slot 3: max blur sigma in physical pixels (sigma * dpr)
uniform float u_sigma_px;
// Slot 4-5: blur direction: (1.0, 0.0) horizontal pass 1, (0.0, 1.0) vertical pass 2
uniform vec2 u_direction;

uniform sampler2D u_texture_input;

out vec4 frag_color;

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 invSize = 1.0 / max(u_size, vec2(1.0));
  vec2 uv = fragCoord * invSize;

#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif

  // Pass 1 (horizontal) receives screen-top at fragCoord.y == 0;
  // Pass 2 (vertical) on OpenGLES receives screen-top at uv.y == 0 (fragCoord.y == u_size.y).
  float yPx = fragCoord.y;
#ifdef IMPELLER_TARGET_OPENGLES
  if (u_direction.y > 0.5) {
    yPx = uv.y * u_size.y;
  }
#endif

  float t = clamp(yPx / max(u_band_height_px, 1.0), 0.0, 1.0);

  // Full creamy 2D blur across status bar & top header (0.0..0.38), smoothly melting to 0.0 before 0.98
  float ramp = 1.0 - smoothstep(0.38, 0.98, t);
  float strength = ramp * ramp;
  float sigma = u_sigma_px * strength;

  if (sigma < 0.3) {
    frag_color = texture(u_texture_input, uv);
    return;
  }

  vec2 dirUV = u_direction * invSize;
  float invTwoSigmaSq = 0.5 / (sigma * sigma);

  vec2 minUV = invSize * 0.5;
  vec2 maxUV = 1.0 - minUV;

  vec4 acc = texture(u_texture_input, clamp(uv, minUV, maxUV));
  float totalWeight = 1.0;

  // 28 hardware-bilinear symmetric pairs = 113x113 contiguous texels (creamy, zero grain, zero banding)
  const int PAIRS = 28;
  for (int i = 1; i <= PAIRS; i++) {
    float d0 = float(2 * i - 1);
    float d1 = float(2 * i);
    float w0 = exp(-d0 * d0 * invTwoSigmaSq);
    float w1 = exp(-d1 * d1 * invTwoSigmaSq);
    float w = w0 + w1;
    if (w < 0.001) {
      break;
    }
    float offsetPx = (d0 * w0 + d1 * w1) / w;
    vec2 delta = dirUV * offsetPx;
    vec2 uvPos = clamp(uv + delta, minUV, maxUV);
    vec2 uvNeg = clamp(uv - delta, minUV, maxUV);
    acc += (texture(u_texture_input, uvPos) + texture(u_texture_input, uvNeg)) * w;
    totalWeight += 2.0 * w;
  }

  frag_color = acc / totalWeight;
}
