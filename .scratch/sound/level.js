// Sets how loud each Sound is and writes it to sounds/takes/. Nothing but its gain changes, and a soft limit at its peaks.
// Usage: node level.js <folder with the takes make_sounds.js wrote> <sounds/takes>
const fs = require('fs'), path = require('path');
const RATE = 48000;
// The loudest 100 ms of each Sound, in LUFS: what is heard often is softer, what matters is louder.
const TARGET = {
	throw: -21, hit: -14, super_throw: -19, super_hit: -9.5, dive: -15, pop: -13, sprout: -14, swing: -24, headbutt: -18,
	land: -21, hurt: -12.5, down: -19, patch: -16, pickup: -17, super_gain: -15, level_up: -12,
	ui_focus: -30, ui_press: -24, ui_back: -25, ui_open: -22, ui_close: -23, ui_refuse: -21, point_spent: -16, slot_set: -19, set_out: -13,
	step: -32, postbox: -16, learn: -14, ribbon_tear: -15, roots: -20, grow: -24, sting: -26,
	wind_up: -24, big_step: -22, roll: -18, crash: -15, plane_throw: -21, plane_hit: -18, boss_wake: -12, boss_wind_up: -15, boss_slam: -9,
	boss_step: -20, boss_unfold: -14, boss_dive: -15, boss_bounce: -14, boss_down: -10, drop: -20, drop_rare: -15,
	equip: -16,
	shield_block: -16, dig: -18, fuse: -19, bang: -14, bell: -16, scurry: -24, secret: -13, quills: -19,
	stamp: -18, gear: -14, chest: -15, stick: -14, reveal: -10, gold: -21, gold_lands: -21, drop_legendary: -12.5,
	harpoon_track: -20, harpoon_lock: -21, harpoon_release: -16, harpoon_snag: -14,
	wave_swell: -18, wave_front: -14, fold_mark: -21, fold_strike: -17,
};
const KNEE = 0.7, ROOM = 0.14; // no sample passes KNEE + ROOM: -1.5 dBFS

function read(file) {
	const bytes = fs.readFileSync(file);
	let at = 12;
	while (bytes.toString('ascii', at, at + 4) !== 'data') at += 8 + bytes.readUInt32LE(at + 4);
	const samples = new Float32Array(Math.min(bytes.readUInt32LE(at + 4), bytes.length - at - 8) >> 1);
	return samples.map((_, i) => bytes.readInt16LE(at + 8 + i * 2) / 32768);
}

function write(file, samples) {
	const bytes = Buffer.alloc(44 + samples.length * 2);
	bytes.write('RIFF', 0); bytes.writeUInt32LE(36 + samples.length * 2, 4); bytes.write('WAVEfmt ', 8);
	bytes.writeUInt32LE(16, 16); bytes.writeUInt16LE(1, 20); bytes.writeUInt16LE(1, 22);
	bytes.writeUInt32LE(RATE, 24); bytes.writeUInt32LE(RATE * 2, 28); bytes.writeUInt16LE(2, 32); bytes.writeUInt16LE(16, 34);
	bytes.write('data', 36); bytes.writeUInt32LE(samples.length * 2, 40);
	samples.forEach((sample, i) => bytes.writeInt16LE(Math.round(sample * 32767), 44 + i * 2));
	fs.writeFileSync(file, bytes);
}

function filter(x, b0, b1, b2, a1, a2) {
	let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
	return x.map(v => { const y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = v; y2 = y1; y1 = y; return y; });
}

// ITU-R BS.1770's K-weighting, over a sliding 100 ms.
function loudness(x) {
	const heard = filter(filter(x, 1.53512485958697, -2.69169618940638, 1.19839281085285, -1.69065929318241, 0.73248077421585),
		1, -2, 1, -1.99004745483398, 0.99007225036621);
	const span = RATE / 10;
	let sum = 0, most = 0;
	heard.forEach((v, i) => { sum += v * v; if (i >= span) sum -= heard[i - span] ** 2; most = Math.max(most, sum); });
	return -0.691 + 10 * Math.log10(most / span);
}

const limit = v => Math.abs(v) < KNEE ? v : Math.sign(v) * (KNEE + ROOM * Math.tanh((Math.abs(v) - KNEE) / ROOM));

const [from, to] = process.argv.slice(2);
for (const file of fs.readdirSync(from).filter(name => /_\d\.wav$/.test(name)).sort()) {
	const target = TARGET[file.replace(/_\d\.wav$/, '')];
	if (target === undefined) throw Error(`No loudness for ${file}: give it one in TARGET`);
	let samples = read(path.join(from, file));
	const before = loudness(samples);
	for (let pass = 0; pass < 4; pass++) { // the limit takes some away, so again
		const gain = 10 ** ((target - loudness(samples)) / 20);
		samples = samples.map(v => limit(v * gain));
	}
	write(path.join(to, file), samples);
	const peak = samples.reduce((most, v) => Math.max(most, Math.abs(v)), 0);
	console.log(file.padEnd(20), (samples.length / RATE).toFixed(2) + ' s', 'was', before.toFixed(1), 'now', loudness(samples).toFixed(1),
		'target', target, 'peak', peak.toFixed(2));
}
