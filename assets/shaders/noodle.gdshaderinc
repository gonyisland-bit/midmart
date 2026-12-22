// A straight tube bent along a curve p0 -> p1 -> p2: arms and legs. UV.x = place along the curve.
uniform vec3 p0;
uniform vec3 p1;
uniform vec3 p2;

void bend(inout vec3 v, inout vec3 n, float t, float grow) {
	vec3 c = mix(mix(p0, p1, t), mix(p1, p2, t), t);
	vec3 along = normalize(mix(p1 - p0, p2 - p1, t) + vec3(0.0001));
	vec3 side = normalize(cross(along, vec3(0.02, 0.0, 1.0)));
	vec3 up = cross(side, along);
	n = side * n.x + along * n.y + up * n.z;
	v = c + side * v.x + along * v.y + up * v.z + n * grow;
}
