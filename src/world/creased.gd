extends RefCounted
class_name Creased

## Creased - a printed sheet folded upright into panels, standing on two leaves hinged along a line: a greeting card's inside, a
## pop-up book's piece, a folding screen on a floor (two leaves lying flat). As the leaves close its creases lean over together
## ([method crease]) until it lies flat between them.
##
## A card is said by its creases (shares across its picture) and the way each panel turns from square to the hinge's line ([method
## feet]); [method made] is one standing nowhere yet, and [method stood] stands it on its [Leaves] - each frame, where they move:
## the renderer works every corner. What of it falls behind either leaf is cut away, each leaf as its paper lies, rolled at the
## hinge where it is one of a book ([LeafLine]). Its back is blank, lit by what comes round it ([PaperLight]).
##
## The leaves' space: the hinge along z, each leaf running out from it across x, up their side.
##
## Test: tests/world/creased_unit.gd, tests/format/popup_light_check.gd (pixels, a real renderer).

## The most panels a card has.
const MOST := 11

const SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
""" + LeafLine.GLSL + """
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 uv_rect = vec4(0.0, 0.0, 1.0, 1.0);
// each crease's foot: (its distance from the hinge along its leaf, where along the hinge, which leaf: -1 left, 1 right)
uniform vec3 foot[12];
uniform vec3 leaf_l;
uniform vec3 leaf_r;
uniform vec3 org_l;
uniform vec3 org_r;
// where each leaf meets the hinge, and how it rolls from there onto its flat ([LeafLine]), as seen from the face the card stands on
uniform vec3 start_l;
uniform vec3 start_r;
uniform vec4 roll_l;
uniform vec4 roll_r;
uniform vec3 crease;
// how far behind a leaf a card may stand before it is cut away (the leaves' units): its foot sits on the leaf, a hair either side -
// seen from the leaf's own side, where the leaf hides the rest. Seen from its other side (through a leaf lifted) it is cut a hair
// short of the leaf, or what lies folded along it shows on its far face.
const float BEHIND = 0.004;
const float SHORT = 0.0005;
uniform float height = 0.4;
uniform float whole = 0.0;
uniform vec3 card : source_color = vec3(0.92, 0.9, 0.85);
// how much of the light on one side of the card comes through to the other ([PaperLight])
uniform float through = 0.0;
const float SHEEN = 0.1;
varying float seen_back;
// (nothing printed here keeps its hue from the light, [PaperLight])
varying float own_hue;
// where this vertex is in the leaves' own space, for the fragment to keep to their side, and where the eye is in it
varying vec3 own_pos;
varying vec3 own_eye;

vec3 base_of(int i) {
	vec3 f = foot[i];
	return f.z < 0.0 ? org_l + leaf_l * f.x + vec3(0.0, 0.0, f.y) : org_r + leaf_r * f.x + vec3(0.0, 0.0, f.y);
}

// UV across the whole picture; UV2 = (this vertex's crease, the other crease of its panel), so a panel is lit by its own
// normal and the creases stay sharp.
void vertex() {
	int i = int(UV2.x + 0.5);
	int j = int(UV2.y + 0.5);
	VERTEX = base_of(i) + (1.0 - UV.y) * height * crease;
	NORMAL = normalize(cross(base_of(max(i, j)) - base_of(min(i, j)), crease));
	own_pos = VERTEX;
	own_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	// a card stands in the wedge between the two leaves: what of it falls behind either (under one lying flat, through one lifted) is
	// never seen. Each is its paper as it lies, rolled at the hinge (a board: nothing bent, so the side asked of it may be its back).
	vec3 up_l = normalize(cross(leaf_l, vec3(0.0, 0.0, 1.0)));
	vec3 up_r = normalize(cross(vec3(0.0, 0.0, 1.0), leaf_r));
	float least_l = dot(own_eye - org_l, up_l) > 0.0 ? -BEHIND : SHORT;
	float least_r = dot(own_eye - org_r, up_r) > 0.0 ? -BEHIND : SHORT;
	if (off_roll((own_pos - start_l).xy, leaf_l.xy, up_l.xy, roll_l, 0.0) < least_l
			|| off_roll((own_pos - start_r).xy, leaf_r.xy, up_r.xy, roll_r, 0.0) < least_r) {
		discard;
	}
	vec4 c = texture(tex, mix(uv_rect.xy, uv_rect.zw, UV));
	bool front = dot(NORMAL, VIEW) > 0.0;
	if (!front) {
		NORMAL = -NORMAL;
	}
	ALBEDO = front ? c.rgb : card;
	ALPHA = whole > 0.5 ? 1.0 : c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.88;
	SPECULAR = SHEEN;
	// what comes through the card from its other side by the angle it falls at
	BACKLIGHT = ALBEDO * through;
	seen_back = 1.0;
	own_hue = 0.0;
}
""" + PaperLight.GLSL

## The two leaves a card stands on: each its direction out from the hinge, a point of its flat, where it meets the hinge and how
## it rolls from there ([LeafLine]'s roll; all nought: flat from the hinge). Made so, they lie open on a floor.
class Leaves extends RefCounted:
	var left := Vector3.LEFT
	var right := Vector3.RIGHT
	var left_at := Vector3.ZERO
	var right_at := Vector3.ZERO
	var left_from := Vector3.ZERO
	var right_from := Vector3.ZERO
	var left_roll := Vector4.ZERO
	var right_roll := Vector4.ZERO


static var _shader: Shader
static var _meshes := {}         # a card's creases -> its panels
static var _lock := Mutex.new()


## The direction every crease of a card leans, its leaves lying [param left] and [param right] (directions from the hinge across
## each, square to it): a V-fold's, whose feet run back from the hinge at [param fold_deg] to it - square to both feet, on the
## side the leaves face. ZERO where the leaves are closed and everything lies flat between them.
static func crease(left: Vector3, right: Vector3, fold_deg: float) -> Vector3:
	var l := left.normalized()
	var r := right.normalized()
	if l.dot(r) > 0.995:
		return Vector3.ZERO
	var s := sin(deg_to_rad(fold_deg))
	var k := cos(deg_to_rad(fold_deg))
	var c := (l * s - Vector3(0.0, 0.0, k)).cross(r * s - Vector3(0.0, 0.0, k))
	if c.length() < 1e-4:
		return Vector3.ZERO
	var up := l.cross(Vector3(0.0, 0.0, 1.0)) + Vector3(0.0, 0.0, 1.0).cross(r)
	return (c if c.dot(up) >= 0.0 else -c).normalized()


## Where the creases of a card 1 tall and [param aspect] wide stand from the crease [param at] (across x, along the hinge z):
## [param u] its creases ([method panels]), [param turns] how far each panel turns from square to the hinge (degrees; one left
## out, 0), all of them [param turned] more.
static func feet(u: PackedFloat32Array, turns: Array, at: int, turned: float, aspect: float) -> PackedVector2Array:
	var n := u.size() - 1
	var out := PackedVector2Array()
	out.resize(n + 1)
	out[at] = Vector2.ZERO
	for i in range(at, n):
		var th := deg_to_rad((float(turns[i]) if i < turns.size() else 0.0) + turned)
		out[i + 1] = out[i] + Vector2(cos(th), -sin(th)) * (u[i + 1] - u[i]) * aspect
	for i in range(at - 1, -1, -1):
		var th := deg_to_rad((float(turns[i]) if i < turns.size() else 0.0) + turned)
		out[i] = out[i + 1] - Vector2(cos(th), -sin(th)) * (u[i + 1] - u[i]) * aspect
	return out


## The creases of a card folded at [param folds] (shares across it, in order; past [constant MOST] panels left out), its edges
## with them.
static func creases(folds: Array) -> PackedFloat32Array:
	var u := PackedFloat32Array([0.0])
	for f: Variant in folds.slice(0, MOST - 1):
		u.append(clampf(float(f), u[u.size() - 1], 1.0))
	u.append(1.0)
	return u


## A card creased at [param u] (shares of its width, its two edges with them) as quads, one a panel, each vertex told its crease
## and its panel's other (UV2).
static func panels(u: PackedFloat32Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in u.size() - 1:
		var b := v.size()
		for c: Variant in [[i, i + 1, 0.0], [i + 1, i, 0.0], [i, i + 1, 1.0], [i + 1, i, 1.0]]:
			var at := int(c[0])
			v.append(Vector3(u[at], 1.0 - float(c[2]), 0.0))
			uv.append(Vector2(u[at], float(c[2])))
			uv2.append(Vector2(float(c[0]), float(c[1])))
		idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


## A card standing nowhere yet: its back [param back], passing [param through] of the light on one side to the other.
static func made(back: Color, through := 0.0) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = shader()
	mat.set_shader_parameter("card", back)
	mat.set_shader_parameter("through", through)
	var m := MeshInstance3D.new()
	m.material_override = mat
	m.mesh = panels(PackedFloat32Array([0.0, 0.5, 1.0]))
	# (given a new shape wherever it is stood: it casts its own shadow, never a twin cut once from a shape it no longer has)
	m.set_meta("shadow_own", true)
	return m


static func shader() -> Shader:
	_lock.lock()
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var sh := _shader
	_lock.unlock()
	return sh


## Card [param m] ([method made]) showing [param picture]'s [param uv] (shares of it; [param whole]: its clear parts plain),
## creased at [param u], its creases' feet [param at] (across from the hinge, along it), [param tall], leaning along [param lean]
## ([method crease]) on [param leaves].
static func stood(m: MeshInstance3D, picture: Texture2D, uv: Rect2, whole: bool, u: PackedFloat32Array, at: PackedVector2Array,
		tall: float, lean: Vector3, leaves: Leaves) -> void:
	_lock.lock()
	var key := str(u)
	if not _meshes.has(key):
		if _meshes.size() >= 64:
			_meshes.clear()
		_meshes[key] = panels(u)
	m.mesh = _meshes[key]
	_lock.unlock()
	var foot := PackedVector3Array()
	for p in at:
		foot.append(Vector3(absf(p.x), p.y, -1.0 if p.x < -1e-5 else 1.0))
	while foot.size() < MOST + 1:
		foot.append(Vector3.ZERO)
	var mat := m.material_override as ShaderMaterial
	mat.set_shader_parameter("tex", picture)
	mat.set_shader_parameter("uv_rect", Vector4(uv.position.x, uv.position.y, uv.end.x, uv.end.y))
	mat.set_shader_parameter("whole", 1.0 if whole else 0.0)
	mat.set_shader_parameter("foot", foot)
	mat.set_shader_parameter("height", tall)
	mat.set_shader_parameter("crease", lean)
	mat.set_shader_parameter("leaf_l", leaves.left.normalized())
	mat.set_shader_parameter("leaf_r", leaves.right.normalized())
	mat.set_shader_parameter("org_l", leaves.left_at)
	mat.set_shader_parameter("org_r", leaves.right_at)
	mat.set_shader_parameter("start_l", leaves.left_from)
	mat.set_shader_parameter("start_r", leaves.right_from)
	mat.set_shader_parameter("roll_l", leaves.left_roll)
	mat.set_shader_parameter("roll_r", leaves.right_roll)
