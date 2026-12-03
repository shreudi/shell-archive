import "./BlobJelly.js" as BlobJelly

// Slap-class spring preset: hot close-slap tuning (~7x launcher gain, clamped
// from 0.08/35% — user: too strong). Constants live in BlobJelly.js.

MatusJelly {
    gain: BlobJelly.slapGain
    maxStretch: BlobJelly.slapMaxStretch
}
