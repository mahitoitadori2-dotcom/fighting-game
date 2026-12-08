// SHADOW VOICE (2026-12-06): the Unnamed Figure's line in BELLY OF THE MONSTROSITY ("Not so strong now, huh?").
//   node tools/shadow_voice.js <in.wav> <out.wav> [pitch=0.80]
// Windows TTS in -> trim the silence -> pitch DOWN (slower + lower) -> soft low-pass -> a sewer echo -> normalize.
// No distortion (unlike deep_fry_voice.js): a calm, smug voice from the dark. Replace the output with a better
// recording (ElevenLabs or a real voice) any time - same file name: audio/voice/figure_not_so_strong.wav
const fs = require('fs');

function readWav(file) {
  const b = fs.readFileSync(file);
  let o = 12, rate = 22050, ch = 1, bits = 16, data = null;
  while (o < b.length - 8) {
    const id = b.toString('ascii', o, o + 4), size = b.readUInt32LE(o + 4);
    if (id === 'fmt ') { ch = b.readUInt16LE(o + 10); rate = b.readUInt32LE(o + 12); bits = b.readUInt16LE(o + 22); }
    if (id === 'data') data = b.subarray(o + 8, o + 8 + size);
    o += 8 + size + (size & 1);
  }
  if (bits !== 16) throw new Error('only 16-bit PCM');
  const n = data.length / 2 / ch, out = new Float32Array(n);
  for (let i = 0; i < n; i++) out[i] = data.readInt16LE(i * 2 * ch) / 32768;
  return { rate, s: out };
}

function writeWav(file, rate, s) {
  const b = Buffer.alloc(44 + s.length * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + s.length * 2, 4); b.write('WAVE', 8);
  b.write('fmt ', 12); b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22);
  b.writeUInt32LE(rate, 24); b.writeUInt32LE(rate * 2, 28); b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34);
  b.write('data', 36); b.writeUInt32LE(s.length * 2, 40);
  for (let i = 0; i < s.length; i++) b.writeInt16LE(Math.max(-32767, Math.min(32767, Math.round(s[i] * 32767))), 44 + i * 2);
  fs.writeFileSync(file, b);
}

const [, , inp, outp, pArg] = process.argv;
const pitch = parseFloat(pArg || '0.80');
const { rate, s } = readWav(inp);
let a = 0, z = s.length - 1;
while (a < z && Math.abs(s[a]) < 0.01) a++;
while (z > a && Math.abs(s[z]) < 0.01) z--;
const src = s.subarray(Math.max(0, a - 200), Math.min(s.length, z + 200));
const n = Math.floor(src.length / pitch);
let y = new Float32Array(n);
for (let i = 0; i < n; i++) {                       // Resample slower = lower
  const f = i * pitch, k = Math.floor(f), t = f - k;
  y[i] = (src[k] || 0) * (1 - t) + (src[k + 1] || 0) * t;
}
let lp = 0;
for (let i = 0; i < n; i++) { lp += (y[i] - lp) * 0.45; y[i] = lp; }   // Soft low-pass
const echo = Math.floor(rate * 0.19), tail = Math.floor(rate * 0.9);
const out = new Float32Array(n + tail);
for (let i = 0; i < n; i++) out[i] += y[i];
for (let i = 0; i < out.length; i++) {             // Sewer echo (a few fading repeats)
  if (i >= echo) out[i] += out[i - echo] * 0.28;
}
let peak = 0;
for (const v of out) peak = Math.max(peak, Math.abs(v));
for (let i = 0; i < out.length; i++) out[i] = out[i] / (peak || 1) * 0.9;
writeWav(outp, rate, out);
console.log(`shadow voice: ${(out.length / rate).toFixed(2)} s -> ${outp}`);
