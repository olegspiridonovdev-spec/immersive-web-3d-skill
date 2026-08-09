# Performance & accessibility defaults

Load this while extending the scaffold, before adding a section or swapping a technique.
Split into two lists on purpose: what `scaffold.sh` already bakes in, and what it
deliberately leaves for you to add. Don't assume a goal below is handled just because it's
stated as one — check this file's "you still have to do this" section, which exists
precisely because a couple of the stated goals aren't wired into the generated code yet.

For raw API-level optimization (frustum culling, LOD, geometry merging, texture
compression, draw-call profiling) see the `threejs-webgl` skill's optimization checklist.
For broader web performance practice (Core Web Vitals, image formats, general a11y) see
`modern-web-design`. This file only covers the scene-specific defaults.

---

## Baked in — the scaffold already does this

**`prefers-reduced-motion` → one static frame.** Two files cooperate, and both must stay
wired if you touch either:

- `usePrefersReducedMotion()` in `src/scene/useStageParams.js` reads
  `window.matchMedia('(prefers-reduced-motion: reduce)').matches` once.
- `src/App.jsx` sets `frameloop={reduced ? 'demand' : 'always'}` on `<Canvas>` — under
  reduced motion, R3F renders one frame and then goes idle instead of looping at 60fps.
- `useStageParams()`'s own `useFrame` early-returns when `reduced` is true, so `params`
  stays frozen at `{ morphProgress: 0, explode: 0, formationIndex: 0, ... }` — formation
  0, at rest.
- `Experience.jsx` also sets `ScrollControls`'s `damping` to `0` under reduced motion and
  skips the camera-dolly `useFrame` entirely, so the camera holds its initial
  `[0, 1.2, 9]` position instead of easing along the scroll arc.

Copy-paste check: if you add a second animated element, gate its `useFrame` the same way
— call `usePrefersReducedMotion()` and early-return, exactly like `useStageParams()` does.
One un-gated `useFrame` defeats the whole fallback.

**DPR clamp.** `<Canvas dpr={[1, 2]} ...>` in `src/App.jsx` — R3F won't render above 2x
device pixel ratio no matter how sharp the display is. This is the single highest-leverage
performance line in the whole scaffold; a 3x-DPR phone rendering at 3x instead of 2x is
2.25x the fragment-shader cost for zero visible benefit at arm's length.

**No CLS, fixed background.** `.scene-canvas { position: fixed; inset: 0; }` in
`src/styles.css` takes the canvas out of document flow entirely — it can't push content
around because it never participates in layout. `<Scroll html>` (drei) then paints the
DOM sections as real content over it.

**One draw call — a single points buffer, not thousands of meshes.** `PointPool` is one `<points>` object holding all
`count` points in a single `bufferGeometry` — one draw call for the entire pool,
regardless of section count. Sections don't add draw calls; they add entries to the
`formations[]` array that the same pool lerps between. Contrast with spawning a
`<mesh>` per point, which would be `count` draw calls.

---

## You still have to do this — not automatic

**Mobile / low-GPU instance-count reduction.** `POINT_COUNT = 14000` is a single constant
in `src/scene/Experience.jsx`. The scaffold does not reduce it conditionally — that's a
deliberate scaffold-stays-simple choice, not an oversight, but it means low-end devices
get the same 14k points as a desktop unless you add the check:

```js
const POINT_COUNT =
  typeof window !== 'undefined' && window.matchMedia('(max-width: 768px)').matches
    ? 6000
    : 14000
```

This is also the first knob to turn if the frame-rate check in
[`critique.md`](critique.md) fails on a real device — `PointPool`'s `useFrame` runs a
plain JS `for` loop over every point, every frame (three `Math.sin` calls per point while
`explode > 0`), so cost scales linearly with `POINT_COUNT`. If that loop shows up in a
profile even after trimming the count, the next step is moving the displacement into a
vertex shader — see `threejs-webgl`.

**Lazy canvas.** The scaffold mounts `<Canvas>` synchronously in `App.jsx` on first
render — there's no `React.lazy`/dynamic import around `Experience` or the canvas. That's
fine for a demo; if the 3D scene isn't needed for the initial paint on a real project
(e.g., it starts below the fold), code-split it yourself and mount it after LCP.

**Dev-time frame-rate visibility.** The scaffold does not ship an FPS/stats overlay.
Add drei's `<Stats />` inside `<Experience>` for local development (drei is already a
dependency), or use the browser's own performance panel — don't assume a counter is
on-screen by default when running the critique pass.

---

## Targets

**60fps desktop, 30fps floor on mobile.** Nothing in the scaffold enforces this
automatically — it's a target you verify against with the Frame-rate check in
[`critique.md`](critique.md), not a number baked into any file. If you're under floor on
mobile after trimming `POINT_COUNT`, drop the optional postprocessing pass first
(`depthOfField` on minimal, `chromaticAberration` on organic — see
[`looks.md`](looks.md)) before touching `<Bloom>`, which every look depends on for its
palette to read correctly.
