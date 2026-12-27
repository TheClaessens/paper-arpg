// Mix the arena cues from the existing 48 kHz mono Sounds. Run from the repository root.
// node .scratch/sound/arena_sounds.js <folder for unlevelled WAVs>
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const RATE = 48000;
const takes = path.join(__dirname, '../../sounds/takes');
const out = process.argv[2];
fs.mkdirSync(out, { recursive: true });

function read(name) {
	const bytes = fs.readFileSync(path.join(takes, name + '.wav'));
	let at = 12;
	while (bytes.toString('ascii', at, at + 4) !== 'data') {
		at += 8 + bytes.readUInt32LE(at + 4);
	}
	const length = bytes.readUInt32LE(at + 4) / 2;
	return Float32Array.from({ length }, (_, i) => bytes.readInt16LE(at + 8 + i * 2) / 32768);
}

function save(name, samples) {
	const bytes = Buffer.alloc(44 + samples.length * 2);
	bytes.write('RIFF', 0);
	bytes.writeUInt32LE(bytes.length - 8, 4);
	bytes.write('WAVEfmt ', 8);
	bytes.writeUInt32LE(16, 16);
	bytes.writeUInt16LE(1, 20);
	bytes.writeUInt16LE(1, 22);
	bytes.writeUInt32LE(RATE, 24);
	bytes.writeUInt32LE(RATE * 2, 28);
	bytes.writeUInt16LE(2, 32);
	bytes.writeUInt16LE(16, 34);
	bytes.write('data', 36);
	bytes.writeUInt32LE(samples.length * 2, 40);
	const peak = samples.reduce((max, value) => Math.max(max, Math.abs(value)), 0);
	samples.forEach((value, i) => bytes.writeInt16LE(Math.round(value * 30000 / peak), 44 + i * 2));
	fs.writeFileSync(path.join(out, name + '.wav'), bytes);
}

function overlay(mix, source, { at = 0, start = 0, end, rate = 1, gain = 1, inMs = 5, outMs = 40 }) {
	const offset = at * 48;
	const length = Math.min(mix.length - offset, Math.floor((end - start) * 48 / rate));
	for (let i = 0; i < length; i++) {
		const readAt = start * 48 + i * rate;
		const low = Math.floor(readAt);
		const part = readAt - low;
		const value = (source[low] || 0) * (1 - part) + (source[low + 1] || 0) * part;
		const edge = Math.min(1, i / (inMs * 48), (length - i - 1) / (outMs * 48));
		mix[offset + i] += value * gain * edge * edge;
	}
}

function mixCue(name, duration, layers) {
	for (let take = 1; take <= 2; take++) {
		const mix = new Float32Array(duration * 48);
		for (const [source, shape] of layers) {
			overlay(mix, read(`${source}_${take}`), shape);
		}
		save(`${name}_${take}`, mix);
	}
}

// Offsets are in milliseconds. Tension rises through its cuts, with a much shorter lock.
mixCue('harpoon_track', 315, [
	['boss_wind_up', { start: 510, end: 875, rate: 1.16, inMs: 52, outMs: 14 }],
	['wind_up', { at: 78, start: 112, end: 330, gain: 0.6, inMs: 29, outMs: 22 }],
]);
mixCue('harpoon_lock', 150, [
	['plane_hit', { start: 0, end: 116, gain: 0.85, inMs: 1, outMs: 29 }],
	['slot_set', { at: 22, start: 69, end: 197, rate: 1.21, outMs: 27 }],
]);
mixCue('harpoon_release', 245, [
	['plane_throw', { start: 25, end: 270, inMs: 5, outMs: 39 }],
	['quills', { at: 29, start: 15, end: 220, gain: 0.85, inMs: 6, outMs: 34 }],
]);
mixCue('harpoon_snag', 400, [
	['crash', { start: 0, end: 405, rate: 1.09, outMs: 39 }],
	['shield_block', { at: 45, start: 90, end: 325, rate: 0.84, gain: 0.52, inMs: 6, outMs: 65 }],
]);

// A broader breath and a low thump sit apart from the harpoon's quick snick.
mixCue('wave_swell', 635, [
	['boss_dive', { start: 125, end: 795, rate: 0.97, inMs: 182, outMs: 51 }],
	['boss_wind_up', { at: 200, start: 440, end: 900, rate: 1.01, gain: 0.42, inMs: 122, outMs: 50 }],
]);
mixCue('wave_front', 520, [
	['boss_slam', { start: 0, end: 685, rate: 0.94, inMs: 3, outMs: 191 }],
	['boss_dive', { at: 41, start: 260, end: 826, rate: 1.16, gain: 0.77, inMs: 63, outMs: 128 }],
]);

// The front edge of the folds needs to stay readable even at Express speed.
mixCue('fold_mark', 385, [
	['ribbon_tear', { start: 24, end: 396, rate: 0.96, inMs: 28, outMs: 63 }],
	['wind_up', { at: 30, start: 0, end: 325, rate: 0.97, gain: 0.26, inMs: 18, outMs: 49 }],
]);
mixCue('fold_strike', 306, [
	['boss_bounce', { start: 0, end: 395, rate: 1.29, inMs: 3, outMs: 73 }],
	['boss_unfold', { at: 18, start: 14, end: 340, rate: 1.26, gain: 0.52, inMs: 2, outMs: 75 }],
]);
