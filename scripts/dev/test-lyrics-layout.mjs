#!/usr/bin/env node
// Tiny self-check for LyricsLayout.js cue handling.
//
// Run from the repo root:  node scripts/dev/test-lyrics-layout.mjs
//
import { readFileSync } from "node:fs";
import { createRequire } from "node:module";
import vm from "node:vm";
import { fileURLToPath } from "node:url";

const require = createRequire(import.meta.url);
const srcPath = new URL(
  "../../quickshell/Modules/Bar/Popout/Dashboard/Music/LyricsLayout.js",
  import.meta.url,
);
let src = readFileSync(fileURLToPath(srcPath), "utf8");
// QML library marker has no Node meaning; drop it for evaluation.
src = src.replace(/^\s*\.pragma library\s*$/m, "");
const ctx = { Math, console };
vm.createContext(ctx);
vm.runInContext(src, ctx);
const { cueSpans, synthesizeCues, rowSegments, fillEdge } = ctx;

let failures = 0;
function check(name, actual, expected) {
  const a = JSON.stringify(actual);
  const e = JSON.stringify(expected);
  if (a === e) {
    console.log(`PASS ${name}`);
  } else {
    failures++;
    console.log(`FAIL ${name}\n  actual:   ${a}\n  expected: ${e}`);
  }
}

// Case 1: duplicate start times in Kugou order.
{
  const part = {
    x: "hello world",
    t: 10,
    e: 14,
    w: [
      { t: 10, e: 10, x: " " },
      { t: 10, e: 11, x: "hello " },
      { t: 11, e: 14, x: "world" },
    ],
  };
  const spans = cueSpans(part);
  check("duplicate: space cue ends at next cue start", spans[0].e, 10);
  check("duplicate: hello cue ends at its word end", spans[1].e, 11);
  check("duplicate: world cue ends at line end", spans[2].e, 14);
}

// Case 2: zero-duration cue on an open-ended line.
{
  const part = { x: "abc", t: 5, e: Infinity, w: [{ t: 5, e: 5, x: "abc" }] };
  const spans = cueSpans(part);
  const segments = rowSegments(
    part.x,
    { start: 0, end: 3 },
    spans,
    (t) => t.length,
  );
  const edge = fillEdge(segments, 5, true, 0);
  check("zero-duration: fill completes at start", edge, 3);
  check(
    "synthesize: end<=start gives no cues",
    synthesizeCues("hello", 10, 10),
    [],
  );
}

if (failures > 0) {
  console.log(`${failures} failure(s)`);
  process.exit(1);
}
console.log("all passed");
