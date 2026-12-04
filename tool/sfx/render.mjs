// Perender SFX final (spec.md §15 T-16): tool/sfx/patch.json adalah SoundPatch
// @web-kits/audio yang dirender OFFLINE menjadi WAV 16-bit PCM mono 44,1 kHz
// ke assets/sounds/. Tidak ada dependency pubspec — web audio hanya alat build.
//
// Setup (sekali, dari folder ini):
//   npm install
// Render:
//   npm run render
//
// Patch ditulis dengan skill `create-sound` dari raphaelsalaja/web-kits (MIT,
// https://github.com/raphaelsalaja/web-kits). @web-kits/audio menyediakan
// engine + WAV encoder; node-web-audio-api menyediakan OfflineAudioContext
// supaya engine yang sama jalan di Node. `node-web-audio-api` hanya dipakai di
// mesin pengembang, tidak ikut ke dalam aplikasi.
import { createRequire } from "node:module";
import { readFileSync, readdirSync, unlinkSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

import {
  AudioBuffer,
  AudioContext,
  OfflineAudioContext,
} from "node-web-audio-api";

globalThis.AudioContext ??= AudioContext;
globalThis.AudioBuffer ??= AudioBuffer;
globalThis.OfflineAudioContext ??= OfflineAudioContext;

const here = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(here, "..", "..");
const outDir = join(repoRoot, "assets", "sounds");
const sampleRate = 44100;

const { renderToBuffer, bufferToWav } = await import("@web-kits/audio");
const require = createRequire(import.meta.url);
const Ajv = require("ajv/dist/2020.js");

const patch = JSON.parse(readFileSync(join(here, "patch.json"), "utf8"));

// Gain penutup: layer gain dipatuhi sesuai anggaran §7.4 (<= 0.6 total) sehingga
// puncak patch ~0.2. Speaker HP butuh lebih, dan aset lama berhenti di 0.22–0.31,
// maka hasil render dikali faktor tetap ini (relasi antar suara dipertahankan).
const makeUpGain = 2.1;
const schema = JSON.parse(
  readFileSync(
    join(
      dirname(require.resolve("@web-kits/audio/package.json")),
      "schemas",
      "patch.schema.json",
    ),
    "utf8",
  ),
);

// §7.5 — schema conformance (CRITICAL): patch wajib valid terhadap
// patch.schema.json sebelum satu berkas pun ditulis.
const ajv = new Ajv({ allErrors: true, strict: false });
const validate = ajv.compile(schema);
if (!validate(patch)) {
  console.error("patch.json tidak sesuai patch.schema.json:");
  for (const err of validate.errors ?? []) {
    console.error(`  ${err.instancePath || "/"} ${err.message}`);
  }
  process.exit(1);
}

const layersOf = (def) => ("layers" in def ? def.layers : [def]);
const effectsOf = (def) => [
  ...layersOf(def).flatMap((layer) => layer.effects ?? []),
  ...("effects" in def ? (def.effects ?? []) : []),
];

// §7.1 — perkiraan panjang suara + ambang dengar (75% keputusan)
function estimateSeconds(def) {
  const body = Math.max(
    ...layersOf(def).map((layer) => {
      const env = layer.envelope ?? {};
      return (
        (layer.delay ?? 0) +
        (env.attack ?? 0) +
        env.decay +
        (env.release ?? 0)
      );
    }),
  );
  const tail = Math.max(
    0,
    ...effectsOf(def).map((effect) => {
      if (effect.type === "reverb") return (effect.decay ?? 0.5) * 0.8;
      if (effect.type === "delay") return (effect.time ?? 0.25) * 4;
      return 0;
    }),
  );
  return body + tail + 0.05;
}

function check(name, def, problems) {
  const layers = layersOf(def);
  const totalGain = layers.reduce((sum, layer) => sum + (layer.gain ?? 0.5), 0);
  if (totalGain > 0.6) {
    problems.push(`${name}: total gain layer ${totalGain.toFixed(2)} > 0.6`);
  }
  for (const layer of layers) {
    if ((layer.gain ?? 0.5) > 0.4) {
      problems.push(`${name}: satu layer ${layer.gain} > 0.4`);
    }
    const env = layer.envelope ?? {};
    if (!(env.decay > 0)) problems.push(`${name}: envelope.decay harus > 0`);
    if ((env.sustain ?? 0) > 0 && !(env.release > 0)) {
      problems.push(`${name}: sustain > 0 tanpa release`);
    }
    for (const freq of frequencies(layer)) {
      if (freq < 20 || freq > 20000) {
        problems.push(`${name}: frekuensi ${freq} Hz di luar 20–20000`);
      }
    }
  }
  const seconds = estimateSeconds(def);
  if (seconds > 3) problems.push(`${name}: durasi ${seconds.toFixed(2)}s > 3s`);
  return seconds;
}

// Biquad RBJ untuk mengukur energi per pita tanpa library DSP: bukti tercetak
// bahwa tiap suara punya warna sesuai niat (error tumpul, denting cerah).
function biquad(input, f0, q = 0.7071) {
  const w0 = 2 * Math.PI * (f0 / sampleRate);
  const alpha = Math.sin(w0) / (2 * q);
  const b0 = (1 - Math.cos(w0)) / 2;
  const b1 = 1 - Math.cos(w0);
  const b2 = (1 - Math.cos(w0)) / 2;
  const a0 = 1 + alpha;
  const a1 = -2 * Math.cos(w0);
  const a2 = 1 - alpha;
  const out = new Float32Array(input.length);
  let x1 = 0;
  let x2 = 0;
  let y1 = 0;
  let y2 = 0;
  for (let i = 0; i < input.length; i++) {
    const x0 = input[i];
    const y0 = ((b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0) || 0;
    out[i] = y0;
    x2 = x1;
    x1 = x0;
    y2 = y1;
    y1 = y0;
  }
  return out;
}

function bandShares(samples) {
  const lowPass600 = biquad(samples, 600);
  const lowPass2400 = biquad(samples, 2400);
  const mid = new Float32Array(samples.length);
  const high = new Float32Array(samples.length);
  for (let i = 0; i < samples.length; i++) {
    mid[i] = lowPass2400[i] - lowPass600[i];
    high[i] = samples[i] - lowPass2400[i];
  }
  const power = (data) =>
    data.reduce((sum, value) => sum + value * value, 0) / data.length;
  const bands = [power(lowPass600), power(mid), power(high)];
  const total = bands.reduce((sum, value) => sum + value, 0) || 1;
  return bands.map((value) => Math.round((100 * value) / total));
}

function frequencies(layer) {
  const found = [];
  const source = layer.source ?? {};
  if (typeof source.frequency === "number") found.push(source.frequency);
  else if (source.frequency) found.push(source.frequency.start, source.frequency.end);
  for (const filter of layer.filter ? [].concat(layer.filter) : []) {
    found.push(filter.frequency);
    if (filter.envelope) found.push(filter.envelope.peak);
  }
  return found.filter((value) => typeof value === "number");
}

const problems = [];
const rows = [];
const written = new Set();

for (const [name, def] of Object.entries(patch.sounds)) {
  const seconds = check(name, def, problems);
  if (problems.length) continue;

  const buffer = await renderToBuffer(
    def,
    { duration: seconds, sampleRate, numberOfChannels: 1 },
    { volume: makeUpGain },
  );
  const samples = buffer.getChannelData(0);
  let peak = 0;
  let square = 0;
  let onset = 0;
  for (let i = 0; i < samples.length; i++) {
    const value = samples[i];
    peak = Math.max(peak, Math.abs(value));
    square += value * value;
    if (!onset && Math.abs(value) > 0.01) onset = i;
  }
  const rms = Math.sqrt(square / Math.max(1, samples.length));
  if (peak > 0.9) problems.push(`${name}: peak ${peak.toFixed(2)} rawan clipping`);
  if (peak < 0.25) problems.push(`${name}: peak ${peak.toFixed(2)} terlalu pelan`);
  if (problems.length) continue;

  const wav = await bufferToWav(buffer);
  const file = join(outDir, `${name}.wav`);
  writeFileSync(file, Buffer.from(await wav.arrayBuffer()));
  written.add(`${name}.wav`);
  const [low, mid, high] = bandShares(samples);
  rows.push({
    name,
    dur: ((samples.length / sampleRate) * 1000).toFixed(0),
    peak: peak.toFixed(2),
    dbfs: peak > 0 ? (20 * Math.log10(peak)).toFixed(1) : "-inf",
    rms: rms.toFixed(3),
    onset: Math.round((onset / sampleRate) * 1000),
    bands: `${low}/${mid}/${high}`,
    kb: ((samples.length * 2 + 44) / 1024).toFixed(0),
  });
}

if (problems.length) {
  console.error("Patch ditolak (aturan SKILL §7):");
  for (const problem of problems) console.error(`  - ${problem}`);
  process.exit(1);
}

const stale = readdirSync(outDir).filter(
  (entry) => entry.endsWith(".wav") && !written.has(entry),
);
for (const entry of stale) {
  unlinkSync(join(outDir, entry));
  console.log(`hapus ${entry} (tidak ada di patch)`);
}

console.log(
  [
    ["sound", "dur", "peak", "dBFS", "rms", "onset", "low/mid/high", "KB"].join(
      "\t",
    ),
    ...rows.map((row) =>
      [
        row.name,
        `${row.dur}ms`,
        row.peak,
        row.dbfs,
        row.rms,
        `${row.onset}ms`,
        row.bands,
        row.kb,
      ].join("\t"),
    ),
  ].join("\n"),
);
console.log(
  `\n${rows.length} WAV ${sampleRate / 1000} kHz mono 16-bit → assets/sounds/`,
);
