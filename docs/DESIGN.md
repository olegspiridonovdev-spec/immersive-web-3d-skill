# Design — `immersive-web-3d` agent skill

**Status:** approved design, pre-implementation
**Date:** 2026-08-08
**Author:** Oleg Spiridonov (with Claude)

---

## 1. Purpose & positioning

A skill for AI coding agents (Claude Code, Codex, Cursor, Gemini CLI, OpenCode) that teaches
them to build **persistent, scroll-choreographed 3D worlds for websites** — a single WebGL scene,
running as the page background, whose structures **morph, break apart, and reassemble** into new
structures as the user scrolls from section to section.

This is a *craft* skill, opinionated in the same way as the author's `photoreal-image` and
`cinematic-video` skills: it supplies art-direction, a repeatable method (a "contract"), signature
recipes, a runnable scaffold, and a look-and-score verification loop — not a general API tutorial.

### The gap it fills

Two skills already exist on the machine and are explicitly **referenced, not duplicated**:

- **`threejs-webgl`** — general Three.js API reference (scene graph, materials, optimization).
  This skill points at it for raw API detail (geometry, materials, renderer config).
- **`modern-web-design`** — broad 2024–2025 design-trends meta-skill (scrollytelling, perf, a11y).
  This skill points at it for performance budgets and accessibility patterns.

Neither owns the specific mechanic of a **narrative 3D background that transforms across scroll
sections**. That niche is this skill.

## 2. Target stack

**React Three Fiber first.** Matches the author's Vite/React projects.

- `three`, `@react-three/fiber`, `@react-three/drei` (`ScrollControls`, `useScroll`, `Instances`,
  `shaderMaterial`), `@react-three/postprocessing` (`Bloom`, `DepthOfField`, `Vignette`)
- `lenis` for smooth/normalized scroll; optional `gsap` for fine timeline control
- Build tool: **Vite**

A short **vanilla-Three.js escape hatch** is documented for agents working outside React, but R3F
is the primary and only fully-worked lane.

## 3. Deliverables (repo file structure)

Mirrors the author's established skill convention.

```
immersive-web-3d/                 # canonical: ~/.agents/skills/immersive-web-3d
├── SKILL.md                      # the method (read first by the agent)
├── references/
│   ├── choreography.md           # signature transition recipes + R3F code
│   ├── looks.md                  # 4 aesthetic presets (material+light+post+palette)
│   ├── performance.md            # budgets, LOD, DPR, mobile + reduced-motion fallbacks
│   └── critique.md               # scoring rubric for the run-and-screenshot verify pass
├── scaffold.sh                   # generates a runnable Vite+R3F starter with 1 demo transition
├── install-everywhere.sh         # wires the skill into every agent (one canonical copy)
├── README.md
├── LICENSE                       # MIT
└── .gitignore
```

## 4. Core architecture — "A-spine + technique library"

**Spine (Approach A): scroll-as-timeline with a shared parameter set.**

- One persistent `<Canvas>` fixed behind the DOM content.
- `drei`'s `ScrollControls` + `useScroll` (fed by Lenis) yields a normalized scroll `offset` (0→1).
- Each section owns a segment of that 0→1 range.
- A small **shared stage-parameter object** is derived from `offset` every frame:
  `{ morphProgress, explode, formationIndex, cameraPath_t, colorMix, ... }`.
- A single geometry/particle **pool** re-reads those params in `useFrame` and reconfigures itself —
  it is never destroyed/recreated between sections. This is what makes structures *flow into one
  another* instead of hard-cutting.

**Layered techniques:**

- **Particle re-targeting (Approach C)** — the headline "shatter / disperse / reassemble" move:
  one instanced/point pool whose per-point target is sampled from the current section's mesh;
  between formations, curl-noise scatters the points, then they converge on the next target.
- **Morph targets** — vertex/attribute interpolation between two aligned geometries.
- **Scene state-machine (Approach B)** — documented as the fallback *only* when adjacent sections
  are so heterogeneous that a shared pool is a poor fit.

Every one of the 4 aesthetic presets plugs into this same spine.

### The Iron Law

> **One persistent scene. One continuous camera path. Sections are moments within it — never a
> hard cut between canvases.**

**Motion budget** (borrowed from `cinematic-video`): three things can move — the camera, the
structures, the environment/particles. **Pick two per section.** Moving all three at once spends
the GPU's coherence budget on the wrong thing (usually frame-rate).

## 5. The method — "Scene Choreography Contract"

The analog of the photoreal 10-block prompt contract. Before writing scene code, the agent fills
one block per scroll section, in order:

| # | Block | Must contain |
|---|-------|--------------|
| 1 | **Structure** | The form on screen at this section's rest state (e.g. "a slowly rotating wireframe sphere of 40k points"). |
| 2 | **Beat** | What *changes* as the user scrolls through the section — the head state, the turn, the tail state. If nothing changes, it's wallpaper, not choreography. |
| 3 | **Transition in / out** | Which recipe carries you here and away: morph · shatter→reassemble · exploded-assembly · fluid-melt. |
| 4 | **Camera** | Move + motivation along the continuous path (push-in, orbit, dolly-through, crane). |
| 5 | **Look** | Which preset (§7) governs material, light, post, palette. |
| 6 | **Motion budget** | Which two of {camera, structures, environment} move here. |
| 7 | **Performance** | Instance count at this stage + what it degrades to on mobile / reduced-motion. |
| 8 | **Punctum** | One small, memorable, faintly irrational detail unique to this section. |

Plus a **negatives** list at the end (no unmotivated camera drift, no per-section canvas swap, no
layout-shifting the DOM, no autoplaying audio, no motion without a reduced-motion fallback).

## 6. Signature transitions (shipped recipes)

Each recipe in `references/choreography.md` is: what it is · the R3F technique · when to use it ·
a minimal working code sketch · the failure mode.

1. **Morph-target interpolation** — two aligned geometries, `morphProgress` lerps vertices/attrs.
   Best for logo→object, shape-to-shape. Fails when vertex counts/topology don't align.
2. **Shatter → disperse → reassemble** — instanced point pool, curl-noise scatter, re-target to a
   mesh-sampled formation. The hero "break apart and reform" move. Fails if points aren't recycled.
3. **Exploded-view assembly** — discrete parts fly out / lock together along `explode`. Best for
   the architectural preset (an HVAC unit, a building assembling). Fails as visual noise if >~30 parts.
4. **Fluid / noise-displacement melt** — vertex-shader displacement + iridescent material morph
   one blob into the next. Best for the organic preset. Fails into "wobbling blob" without a beat.

## 7. Looks presets (all 4 ship)

Each preset freezes material + lighting + postprocessing + palette so a scene is art-directed by
default. The **scaffold demo is built on Particle / data-morph.**

| Preset | Material | Light | Post | Palette |
|---|---|---|---|---|
| **Premium minimal** | glass / brushed metal / matte | soft 3-point + HDRI | subtle Bloom + DOF, grain | near-mono + 1 accent |
| **Particle / data-morph** | additive points / instanced | emissive-driven | Bloom (additive glow) | dark bg + neon/gradient |
| **Architectural / wireframe** | edges + glass panels | crisp key, edge bloom | strong AA, light bloom | blueprint blue / concrete / steel |
| **Organic / fluid** | noise-displaced, iridescent | soft ambient + rim | Bloom + chromatic aberration | soft gradients, pastel/neon |

## 8. Performance & accessibility defaults (baked in)

Non-negotiable defaults so scenes are *effective*, not just pretty (defers detail to
`modern-web-design` and `threejs-webgl` optimization checklist):

- **`prefers-reduced-motion`** → freeze on a static hero frame (render one frame, stop the loop).
- **DPR clamp** (`dpr={[1, 2]}`) and adaptive downscale on low frame-rate.
- **Mobile / low-GPU** → reduce instance counts, drop expensive post passes.
- **No lazy canvas init** — the scaffold mounts `<Canvas>` synchronously on first render;
  code-split it yourself if the scene isn't needed for initial paint. Scene is
  `position: fixed` background, DOM content stays fully readable and accessible on top.
- **No CLS** — the canvas must not shift layout.
- **No built-in dev stats overlay** — add drei's `<Stats/>` yourself for local development,
  or use the browser's performance panel.
- Target **60 fps desktop / 30 fps floor mobile**; one draw call via a single points
  buffer, not per-mesh draws.

## 9. The scaffolder (`scaffold.sh`)

```
scaffold.sh --dir ./my-site [--look particle|minimal|architectural|organic] [--sections 3]
```

Generates a **runnable** Vite + R3F project:

- `package.json` with pinned deps (three, @react-three/fiber, drei, postprocessing, lenis, vite)
- `index.html`, `src/main.jsx`, `src/App.jsx` (DOM sections + fixed `<Canvas>`)
- `src/scene/` — the shared-parameter spine (`useStageParams`), the point pool, one **working
  section→section shatter→reassemble transition** using the chosen look
- `src/scene/looks/` — the chosen preset wired; others available to swap in
- npm scripts: `dev`, `build`, `preview`
- a short `README` in the generated project explaining where to add sections

`scaffold.sh` **writes files only** — it does not run `npm install` (keeps it fast and lets the
agent control the package manager). It prints the next step: `cd <dir> && npm install && npm run dev`.
Refuses to overwrite a non-empty dir without `--force`. Requires Node ≥ 18 / npm on PATH; warns if absent.

The agent runs it, then **extends** section 2→3 rather than starting from a blank canvas.

## 10. Verify loop (the draft→critique→final analog)

Because 3D/scroll output must be *seen*:

1. `scaffold.sh` → `npm run dev`.
2. Drive it: open the local URL with the browser automation tools, scroll through each section,
   **screenshot each stage** (and the two mid-transition frames).
3. Score against `references/critique.md`:
   - **Change** — does each section actually transform (not wallpaper)?
   - **Continuity** — do structures flow, or is there a visible hard cut / pop?
   - **Frame-rate** — does it hold budget? (the scaffold ships no stats overlay — measure via
     the browser's devtools performance panel, or add drei's `<Stats/>`)
   - **Legibility** — is DOM text still readable over the scene? contrast OK?
   - **Fallback** — does reduced-motion render a clean static frame?
4. Make **one** targeted fix (change one block, not a rewrite).
5. Finish; report the path and one line of assumptions.

## 11. Workflow the agent follows (SKILL.md spine)

1. Infer, don't interrogate — one clarifying question max (which sections/brand).
2. Pick a look (§7) and sketch the Choreography Contract (§5) for each section.
3. `scaffold.sh` the starter on the chosen look.
4. Extend: implement each section's transition per the contract, reusing the shared pool.
5. Run + screenshot + score (§10). Fix one thing. Repeat at most twice.
6. Report. Note perf numbers and the reduced-motion fallback.

## 12. Publishing plan

- Public repo **`immersive-web-3d-skill`** under `olegspiridonovdev-spec`, MIT, `.gitignore`
  (excludes `node_modules`, build output, generated projects).
- ~15 topics: `agent-skills`, `claude-code`, `three-js`, `react-three-fiber`, `webgl`,
  `scrollytelling`, `creative-coding`, `generative-ui`, `prompt-engineering`, etc.
- README cross-linked to `photoreal-image-skill` and `cinematic-video-skill`.
- Canonical copy synced to `~/.agents/skills/immersive-web-3d/`; installer wires it in.

## 13. Success criteria

- An agent, given "build me an immersive 3D homepage," can go from zero to a running,
  scroll-choreographed multi-section scene that morphs/reassembles — and can *verify* it looks
  right — in one session, without inventing the architecture from scratch.
- Output holds frame budget and degrades gracefully (mobile + reduced-motion).
- The skill reads as sharp and opinionated, consistent in voice with `photoreal-image`.

## 14. Non-goals (YAGNI)

- Not a general Three.js tutorial (that's `threejs-webgl`).
- Not a component npm package (rejected in favor of a scaffold).
- No physics engine, no glTF pipeline tooling, no WebXR/VR.
- No asset generation (models/textures) — points to `photoreal-image` for image textures if needed.
- Vanilla Three.js is an escape-hatch note, not a second fully-worked lane.
