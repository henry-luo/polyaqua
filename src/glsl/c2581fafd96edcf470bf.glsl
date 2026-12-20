const float PI=3.14159265;
// MaterialX noise as three.js builds it (src/nodes/materialx/lib/mx_noise.js
// at the source's pinned revision): Bob Jenkins' lookup3 final mix of a
// lattice cell's integer coordinates, which gives the cell noise
// (mx_cell_noise_float(vec2)) and hashes the corners of the Perlin gradient
// noise (mx_noise_float() of a 2D or 3D point, about [-1, 1], amplitude 1 and
// pivot 0 as seafloor.js calls it).
uint rotl32(uint x, int k) { return (x << k) | (x >> (32 - k)); }
uint mx_bjfinal(uint a, uint b, uint c) {
    c ^= b; c -= rotl32(b, 14);
    a ^= c; a -= rotl32(c, 11);
    b ^= a; b -= rotl32(a, 25);
    c ^= b; c -= rotl32(b, 16);
    a ^= c; a -= rotl32(c, 4);
    b ^= a; b -= rotl32(a, 14);
    c ^= b; c -= rotl32(b, 24);
    return c;
}
// mx_hash_int(): lookup3 seeded with the key's length (2 or 3 words)
uint mx_hash_int(int x, int y) {
    uint seed = 0xdeadbeefu + (2u << 2u) + 13u;
    return mx_bjfinal(seed + uint(x), seed + uint(y), seed);
}
uint mx_hash_int(int x, int y, int z) {
    uint seed = 0xdeadbeefu + (3u << 2u) + 13u;
    return mx_bjfinal(seed + uint(x), seed + uint(y), seed + uint(z));
}
// mx_cell_noise_float(vec2): the cell's hash in [0, 1]
float cell_noise(vec2 p) { return float(mx_hash_int(int(floor(p.x)), int(floor(p.y)))) / float(0xffffffffu); }
flat in float opacity;in float lengthM;
uniform vec3 uBack, uFlank, uBelly, uFin, uFinEdge, uClear;
uniform float uScaleEdge, uRays[5];
in vec3 vWorld, vView, vNormal, vColor;
in vec2 vUv;
in float vPart;
in vec4 vFin;
flat in float vTint;
const bool WRASSE = SPECIES == 1, GARIBALDI = SPECIES == 2;

float is_part(float k) { return abs(vPart - k) < .5 ? 1. : 0.; }
float squared(float x) { return x * x; }

void main() {
    float u = vUv.x, h = vUv.y;
    float body = vPart < .5 ? 1. : 0., eye = vPart > 5.5 ? 1. : 0., fin = 1. - body - eye;

    // Overlapping scales in offset rows; each scale's exposed posterior
    // margin is a darker ridge.
    const float ALONG = WRASSE ? 34. : 33., ACROSS = WRASSE ? 14. : 15.;
    float sy = h * ACROSS, row = floor(sy), sx = u * ALONG + mod(row, 2.) * .5, cell = floor(sx);
    vec2 local = vec2(fract(sx) - .18, (fract(sy) - .5) * (ALONG / ACROSS * .62));
    float radius = length(local), detail = 1. - smoothstep(.28, .65, max(fwidth(u * ALONG), fwidth(sy)));
    float margin = smoothstep(.62, .78, radius) * (1. - smoothstep(.8, .92, radius));
    float random = cell_noise(vec2(cell, row));
    // The gill cover's free edge sweeps back below the eye; the head ahead
    // of it carries no scales.
    float gill = .255 + sin((h - .15) * (PI / .75)) * .04;
    float gill_mask = smoothstep(.14, .26, h) * (1. - smoothstep(.74, .88, h));
    float seam = exp(-squared((u - gill) / .006)) * gill_mask;
    float scaled = smoothstep(gill + .005, gill + .035, u) * (1. - smoothstep(.97, 1., u)) * detail;
    float lateral_line = exp(-squared((h - ((WRASSE ? .7 : .78) - u * (WRASSE ? .06 : .12))) / .01)) * smoothstep(.28, .32, u) *
                         (1. - smoothstep(WRASSE ? .92 : .68, WRASSE ? .95 : .72, u));

    vec3 base = mix(uBelly, uFlank, smoothstep(.1, .46, h));
    base = mix(base, uBack, smoothstep(.56, .94, h));
    float pigment = 1. - margin * scaled * (1. - uScaleEdge) + (random - .5) * .06 * scaled * smoothstep(.15, .45, h) - seam * .35 -
                    lateral_line * (1. - smoothstep(.05, .18, abs(fract(sx) - .5))) * .3 * detail;
    if (WRASSE) {
        // Black blotch across the caudal base, carried onto the fin.
        float blotch = exp(-(squared(squared((u - .965) / .05)) + squared(squared((h - .5) / .34))));
        pigment *= 1. - blotch * .92;
    } else if (!GARIBALDI) {
        // Scattered black spots on the hind body; a dusky pectoral base.
        float spot = (random > .8 ? 1. : 0.) * smoothstep(.5, .66, u) * smoothstep(.22, .4, h) * (1. - smoothstep(.18, .4, radius)) * scaled;
        float axil = 1. - smoothstep(.4, 1., length(vec2((u - .29) / .035, (h - .5) / .07)));
        pigment *= 1. - spot * .85 - axil * .45;
    }
    vec3 skin = base * pigment;

    // Fins: opaque rays and clear membrane between them, a darker margin.
    float count = is_part(1.) * uRays[0] + is_part(2.) * uRays[1] + is_part(3.) * uRays[2] + is_part(4.) * uRays[3] + is_part(5.) * uRays[4];
    float ray_coord = u * count, ray_detail = 1. - smoothstep(.35, .8, fwidth(ray_coord));
    float ray = pow(cos(ray_coord * 2. * PI) * .5 + .5, 6.) * ray_detail + .18 * (1. - ray_detail);
    float edge = smoothstep(WRASSE ? .78 : .7, 1., h);
    float clear_fin = is_part(4.) + is_part(5.) * (WRASSE ? .6 : .3);
    vec3 membrane = mix(mix(uFin, uFinEdge, edge), uClear, clear_fin * .8);
    if (WRASSE) {
        float tail = is_part(1.) * (1. - smoothstep(.05, .4, h)) * (1. - smoothstep(.2, .42, abs(u - .5)));
        membrane *= 1. - tail * .9;
    } else if (!GARIBALDI) {
        float fin_spots = (cell_noise(vec2(floor(u * 9.), floor(h * 5.))) > .72 ? 1. : 0.) *
                          (is_part(2.) * smoothstep(.55, .62, u) + is_part(1.) * .6) * ray_detail;
        membrane *= 1. - fin_spots * .6;
    }
    // Clear membrane shows the water behind it (the emissive term) more than it reflects.
    vec3 fin_color = membrane * (1. - ray * .35 + .18) * (1. - clear_fin * .45);
    // How much background light shows through: clear pectorals most.
    float clarity = fin * (1. - ray) * (clear_fin * .55 + .25) * smoothstep(.05, .25, h) * (GARIBALDI ? .35 : 1.);
    vec3 color = mix(skin, fin_color, fin) * mix(vec3(.9, .95, 1.05), vec3(1.08, 1.02, .94), vTint) * (1. - eye) + eye;
    // Wet mucus over scales: glossy flanks with ventral silvering; the dark,
    // countershaded back reflects little of the bright surface overhead.
    float backward = smoothstep(.6, .92, h);
    float rough = vFin.w + margin * scaled * .12 - body * .06 + body * backward * .32;
    float metal = body * (.03 + (1. - smoothstep(.1, .45, h)) * (WRASSE ? .1 : .18) + scaled * (1. - smoothstep(.2, .7, radius)) * .04) *
                  (1. - backward);
    // Relief: scale ridges, the gill-cover step and fin rays. Perturb the
    // normal with the surface gradient of this height (no tangent frame).
    float height = body * (margin * scaled - seam * .8 + smoothstep(gill - .01, gill + .004, u) * gill_mask * .6) + fin * (ray * .7);
    float relief = lengthM * height * (WRASSE ? .00022 : .00032);
    float facing = gl_FrontFacing ? 1. : -1.;
    vec3 geometry_normal = normalize(vNormal) * facing;
    vec3 dpdx = dFdx(vView), dpdy = dFdy(vView);
    vec3 r1 = cross(dpdy, geometry_normal), r2 = cross(geometry_normal, dpdx);
    float det = dot(dpdx, r1) * facing;
    vec3 gradient = (r1 * dFdx(relief) + r2 * dFdy(relief)) * sign(det);
    vec3 n = normalize(abs(det) * geometry_normal - gradient);

    // MeshStandardNodeMaterial: the vertex colour tints the base colour;
    // metalness turns diffuse into a tinted specular (F0 .04 to the colour).
    vec3 albedo = color * vColor;
    if(opacity<.01)discard;
    vec3 v=normalize(-vView),sun=normalize(mat3(view_matrix)*scene_sun);
    vec3 halfway=normalize(v+sun);
    float grazing=pow(1.-max(0.,dot(n,v)),4.);
    float shine=pow(max(dot(halfway,n),0.),mix(150.,16.,rough));
    float up=(transpose(mat3(view_matrix))*n).y;
    float transmission=fin*max(-dot(n,sun),0.)*vFin.z;
    vec3 c=albedo*(.68+.19*up+.91*max(0.,dot(n,sun))+.42*transmission);
    c+=mix(vec3(.16),albedo,metal)*shine+vec3(.12,.19,.23)*grazing*(.4+metal);
    if(eye>.5)c+=vec3(.82,.95,1.)*pow(max(0.,dot(n,normalize(vec3(.32,.65,.9)))),65.);
    float alpha=opacity*(1.-.68*clarity);
    fragment_color=vec4(c*alpha,alpha);
}