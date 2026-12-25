// Writes the game's Music as WAV files: one theme, played four ways by a small band whose instruments are all computed
// here, but for the drums, which are the game's own Sounds. Each piece loops: it is played twice and the second time
// kept, so its last notes ring over into its start.
// Usage: node make_music.js <sounds/takes> <folder to write to>
const fs = require('fs'), path = require('path');
const RATE = 48000, TAU = 2 * Math.PI;
const [takes, out] = process.argv.slice(2);

let seed = 1;
const random = () => { seed = (seed + 0x6d2b79f5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const about = (value, share) => value * (1 + (random() * 2 - 1) * share);
const NAMES = { C: 0, 'C#': 1, D: 2, Eb: 3, E: 4, F: 5, 'F#': 6, G: 7, 'G#': 8, A: 9, Bb: 10, B: 11 };
const midi = name => { const [, note, octave] = /^([A-G](?:#|b)?)(\d)$/.exec(name); return NAMES[note] + 12 * (+octave + 1); };
const hertz = note => 440 * 2 ** ((note - 69) / 12);

// --- Instruments: each returns one note, mono, about 1 at its loudest for a velocity of 1.

function bandpass(x, freq, q) {
	const w = TAU * freq / RATE, a = Math.sin(w) / (2 * q), a0 = 1 + a, a1 = -2 * Math.cos(w) / a0, a2 = (1 - a) / a0, b = a / a0;
	let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
	return x.map(v => { const y = b * v - b * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = v; y2 = y1; y1 = y; return y; });
}

function lowpass(x, freq) {
	const k = 1 - Math.exp(-TAU * freq / RATE);
	let y = 0;
	return x.map(v => (y += k * (v - y)));
}

const level = (x, most) => { const peak = x.reduce((m, v) => Math.max(m, Math.abs(v)), 1e-9); return x.map(v => v * most / peak); };

// A plucked string: a burst of noise round and round a delay as long as the string, a little duller each time.
function pluck(note, velocity, { ring, bright, pick, body, seconds }) {
	const freq = hertz(note) * 2 ** ((random() - 0.5) * 5 / 1200);
	const loop = RATE / freq - 0.5, whole = Math.floor(loop - 0.2), part = loop - whole;
	const tune = (1 - part) / (1 + part); // an allpass makes up the part of a sample
	const line = new Float32Array(whole);
	let soft = 0;
	const k = Math.min(0.95, bright * (0.45 + 0.29 * velocity));
	for (let i = 0; i < whole; i++) { soft += k * (random() * 2 - 1 - soft); line[i] = soft; }
	const at = Math.max(1, Math.floor(whole * about(pick, 0.15)));
	const plucked = line.map((v, i) => v - line[(i - at + whole) % whole]); // no overtone with a node where the finger is
	const x = new Float32Array(Math.floor(seconds * RATE));
	const loss = 10 ** (-3 / (ring * freq));
	let last = 0, ax = 0, ay = 0;
	for (let i = 0, p = 0; i < x.length; i++) {
		const v = plucked[p];
		x[i] = v;
		const mean = loss * (0.5 * v + 0.5 * last);
		last = v;
		ay = tune * mean + ax - tune * ay; ax = mean;
		plucked[p] = ay;
		if (++p === whole) p = 0;
	}
	const wood = body.map(([f, q, gain]) => bandpass(x, f, q).map(v => v * gain));
	const heard = x.map((v, i) => v * 0.5 + wood.reduce((sum, w) => sum + w[i], 0));
	const fade = 0.06 * RATE;
	return level(heard.map((v, i) => v * Math.min(1, i / 40, (x.length - i) / fade)), velocity);
}

const guitar = (note, velocity) => pluck(note, velocity * 1.9, { ring: 3.2, bright: 0.42, pick: 0.27, seconds: 3.2, body: [[105, 3, 0.9], [205, 4, 0.8], [410, 5, 0.4]] });
const cello = (note, velocity) => pluck(note, velocity * 1.6, { ring: 0.95, bright: 0.26, pick: 0.33, seconds: 1.6, body: [[150, 3, 1.2], [290, 4, 0.9], [560, 5, 0.4]] });

// A bar or a tine that is struck: a few tones, the high ones gone at once.
function struck(note, velocity, modes, seconds, tick) {
	const freq = hertz(note), x = new Float32Array(Math.floor(seconds * RATE));
	for (const [ratio, gain, decay] of modes) {
		const f = freq * about(ratio, 0.0015), g = gain * (ratio > 1.5 ? velocity ** 0.7 : 1), phase = random() * 0.4;
		if (f > 16000) continue;
		for (let i = 0; i < x.length; i++) x[i] += g * Math.sin(TAU * f * i / RATE + phase) * Math.exp(-i / (decay * RATE));
	}
	let noise = new Float32Array(x.length);
	for (let i = 0; i < 0.012 * RATE; i++) noise[i] = (random() * 2 - 1) * Math.exp(-i / (0.0025 * RATE));
	noise = bandpass(noise, tick, 1.2);
	return level(x.map((v, i) => (v + noise[i] * 1.6) * Math.min(1, i / 50, (x.length - i) / 2000)), velocity);
}

const kalimba = (note, velocity) => struck(note, velocity, [[1, 1, 0.75], [2.01, 0.07, 0.4], [5.43, 0.16, 0.09], [9.1, 0.05, 0.03], [0.5, 0.05, 0.1]], 2.4, 1300);
const musicBox = (note, velocity) => struck(note, velocity, [[1, 1, 1.1], [2.76, 0.12, 0.5], [6.1, 0.12, 0.14], [11.3, 0.03, 0.05]], 3, 3200);

// A small reed organ: two reeds a hair apart, slow to speak, with some breath.
function reed(note, velocity, seconds) {
	const freq = hertz(note), length = Math.floor((seconds + 0.45) * RATE);
	let x = new Float32Array(length);
	for (const off of [-1, 1]) {
		const f = freq * 2 ** (off * about(3.2, 0.2) / 1200), phase = random() * TAU;
		for (let h = 1; h <= 9 && h * f < 6000; h++) {
			const gain = [1, 0.62, 0.5, 0.24, 0.2, 0.1, 0.09, 0.05, 0.04][h - 1];
			for (let i = 0; i < length; i++) x[i] += gain * Math.sin(TAU * f * h * i / RATE + phase * h);
		}
	}
	const breath = bandpass(new Float32Array(length).map(() => random() * 2 - 1), freq * 2, 1.5);
	x = lowpass(x.map((v, i) => v + breath[i] * 0.5), 1500);
	const wave = random() * TAU;
	return level(x.map((v, i) => { const t = i / RATE;
		return v * (1 - Math.exp(-t / 0.16)) * Math.min(1, Math.max(0, (seconds + 0.4 - t) / 0.4)) ** 1.5 * (1 + 0.07 * Math.sin(TAU * 4.6 * t + wave)); }), velocity);
}

function take(name) {
	const bytes = fs.readFileSync(path.join(takes, name + '.wav')), at = bytes.indexOf('data') + 8, x = new Float32Array((bytes.length - at) >> 1);
	return x.map((_, i) => bytes.readInt16LE(at + i * 2) / 32768);
}
const kept = {};
function drum(names, speed, velocity) { // one of the takes, at another speed
	const name = names[Math.floor(random() * names.length)], from = kept[name] ||= take(name), s = about(speed, 0.03);
	return level(new Float32Array(Math.floor((from.length - 2) / s)).map((_, i) => { const p = i * s, j = Math.floor(p); return from[j] + (from[j + 1] - from[j]) * (p - j); }), velocity);
}
const three = name => [1, 2, 3].map(n => `${name}_${n}`);
const box = velocity => lowpass(drum(three('headbutt'), 0.62, velocity), 1800);
const knock = velocity => drum(three('headbutt'), 1.15, velocity);
const brush = velocity => drum(three('swing'), 1.25, velocity);

// --- The room: one small wooden one for all, eight delays feeding each other.

function room(left, right, amount) {
	const spans = [1123, 1361, 1559, 1787, 2029, 2297, 2521, 2803], lines = spans.map(n => new Float32Array(n)), soft = new Float32Array(8), at = new Int32Array(8);
	for (let i = 0; i < left.length; i++) {
		const heard = lines.map((line, n) => (soft[n] += 0.38 * (line[at[n]] - soft[n])));
		const mean = heard.reduce((a, b) => a + b, 0) / 4;
		const inL = left[i], inR = right[i];
		for (let n = 0; n < 8; n++) { lines[n][at[n]] = (heard[n] - mean) * 0.86 + (n % 2 ? inR : inL) * 0.5; at[n] = (at[n] + 1) % spans[n]; }
		left[i] += amount * (heard[0] - heard[2] + heard[4] - heard[6] + 0.4 * heard[1]);
		right[i] += amount * (heard[1] - heard[3] + heard[5] - heard[7] + 0.4 * heard[0]);
	}
}

// --- A piece: notes put at beats, played twice, the second time kept.

class Piece {
	constructor(name, tempo, bars, swing = 0) { Object.assign(this, { name, tempo, bars, swing, notes: [] }); }
	// `beat` counts from the start of the piece; `late` in seconds.
	put(beat, sound, gain, pan, late = 0) { this.notes.push({ beat, sound, gain, pan, late }); }
	render(loudness, wet) {
		const span = Math.round(this.bars * 4 * 60 / this.tempo * RATE), left = new Float32Array(span * 2), right = new Float32Array(span * 2);
		for (const { beat, sound, gain, pan, late } of this.notes) {
			const half = beat % 1 >= 0.49 && beat % 1 <= 0.51 ? this.swing : 0;
			const start = Math.round((beat + half) * 60 / this.tempo * RATE + (late + 0.012 + (random() - 0.5) * 0.014) * RATE);
			const l = gain * Math.cos((pan + 1) * Math.PI / 4), r = gain * Math.sin((pan + 1) * Math.PI / 4);
			for (const from of [start, start + span]) for (let i = 0; i < sound.length && from + i < span * 2; i++) { left[from + i] += sound[i] * l; right[from + i] += sound[i] * r; }
		}
		room(left, right, wet);
		const x = [left.slice(span), right.slice(span)].map(rumbleless);
		const gain = 10 ** ((loudness - lufs(x)) / 20);
		const limit = v => Math.abs(v) < 0.5 ? v : Math.sign(v) * (0.5 + 0.2 * Math.tanh((Math.abs(v) - 0.5) / 0.2));
		write(path.join(out, this.name + '.wav'), x.map(side => side.map(v => limit(v * gain))));
	}
}

function rumbleless(x) { // cuts what is below 45 Hz; runs over the loop twice so its start knows its end
	const k = Math.exp(-TAU * 45 / RATE);
	let last = 0, y = 0, result;
	for (let pass = 0; pass < 2; pass++) result = x.map(v => { y = k * (y + v - last); last = v; return y; });
	return result;
}

function lufs(sides) { // ITU-R BS.1770, with its gates
	const weigh = x => biquad(biquad(x, 1.53512485958697, -2.69169618940638, 1.19839281085285, -1.69065929318241, 0.73248077421585), 1, -2, 1, -1.99004745483398, 0.99007225036621);
	const heard = sides.map(weigh), span = 0.4 * RATE, blocks = [];
	for (let at = 0; at + span <= heard[0].length; at += span / 4) { let sum = 0; for (const x of heard) for (let i = 0; i < span; i++) sum += x[at + i] ** 2; blocks.push(sum / span); }
	const mean = list => list.reduce((a, b) => a + b, 0) / list.length, db = v => -0.691 + 10 * Math.log10(v);
	const loud = blocks.filter(v => db(v) > -70), gate = db(mean(loud)) - 10;
	return db(mean(loud.filter(v => db(v) > gate)));
}
function biquad(x, b0, b1, b2, a1, a2) { let x1 = 0, x2 = 0, y1 = 0, y2 = 0; return x.map(v => { const y = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2; x2 = x1; x1 = v; y2 = y1; y1 = y; return y; }); }

function write(file, [left, right]) {
	const bytes = Buffer.alloc(44 + left.length * 4);
	bytes.write('RIFF', 0); bytes.writeUInt32LE(36 + left.length * 4, 4); bytes.write('WAVEfmt ', 8); bytes.writeUInt32LE(16, 16); bytes.writeUInt16LE(1, 20); bytes.writeUInt16LE(2, 22);
	bytes.writeUInt32LE(RATE, 24); bytes.writeUInt32LE(RATE * 4, 28); bytes.writeUInt16LE(4, 32); bytes.writeUInt16LE(16, 34); bytes.write('data', 36); bytes.writeUInt32LE(left.length * 4, 40);
	left.forEach((v, i) => { bytes.writeInt16LE(Math.round(v * 32767), 44 + i * 4); bytes.writeInt16LE(Math.round(right[i] * 32767), 46 + i * 4); });
	fs.writeFileSync(file, bytes);
	const peak = Math.max(...[left, right].map(x => x.reduce((m, v) => Math.max(m, Math.abs(v)), 0)));
	console.log(path.basename(file), (left.length / RATE).toFixed(1) + ' s', lufs([left, right]).toFixed(1) + ' LUFS', 'peak', peak.toFixed(2));
}

// --- The theme, "The last round": F major, eight bars, then eight more. A note is its name and its beats; `-` rests.

const parse = text => text.split('|').map(bar => { let at = 0; return bar.trim().split(/\s+/).map(word => { const [name, beats] = word.split(':'); const note = { note: name === '-' ? null : midi(name), beats: +beats, at }; at += +beats; return note; }); });
const A = parse('C5:1 F5:.5 G5:.5 A5:1.5 G5:.5 | F5:1 D5:1 C5:2 | Bb4:1 D5:.5 F5:.5 A5:1 G5:1 | E5:.5 F5:.5 G5:3 | C5:1 F5:.5 G5:.5 A5:1 C6:1 | Bb5:1 A5:.5 G5:.5 D5:2 | A5:.5 G5:.5 F5:1 E5:1 G5:1 | F5:3 -:1');
const B = parse('A5:1.5 F5:.5 D5:2 | G5:1.5 E5:.5 C5:2 | F5:1 D5:1 Bb4:1 D5:1 | C5:3 -:1 | Bb5:1 A5:1 G5:1 D5:1 | F5:1 E5:.5 F5:.5 A5:2 | G5:.5 F5:.5 D5:1 F5:1 G5:1 | G5:2 E5:2');
// A chord is its bass and the strings above it.
const CHORD = {
	F: ['F2', 'C3', 'A3', 'C4', 'F4'], Dm7: ['D3', 'A3', 'C4', 'F4', 'A4'], Bb: ['Bb2', 'F3', 'Bb3', 'D4', 'F4'], C7: ['C3', 'G3', 'Bb3', 'E4', 'G4'],
	'F/A': ['A2', 'F3', 'A3', 'C4', 'F4'], Gm7: ['G2', 'D3', 'Bb3', 'D4', 'F4'], Am7: ['A2', 'E3', 'G3', 'C4', 'E4'], Dm: ['D3', 'A3', 'D4', 'F4', 'A4'],
	Gm: ['G2', 'D3', 'G3', 'Bb3', 'D4'], A7: ['A2', 'E3', 'G3', 'C#4', 'E4'], Eb: ['Eb3', 'Bb3', 'Eb4', 'G4', 'Bb4'],
};
for (const name in CHORD) CHORD[name] = CHORD[name].map(midi);
const CHORDS_A = ['F', 'Dm7', 'Bb', 'C7', 'F/A', 'Gm7', 'C7', 'F'], CHORDS_B = ['Dm7', 'Am7', 'Bb', 'F/A', 'Gm7', 'Dm7', 'Bb', 'C7'];
const FINGERS = [0, 2, 3, 4, 3, 2, 4, 3]; // the strings of one bar, an eighth each

function pick(piece, bar, chord, velocity, gain, pattern = FINGERS) {
	pattern.forEach((string, i) => { if (string !== null) piece.put(bar * 4 + i / 2, guitar(CHORD[chord][string], about(velocity * (i ? 0.72 : 1), 0.12)), gain, -0.35); });
}
function sing(piece, bar, notes, instrument, velocity, gain, pan, move = 0) {
	for (const { note, beats, at } of notes) if (note) piece.put(bar * 4 + at, instrument(note + move, about(velocity * (at % 2 === 0 ? 1 : 0.84), 0.08), beats * 60 / piece.tempo), gain, pan);
}

// Title: the whole theme, unhurried, on the kalimba; the music box takes it over for its last eight bars.
{
	const piece = new Piece('title', 88, 26, 0.09);
	['F', 'Bb'].forEach((chord, bar) => pick(piece, bar, chord, 0.6, 0.5));
	[...CHORDS_A, ...CHORDS_B, ...CHORDS_A].forEach((chord, i) => {
		const bar = i + 2, third = Math.floor(i / 8), melody = [A, B, A][third][i % 8];
		pick(piece, bar, chord, 0.62, 0.5);
		piece.put(bar * 4, cello(CHORD[chord][0] - (CHORD[chord][0] > 45 ? 12 : 0), 0.8), 0.6, 0.15);
		if (i % 2) piece.put(bar * 4 + 2.5, cello(CHORD[chord][1] - 12, 0.5), 0.6, 0.15);
		sing(piece, bar, melody, kalimba, 0.8, third === 2 ? 0.4 : 0.62, 0.2);
		if (third === 2) sing(piece, bar, melody, musicBox, 0.7, 0.26, 0.45, 12);
		if (third === 1) CHORD[chord].slice(1, 4).forEach(note => piece.put(bar * 4, reed(note, 0.5, 4 * 60 / 88), 0.09, -0.1));
		if (third) { piece.put(bar * 4 + 1, brush(0.5), 0.16, 0.3); piece.put(bar * 4 + 3, brush(0.6), 0.16, 0.3); piece.put(bar * 4, box(0.6), 0.2, 0); }
	});
	piece.render(-22, 0.22);
}

// Garden: walking about. Single phrases with whole bars of air between them, and the guitar thinking aloud.
{
	const piece = new Piece('garden', 76, 32, 0.07);
	const chords = ['F', 'F', 'Bb', 'Bb', 'Dm7', 'Dm7', 'C7', 'C7', 'F/A', 'F/A', 'Gm7', 'Gm7', 'Bb', 'C7', 'F', 'F', 'Dm7', 'Dm7', 'Am7', 'Am7', 'Bb', 'Bb', 'F/A', 'F/A', 'Gm7', 'Gm7', 'Dm7', 'Dm7', 'Eb', 'Bb', 'F', 'F'];
	const patterns = [[0, null, 2, null, 4, null, 3, null], [null, null, 3, 2, null, null, null, null], [0, 2, 3, null, 4, null, null, null], [null, null, null, null, 2, 3, null, null]];
	chords.forEach((chord, bar) => {
		pick(piece, bar, chord, 0.55, 0.5, patterns[bar % 4]);
		if (bar % 2 === 0) piece.put(bar * 4, cello(CHORD[chord][0] - (CHORD[chord][0] > 45 ? 12 : 0), 0.6), 0.5, 0.15);
		if (bar % 8 === 6) piece.put(bar * 4 + 3, knock(0.3), 0.12, 0.4);
	});
	[[2, A[0]], [3, A[1]], [8, A[4]], [9, A[5]], [14, A[7]], [18, B[1]], [22, A[6]], [23, A[7]]].forEach(([bar, notes]) => sing(piece, bar, notes, kalimba, 0.6, 0.5, 0.25));
	[[5, B[3]], [16, B[0]], [26, B[5]]].forEach(([bar, notes]) => sing(piece, bar, notes, musicBox, 0.5, 0.22, 0.5));
	[20, 21, 28, 29].forEach(bar => CHORD[chords[bar]].slice(1, 4).forEach(note => piece.put(bar * 4, reed(note, 0.5, 4 * 60 / 76), 0.07, -0.15)));
	piece.render(-26, 0.3);
}

// The Boss: the theme a third lower, which makes it D minor, over a low string that doesn't let go.
{
	const piece = new Piece('boss', 126, 32), SCALE = [0, 2, 4, 5, 7, 9, 10]; // F major from C
	const lower = (note, sharp) => { const octave = Math.floor(note / 12), step = SCALE.indexOf(note % 12) - 2, moved = SCALE[(step + 7) % 7] + 12 * (octave + (step < 0 ? -1 : 0)); return sharp && moved % 12 === 0 ? moved + 1 : moved; };
	const chords = ['Dm', 'Dm', 'Bb', 'A7', 'Dm', 'Gm', 'A7', 'Dm'], other = ['Bb', 'F', 'Gm', 'Dm', 'Gm', 'Bb', 'A7', 'A7'];
	for (let bar = 0; bar < 32; bar++) {
		const part = Math.floor(bar / 8), chord = (part === 2 ? other : chords)[bar % 8], low = CHORD[chord][0] - (CHORD[chord][0] > 45 ? 12 : 0);
		[0, null, 0, 7, 0, null, 12, 7].forEach((step, i) => { if (step !== null) piece.put(bar * 4 + i / 2, cello(low + step, about(i ? 0.6 : 0.95, 0.1)), 0.72, 0.1); });
		piece.put(bar * 4, box(0.9), 0.42, 0);
		if (bar % 2) piece.put(bar * 4 + 2.5, box(0.7), 0.36, 0);
		piece.put(bar * 4 + 1, knock(0.5), 0.17, 0.35); piece.put(bar * 4 + 3, knock(0.65), 0.17, 0.35);
		if (part) [0.5, 1.5, 2.5, 3.5].forEach(beat => piece.put(bar * 4 + beat, brush(0.4), 0.1, -0.4));
		const notes = (part === 2 ? B : A)[bar % 8].map(n => ({ ...n, note: n.note && lower(n.note, chord === 'A7') }));
		if (part) sing(piece, bar, notes, part === 2 ? reed : guitar, 0.85, part === 2 ? 0.17 : 0.36, -0.2, part === 2 ? 0 : -12);
		if (part === 3) sing(piece, bar, notes, kalimba, 0.8, 0.36, 0.3);
		if (part !== 2 && bar % 4 === 3) CHORD[chord].slice(1, 4).forEach(note => piece.put(bar * 4, reed(note, 0.6, 4 * 60 / 126), 0.1, -0.1));
	}
	piece.render(-22, 0.16);
}

// Safe: the letter is delivered. The theme slowly, over long chords, and at the end the music box alone.
{
	const piece = new Piece('safe', 66, 16, 0.05);
	[...CHORDS_A, 'Bb', 'F/A', 'Gm7', 'F', 'Gm7', 'Bb', 'C7', 'F'].forEach((chord, bar) => {
		pick(piece, bar, chord, 0.55, 0.45, bar < 8 ? [0, null, 2, 3, 4, null, 3, null] : [0, 2, 3, 4, null, 3, 2, null]);
		if (bar % 8 !== 7) CHORD[chord].slice(1, 4).forEach(note => piece.put(bar * 4, reed(note, 0.5, 4 * 60 / 66), 0.1, -0.1));
		piece.put(bar * 4, cello(CHORD[chord][0] - (CHORD[chord][0] > 45 ? 12 : 0), 0.65), 0.55, 0.15);
		if (bar < 8) sing(piece, bar, A[bar], kalimba, 0.7, 0.6, 0.2);
	});
	[[8, 'F5:1 D5:1 Bb5:2'], [9, 'A5:1.5 G5:.5 F5:2'], [10, 'D5:1 F5:1 G5:2'], [11, 'A5:3 -:1'], [12, 'Bb5:1 A5:.5 G5:.5 D5:2'], [13, 'F5:1 G5:1 D5:2'], [14, 'E5:1 F5:1 G5:2'], [15, 'F5:3 -:1']].forEach(([bar, text]) => sing(piece, bar, parse(text)[0], musicBox, 0.6, 0.34, 0.35));
	piece.render(-22, 0.3);
}
