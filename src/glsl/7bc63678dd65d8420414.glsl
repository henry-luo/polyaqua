const float PI=3.14159265;
flat out float opacity;out float lengthM;
vec3 rotateBody(vec3 p){return p+2.*cross(heading.xyz,cross(heading.xyz,p)+heading.w*p);}
out vec3 vWorld, vView, vNormal, vColor;
out vec2 vUv;
out float vPart;
out vec4 vFin;
flat out float vTint;
// fish-geometry.js PART: body 0, caudal 1, dorsal 2, anal 3 (pectoral 4,
// pelvic 5, eye 6, mouth 7)
const float NOSE = .45, BODY = .84, WAVELENGTH = .95;

bool is_part(float k) { return abs(part - k) < .5; }

void main() {
    opacity=motor.w;lengthM=anchor.w;
    vec4 animal=anchor;
    vec3 f=rotateBody(vec3(1.,0.,0.)),side=rotateBody(vec3(0.,0.,1.)),dorsal=rotateBody(vec3(0.,1.,0.));
    vec4 drive=vec4(motor.x,clamp((motor.y-.67)*.86,0.,1.),motor.z*.3,motor.x*1.43);
    vec3 p = position, n = normal;
    float thrust = clamp(drive.y, 0., 1.), breath = drive.w * .45 + animal.w*117. * 2.4;
    // Gill covers flare and the mouth opens as the fish ventilates.
    if (is_part(0.)) {
        float across = (uv.x - .27) / .05;
        float gill = exp(-across * across) * smoothstep(.15, .35, uv.y) * (1. - smoothstep(.65, .85, uv.y));
        float jaw = (1. - smoothstep(0., .07, uv.x)) * (1. - smoothstep(.35, .48, uv.y));
        float pump = sin(breath) * .5 + .5;
        p.z += sign(p.z) * gill * pump * .004;
        p.y -= jaw * pump * .004;
    }
    // Median fins lower as the body-caudal stroke takes over.
    if (is_part(2.) || is_part(3.)) p = finAnchor + (p - finAnchor) * (thrust * -.35 + 1.);
    if (finMotion.x != 0.) {
        // Labriform stroke: row about the shoulder on the power stroke,
        // feather on recovery; lag across the membrane curves the trailing
        // edge. In a burst the pectorals fold back against the flank.
        float paddle = thrust * -.75 + 1.;
        float stroke = drive.w - finMotion.y * .8 + finMotion.x * drive.z * .95;
        float yaw = (sin(stroke) * (SPECIES == 1 ? .72 : .48) * paddle - thrust * .75) * finMotion.x;
        float roll = (cos(stroke) * (SPECIES == 1 ? .49 : .34) * paddle + .1) * finMotion.x;
        float cy = cos(yaw), sy = sin(yaw), cr = cos(roll), sr = sin(roll);
        vec3 v = p - finAnchor;
        float x = cy * v.x + sy * v.z, z = cy * v.z - sy * v.x;
        p = finAnchor + vec3(x, cr * v.y - sr * z, sr * v.y + cr * z);
        x = cy * n.x + sy * n.z;
        z = cy * n.z - sy * n.x;
        n = vec3(x, cr * n.y - sr * z, sr * n.y + cr * z);
    }
    // Travelling wave h(s,t) = A e(s) sin(phase - k s) with
    // e(s) = .2 - .8 s + 1.6 s^2 (1 at the caudal base), plus the turn.
    // The caudal fin continues the wave and its rays trail behind.
    float s = max((NOSE - p.x) / BODY, 0.), k = 2. * PI / WAVELENGTH;
    float amplitude = thrust * .088 + .008, curvature = drive.z * .19;
    float phase = drive.x - s * k - (is_part(1.) ? finMotion.y * .55 : 0.);
    float envelope = (s * 1.6 - .8) * s + .2, growth = s * 3.2 - .8;
    float lateral = amplitude * envelope * sin(phase) + curvature * s * s;
    float slope = (amplitude * (growth * sin(phase) - envelope * k * cos(phase)) + curvature * s * 2.) / -BODY;
    // Rotate each cross-section about the bent centreline.
    float cosine = inversesqrt(slope * slope + 1.), sine = slope * cosine;
    p.x -= p.z * sine;
    p.z = p.z * cosine + lateral;
    float nx = n.x * cosine - n.z * sine;
    n.z = n.x * sine + n.z * cosine;
    n.x = nx;
    vec3 world_normal = normalize(f * n.x + dorsal * n.y + side * n.z);
    vec4 world = model_matrix * vec4(animal.xyz + (f * p.x + dorsal * p.y + side * p.z) * animal.w, 1.);
    vec4 view = view_matrix * world;
    vWorld = world.xyz;
    vView = view.xyz;
    vNormal = mat3(view_matrix) * normalize(mat3(model_matrix) * world_normal);
    vColor = skinColor;
    vUv = uv;
    vPart = part;
    vFin = finMotion;
    vTint = fract(animal.w*117. * 1.618);
    gl_Position = projection_matrix * view;
}
