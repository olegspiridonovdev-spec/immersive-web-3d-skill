# Immersive Web 3D — an agent skill

> Build **persistent, scroll-choreographed 3D scenes** for the web — structures that morph,
> shatter and reassemble as visitors scroll, not a spinning shape parked behind the hero text —
> via an 8-block Scene Choreography Contract, a runnable Vite + React Three Fiber scaffold, and a
> run-and-screenshot verify loop.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)
[![Agent Skill](https://img.shields.io/badge/type-agent%20skill-6E56CF.svg)](./SKILL.md)
[![Works with Claude Code](https://img.shields.io/badge/works%20with-Claude%20Code-D97757.svg)](https://claude.com/claude-code)

This is a **skill for AI coding agents** (Claude Code, Codex, Cursor, Gemini CLI, OpenCode, and
anything that reads an `AGENTS.md` / `SKILL.md`). It teaches the agent *how a motion designer
thinks about a page that scrolls* so that "build me an immersive 3D homepage" produces one
continuous scene that transforms section to section — instead of a decorative shape that just
sits there — then hands it a script that scaffolds a runnable starter.

---

## Why it exists

A rotating sphere behind the hero text is not an immersive 3D site — it's wallpaper. The gap
between that and a scene worth scrolling through is choreography: does the structure actually
*change* as the visitor moves through a section, and is the change the reason the scene exists?

The skill is built on three axes:

- **Truth** — would a browser actually render this? (Real drei/R3F primitives, not invented props.)
- **Merit** — is it worth watching, or generic particle-soup? (A committed look, not a default.)
- **Time** — does something change across scroll? *(This is what these builds get wrong on their
  own: asked for "an animated background," a model ships a shape that spins forever — technically
  alive, actually inert.)*

### The Iron Law

> **One persistent scene. One continuous camera path. Sections are moments within it — never a
> hard cut between canvases.**

A `<Canvas>` swapped per section resets the WebGL context and kills any transition in flight — it
reads as a page reload, not a scene. **Motion budget:** three things can move — the camera, the
structures, the environment — so pick *two* per section. Move all three and the GPU's coherence
budget goes to the wrong place, usually frame-rate.

## What's in the box

| File | Purpose |
|---|---|
| `SKILL.md` | The skill itself — the Iron Law, the 8-block Scene Choreography Contract, workflow, quick reference, and a mistakes table. This is what the agent reads. |
| `scaffold.sh` | Generates a runnable Vite + React Three Fiber starter: one persistent `<Canvas>`, the shared scroll-parameter spine, and one working shatter→reassemble transition on the chosen look. Writes files only — it never runs `npm install`. |
| `references/choreography.md` | The four signature transitions as code sketches, pulled verbatim from the shipped scaffold files. |
| `references/looks.md` | The four aesthetic presets — material, palette, postprocessing — and which transition each pairs with. |
| `references/performance.md` | What the scaffold bakes in (DPR clamp, reduced-motion, one draw call via a single points buffer) versus what's still yours to add (mobile instance-count reduction, lazy canvas mount, a frame-rate overlay). |
| `references/critique.md` | The run-and-screenshot scoring rubric: five checks plus a failure → one-change-fix table. |
| `install-everywhere.sh` | Wires the skill into every agent on your machine from one canonical copy. |

## The Scene Choreography Contract (at a glance)

One row per scroll section, filled in before any scene code is written. Full detail in `SKILL.md`.

1. **Structure** — the form on screen at rest
2. **Beat** — what changes across the section: head state → turn → tail state
3. **Transition in / out** — which recipe carries you here and away
4. **Camera** — move + motivation along the one continuous path
5. **Look** — which preset governs material, light, post, palette
6. **Motion budget** — which two of {camera, structures, environment} move here
7. **Performance** — instance/point count, and the mobile/reduced-motion degrade
8. **Punctum** — one small, faintly irrational detail unique to this section

## Requirements

- **Node ≥ 18** and **npm** on `PATH` (`scaffold.sh` warns if either is missing or too old; it only
  writes files, so a missing toolchain doesn't block scaffolding — just `npm install` after)
- **A browser** to view and verify the result — this skill's verify loop drives the local dev
  server, scrolls through every section, and screenshots each rest state plus the two
  mid-transition frames at every boundary. There's no way to score a scroll scene without watching
  it scroll.
- **No API keys.** Unlike its sibling skills below, this one produces plain source code — nothing
  to generate, nothing to pay for.

## Install as an agent skill

The included installer keeps **one canonical copy** and points every agent at it. Clone into the
canonical location and run it:

```bash
git clone https://github.com/olegspiridonovdev-spec/immersive-web-3d-skill.git \
  ~/.agents/skills/immersive-web-3d

~/.agents/skills/immersive-web-3d/install-everywhere.sh      # wire into every agent
# ~/.agents/skills/immersive-web-3d/install-everywhere.sh --remove   # to undo
```

That links it into Claude Code (`~/.claude/skills`), puts `immersive-web-3d` on your `PATH`, and
adds a pointer block to `AGENTS.md` / `GEMINI.md` / Cursor rules. **Claude Code / OpenCode users**
can skip the installer — dropping this folder into `~/.claude/skills/immersive-web-3d` is enough
for native discovery.

## Quickstart

```bash
git clone https://github.com/olegspiridonovdev-spec/immersive-web-3d-skill.git
cd immersive-web-3d-skill

./scaffold.sh --dir ./my-site --look particle --sections 3
cd my-site
npm install
npm run dev      # open the printed URL and scroll
npm run build     # production build into dist/
```

| Flag | Values | Default |
|---|---|---|
| `--dir` | target project directory | *(required)* |
| `--look` | `particle` · `minimal` · `architectural` · `organic` | `particle` |
| `--sections` | integer, `2`–`6` | `3` |
| `--force` | write into a non-empty `--dir` | — |
| `--dry-run` | print the file list that would be written, then exit | — |

`scaffold.sh --help` prints the same summary. After scaffolding, the agent's job is to **extend**
the generated `src/scene/` spine section by section per the Contract, then run the verify loop
(`references/critique.md`) against the live dev server — screenshots, not a read of the code, are
the deliverable evidence that a transition actually works.

## Relationship to threejs-webgl and modern-web-design

Two skills already cover adjacent ground on this machine, and this one defers to them on purpose
instead of duplicating them: **`threejs-webgl`** for raw Three.js/R3F API depth (geometry setup,
shader mechanics, draw-call optimization), and **`modern-web-design`** for broader web-design
trends, Core Web Vitals, and general accessibility patterns. Neither owns the specific mechanic of
a narrative 3D background that transforms across scroll sections — that's this skill's niche.

## Related

- **[photoreal-image-skill](https://github.com/olegspiridonovdev-spec/photoreal-image-skill)** —
  for image textures, skyboxes, decals, or environment maps inside a scene that need to look
  camera-real.
- **[cinematic-video-skill](https://github.com/olegspiridonovdev-spec/cinematic-video-skill)** —
  same author's craft-skill format for a different medium (live-action video); useful if the same
  project also needs a hero video alongside the 3D scene.

## License

[MIT](./LICENSE) © 2026 Oleg Spiridonov. Contributions and issues welcome.
