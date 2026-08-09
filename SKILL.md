---
name: immersive-web-3d
description: Use when the user wants to build an immersive, scroll-driven 3D website — a persistent WebGL background whose structures morph, shatter, or reassemble as visitors scroll between sections. Triggers include three.js scroll, webgl background, react three fiber, immersive 3d website, scrollytelling 3d, scroll-driven 3d, "animate the background", "3d sections that morph/shatter/reassemble", "scroll-choreographed scene", "particles that shatter and reform on scroll". For general Three.js/WebGL API questions with no scroll narrative, use threejs-webgl instead. For a single still image, use photoreal-image instead.
---

# Immersive Web 3D

## Overview

A rotating sphere parked behind the hero text is not an immersive 3D site — it's wallpaper. The same GPU budget, spent on a scene where that sphere shatters and reforms into a torus knot as the visitor scrolls past section two, is a different piece of work entirely, and it's the one worth building.

**Three axes, not one.**

- **Truth** — would a browser actually render this? A scene built on real drei/R3F primitives (`ScrollControls`, `useScroll`, `useFrame`) rather than invented props or APIs that don't exist.
- **Merit** — is it worth watching, or generic particle-soup? Served by committing to one of the four looks (`references/looks.md`) and giving each section a moment worth stopping to notice.
- **Time** — does something *change* across scroll, and is the change the reason the scene exists? This is what these builds get wrong on their own: asked for "an animated 3D background," a model happily ships a shape that spins forever — technically alive, actually inert. Served by the Beat block below: if you can't name what's different at the top of a section versus the bottom, it's wallpaper, not choreography.

## The Iron Law

> **One persistent scene. One continuous camera path. Sections are moments within it — never a hard cut between canvases.**

Swapping in a fresh `<Canvas>` per section is the single most common way this goes wrong: it resets the WebGL context, kills any transition in flight, and reads as a page reload rather than a scene. There is exactly one `<Canvas>`, mounted once; every section is just a range on the same 0→1 scroll offset.

**Motion budget** (the same rule `cinematic-video` uses for camera moves): three things can move — the camera, the structures, the environment/particles. **Pick two per section.** Move all three at once and the GPU's coherence budget goes to the wrong place — usually frame-rate, sometimes the legibility of the DOM text sitting on top of the scene.

## The Scene Choreography Contract

Before writing scene code, fill one row of this per scroll section, in order. All 8 are required.

| # | Block | Must contain |
|---|-------|--------------|
| 1 | **Structure** | The form on screen at this section's rest state — e.g. "a slowly rotating wireframe sphere of 40k points." |
| 2 | **Beat** | What *changes* as the user scrolls through the section — the head state, the turn, the tail state. If nothing changes, it's wallpaper, not choreography. |
| 3 | **Transition in / out** | Which recipe carries you here and away: morph · shatter→reassemble · exploded-assembly · fluid-melt (`references/choreography.md`). |
| 4 | **Camera** | Move + motivation along the one continuous path — push-in, orbit, dolly-through, crane. |
| 5 | **Look** | Which preset (`references/looks.md`) governs material, light, post, palette this section. |
| 6 | **Motion budget** | Which two of {camera, structures, environment} move here. |
| 7 | **Performance** | Instance/point count at this stage, and what it degrades to on mobile / reduced-motion (`references/performance.md`). |
| 8 | **Punctum** | One small, memorable, faintly irrational detail unique to this section. |

**Negatives, every scene:** no unmotivated camera drift, no per-section canvas swap, no layout-shifting the DOM, no autoplaying audio, no motion without a reduced-motion fallback.

## Workflow

1. **Infer, don't interrogate.** Fill every unstated detail with the most plausible concrete choice. Ask only if the sections or brand feel are genuinely ambiguous — one clarifying question maximum.
2. **Pick a look** (`references/looks.md`) and sketch the Choreography Contract above for every section *before* touching code. The look decides palette/material/post in one move; the contract decides what each section is for.
3. **Scaffold the starter:**
   ```bash
   ./scaffold.sh --dir ./my-site --look particle --sections 3
   # --look particle|minimal|architectural|organic (default particle)
   # --sections 2-6 (default 3) · --force overwrite a non-empty --dir · --dry-run preview the file list
   cd ./my-site && npm install && npm run dev
   ```
   `scaffold.sh` writes files only — it never runs `npm install` for you, and it refuses to write into a non-empty directory without `--force`.
4. **Extend.** Implement each section's transition per the contract, reusing the shared `useStageParams`/`PointPool` spine the scaffold ships — never a second canvas, never a second point pool. `references/choreography.md` has all four recipes as code sketches lifted from the actual shipped files.
5. **Run + screenshot + score.** Open the dev URL with browser automation tools, scroll through every section, screenshot each section at rest plus the two mid-transition frames at each boundary, and score against `references/critique.md`'s five checks (Change, Continuity, Frame-rate, Legibility, Fallback). The scaffold ships **no on-screen frame-rate overlay** — add drei's `<Stats />` inside `Experience.jsx` or read devtools' performance panel before scoring Frame-rate.
6. **Fix one thing.** Change the single worst failure — one block or one file, not a rewrite. Re-run, repeat at most twice. If a second targeted fix doesn't land, the problem is the choreography decision (recipe, look, camera move), not the code — go back to the Contract.
7. **Report** the project path, one line on frame-rate, and confirmation that `prefers-reduced-motion` renders a single clean static frame.

## Quick Reference

**The 4 transitions** (`references/choreography.md`)

| Recipe | Best for |
|---|---|
| Morph-target interpolation | Shape-to-shape on a solid mesh (logo → object). Fails when vertex counts/topology don't align. |
| Shatter → disperse → reassemble | The headline break-apart-and-reform move — the only recipe the scaffold ships end to end. Fails if the position buffer is replaced instead of lerped in place. |
| Exploded-view assembly | A whole made of countable parts (an HVAC unit, a building). Fails as noise past ~30 parts. |
| Fluid / noise-displacement melt | Blob-to-blob, no hard edges. Fails into a "wobbling blob" without a named beat. |

**The 4 looks** (`references/looks.md`)

| Look | Character | Pairs with |
|---|---|---|
| **particle** (scaffold default) | Additive, dark bg, neon gradient, hot bloom | Data-morph narratives |
| **minimal** | Normal blending, near-mono + accent, subtle bloom + depth of field | Premium/brand restraint |
| **architectural** | Blueprint palette, tight bloom, crisp edges | Exploded-view assembly |
| **organic** | Additive, pastel/neon, chromatic aberration | Fluid-melt |

**Scroll libs.** drei's `ScrollControls` + `useScroll` drive the shared 0→1 offset that `useStageParams` turns into `{ morphProgress, explode, formationIndex, tSection, colorMix }` every frame. `lenis` ships as a dependency for smoother/normalized scroll if you want to wire it in beyond drei's default.

**Perf knobs.** DPR clamp (`dpr={[1, 2]}`, already set in `App.jsx`) · instance/point count (`POINT_COUNT` in `Experience.jsx` — not auto-reduced for mobile, that check is yours to add) · reduced-motion (already wired: freezes the scene at formation 0 and stops the render loop — if you add a new animated element, gate its `useFrame` with `usePrefersReducedMotion()` the same way or you'll break the fallback).

## Handoff

- **`threejs-webgl`** — raw Three.js/R3F API depth: geometry setup, shader mechanics, frustum culling, LOD, draw-call profiling. Reach for it whenever the fix is "move this to a shader," not "change the choreography."
- **`modern-web-design`** — broader web-design trends, Core Web Vitals, and general accessibility beyond `prefers-reduced-motion`.
- **`photoreal-image`** — image textures, skyboxes, decals, or environment maps that need to look camera-real inside the scene.

Full references: [`references/choreography.md`](references/choreography.md) · [`references/looks.md`](references/looks.md) · [`references/performance.md`](references/performance.md) · [`references/critique.md`](references/critique.md)

## Common Mistakes

| Mistake | Fix |
|---|---|
| A `<Canvas>` per section, remounted on scroll | Violates the Iron Law. One `<Canvas>`, mounted once; drive everything off the shared scroll offset. |
| A shape that just rotates/pulses forever | Not choreography — it's wallpaper. Every section needs a Beat: a head state, a turn, a tail state. |
| Replacing the point position buffer instead of lerping it in place | Breaks point identity — a hard pop instead of a flow. See `choreography.md` recipe 2's failure mode. |
| Everything moving at once (camera + structures + environment) | Motion budget: pick two per section. |
| Shipping without checking reduced-motion | `prefers-reduced-motion` must freeze the scene on one frame — verify both halves of the gate (`Canvas`'s `frameloop` prop and the stage-param hook's early return). One un-gated `useFrame` defeats the whole fallback. |
| Assuming a frame-rate counter is on screen | The scaffold ships none. Add drei's `<Stats />` or use devtools before scoring the Frame-rate check. |
| More than ~30 parts in an exploded-view assembly | Reads as scatter, not assembly — group parts first. |
| Scoring a transition from the code you wrote, not the browser | Screenshot the running scene. Scoring from memory of what you intended defeats the verify loop. |
| Inventing `scaffold.sh` flags | It takes exactly `--dir --look --sections --force --dry-run`. Nothing else. |
| Treating this as a general Three.js tutorial | It isn't — hand raw API questions to `threejs-webgl`. |
