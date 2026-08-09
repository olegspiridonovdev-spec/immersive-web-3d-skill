# Choreography — the four signature transitions

Load this when you're filling the Transition block of the Scene Choreography Contract, or
writing the actual `useFrame` code for a section. Four recipes, all bolted onto the same
spine the scaffold ships — none of them is a new architecture, just a different thing
happening inside a `useFrame`.

---

## The spine, in the real names

Everything below plugs into the three pieces `scaffold.sh` writes into `src/scene/`:

- **`useStageParams()`** (`useStageParams.js`) turns drei's scroll `offset` into one
  shared object, mutated in place every frame: `{ morphProgress, explode, formationIndex,
  tSection, colorMix }`. `morphProgress` eases 0→1 across a section boundary.
  `explode` is a hump — `Math.sin(Math.PI * frac)`, 0 at rest, 1 at the transition's
  midpoint, back to 0 on the far side. `tSection` is the raw 0→1 local progress the hump
  is built from. `colorMix` tracks global scroll position for palette shifts; it's
  computed and handed to you, but the shipped `PointPool` doesn't consume it yet — the
  per-point gradient there is fixed by index, not by scroll. Wire it up if a recipe wants
  a scroll-driven palette shift. Because the object is mutated rather than replaced,
  **read it inside a `useFrame`, never during render** — R3F doesn't re-render on mutation.
- **`sampleFormation(name, count)`** (`formations.js`) returns a `Float32Array` of
  exactly `count` points for `'sphere' | 'torusknot' | 'grid'`. Every formation returns
  the same point count on purpose — that's what lets point `i` keep its identity as the
  shape changes under it.
- **`<PointPool count formations params look />`** (`PointPool.jsx`) is the one
  persistent geometry: a single `<points>` object created once, never unmounted between
  sections. Its `useFrame` lerps between `formations[formationIndex]` and
  `formations[formationIndex + 1]` by `morphProgress`, then adds a curl-noise offset
  scaled by `explode`.
- **`<Experience look sections>`** (`Experience.jsx`) wires `<ScrollControls>`, builds
  one `formations[]` array up front (one entry per section), and mounts `<Stage>` →
  `<PointPool>` inside it.

The scaffold ships exactly one of the four recipes below wired end to end — recipe 2. The
other three are written the same way but aren't in the generated `PointPool.jsx`; you add
them by extending or replacing its `useFrame`, or by writing a sibling component that
reads the same `useStageParams()` object.

---

## The four recipes, at a glance

| # | Recipe | Technique | Best for | Fails when |
|---|---|---|---|---|
| 1 | Morph-target interpolation | GPU morph targets, `morphTargetInfluences[0] = morphProgress` | logo→object, shape-to-shape on a solid mesh | vertex count/order doesn't match between A and B — tearing, garbage normals |
| 2 | Shatter → disperse → reassemble | `PointPool`'s position lerp + curl-noise displacement, driven by `morphProgress`/`explode` | the headline break-apart-and-reform move — what the scaffold ships | points aren't recycled (buffer replaced instead of lerped in place) — a hard pop instead of a flow |
| 3 | Exploded-view assembly | Discrete parts offset from a rest position along a per-part vector, scaled by `explode` | the architectural preset — an HVAC unit, a building assembling | more than ~30 parts — reads as scatter, not assembly |
| 4 | Fluid / noise-displacement melt | The same curl-noise term as recipe 2, but sustained across the section instead of peaked | the organic preset, blob-to-blob | amplitude never resolves to a held shape — a "wobbling blob" with no beat |

---

## Recipe 1 — Morph-target interpolation

**What it is.** Two geometries with identical vertex count and winding, aligned so index
`i` means the same corner in both. Three's native morph-target system interpolates
between them on the GPU.

**Technique.** `geometryA.morphAttributes.position = [geometryB.attributes.position]`,
set up once. Every frame, set the mesh's `morphTargetInfluences[0]` to `morphProgress`.
No CPU loop, no `needsUpdate` — the interpolation happens in the vertex shader. Aligning
two geometries vertex-for-vertex is the fiddly part; that's export/topology mechanics,
not R3F, so see `threejs-webgl` for it.

**When to use.** A solid mesh (not a particle cloud) needs to become a different solid
mesh — a logo resolving into a product silhouette, one architectural volume becoming
another. Skip `sampleFormation`/`PointPool` entirely for this recipe; it's an alternative
to the point pool, not a layer on top of it.

**Code sketch:**

```jsx
import { useRef } from 'react'
import { useFrame } from '@react-three/fiber'
import { useStageParams } from './useStageParams.js'

// geometry.morphAttributes.position = [targetGeometry.attributes.position] must already
// be set up, with both geometries built so vertex i is the same corner in each (see
// threejs-webgl for the alignment mechanics — this file only drives the influence).
function MorphMesh({ geometry }) {
  const ref = useRef()
  const params = useStageParams()

  // Read params.morphProgress here, inside useFrame — not destructured above. The
  // object useStageParams() returns is mutated in place every frame (see the spine
  // section above); a destructured `const { morphProgress }` would freeze at render time
  // and never see an update.
  useFrame(() => {
    ref.current.morphTargetInfluences[0] = params.morphProgress
  })

  return (
    <mesh ref={ref} geometry={geometry}>
      <meshStandardMaterial />
    </mesh>
  )
}
```

**Failure mode.** Vertex counts or winding order don't match between the two geometries —
the interpolation still runs, but it connects unrelated vertices, so the mesh tears or
folds through itself mid-morph instead of resolving cleanly.

---

## Recipe 2 — Shatter → disperse → reassemble

**What it is.** The scaffold's hero move, and the only recipe shipped end to end. One
point pool lerps toward the next formation while a curl-noise term scatters it mid-flight,
so it reads as breaking apart and reforming rather than sliding.

**Technique.** Pulled verbatim — nothing paraphrased — from the two files that implement
it.

`src/scene/useStageParams.js` — offset becomes the per-section params, `explode` humps:

```js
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
```

`src/scene/PointPool.jsx` — the lerp + curl-noise swirl, run once per point per frame:

```js
useFrame((state) => {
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
```

**When to use.** This is the default — reach for it first for any section-to-section
transition where the subject is a point cloud, not a solid mesh. Every other recipe here
is a deliberate departure from it.

**Failure mode.** The position buffer gets replaced (a new `Float32Array` swapped in)
instead of lerped element-by-element in an existing one. Point identity is lost, the
`needsUpdate` interpolation has nothing continuous to interpolate from, and the transition
hard-cuts instead of flowing.

---

## Recipe 3 — Exploded-view assembly

**What it is.** Discrete parts, each with a rest position and its own outward direction,
that fly apart and lock together as `explode` rises and falls.

**Technique.** drei's `<Instances>`/`<Instance>` for one draw call across all parts;
each instance's position is `rest + out * explode`, written in a `useFrame` — same rule
as everywhere else: `useStageParams()`'s object is mutated in place, so read it inside
`useFrame`, not in JSX during render.

**When to use.** The architectural preset, or any narrative about a whole made of
countable pieces — an HVAC unit's parts, a building's floors, a product's components.

**Code sketch:**

```jsx
import { useRef } from 'react'
import { useFrame } from '@react-three/fiber'
import { Instances, Instance } from '@react-three/drei'
import { useStageParams } from './useStageParams.js'

// Each part carries its own rest position and the direction it explodes along.
const PARTS = [
  { rest: [0, 0, 0], out: [0, 1.5, 0] },
  { rest: [0.8, 0, 0], out: [1.6, 0.4, 0.2] },
  { rest: [-0.8, 0, 0], out: [-1.6, 0.4, -0.2] },
]

function ExplodedAssembly() {
  const refs = useRef([])
  const params = useStageParams()

  // params.explode is a field on one mutated-in-place object (see useStageParams.js) —
  // reading params.explode during render would only ever see its first value. PointPool
  // reads it the same way, inside useFrame.
  useFrame(() => {
    PARTS.forEach((part, i) => {
      const inst = refs.current[i]
      if (!inst) return
      inst.position.set(
        part.rest[0] + part.out[0] * params.explode,
        part.rest[1] + part.out[1] * params.explode,
        part.rest[2] + part.out[2] * params.explode,
      )
    })
  })

  return (
    <Instances limit={PARTS.length}>
      <boxGeometry args={[0.6, 0.6, 0.6]} />
      <meshStandardMaterial />
      {PARTS.map((_, i) => (
        <Instance key={i} ref={(el) => (refs.current[i] = el)} />
      ))}
    </Instances>
  )
}
```

**Failure mode.** Past roughly 30 parts the eye can no longer track individual pieces
flying apart and locking together — it just reads as scatter, and the "assembly" idea is
gone. If the subject genuinely has more pieces than that, group them before exploding.

---

## Recipe 4 — Fluid / noise-displacement melt

**What it is.** The same curl-noise displacement recipe 2 uses for its shatter, but held
open across the whole section instead of humping up and back down — a sustained,
breathing distortion rather than a burst.

**Technique.** Swap `explode` (which returns to 0 by design — see the `useStageParams.js`
snippet above) for `tSection` as the amplitude source, since `tSection` doesn't reset to
zero at the section's end the way `explode` does mid-hump. Slow the frequencies down so it
reads as heavy and liquid rather than shattering. This is still a CPU loop over the point
pool, same cost profile as recipe 2; for a GPU vertex-shader version once that loop shows
up in a profile, see `threejs-webgl`.

**When to use.** The organic preset — blob resolving into blob, nothing with hard edges
or discrete parts.

**Code sketch** (a variant of `PointPool.jsx`'s own `useFrame`):

```js
useFrame((state) => {
  const t = state.clock.elapsedTime
  const arr = points.geometry.attributes.position.array
  const amp = 0.9 * params.tSection // sustained, not peaked like explode
  const freq = 0.25
  for (let i = 0; i < count; i++) {
    const ix = i * 3, iy = ix + 1, iz = ix + 2
    arr[ix] += amp * Math.sin(arr[iy] * freq + t * 0.6)
    arr[iy] += amp * Math.sin(arr[iz] * freq + t * 0.5)
    arr[iz] += amp * Math.sin(arr[ix] * freq + t * 0.4)
  }
  points.geometry.attributes.position.needsUpdate = true
})
```

**Failure mode.** The "wobbling blob": a constant-amplitude noise term with no head
state, turn, and tail state (block 2 of the Choreography Contract) is wallpaper, not a
beat — it never resolves into anything the eye can name.

---

For raw Three.js/R3F API depth (geometry setup, materials, shader mechanics) not covered
here, see `threejs-webgl`. For the palette and postprocessing each recipe should be
rendered through, see [`looks.md`](looks.md). For scoring whether a transition actually
reads once it's running, see [`critique.md`](critique.md).
