# Critique — the run-and-screenshot scoring pass

Load this at verify time, after `npm run dev` is up. You have browser automation tools:
**drive the running scene and read the screenshots.** Scoring from memory of the code you
just wrote defeats the purpose — the whole point is to see what actually renders, not
what you intended.

---

## How to run the pass

1. `cd` into the scaffolded project, `npm install && npm run dev`, open the printed URL.
2. Scroll through every section in order. For each section, screenshot: the section at
   rest, and the two mid-transition frames on either side of the boundary (drei's
   `ScrollControls` makes scroll position controllable — or just scroll slowly and
   capture as you pass through `params.explode`'s hump).
3. Score what's on screen against the five checks below. Truth failures (Change,
   Continuity, Fallback) disqualify a section outright; the other two are calibration.
4. Toggle `prefers-reduced-motion` (browser devtools → Rendering tab → "Emulate CSS media
   feature") and reload. Confirm the Fallback check separately — it's easy to pass the
   first four checks and still ship a reduced-motion path that quietly still animates.
5. Make **one** targeted fix from the table below — change one block or one file, not a
   rewrite. Re-run. Repeat at most twice; see "When to stop."

---

## The five checks

| # | Check | What it verifies | Failing looks like |
|---|---|---|---|
| 1 | **Change** | Each section actually transforms — `formationIndex` really advances and the target formation is visibly different from the one before it | Scroll past a section boundary and the point cloud looks the same before and after; with more than 3 sections, `FORMATION_CYCLE` in `Experience.jsx` repeats `sphere → torusknot → grid`, so a "no change" read past section 3 may just be the cycle repeating a shape you already saw — confirm against the cycle before calling it a bug |
| 2 | **Continuity** | Structures flow between formations rather than cutting | A visible pop or jump at the transition — the position buffer looks like it reinitialized rather than lerped; usually means recipe 2's identity-preserving lerp (see [`choreography.md`](choreography.md)) was broken by a formation returning a different point count |
| 3 | **Frame-rate** | The scene holds its budget — 60fps desktop, 30fps floor mobile (see [`performance.md`](performance.md)) | Visible stutter during the `explode` peak (the most expensive moment — the curl-noise term is only added when `explode > 0.001`); the scaffold ships no on-screen counter, so use devtools' performance panel or add drei's `<Stats />` rather than eyeballing it |
| 4 | **Legibility** | DOM section text (`.section h2` / `.section p`) stays readable over the scene at every scroll position | Text washes out against a bright or heavily-bloomed patch of the scene — most likely on `particle` or `organic` (both `AdditiveBlending`, both bloom-hot per [`looks.md`](looks.md)) where a dense cluster of points can blow out under the text; the `text-shadow` in `styles.css` helps but isn't infinite insurance |
| 5 | **Fallback** | `prefers-reduced-motion: reduce` renders one clean static frame and stops | The scene keeps animating with the OS/devtools flag on — check both halves of the gate: `App.jsx`'s `frameloop={reduced ? 'demand' : 'always'}` and `useStageParams()`'s own early-return; either one left un-gated animates under reduced motion |

---

## Failure → one-change fix

| Symptom | Fix |
|---|---|
| Section looks the same before/after its boundary | Check `FORMATION_CYCLE` in `Experience.jsx` assigns a distinct name to that section index; check `morphProgress` actually reaches 1 before the next boundary (the `segments`/`scaled` math in `useStageParams.js`) |
| Hard pop instead of a flow at the boundary | Confirm every entry in `formations[]` came from `sampleFormation(name, POINT_COUNT)` with the *same* `count` — a mismatched count breaks the index-aligned lerp in `PointPool.jsx` |
| Frame-rate drops during the `explode` peak | Lower `POINT_COUNT` in `Experience.jsx` first (see [`performance.md`](performance.md)); if that's not enough, the per-point `Math.sin` swirl is the next thing to move to a shader |
| Frame-rate is fine at rest but drops under bloom | Turn down the active look's `bloom.intensity` in `src/scene/looks/*.js`, not the point count — bloom cost is per-pixel, not per-point |
| Text unreadable over a bright patch | Raise that look's `bloom.luminanceThreshold` a notch, or lower `bloom.intensity` — fix it in the look, don't compensate by piling more `text-shadow` onto the DOM |
| Reduced-motion still animates | Grep for `useFrame` calls that don't check `usePrefersReducedMotion()`; both `App.jsx`'s `frameloop` prop and `useStageParams()`'s early-return must be present — one alone isn't enough |
| Camera jerks at scroll extremes | Check `ScrollControls`'s `damping` prop in `Experience.jsx` — `0` is correct only under reduced motion; a non-reduced scene wants damping back on |
| New section added but it just repeats an earlier one | `site.config.js`'s `SECTIONS` bump alone renders the section (`FORMATION_CYCLE`/`SECTION_COPY` are indexed `% length`) but reuses an existing shape/copy — add a distinct `FORMATION_CYCLE` entry in `Experience.jsx` and a distinct `SECTION_COPY` entry in `App.jsx` to make it unique (see the generated `README.md`'s "To add a section") |
| Explosion/shatter reads as noise, not a break-apart | Amplitude (`amp` in `PointPool.jsx`) or frequency is too high for the point count — turn one down, not both at once |

---

## When to stop

Two rounds. If a second targeted fix doesn't land, the problem is the choreography
decision (which recipe, which look, which camera move), not the code — go back to the
Scene Choreography Contract and choose differently rather than re-tuning numbers
indefinitely.
