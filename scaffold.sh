#!/usr/bin/env bash
# immersive-web-3d / scaffold.sh
# Generates a runnable Vite + React + React-Three-Fiber starter with ONE working
# section->section shatter->reassemble transition on the shared "stage-parameter"
# spine. Writes files only — it NEVER runs `npm install`.
#
# Usage:
#   ./scaffold.sh --dir PATH [options]
#
# Options:
#   --dir PATH        target project directory (required)
#   --look NAME       particle | minimal | architectural | organic  (default particle)
#   --sections N      number of scroll sections, 2-6  (default 3)
#   --force           write into a non-empty --dir (overwrites the emitted files)
#   --dry-run         print the file list that WOULD be written, then exit
#   -h, --help        show this help
#
# On success it prints the next step:  cd <dir> && npm install && npm run dev
#
# Dependency versions resolved via `npm view <pkg> version` on 2026-08-08:
#   three                        0.185.1
#   @react-three/fiber           9.7.0
#   @react-three/drei            10.7.8
#   @react-three/postprocessing  3.0.4   (pulls in `postprocessing` ^6.36.6 transitively)
#   lenis                        1.3.26
#   vite                         8.2.1
#   @vitejs/plugin-react         6.0.5
#   react                        19.2.8
#   react-dom                    19.2.8
# They are caret-pinned in the generated package.json below. Re-run the `npm view`
# loop and bump both this comment and the heredoc when refreshing.
#
# Exit codes: 0 ok | 2 bad usage / refused write
set -uo pipefail

usage() {
  sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'
}

# ---------- defaults ----------
DIR=""
LOOK="particle"
SECTIONS=3
FORCE=0
DRY=0

# ---------- arg parsing (while/case) ----------
while [ $# -gt 0 ]; do
  case "$1" in
    --dir)
      [ $# -ge 2 ] || { echo "ERROR: --dir needs a value" >&2; exit 2; }
      DIR="$2"; shift 2 ;;
    --look)
      [ $# -ge 2 ] || { echo "ERROR: --look needs a value" >&2; exit 2; }
      LOOK="$2"; shift 2 ;;
    --sections)
      [ $# -ge 2 ] || { echo "ERROR: --sections needs a value" >&2; exit 2; }
      SECTIONS="$2"; shift 2 ;;
    --force)     FORCE=1; shift ;;
    --dry-run)   DRY=1; shift ;;
    -h|--help)   usage; exit 0 ;;
    *) echo "ERROR: unknown argument '$1' (try --help)" >&2; exit 2 ;;
  esac
done

# ---------- validation ----------
[ -n "$DIR" ] || { echo "ERROR: --dir PATH is required." >&2; exit 2; }

case "$LOOK" in
  particle|minimal|architectural|organic) ;;
  *) echo "ERROR: --look must be one of particle, minimal, architectural, organic." >&2; exit 2 ;;
esac

case "$SECTIONS" in
  ''|*[!0-9]*) echo "ERROR: --sections must be an integer." >&2; exit 2 ;;
esac
if [ "$SECTIONS" -lt 2 ] || [ "$SECTIONS" -gt 6 ]; then
  echo "ERROR: --sections must be between 2 and 6." >&2
  exit 2
fi

# All four looks are wired; the emitted site.config.js and looks/index.js selector pick
# the matching module by name (falling back to particle for any unrecognized value).
EFFECTIVE_LOOK="$LOOK"

# ---------- preflight (warn, never fail) ----------
if command -v node >/dev/null 2>&1; then
  NODE_MAJOR=$(node -v 2>/dev/null | sed -E 's/^v([0-9]+).*/\1/')
  case "$NODE_MAJOR" in ''|*[!0-9]*) NODE_MAJOR="" ;; esac
  if [ -n "$NODE_MAJOR" ] && [ "$NODE_MAJOR" -lt 18 ]; then
    echo "WARN: Node $NODE_MAJOR detected; this starter expects Node >= 18." >&2
  fi
else
  echo "WARN: node not found on PATH. Install Node >= 18 before 'npm run dev'." >&2
fi
command -v npm >/dev/null 2>&1 || \
  echo "WARN: npm not found on PATH; you'll need it for 'npm install && npm run dev'." >&2

# ---------- non-empty dir guard ----------
if [ -d "$DIR" ] && [ -n "$(ls -A "$DIR" 2>/dev/null)" ] && [ "$FORCE" -ne 1 ]; then
  echo "ERROR: '$DIR' exists and is not empty. Re-run with --force to write into it." >&2
  exit 2
fi

# ---------- file manifest ----------
FILES="package.json
vite.config.js
index.html
README.md
src/main.jsx
src/styles.css
src/App.jsx
src/site.config.js
src/scene/Experience.jsx
src/scene/useStageParams.js
src/scene/PointPool.jsx
src/scene/formations.js
src/scene/looks/particle.js
src/scene/looks/minimal.js
src/scene/looks/architectural.js
src/scene/looks/organic.js
src/scene/looks/index.js"

if [ "$DRY" -eq 1 ]; then
  echo "DRY RUN — would write these files into '$DIR' (look=$EFFECTIVE_LOOK, sections=$SECTIONS):"
  printf '%s\n' "$FILES" | while IFS= read -r f; do echo "  $DIR/$f"; done
  exit 0
fi

# ---------- write ----------
mkdir -p "$DIR/src/scene/looks" || { echo "ERROR: cannot create '$DIR'." >&2; exit 2; }

# package.json — caret-pinned to the versions resolved on 2026-08-08 (see header).
cat > "$DIR/package.json" <<'PKG'
{
  "name": "immersive-web-3d-app",
  "private": true,
  "version": "0.1.0",
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "@react-three/drei": "^10.7.8",
    "@react-three/fiber": "^9.7.0",
    "@react-three/postprocessing": "^3.0.4",
    "lenis": "^1.3.26",
    "react": "^19.2.8",
    "react-dom": "^19.2.8",
    "three": "^0.185.1"
  },
  "devDependencies": {
    "@vitejs/plugin-react": "^6.0.5",
    "vite": "^8.2.1"
  }
}
PKG

cat > "$DIR/vite.config.js" <<'VITECFG'
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

// One persistent WebGL scene, one continuous camera path — see src/scene/.
export default defineConfig({
  plugins: [react()],
})
VITECFG

cat > "$DIR/index.html" <<'INDEXHTML'
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <meta name="color-scheme" content="dark light" />
    <title>Immersive Web 3D</title>
  </head>
  <body>
    <div id="root"></div>
    <!-- All dependencies come from npm via Vite. No external CDNs. -->
    <script type="module" src="/src/main.jsx"></script>
  </body>
</html>
INDEXHTML

cat > "$DIR/README.md" <<'READMEMD'
# Immersive Web 3D — starter

A persistent, scroll-choreographed 3D background: one point pool that **shatters and
reassembles** as you scroll from section to section. Generated by `scaffold.sh`.

```bash
npm install
npm run dev      # open the printed URL and scroll
npm run build    # production build into dist/
```

## The Iron Law

One persistent `<Canvas>`, one continuous camera path. Sections are *moments* within it —
never remount the canvas or swap scenes per section.

## Where to edit

| File | What it owns |
|------|--------------|
| `src/App.jsx` | The DOM `<section>`s (their copy) + the fixed `<Canvas>`. Change section text here. |
| `src/site.config.js` | `SECTIONS` (2–6) and `LOOK`. Re-scaffold or edit to change counts. |
| `src/scene/Experience.jsx` | `<ScrollControls>`, the camera dolly, postprocessing, reduced-motion guard. |
| `src/scene/useStageParams.js` | Scroll offset → `{ morphProgress, explode, formationIndex, tSection, colorMix }`. |
| `src/scene/formations.js` | `sampleFormation(name, count)` — the shapes points morph between. Add your own here. |
| `src/scene/PointPool.jsx` | The single points object; lerps A→B + curl-noise dispersal each frame. |
| `src/scene/looks/index.js` | Selects a look module by name (`particle`/`minimal`/`architectural`/`organic`), defaulting to `particle`. |
| `src/scene/looks/particle.js` | Material + bloom + palette preset. `minimal.js`, `architectural.js`, `organic.js` are its siblings — same shape, different values. |

## To add a section

1. Bump `SECTIONS` in `src/site.config.js` (max 6) — this alone works: `SECTION_COPY` and
   `FORMATION_CYCLE` are both indexed with `% length`, so the new section renders
   immediately. It just **repeats** an existing shape and copy block rather than being new.
2. To make it unique, add an entry to `FORMATION_CYCLE` in `src/scene/Experience.jsx` and
   a matching entry to `SECTION_COPY` in `src/App.jsx`. The point pool already carries
   every point's identity across the new formation either way.

## Accessibility

Respects `prefers-reduced-motion: reduce`: the scene renders one static frame and the
animation loop stops. DOM section text stays readable above the scene; the canvas never
shifts layout.
READMEMD

cat > "$DIR/src/main.jsx" <<'MAINJSX'
import { createRoot } from 'react-dom/client'
import App from './App.jsx'
import './styles.css'

createRoot(document.getElementById('root')).render(<App />)
MAINJSX

cat > "$DIR/src/styles.css" <<'STYLESCSS'
:root {
  color-scheme: dark;
}

* {
  box-sizing: border-box;
}

html,
body,
#root {
  margin: 0;
  padding: 0;
  height: 100%;
}

body {
  background: #04050a;
  color: #f4f6ff;
  font-family: ui-sans-serif, system-ui, -apple-system, "Segoe UI", Roboto, Helvetica,
    Arial, sans-serif;
  -webkit-font-smoothing: antialiased;
}

/*
 * The WebGL canvas is a fixed, full-viewport background. drei's <ScrollControls>
 * appends its scroll container as a SIBLING of the canvas inside this same element,
 * so the section DOM (via <Scroll html>) paints over the fixed scene. We do not set
 * z-index:-1 here on purpose: that would push the interactive scroll layer behind the
 * page and break scrolling. The fixed background effect is preserved either way.
 */
.scene-canvas {
  position: fixed;
  inset: 0;
}

/* Sections rendered as real, readable DOM over the scene (no layout shift). */
.section {
  height: 100vh;
  width: 100vw;
  display: flex;
  align-items: center;
  padding: 0 clamp(1.5rem, 8vw, 10rem);
}

.section-inner {
  max-width: 34ch;
}

.kicker {
  display: inline-block;
  margin-bottom: 1rem;
  font-size: 0.8rem;
  letter-spacing: 0.28em;
  text-transform: uppercase;
  opacity: 0.7;
}

.section h2 {
  margin: 0 0 1rem;
  font-size: clamp(2.2rem, 6vw, 4.5rem);
  line-height: 1.02;
  font-weight: 650;
  letter-spacing: -0.02em;
  text-shadow: 0 2px 40px rgba(0, 0, 0, 0.55);
}

.section p {
  margin: 0;
  font-size: clamp(1rem, 1.6vw, 1.25rem);
  line-height: 1.6;
  opacity: 0.82;
  text-shadow: 0 1px 24px rgba(0, 0, 0, 0.6);
}
STYLESCSS

# site.config.js — the ONLY file with scaffold-time values injected (numbers/strings,
# no JS `$` expansion), so App.jsx and the scene can stay static heredocs.
cat > "$DIR/src/site.config.js" <<CONFIG
// Generated by scaffold.sh. Edit SECTIONS (2-6) or LOOK, then restart the dev server.
export const SECTIONS = $SECTIONS
export const LOOK = '$EFFECTIVE_LOOK'
CONFIG

cat > "$DIR/src/App.jsx" <<'APPJSX'
import { Canvas } from '@react-three/fiber'
import { Experience } from './scene/Experience.jsx'
import { usePrefersReducedMotion } from './scene/useStageParams.js'
import { SECTIONS, LOOK } from './site.config.js'

// Copy for each scroll section. Cycles if SECTIONS exceeds the list length.
const SECTION_COPY = [
  { kicker: '01 — Form', title: 'It begins as a sphere.', body: 'A single field of points, held in one persistent scene.' },
  { kicker: '02 — Break', title: 'Scroll, and it shatters.', body: 'The same points disperse through curl noise, then reassemble — nothing is remounted.' },
  { kicker: '03 — Reform', title: 'One camera, one path.', body: 'Every point keeps its identity across formations. Sections are moments within the move.' },
  { kicker: '04 — Drift', title: 'A quieter passage.', body: 'The structure holds while the camera keeps easing along its arc.' },
  { kicker: '05 — Lattice', title: 'Order out of noise.', body: 'The cloud settles into a measured three-dimensional grid.' },
  { kicker: '06 — Return', title: 'The loop closes.', body: 'Back toward the start — the canvas never remounted once.' },
]

export default function App() {
  const sections = Math.min(Math.max(SECTIONS, 2), 6)
  const reduced = usePrefersReducedMotion()

  return (
    <Canvas
      className="scene-canvas"
      dpr={[1, 2]}
      gl={{ antialias: true, powerPreference: 'high-performance' }}
      camera={{ position: [0, 1.2, 9], fov: 60 }}
      // Reduced motion: render exactly one static frame, then idle (no continuous loop).
      frameloop={reduced ? 'demand' : 'always'}
    >
      <Experience look={LOOK} sections={sections}>
        {Array.from({ length: sections }, (_, i) => {
          const copy = SECTION_COPY[i % SECTION_COPY.length]
          return (
            <section className="section" key={i}>
              <div className="section-inner">
                <span className="kicker">{copy.kicker}</span>
                <h2>{copy.title}</h2>
                <p>{copy.body}</p>
              </div>
            </section>
          )
        })}
      </Experience>
    </Canvas>
  )
}
APPJSX

cat > "$DIR/src/scene/useStageParams.js" <<'STAGEPARAMS'
import { useMemo } from 'react'
import { useFrame } from '@react-three/fiber'
import { useScroll } from '@react-three/drei'

// Reads the user's OS "reduce motion" preference once. Used to freeze the scene.
export function usePrefersReducedMotion() {
  return useMemo(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return false
    return window.matchMedia('(prefers-reduced-motion: reduce)').matches
  }, [])
}

const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v))
const smoothstep = (t) => t * t * (3 - 2 * t)

/**
 * The shared "stage-parameter" spine. Derives, from drei's scroll offset each frame:
 *   morphProgress  0->1 eased  — how far between formation[i] and formation[i+1]
 *   explode        0->1->0     — curl-noise dispersal, peaks mid-transition
 *   formationIndex integer     — which formation we are leaving
 *   tSection       0->1 raw    — local progress through the current section
 *   colorMix       0->1        — global scroll position, for palette shifts
 *
 * Returns ONE stable object, mutated in place each frame (read it in another useFrame).
 * Under reduced motion the object stays at its rest value (formation 0), so the scene
 * is a single static frame.
 */
export function useStageParams() {
  const scroll = useScroll()
  const reduced = usePrefersReducedMotion()

  const params = useMemo(
    () => ({ morphProgress: 0, explode: 0, formationIndex: 0, tSection: 0, colorMix: 0 }),
    [],
  )

  useFrame(() => {
    if (reduced) return // frozen at formation 0
    const segments = Math.max(1, (scroll.pages || 1) - 1)
    const offset = clamp(scroll.offset, 0, 1)
    const scaled = offset * segments
    let index = Math.floor(scaled)
    if (index > segments - 1) index = segments - 1
    if (index < 0) index = 0
    const frac = clamp(scaled - index, 0, 1)

    params.formationIndex = index
    params.tSection = frac
    params.morphProgress = smoothstep(frac)
    params.explode = Math.sin(Math.PI * frac) // 0 at rest, 1 at mid-transition
    params.colorMix = offset
  })

  return params
}
STAGEPARAMS

cat > "$DIR/src/scene/formations.js" <<'FORMATIONS'
import * as THREE from 'three'

// Every formation returns EXACTLY `count` points (Float32Array, xyz interleaved) so a
// given point keeps its identity from one formation to the next — the prerequisite for
// clean morphing. Names: 'sphere' | 'torusknot' | 'grid'.

// Pick `count` evenly-spaced samples from a source of `sourceCount` candidate points.
function evenSubsample(getPoint, sourceCount, count) {
  const out = new Float32Array(count * 3)
  for (let i = 0; i < count; i++) {
    const src = Math.floor((i * sourceCount) / count) % sourceCount
    const p = getPoint(src)
    out[i * 3] = p[0]
    out[i * 3 + 1] = p[1]
    out[i * 3 + 2] = p[2]
  }
  return out
}

// Fibonacci sphere — even distribution, no pole clustering.
function sphere(count) {
  const out = new Float32Array(count * 3)
  const R = 2.2
  const golden = Math.PI * (3 - Math.sqrt(5))
  const denom = Math.max(1, count - 1)
  for (let i = 0; i < count; i++) {
    const y = 1 - (i / denom) * 2
    const r = Math.sqrt(Math.max(0, 1 - y * y))
    const theta = golden * i
    out[i * 3] = Math.cos(theta) * r * R
    out[i * 3 + 1] = y * R
    out[i * 3 + 2] = Math.sin(theta) * r * R
  }
  return out
}

// Torus knot surface, sampled from three's own tube math (no hand-rolled Frenet frame).
function torusknot(count) {
  const geo = new THREE.TorusKnotGeometry(1.4, 0.45, 700, 24, 2, 3)
  const pos = geo.attributes.position
  const result = evenSubsample(
    (i) => [pos.getX(i), pos.getY(i), pos.getZ(i)],
    pos.count,
    count,
  )
  geo.dispose()
  return result
}

// Filled cube lattice, evenly subsampled so density stays uniform for any count.
function grid(count) {
  const side = Math.max(2, Math.ceil(Math.cbrt(count)))
  const total = side * side * side
  const span = 4
  const d = side - 1
  return evenSubsample(
    (idx) => {
      const x = idx % side
      const y = Math.floor(idx / side) % side
      const z = Math.floor(idx / (side * side)) % side
      return [(x / d - 0.5) * span, (y / d - 0.5) * span, (z / d - 0.5) * span]
    },
    total,
    count,
  )
}

const FORMATIONS = { sphere, torusknot, grid }

export function sampleFormation(name, count) {
  const build = FORMATIONS[name] || sphere
  return build(count)
}
FORMATIONS

cat > "$DIR/src/scene/looks/particle.js" <<'PARTICLE'
import * as THREE from 'three'

// Particle / data-morph preset: additive points, emissive-driven bloom, dark bg with a
// neon gradient palette. This is the look the scaffold demo ships on.
export const particle = {
  name: 'particle',
  background: '#04050a',
  pointSize: 0.05,
  colorA: '#4cc9ff', // cyan
  colorB: '#ff5ea8', // magenta
  blending: THREE.AdditiveBlending,
  bloom: {
    intensity: 1.2,
    luminanceThreshold: 0.12,
    luminanceSmoothing: 0.9,
    mipmapBlur: true,
  },
}
PARTICLE

cat > "$DIR/src/scene/looks/minimal.js" <<'MINIMAL'
import * as THREE from 'three'

// Premium-minimal preset: glass/metal, near-monochrome + one warm accent, calm and
// expensive. Normal (non-additive) blending keeps points from blooming into a neon haze;
// bloom stays subtle; a light depth-of-field pass reads as a soft macro-lens fall-off.
export const minimal = {
  name: 'minimal',
  background: '#0c0d10',
  pointSize: 0.035,
  colorA: '#e9e7e1', // near-white silver
  colorB: '#c9a961', // warm brass accent
  blending: THREE.NormalBlending,
  bloom: {
    intensity: 0.35,
    luminanceThreshold: 0.4,
    luminanceSmoothing: 0.9,
    mipmapBlur: true,
  },
  // Optional extra postprocessing knob — Experience.jsx adds a <DepthOfField> pass only
  // when a look provides this field, so looks without it (particle) are unaffected.
  depthOfField: {
    focusDistance: 0.02,
    focalLength: 0.05,
    bokehScale: 3,
  },
}
MINIMAL

cat > "$DIR/src/scene/looks/architectural.js" <<'ARCHITECTURAL'
import * as THREE from 'three'

// Architectural / wireframe preset: blueprint palette, crisp read, light edge bloom.
// Normal blending plus a smaller point size keep the cloud reading as drawn lines rather
// than a glowing gas; bloom is tight (higher threshold, lower intensity) for restraint.
export const architectural = {
  name: 'architectural',
  background: '#0a1622',
  pointSize: 0.03,
  colorA: '#4c86c2', // blueprint blue
  colorB: '#9aa7b0', // concrete / steel
  blending: THREE.NormalBlending,
  bloom: {
    intensity: 0.5,
    luminanceThreshold: 0.45,
    luminanceSmoothing: 0.5,
    mipmapBlur: true,
  },
}
ARCHITECTURAL

cat > "$DIR/src/scene/looks/organic.js" <<'ORGANIC'
import * as THREE from 'three'

// Organic / fluid preset: soft iridescent gradient, dreamy bloom with a touch of
// chromatic aberration to sell a fluid-lens feel. Additive blending lets the pastel
// tones glow into each other instead of reading as flat dots.
export const organic = {
  name: 'organic',
  background: '#0c0716',
  pointSize: 0.06,
  colorA: '#ff9ecb', // pastel pink
  colorB: '#7cf7d0', // neon mint
  blending: THREE.AdditiveBlending,
  bloom: {
    intensity: 1.4,
    luminanceThreshold: 0.1,
    luminanceSmoothing: 0.85,
    mipmapBlur: true,
  },
  // Optional extra postprocessing knob — see minimal.js's depthOfField comment.
  chromaticAberration: {
    offset: [0.0015, 0.0015],
  },
}
ORGANIC

cat > "$DIR/src/scene/looks/index.js" <<'LOOKSINDEX'
import { particle } from './particle.js'
import { minimal } from './minimal.js'
import { architectural } from './architectural.js'
import { organic } from './organic.js'

// Every look exports the same flat preset shape (see particle.js): background,
// pointSize, colorA/colorB, blending, bloom, plus optional extra postprocessing knobs
// (depthOfField, chromaticAberration). Experience.jsx reads whichever optional fields
// are present — it never branches on a look's name.
export const LOOKS = { particle, minimal, architectural, organic }

export function getLook(name) {
  return LOOKS[name] || particle
}
LOOKSINDEX

cat > "$DIR/src/scene/PointPool.jsx" <<'POINTPOOL'
import { useMemo, useRef } from 'react'
import { useFrame } from '@react-three/fiber'
import * as THREE from 'three'

/**
 * ONE persistent points object. Each frame it lerps every point between
 * formations[formationIndex] and formations[formationIndex + 1] by `morphProgress`,
 * then adds a curl-noise offset scaled by `explode` (the shatter). The buffer is never
 * recreated between sections — that is what makes structures flow into one another.
 *
 * Props: count, formations (Float32Array[]), params (from useStageParams), look (preset),
 * reduced (prefers-reduced-motion — gates this component's own useFrame; see below).
 */
export function PointPool({ count, formations, params, look, reduced }) {
  const ref = useRef()

  // Initial buffer = formation 0; per-point color = gradient across the pool.
  const buffers = useMemo(() => {
    const positions = new Float32Array(formations[0]) // copy so we never mutate the source
    const colors = new Float32Array(count * 3)
    const ca = new THREE.Color(look.colorA)
    const cb = new THREE.Color(look.colorB)
    const tmp = new THREE.Color()
    const denom = Math.max(1, count - 1)
    for (let i = 0; i < count; i++) {
      tmp.copy(ca).lerp(cb, i / denom)
      colors[i * 3] = tmp.r
      colors[i * 3 + 1] = tmp.g
      colors[i * 3 + 2] = tmp.b
    }
    return { positions, colors }
  }, [count, formations, look])

  useFrame((state) => {
    // Every useFrame in the scene must be gated the same way: check reduced motion FIRST,
    // before touching any state. The buffer is already initialized to formations[0] (see
    // the useMemo above), so returning here still renders the correct static first frame.
    if (reduced) return
    const points = ref.current
    if (!points) return
    const t = state.clock.elapsedTime
    const mp = params.morphProgress
    const explode = params.explode
    const n = formations.length
    const a = formations[Math.min(params.formationIndex, n - 1)]
    const b = formations[Math.min(params.formationIndex + 1, n - 1)]
    const arr = points.geometry.attributes.position.array

    const amp = 1.8
    const freq = 0.45
    for (let i = 0; i < count; i++) {
      const ix = i * 3
      const iy = ix + 1
      const iz = ix + 2
      const ax = a[ix]
      const ay = a[iy]
      const az = a[iz]
      let x = ax + (b[ix] - ax) * mp
      let y = ay + (b[iy] - ay) * mp
      let z = az + (b[iz] - az) * mp
      if (explode > 0.001) {
        const e = explode * amp
        // Cheap divergence-y swirl — reads as a shatter/disperse cloud, costs 3 sins.
        x += e * Math.sin(y * freq + t)
        y += e * Math.sin(z * freq + t * 1.13)
        z += e * Math.sin(x * freq + t * 0.87)
      }
      arr[ix] = x
      arr[iy] = y
      arr[iz] = z
    }
    points.geometry.attributes.position.needsUpdate = true
    points.rotation.y = t * 0.03 // slow, motivated drift
  })

  return (
    <points ref={ref} frustumCulled={false}>
      <bufferGeometry>
        <bufferAttribute attach="attributes-position" args={[buffers.positions, 3]} />
        <bufferAttribute attach="attributes-color" args={[buffers.colors, 3]} />
      </bufferGeometry>
      <pointsMaterial
        size={look.pointSize}
        vertexColors
        transparent
        opacity={0.9}
        depthWrite={false}
        sizeAttenuation
        blending={look.blending ?? THREE.AdditiveBlending}
      />
    </points>
  )
}
POINTPOOL

cat > "$DIR/src/scene/Experience.jsx" <<'EXPERIENCE'
import { useMemo } from 'react'
import { useFrame, useThree } from '@react-three/fiber'
import { ScrollControls, Scroll, useScroll } from '@react-three/drei'
import { EffectComposer, Bloom, DepthOfField, ChromaticAberration } from '@react-three/postprocessing'
import { useStageParams, usePrefersReducedMotion } from './useStageParams.js'
import { PointPool } from './PointPool.jsx'
import { sampleFormation } from './formations.js'
import { getLook } from './looks/index.js'

const FORMATION_CYCLE = ['sphere', 'torusknot', 'grid']
const POINT_COUNT = 14000

// Everything that needs the scroll context lives here, inside <ScrollControls>.
function Stage({ preset, sections }) {
  const params = useStageParams()
  const scroll = useScroll()
  const reduced = usePrefersReducedMotion()
  const camera = useThree((s) => s.camera)

  // Build one formation per section; every point shares identity across them all.
  const formations = useMemo(() => {
    const list = []
    for (let i = 0; i < sections; i++) {
      list.push(sampleFormation(FORMATION_CYCLE[i % FORMATION_CYCLE.length], POINT_COUNT))
    }
    return list
  }, [sections])

  // ONE continuous camera dolly keyed on scroll offset (a slow arc + gentle rise).
  useFrame(() => {
    if (reduced) return // static frame: camera stays at its initial position
    const offset = scroll.offset
    const angle = offset * Math.PI * 0.6
    const radius = 9 - offset * 2.5
    camera.position.set(
      Math.sin(angle) * radius,
      1.2 + Math.sin(offset * Math.PI) * 1.4,
      Math.cos(angle) * radius,
    )
    camera.lookAt(0, 0, 0)
  })

  return (
    <PointPool
      count={POINT_COUNT}
      formations={formations}
      params={params}
      look={preset}
      reduced={reduced}
    />
  )
}

/**
 * The scene spine. Wraps <ScrollControls pages={sections}>, mounts the single point
 * pool + the DOM sections (as real HTML over the fixed scene), a bloom pass, and the
 * reduced-motion guard. One persistent canvas — never remounted per section.
 *
 * Props: look (preset name), sections (2-6), children (the section DOM from App).
 */
export function Experience({ look = 'particle', sections = 3, children }) {
  const preset = getLook(look)
  const reduced = usePrefersReducedMotion()

  return (
    <>
      <color attach="background" args={[preset.background]} />
      {/* no effect on unlit points; here for when you add lit meshes (choreography recipes 1 & 3) */}
      <ambientLight intensity={0.4} />
      <ScrollControls pages={sections} damping={reduced ? 0 : 0.2}>
        <Stage preset={preset} sections={sections} />
        <Scroll html>{children}</Scroll>
      </ScrollControls>
      <EffectComposer>
        <Bloom
          intensity={preset.bloom.intensity}
          luminanceThreshold={preset.bloom.luminanceThreshold}
          luminanceSmoothing={preset.bloom.luminanceSmoothing}
          mipmapBlur={preset.bloom.mipmapBlur}
        />
        {/* Optional per-look extras — only rendered when a preset provides them, so
            this stays a uniform read of the preset shape rather than a name branch. */}
        {preset.depthOfField && (
          <DepthOfField
            focusDistance={preset.depthOfField.focusDistance}
            focalLength={preset.depthOfField.focalLength}
            bokehScale={preset.depthOfField.bokehScale}
          />
        )}
        {preset.chromaticAberration && (
          <ChromaticAberration offset={preset.chromaticAberration.offset} />
        )}
      </EffectComposer>
    </>
  )
}
EXPERIENCE

# ---------- done ----------
echo "Scaffolded the '$EFFECTIVE_LOOK' immersive-web-3d starter ($SECTIONS sections) into '$DIR'."
echo "Next: cd $DIR && npm install && npm run dev"
exit 0
