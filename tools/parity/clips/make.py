"""The clips tools/parity/probes/animation_clips.luau plays, made for the tests: writes `<id>.rbxmx` for each into the folder
given (tools/parity/clips). Run it after changing a clip, from the checkout:

    python -I tools/parity/clips/make.py tools/parity/clips

r-engine serves the folder to every parity run (`--animations`, run.mjs, tests/parity.rs); the capture serves it offline as the
asset delivery's answers for these ids (capture_sim.py), as a running game refuses RegisterKeyframeSequence. A clip poses the
joint "Arm" under "Root" (a Pose "Root" of weight 0 holding a Pose "Arm"; for a CurveAnimation a Folder "Root" holding a Folder
"Arm"). Ids are 7000000000000001 up: below 2^53, far above Roblox's own.
"""
import base64
import math
import struct
import sys
from pathlib import Path

BASE = 7000000000000000

LINEAR, CONSTANT, ELASTIC, CUBIC, BOUNCE = 0, 1, 2, 3, 4
IN, OUT, INOUT = 0, 1, 2


def esc(text):
	return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


class Writer:
	def __init__(self):
		self.ref = 0
		self.out = []

	def item(self, cls, props, children=(), depth=1):
		tab = "\t" * depth
		self.out.append(f'{tab}<Item class="{cls}" referent="RBX{self.ref}">')
		self.ref += 1
		self.out.append(f"{tab}\t<Properties>")
		for line in props:
			self.out.append(f"{tab}\t\t{line}")
		self.out.append(f"{tab}\t</Properties>")
		for child in children:
			child(self, depth + 1)
		self.out.append(f"{tab}</Item>")

	def text(self):
		return '<roblox version="4">\n' + "\n".join(self.out) + "\n</roblox>\n"


def s(name, value):
	return f'<string name="{name}">{esc(value)}</string>'


def f(name, value):
	return f'<float name="{name}">{float(value)!r}</float>'.replace("inf", "INF")


def d(name, value):
	return f'<double name="{name}">{float(value)!r}</double>'


def b(name, value):
	return f'<bool name="{name}">{"true" if value else "false"}</bool>'


def tok(name, value):
	return f'<token name="{name}">{int(value)}</token>'


def cf(name, pos=(0, 0, 0), axis=(0, 0, 1), angle=0.0):
	x, y, z = axis
	n = math.sqrt(x * x + y * y + z * z)
	x, y, z = x / n, y / n, z / n
	c, si = math.cos(angle), math.sin(angle)
	t = 1 - c
	r = [
		[t * x * x + c, t * x * y - si * z, t * x * z + si * y],
		[t * x * y + si * z, t * y * y + c, t * y * z - si * x],
		[t * x * z - si * y, t * y * z + si * x, t * z * z + c],
	]
	parts = "".join(f"<{k}>{v!r}</{k}>" for k, v in zip(("X", "Y", "Z"), map(float, pos)))
	parts += "".join(f"<R{i}{j}>{r[i][j]!r}</R{i}{j}>" for i in range(3) for j in range(3))
	return f'<CoordinateFrame name="{name}">{parts}</CoordinateFrame>'


def pose(name, weight=1, pos=(0, 0, 0), angle=0.0, axis=(0, 0, 1), style=LINEAR, direction=IN, children=()):
	def make(w, depth):
		w.item("Pose", [s("Name", name), cf("CFrame", pos, axis, angle), f("Weight", weight), tok("EasingStyle", style),
			tok("EasingDirection", direction)], children, depth)
	return make


def number_pose(name, value, weight=1, style=LINEAR, direction=IN):
	def make(w, depth):
		w.item("NumberPose", [s("Name", name), d("Value", value), f("Weight", weight), tok("EasingStyle", style),
			tok("EasingDirection", direction)], (), depth)
	return make


def folder(name, children=()):
	def make(w, depth):
		w.item("Folder", [s("Name", name)], children, depth)
	return make


def marker(name, value):
	def make(w, depth):
		w.item("KeyframeMarker", [s("Name", name), s("Value", value)], (), depth)
	return make


def keyframe(name, time, arm=None, extra=()):
	"""A Keyframe at `time` whose Root Pose (weight 0) holds `arm` (a pose(...) maker) when given."""
	children = [pose("Root", 0, children=[arm] if arm else [])] + list(extra)
	def make(w, depth):
		w.item("Keyframe", [s("Name", name), f("Time", time)], children, depth)
	return make


def sequence(name, keyframes, loop=False, priority=2):
	w = Writer()
	w.item("KeyframeSequence", [s("Name", name), b("Loop", loop), tok("Priority", priority)], keyframes)
	return w.text()


def float_keys(keys):
	"""FloatCurve's ValuesAndTimes (r-engine curve.rs): keys are (time s, value, mode 0 Constant 1 Linear 2 Cubic)."""
	out = struct.pack("<II", 2, len(keys))
	for _, value, mode in keys:
		out += struct.pack("<BBfff", mode, 0, value, 0.0, 0.0)
	out += struct.pack("<II", 1, len(keys))
	for time, _, _ in keys:
		out += struct.pack("<i", round(time * 2400))
	return base64.b64encode(out).decode()


def float_curve(name, keys):
	def make(w, depth):
		w.item("FloatCurve", [s("Name", name), f'<BinaryString name="ValuesAndTimes"><![CDATA[{float_keys(keys)}]]></BinaryString>'], (), depth)
	return make


def vector3_curve(name, x=None, y=None, z=None):
	children = [float_curve(axis, keys) for axis, keys in (("X", x), ("Y", y), ("Z", z)) if keys is not None]
	def make(w, depth):
		w.item("Vector3Curve", [s("Name", name)], children, depth)
	return make


def curve_animation(name, children, loop=False, priority=2):
	w = Writer()
	w.item("CurveAnimation", [s("Name", name), b("Loop", loop), tok("Priority", priority)], children)
	return w.text()


CLIPS = {}


def clip(n):
	def add(make):
		CLIPS[BASE + n] = make
		return make
	return add


# --- the packed form: an evenly keyed Linear sequence, a joint 1000 studs out (registered ones are packed: notes "A sequence
# track's poses")
def armk(y, angle):
	return pose("Arm", 1, (1000, y, 0), angle, (0, 1, 0))


@clip(1)
def even():
	return sequence("Even", [keyframe("K0", 0, armk(4, 0.7)), keyframe("K1", 1, armk(2, 0.3)), keyframe("K2", 2, armk(4, 0.7))])


@clip(2)
def uneven():
	return sequence("Uneven", [keyframe("K0", 0, armk(4, 0.7)), keyframe("K1", 1, armk(2, 0.3)), keyframe("K2", 2.2, armk(4, 0.7))])


@clip(3)
def even_number_poses():
	def k(name, t, y, angle, jaw, style):
		return keyframe(name, t, pose("Arm", 1, (1000, y, 0), angle, (0, 1, 0), children=[folder("FaceControls", [number_pose("JawDrop", jaw, 1, style)])]))
	return sequence("EvenFace", [k("K0", 0, 4, 0.7, 0.2, CUBIC), k("K1", 1, 2, 0.3, 0.8, CUBIC), k("K2", 2, 4, 0.7, 0.2, CUBIC)])


# --- keys before 0 s
def armx(x):
	return pose("Arm", 1, (x, 0, 0))


@clip(4)
def negative():
	return sequence("Negative", [keyframe("Neg", -1, armx(-10)), keyframe("Zero", 0, armx(0)), keyframe("One", 1, armx(10))])


@clip(5)
def negative_looped():
	return sequence("NegativeLooped", [keyframe("Neg", -1, armx(-10)), keyframe("Zero", 0, armx(0)), keyframe("One", 1, armx(10))], loop=True)


@clip(6)
def only_negative():
	return sequence("OnlyNegative", [keyframe("A", -2, armx(-20)), keyframe("B", -1, armx(-10))])


@clip(7)
def negative_uneven():
	# keys before 0 s, unevenly keyed (never packed): -0.5, 0.25, 1
	return sequence("NegativeUneven", [keyframe("Neg", -0.5, armx(-5)), keyframe("Q", 0.25, armx(2.5)), keyframe("One", 1, armx(10))])


# --- a curve clip whose channels a script renames before anything asked (GetAnimationClipAsync's copy: a clip that arrives whole)
@clip(8)
def curves():
	return curve_animation("Curves", [folder("Root", [folder("Arm", [vector3_curve("Position", x=[(0, 0, 1), (1, 10, 1)],
		y=[(0, 0, 1), (1, 20, 1)], z=[(0, 0, 1), (1, 30, 1)])])])])


# --- a looped clip of 1 s to watch a stopped track drift past its end
@clip(9)
def loop_one():
	return sequence("LoopOne", [keyframe("A", 0, armx(0)), keyframe("B", 0.5, armx(5)), keyframe("C", 1, armx(0))], loop=True)


def rotation_keys(keys):
	"""RotationCurve's ValuesAndTimes: keys are (time s, angle about X, mode)."""
	out = struct.pack("<II", 1, len(keys))
	for _, angle, mode in keys:
		out += struct.pack("<Bffffff", mode, math.sin(angle / 2), 0.0, 0.0, math.cos(angle / 2), 0.0, 0.0)
	out += struct.pack("<II", 1, len(keys))
	for time, _, _ in keys:
		out += struct.pack("<i", round(time * 2400))
	return base64.b64encode(out).decode()


def rotation_curve(name, keys):
	def make(w, depth):
		w.item("RotationCurve", [s("Name", name), f'<BinaryString name="ValuesAndTimes"><![CDATA[{rotation_keys(keys)}]]></BinaryString>'], (), depth)
	return make


def armr(angle, x=0):
	return pose("Arm", 1, (x, 0, 0), angle, (1, 0, 0))


@clip(10)
def rotations_uneven():
	# unevenly keyed (never packed), rotations about X
	return sequence("RotUneven", [keyframe("A", 0, armr(1)), keyframe("B", 1, armr(2.85)), keyframe("C", 2.5, armr(0.1))])


@clip(11)
def rotations_curve():
	return curve_animation("RotCurve", [folder("Root", [folder("Arm", [rotation_curve("Rotation", [(0, 0.6, 1), (1, 2.85, 1), (2, 1, 1)])])])])


@clip(12)
def rotations_even():
	# evenly keyed: packed
	return sequence("RotEven", [keyframe("A", 0, armr(1, 3)), keyframe("B", 1, armr(2.85, 1)), keyframe("C", 2, armr(0.1, 2))])


def face(name, t, y, jaw, style=LINEAR, weight=1, has=True):
	children = [folder("FaceControls", [number_pose("JawDrop", jaw, weight, style)])] if has else []
	return keyframe(name, t, pose("Arm", 1, (1000, y, 0), 0.7, (0, 1, 0), children=children))


@clip(13)
def face_linear():
	return sequence("FaceLinear", [face("K0", 0, 4, 0.2), face("K1", 1, 2, 0.8), face("K2", 2, 4, 0.2)])


@clip(14)
def face_cubic_weight0():
	return sequence("FaceCubicW0", [face("K0", 0, 4, 0.2, CUBIC, 0), face("K1", 1, 2, 0.8, CUBIC, 0), face("K2", 2, 4, 0.2, CUBIC, 0)])


@clip(15)
def face_constant():
	return sequence("FaceConstant", [face("K0", 0, 4, 0.2, CONSTANT), face("K1", 1, 2, 0.8, CONSTANT), face("K2", 2, 4, 0.2, CONSTANT)])


@clip(16)
def face_missing():
	return sequence("FaceMissing", [face("K0", 0, 4, 0.2), face("K1", 1, 2, 0.8, has=False), face("K2", 2, 4, 0.2)])


@clip(17)
def face_cubic_one():
	# one Cubic NumberPose (the middle keyframe's), the others Linear
	return sequence("FaceCubicOne", [face("K0", 0, 4, 0.2), face("K1", 1, 2, 0.8, CUBIC), face("K2", 2, 4, 0.2)])


@clip(18)
def face_curve():
	return curve_animation("FaceCurve", [folder("Root", [folder("Arm", [vector3_curve("Position", x=[(0, 0, 1), (1, 10, 1)])])]),
		folder("FaceControls", [float_curve("JawDrop", [(0, 0.2, 1), (1, 0.8, 1)])])])


@clip(19)
def only_negative_three():
	return sequence("OnlyNegative3", [keyframe("A", -3, armx(-30)), keyframe("B", -2, armx(-20)), keyframe("C", -1, armx(-10))])


@clip(20)
def only_negative_one():
	return sequence("OnlyNegative1", [keyframe("A", -1, armx(-10))])


@clip(21)
def only_negative_same():
	# two keyframes at one time: not packed
	return sequence("OnlyNegativeSame", [keyframe("A", -1, armx(-10)), keyframe("B", -1, armx(-20))])


@clip(22)
def only_negative_uneven():
	# gaps 1 and 1.5: not packed
	return sequence("OnlyNegativeUneven", [keyframe("A", -3, armx(-30)), keyframe("B", -2, armx(-20)), keyframe("C", -0.5, armx(-5))])


@clip(23)
def only_negative_looped():
	return sequence("OnlyNegativeLooped", [keyframe("A", -2, armx(-20)), keyframe("B", -1, armx(-10))], loop=True)


@clip(24)
def zero_two():
	# two keyframes at 0 and one at 1: not packed (two at one time), Length 1
	return sequence("ZeroTwo", [keyframe("A", 0, armx(-10)), keyframe("B", 0, armx(-20)), keyframe("C", 1, armx(10))])


def face2(name, t, y, jaw, style=LINEAR, weight=1, has=True, direction=IN):
	children = [folder("FaceControls", [number_pose("JawDrop", jaw, weight, style, direction)])] if has else []
	return keyframe(name, t, pose("Arm", 1, (1000, y, 0), 0.7, (0, 1, 0), children=children))


@clip(25)
def face_linear_weight0():
	return sequence("FaceLinearW0", [face2("K0", 0, 4, 0.2, weight=0), face2("K1", 1, 2, 0.8, weight=0), face2("K2", 2, 4, 0.2, weight=0)])


@clip(26)
def face_middle_weight0():
	return sequence("FaceMiddleW0", [face2("K0", 0, 4, 0.2), face2("K1", 1, 2, 0.8, weight=0), face2("K2", 2, 4, 0.2)])


@clip(27)
def face_constant_weight0():
	return sequence("FaceConstantW0", [face2("K0", 0, 4, 0.2, CONSTANT, 0), face2("K1", 1, 2, 0.8, CONSTANT, 0), face2("K2", 2, 4, 0.2, CONSTANT, 0)])


@clip(28)
def face_linear_out():
	return sequence("FaceLinearOut", [face2("K0", 0, 4, 0.2, direction=OUT), face2("K1", 1, 2, 0.8, direction=OUT), face2("K2", 2, 4, 0.2, direction=OUT)])


@clip(29)
def face_first_only():
	return sequence("FaceFirstOnly", [face2("K0", 0, 4, 0.2), face2("K1", 1, 2, 0.8, has=False), face2("K2", 2, 4, 0.2, has=False)])


def keyframe_marked(name, time, x, marks=()):
	return keyframe(name, time, armk_x(x), [marker(m, m + "v") for m in marks])


def armk_x(x):
	return pose("Arm", 1, (1000, x, 0))


@clip(30)
def single_positive():
	return sequence("SinglePositive", [keyframe_marked("A", 0.5, 4, ["mA"])])


@clip(31)
def single_negative():
	return sequence("SingleNegative", [keyframe_marked("A", -1, 4, ["mA"])])


@clip(32)
def two_at_zero():
	return sequence("TwoAtZero", [keyframe_marked("A", 0, 4, ["mA"]), keyframe_marked("B", 0, 2, ["mB"])])


@clip(33)
def two_at_one():
	return sequence("TwoAtOne", [keyframe_marked("A", 1, 4, ["mA"]), keyframe_marked("B", 1, 2, ["mB"])])


@clip(34)
def two_at_one_then_two():
	return sequence("TwoAtOneThenTwo", [keyframe_marked("A", 1, 4, ["mA"]), keyframe_marked("B", 1, 2, ["mB"]), keyframe_marked("C", 2, 3, ["mC"])])


@clip(35)
def packed_zero_marked():
	return sequence("PackedZero", [keyframe_marked("A", -3, 4, ["mA"]), keyframe_marked("B", -2, 2, ["mB"]), keyframe_marked("C", -1, 3, ["mC"])])


@clip(36)
def packed_zero_looped():
	return sequence("PackedZeroLooped", [keyframe_marked("A", -2, 4, ["mA"]), keyframe_marked("B", -1, 2, ["mB"])], loop=True)


# easing: unevenly keyed (0, 1, 2.5), the Arm's X going 0 to 1 over the first second: X reads the eased fraction
EASINGS = [("CubicIn", CUBIC, IN), ("CubicOut", CUBIC, OUT), ("CubicInOut", CUBIC, INOUT), ("ElasticIn", ELASTIC, IN),
	("ElasticOut", ELASTIC, OUT), ("ElasticInOut", ELASTIC, INOUT), ("BounceIn", BOUNCE, IN), ("BounceOut", BOUNCE, OUT),
	("BounceInOut", BOUNCE, INOUT), ("CubicV2In", 5, IN), ("CubicV2Out", 5, OUT), ("CubicV2InOut", 5, INOUT)]
for index, (label, style, direction) in enumerate(EASINGS):
	def easing(style=style, direction=direction, label=label):
		return sequence(label, [keyframe("A", 0, pose("Arm", 1, (0, 0, 0), style=style, direction=direction)),
			keyframe("B", 1, pose("Arm", 1, (1, 0, 0))), keyframe("C", 2.5, pose("Arm", 1, (0, 0, 0)))])
	easing.__name__ = "ease_" + label
	CLIPS[BASE + 40 + index] = easing


@clip(37)
def single_zero():
	return sequence("SingleZero", [keyframe_marked("A", 0, 4, ["mA"])])


@clip(38)
def joint_from_second():
	# the Arm posed from the second keyframe on (unevenly keyed: 0, 1, 2.5)
	return sequence("JointFromSecond", [keyframe("A", 0), keyframe("B", 1, pose("Arm", 1, (10, 0, 0), 0.5, (1, 0, 0))),
		keyframe("C", 2.5, pose("Arm", 1, (0, 0, 0)))])


def attributes(pairs):
	out = struct.pack("<I", len(pairs))
	for name, value in pairs:
		data = name.encode()
		out += struct.pack("<I", len(data)) + data
		if isinstance(value, str):
			v = value.encode()
			out += b"\x02" + struct.pack("<I", len(v)) + v
		else:
			out += b"\x06" + struct.pack("<d", value)
	return base64.b64encode(out).decode()


@clip(60)
def tagged():
	w = Writer()
	extra = [f'<BinaryString name="AttributesSerialize">{attributes([("Kind", "root"), ("N", 3.0)])}</BinaryString>',
		f'<BinaryString name="Tags">{base64.b64encode(b"RootTag").decode()}</BinaryString>']
	kf_extra = [f'<BinaryString name="AttributesSerialize">{attributes([("Kind", "kf")])}</BinaryString>',
		f'<BinaryString name="Tags">{base64.b64encode(b"KfTag").decode()}</BinaryString>']
	def kf(name, t, y, tagged):
		children = [pose("Root", 0, children=[pose("Arm", 1, (1000, y, 0))])]
		def make(w, depth):
			w.item("Keyframe", [s("Name", name), f("Time", t)] + (kf_extra if tagged else []), children, depth)
		return make
	w.item("KeyframeSequence", [s("Name", "Tagged"), b("Loop", False), tok("Priority", 2)] + extra, [kf("A", 0, 4, True), kf("B", 1, 2, False)])
	return w.text()


def main():
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	for id, make in sorted(CLIPS.items()):
		(out / f"{id}.rbxmx").write_text(make(), encoding="utf-8", newline="\n")
		print(id, make.__name__)


if __name__ == "__main__":
	main()
