const a = ["HingeConstraint", "BallSocketConstraint", "PrismaticConstraint", "CylindricalConstraint", "UniversalConstraint"];
const b = ["SpringConstraint", "RopeConstraint", "RodConstraint", "TorsionSpringConstraint", "PlaneConstraint", "Plane", "NoCollisionConstraint", "AnimationConstraint"];
const movers = ["VectorForce", "Torque", "LineForce", "LinearVelocity", "AngularVelocity", "AlignPosition", "AlignOrientation",
	"BodyForce", "BodyThrust", "BodyVelocity", "BodyAngularVelocity", "BodyPosition", "BodyGyro", "RocketPropulsion"];
export const mechanisms = ["flight", "drop", "ramp", "stack", "pile", "filter", "touch", "walk", "jump", "explosion",
	"WeldConstraint", "RigidConstraint", ...a, ...b, ...movers];
export const ownerOf = Object.fromEntries([
	...a.map(k => [k, "CONSTRAINTS-A"]), ...b.map(k => [k, "CONSTRAINTS-B"]), ...movers.map(k => [k, "MOVERS"]),
	...["drop", "ramp", "stack", "pile"].map(k => [k, "COLLIDE"]),
	...["filter", "touch", "explosion"].map(k => [k, "EVENTS"]), ["walk", "HUMANOID"], ["jump", "HUMANOID"],
	...["flight", "WeldConstraint", "RigidConstraint"].map(k => [k, "CORE"]),
]);

export function endpoints(kind) {
	if (kind === "WeldConstraint" || kind === "NoCollisionConstraint") return "parts";
	if (kind.startsWith("Body")) return "body";
	if (kind === "RocketPropulsion") return "target";
	if (["VectorForce", "Torque", "LinearVelocity", "AngularVelocity"].includes(kind)) return "single";
	return "pair";
}

// Values are expressed in the API's native units. Arrays are vectors. Enum names and angles
// stay typed until rendering so the reducer can drop or simplify individual settings.
export function settings(kind, rng, position) {
	const pick = (...xs) => rng.pick(xs);
	const coin = () => rng.int(2) === 0;
	const speed = () => pick(-12, -3, 0.5, 2, 8, 24);
	const gain = () => pick(1, 4, 12, 32, 96);
	const limit = () => pick(4, 16, 64, 256, 2000);
	const angle = () => pick(5, 15, 30, 45, 80);
	const unit = () => pick(0, 0.1, 0.5, 0.9, 1);
	const vec = () => [speed(), speed(), speed()];
	const cap = () => [limit(), limit(), limit()];
	const basis = () => "Enum.ActuatorRelativeTo." + pick("World", "Attachment0");
	const mode = () => "Enum.ActuatorType." + pick("Motor", "Servo", "None");
	const hinge = () => ({ ActuatorType: mode(), LimitsEnabled: coin(), LowerAngle: -angle(), UpperAngle: angle(),
		AngularVelocity: speed(), MotorMaxTorque: limit(), AngularSpeed: gain(), TargetAngle: angle(), ServoMaxTorque: limit() });
	const slider = () => ({ ActuatorType: mode(), LimitsEnabled: coin(), LowerLimit: -gain() / 4, UpperLimit: gain() / 4,
		Velocity: speed(), MotorMaxForce: limit(), TargetPosition: speed(), ServoMaxForce: limit(), Speed: gain() });
	switch (kind) {
	case "HingeConstraint": return hinge();
	case "BallSocketConstraint": return { LimitsEnabled: coin(), TwistLimitsEnabled: coin(), UpperAngle: angle(),
		TwistLowerAngle: -angle(), TwistUpperAngle: angle(), MaxFrictionTorque: limit(), Restitution: unit() };
	case "PrismaticConstraint": return slider();
	case "CylindricalConstraint": return { ...slider(), AngularActuatorType: mode(), AngularLimitsEnabled: coin(),
		LowerAngle: -angle(), UpperAngle: angle(), MotorMaxTorque: limit(), AngularVelocity: speed(),
		ServoMaxTorque: limit(), AngularSpeed: gain(), TargetAngle: angle(), InclinationAngle: angle() };
	case "UniversalConstraint": return { LimitsEnabled: coin(), MaxAngle: angle(), Restitution: unit() };
	case "SpringConstraint": return { FreeLength: gain() / 4, Damping: gain(), Stiffness: limit(), MaxForce: limit(),
		LimitsEnabled: coin(), MinLength: 0.25, MaxLength: gain() + 1 };
	case "RopeConstraint": return { Length: pick(0.5, 2, 4), Restitution: unit(), WinchEnabled: coin(),
		WinchTarget: gain() / 4, WinchSpeed: gain(), WinchResponsiveness: gain(), WinchForce: limit() };
	case "RodConstraint": return { Length: pick(0.5, 2, 5), LimitsEnabled: coin(), LimitAngle0: angle(), LimitAngle1: angle() };
	case "TorsionSpringConstraint": return { Stiffness: limit(), Damping: gain(), MaxTorque: limit(), LimitsEnabled: coin(), MaxAngle: angle() };
	case "AnimationConstraint": return { IsKinematic: coin(), LinearStrength: unit(), AngularStrength: unit(),
		LinearDamping: unit(), AngularDamping: unit(), MaxForce: limit(), MaxTorque: limit() };
	case "VectorForce": return { Force: vec(), RelativeTo: basis(), ApplyAtCenterOfMass: coin() };
	case "Torque": return { Torque: vec(), RelativeTo: basis() };
	case "LineForce": return { Magnitude: speed(), MaxForce: limit(), InverseSquareLaw: coin(), ReactionForceEnabled: coin(), ApplyAtCenterOfMass: coin() };
	case "LinearVelocity": return { VelocityConstraintMode: "Enum.VelocityConstraintMode." + pick("Line", "Plane", "Vector"),
		RelativeTo: basis(), VectorVelocity: vec(), LineVelocity: speed(), PlaneVelocity: [speed(), speed()],
		MaxForce: limit(), ForceLimitsEnabled: coin() };
	case "AngularVelocity": return { RelativeTo: basis(), AngularVelocity: vec(), MaxTorque: limit() };
	case "AlignPosition": return { Mode: "Enum.PositionAlignmentMode." + pick("OneAttachment", "TwoAttachment"),
		Position: position.map(v => v + speed()), MaxVelocity: gain(), MaxForce: limit(), Responsiveness: gain(),
		RigidityEnabled: coin(), ApplyAtCenterOfMass: coin() };
	case "AlignOrientation": return { Mode: "Enum.OrientationAlignmentMode." + pick("OneAttachment", "TwoAttachment"),
		CFrame: { angles: [angle(), angle(), 0] }, MaxAngularVelocity: gain(), MaxTorque: limit(), Responsiveness: gain(), RigidityEnabled: coin() };
	case "BodyForce": return { Force: vec() };
	case "BodyThrust": return { Force: vec(), Location: [unit(), unit(), unit()] };
	case "BodyVelocity": return { Velocity: vec(), MaxForce: cap(), P: gain() };
	case "BodyAngularVelocity": return { AngularVelocity: vec(), MaxTorque: cap(), P: gain() };
	case "BodyPosition": return { Position: position.map(v => v + speed()), P: gain(), D: gain(), MaxForce: cap() };
	case "BodyGyro": return { CFrame: { angles: [angle(), angle(), 0] }, P: gain(), D: gain(), MaxTorque: cap() };
	case "RocketPropulsion": return { MaxThrust: limit(), MaxSpeed: gain(), TargetRadius: 0.25, CartoonFactor: 0.7,
		MaxTorque: [0, 0, 0], ThrustP: gain(), ThrustD: 0.001 };
	default: return {};
	}
}
