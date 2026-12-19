#include <flutter/runtime_effect.glsl>

// Photorealistic 3D SDF raymarched Liquid Mercury pebble matching the curved
// sculpted kidney/bean silhouette and pure mirror-silver studio softbox lighting.
// Outputs strictly vec4(0.0) transparent alpha outside the metal -> zero box seam.
//
// Uniforms:
// uSize (0,1): canvas logical pixel size
// uTime (2): continuous seconds for subtle organic floating & surface micro-motion
// uMerge (3): 0..1 incoming liquid mercury droplet merge animation progress
// uRipple (4): 0..1 dampened harmonic surface ripple intensity after merge/tap
// uMass (5): 0..1 daily completion ratio
// uIsDark (6): 1.0 = Titanium Obsidian Dark, 0.0 = Brushed Silver Light

uniform vec2 uSize;
uniform float uTime;
uniform float uMerge;
uniform float uRipple;
uniform float uMass;
uniform float uIsDark;

out vec4 fragColor;

float smin(float a, float b, float k) {
  float h = max(k - abs(a - b), 0.0) / k;
  return min(a, b) - h * h * k * 0.25;
}

float smax(float a, float b, float k) {
  return -smin(-a, -b, k);
}

mat2 rot2(float a) {
  float c = cos(a);
  float s = sin(a);
  return mat2(c, -s, s, c);
}

// Curved asymmetric liquid-mercury bean/pebble matching the reference silhouette:
// tilted bottom-left to top-right, fuller upper-right dome, sculpted lower-left bulb,
// and a smooth concave waist along the upper-left spine.
float mapScene(vec3 p) {
  vec3 q = p;
  q.x += 0.115; // Optical horizontal centering for the fuller upper-right lobe
  q.y -= sin(uTime * 1.25) * 0.032;

  // Rotate +36 deg so the bean sweeps cleanly from bottom-left to top-right
  q.xy = rot2(0.62 + sin(uTime * 0.55) * 0.04) * q.xy;
  q.xz = rot2(sin(uTime * 0.42) * 0.10) * q.xz;

  float scale = 0.96 + 0.09 * clamp(uMass, 0.0, 1.0);
  q /= scale;

  // Gentle banana/bean arch along X so upper flank curves inward and belly swells downward
  vec3 b = q;
  b.y += 0.24 * (b.x * b.x - 0.18);

  // Two asymmetric rounded lobes fused into a seamless organic liquid-metal bean:
  // right/upper lobe slightly fuller, left/lower lobe slightly tighter
  vec3 pLeft  = (b - vec3(-0.34, -0.02, 0.01)) / vec3(0.86, 0.72, 0.72);
  vec3 pRight = (b - vec3( 0.30,  0.03, 0.00)) / vec3(0.96, 0.84, 0.78);
  float dLeft  = (length(pLeft)  - 0.56) * 0.70;
  float dRight = (length(pRight) - 0.60) * 0.72;
  float bean = smin(dLeft, dRight, 0.42);

  // Subtle concave liquid dimple on the upper-left neck (creates the signature curved mirror crease!)
  float waistCut = length((b - vec3(-0.08, 0.62, 0.24)) / vec3(0.75, 0.52, 0.72)) - 0.42;
  bean = smax(bean, -waistCut, 0.16);

  // Micro-organic breathing + pronounced liquid mercury ripple waves on merge/tap
  float micro = sin(b.x * 4.2 + uTime * 1.6) * 0.009
              + cos(b.y * 4.6 - uTime * 1.3) * 0.008;
  if (uRipple > 0.001) {
    float dist = length(b.xy - vec2(0.0, -0.15));
    micro += sin(dist * 15.0 - uTime * 18.0) * 0.048 * uRipple;
  }
  float mainOrb = (bean + micro) * scale;

  // Incoming liquid mercury droplet rising from below, stretching a mirror-chrome neck & blending in!
  if (uMerge > 0.001 && uMerge < 0.995) {
    float t = clamp(uMerge, 0.0, 1.0);
    float pull = t * t * (3.0 - 2.0 * t);
    float dropY = mix(-1.36, -0.14, pull);
    float dropX = mix(0.0, -0.04, pull) + sin(t * 3.14159) * 0.10;
    float dropR = mix(0.20, 0.27, sin(t * 3.14159)) * (1.0 - smoothstep(0.76, 1.0, t) * 0.52);

    vec3 dp = p - vec3(dropX, dropY, 0.16 * (1.0 - pull));
    dp.y /= (1.0 + 0.46 * sin(t * 3.14159));
    float droplet = length(dp) - dropR;

    float k = 0.36 + 0.28 * smoothstep(0.20, 0.80, t);
    return smin(mainOrb, droplet, k);
  }

  return mainOrb;
}

vec3 calcNormal(vec3 p) {
  const float e = 0.0018;
  vec2 h = vec2(e, -e);
  return normalize(
    h.xyy * mapScene(p + h.xyy) +
    h.yyx * mapScene(p + h.yyx) +
    h.yxy * mapScene(p + h.yxy) +
    h.xxx * mapScene(p + h.xxx)
  );
}

// Pure mirror-chrome photography studio dome (neutral platinum silver + crisp jet-black bands).
// Matches the exact high-contrast softbox bands in the Liquid Mercury reference photo!
vec3 mercuryStudioEnv(vec3 r, float isDark) {
  // Jet-black studio room base with subtle slate gradient (brighter floor bounce in Light mode)
  vec3 col = isDark > 0.5 ? vec3(0.03, 0.035, 0.045) : vec3(0.11, 0.125, 0.15);

  // 1. Overhead curved white-silver softbox strip (creates the gleaming bright top-left-to-top-right ridge)
  vec3 topDir = normalize(vec3(-0.22, 0.88, 0.42));
  float topStrip = smoothstep(0.56, 0.95, dot(r, topDir));
  col += vec3(1.18, 1.20, 1.24) * topStrip * 1.05;

  // 2. Broad front-center diffused circular softbox (creates the silky glowing platinum belly pillow)
  vec3 frontDir = normalize(vec3(0.08, -0.06, 0.99));
  float frontSoftbox = smoothstep(0.42, 0.94, dot(r, frontDir));
  col += vec3(0.84, 0.87, 0.91) * frontSoftbox * (isDark > 0.5 ? 0.92 : 1.04);

  // 3. Secondary upper-left rim strip light (traces the concave waist curve in crisp white silver)
  vec3 leftStripDir = normalize(vec3(-0.82, 0.42, 0.38));
  float leftStrip = smoothstep(0.66, 0.96, dot(r, leftStripDir));
  col += vec3(0.95, 0.97, 1.00) * leftStrip * 0.78;

  // 4. Lower-left studio bounce card (creates the crisp silver rim hugging the bottom curve)
  vec3 lowLeftDir = normalize(vec3(-0.52, -0.76, 0.39));
  float lowLeft = smoothstep(0.55, 0.93, dot(r, lowLeftDir));
  col += vec3(0.76, 0.80, 0.86) * lowLeft * (isDark > 0.5 ? 0.78 : 0.95);

  // 5. Lower-right soft silver fill
  vec3 lowRightDir = normalize(vec3(0.68, -0.56, 0.46));
  float lowRight = smoothstep(0.58, 0.94, dot(r, lowRightDir));
  col += vec3(0.68, 0.72, 0.78) * lowRight * 0.65;

  // 6. Signature mirror-black dark studio baffle ring around r.y ~ -0.22 (gives liquid mercury its liquid depth!)
  float darkBaffle = exp(-pow((r.y + 0.26 - r.x * 0.18) * 6.4, 2.0));
  col *= (1.0 - darkBaffle * (isDark > 0.5 ? 0.84 : 0.68));

  // Second subtle dark mirror crease near upper horizon
  float upperCrease = exp(-pow((r.y - 0.36 + r.x * 0.22) * 8.5, 2.0));
  col *= (1.0 - upperCrease * (isDark > 0.5 ? 0.62 : 0.46));

  return col;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 uv = (fragCoord - 0.5 * uSize) / min(uSize.x, uSize.y);
  uv.y = -uv.y;

  vec3 ro = vec3(0.0, 0.0, 2.90);
  vec3 rd = normalize(vec3(uv * 1.10, -1.0));

  float t = 0.0;
  bool hit = false;
  for (int i = 0; i < 56; i++) {
    vec3 p = ro + rd * t;
    float d = mapScene(p);
    if (d < 0.0016) {
      hit = true;
      break;
    }
    if (t > 5.8) break;
    t += d;
  }

  if (!hit) {
    fragColor = vec4(0.0);
    return;
  }

  vec3 pos = ro + rd * t;
  vec3 n = calcNormal(pos);
  vec3 v = -rd;
  vec3 r = reflect(rd, n);

  // Pure neutral mirror mercury reflection
  vec3 metal = mercuryStudioEnv(r, uIsDark);

  // Subtle neutral platinum Fresnel sheen all around the edge
  float ndv = max(dot(n, v), 0.0);
  float fresnel = pow(1.0 - ndv, 3.0);
  metal = mix(metal, vec3(0.92, 0.95, 0.99), fresnel * 0.38);

  // Signature razor-thin ice-blue chromatic edge flare ONLY on the rightmost rim (just like reference!)
  float rightEdge = smoothstep(0.42, 0.92, n.x) * pow(1.0 - ndv, 2.4);
  metal += vec3(0.58, 0.78, 1.00) * rightEdge * (0.72 + 0.35 * uRipple);

  // Sharp overhead studio specular pin-glint
  vec3 lDir = normalize(vec3(0.18, 0.78, 0.60));
  vec3 hVec = normalize(lDir + v);
  float spec = pow(max(dot(n, hVec), 0.0), 84.0);
  metal += vec3(1.0) * spec * 0.85;

  // Silky filmic curve preserving deep mirror blacks & gleaming whites
  metal = metal / (1.0 + metal * 0.16);

  // Crisp anti-aliased edge
  float edgeAA = smoothstep(0.0, 0.13, ndv);
  fragColor = vec4(metal * edgeAA, edgeAA);
}
