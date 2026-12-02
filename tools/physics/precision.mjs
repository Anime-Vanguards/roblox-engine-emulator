const f32=Math.fround;
const word=new Float32Array(1);
const bits=new Uint32Array(word.buffer);

export function spacing(value) {
	word[0]=Math.abs(value);
	const exponent=(bits[0]>>>23)&255;
	return exponent ? 2**(exponent-150) : 2**-149;
}

export function close32(a,b,floor=1e-6) {
	a=f32(a); b=f32(b);
	if (a===b) return true;
	if (!Number.isFinite(a) || !Number.isFinite(b)) return false;
	return Math.abs(a-b)<=Math.max(floor,8*spacing(Math.max(Math.abs(a),Math.abs(b))));
}

const angleMagnitude = (q,i) => 2*Math.atan2(Math.hypot(f32(q[i]),f32(q[i+1]),f32(q[i+2])),Math.abs(f32(q[i+3])))*180/Math.PI;
export function angularSpacing(a, i, b, j) {
	return spacing(Math.max(angleMagnitude(a,i),angleMagnitude(b,j)));
}
export function rotationExcess(degrees,a,i,b,j) {
	if (degrees<=1e-5) return 0;
	return Math.max(0,degrees-Math.max(1e-5,8*angularSpacing(a,i,b,j)));
}

const fields=["px","py","pz","qx","qy","qz","qw","vx","vy","vz","wx","wy","wz"];
function numericPayload(value) {
	if (typeof value!=="string") return value;
	return value.split(/\s+/).map(s=>s!==""&&Number.isFinite(Number(s)) ? f32(Number(s)) : s);
}
function samePayload(a,b) {
	const x=numericPayload(a),y=numericPayload(b);
	return Array.isArray(x)&&Array.isArray(y) ? x.length===y.length&&x.every((v,i)=>Object.is(v,y[i])) : Object.is(x,y);
}

export function precisionOnGrid(actual,takes,frames,angle) {
	let bitExact=true;
	const maxUlp={position:null,rotation:null,linear:null,angular:null}, components={};
	for(const ref of takes) {
		for(const label of new Set([...actual.items.keys(),...ref.items.keys()])) {
			const a=actual.items.get(label), b=ref.items.get(label);
			if (!a || !b || a.kind!==b.kind) { bitExact=false;continue; }
			for(let ph=0;ph<=frames;ph++) {
				const left=a.rows.get(ph),right=b.rows.get(ph);
				if(!left||!right) { if(left!==right)bitExact=false;continue; }
				if(a.uncertain?.has(ph)||b.uncertain?.has(ph)){bitExact=false;continue;}
				for(let k=0;k<left.length;k++) {
					if(typeof left[k]!=="number"||typeof right[k]!=="number"){if(left[k]!==right[k])bitExact=false;continue;}
					const x=f32(left[k]),y=f32(right[k]);
					if(!Object.is(x,y))bitExact=false;
					if(a.kind!=="f")continue;
					const u=x===y?0:Math.abs(x-y)/spacing(Math.max(Math.abs(x),Math.abs(y)));
					components[fields[k]]=Math.max(components[fields[k]]??0,u);
					const quantity=k<3?"position":k>=10?"angular":k>=7?"linear":null;
					if(quantity)maxUlp[quantity]=Math.max(maxUlp[quantity]??0,u);
				}
				if(a.kind==="f") {
					const degrees=angle(left,right);
					const ulps=degrees===0?0:degrees/angularSpacing(left,3,right,3);
					maxUlp.rotation=Math.max(maxUlp.rotation??0,ulps);
				}
			}
		}
		for(const channel of ["events","notes"]) {
			for(const label of new Set([...actual[channel].keys(),...ref[channel].keys()])) {
				const a=actual[channel].get(label)??[],b=ref[channel].get(label)??[];
				if(a.length!==b.length||a.some((event,i)=>event.frame!==b[i].frame||!samePayload(event.value,b[i].value)||
					(event.bounds && (!b[i].bounds||event.bounds.some((v,j)=>v!==b[i].bounds[j])))))bitExact=false;
			}
		}
	}
	return {bitExact,maxUlp,components};
}
