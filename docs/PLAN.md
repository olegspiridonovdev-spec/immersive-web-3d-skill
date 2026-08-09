# immersive-web-3d Skill — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build and publish an opinionated agent skill that teaches AI agents to create persistent, scroll-choreographed 3D website scenes (morph / shatter / reassemble) in React Three Fiber, shipping a runnable Vite+R3F scaffolder and a look-and-score verify loop.

**Architecture:** Implement the working code first (the scaffolder + its embedded R3F starter), then write the method docs (`SKILL.md` + references) to match what the scaffold actually does — so the docs never describe code that doesn't exist. The starter uses a scroll-as-timeline "spine" (`ScrollControls`/`useScroll` + Lenis → a shared stage-parameter object) that a single point pool re-reads each frame; transitions are layered techniques (particle re-targeting, morph targets).

**Tech Stack:** Bash (scaffolder + installer), Vite, React, `three`, `@react-three/fiber`, `@react-three/drei`, `@react-three/postprocessing`, `lenis`. Published as a public GitHub repo per the author's convention.

## Global Constraints

- **Canonical location:** `~/.agents/skills/immersive-web-3d/`; repo name `immersive-web-3d-skill`.
- **Publishing:** public repo under gh account `olegspiridonovdev-spec`; MIT license © 2026 Oleg Spiridonov; ~15 topics; README cross-linked to `photoreal-image-skill` and `cinematic-video-skill`.
- **Stack:** React Three Fiber first. Vanilla Three.js is an escape-hatch note only, not a second worked lane.
- **Dependency versions:** do NOT hardcode guessed version numbers — resolve exact latest-stable with `npm view <pkg> version` at implementation time and pin them in the generated `package.json`.
- **Scaffolder writes files only** — never runs `npm install`; prints `cd <dir> && npm install && npm run dev` as the next step. Refuses non-empty dir without `--force`. Warns if Node < 18 / npm absent.
- **Baked-in defaults (every generated scene):** respect `prefers-reduced-motion` (render one static frame, stop the loop); clamp `dpr={[1,2]}`; canvas is `position: fixed` background, no CLS, DOM stays readable; instancing over per-mesh draws; 60fps desktop / 30fps mobile floor.
- **Iron Law (stated in SKILL.md and honored by the scaffold):** one persistent scene, one continuous camera path, sections are moments within it — never a per-section canvas swap.
- **Shell scripts:** must pass `bash -n` and `shellcheck --severity=error`; use `$HOME`, never hardcoded home paths; no secrets.
- **Voice:** sharp, opinionated, consistent with `photoreal-image`/`cinematic-video` (contract + workflow + common-mistakes table + references).

---

### Task 1: Repo skeleton, LICENSE, .gitignore, installer

**Files:**
- Create: `LICENSE` (MIT, © 2026 Oleg Spiridonov)
- Create: `.gitignore`
- Create: `install-everywhere.sh`
- Create: `references/.gitkeep` (placeholder so the dir exists; removed once real refs land)

**Interfaces:**
- Produces: canonical dir contract `SKILL_DIR="$HOME/.agents/skills/immersive-web-3d"`; installer symlinks `~/.claude/skills/immersive-web-3d` → canonical, adds `immersive-web-3d` PATH shim → `scaffold.sh`, and wires pointer blocks into `AGENTS.md`/`GEMINI.md`/Cursor rules.

- [ ] **Step 1: Adapt the installer from cinematic-video/install-everywhere.sh**

Copy `~/.agents/skills/cinematic-video/install-everywhere.sh` and replace every `cinematic-video` slug with `immersive-web-3d`, the pointer-block prose with the immersive-web-3d description, and point the PATH shim at `scaffold.sh` (not `generate.sh`).

- [ ] **Step 2: Write `.gitignore`**

```
.DS_Store
Thumbs.db
node_modules/
dist/
*.local
# generated demo projects the agent may create inside the skill dir while testing
/scaffold-out/
/tmp/
.env
.env.*
```

- [ ] **Step 3: Write `LICENSE`** — MIT text, `Copyright (c) 2026 Oleg Spiridonov` (identical body to the other two skill repos).

- [ ] **Step 4: Verify scripts are syntactically clean**

Run: `bash -n install-everywhere.sh && shellcheck --severity=error install-everywhere.sh`
Expected: no output / exit 0.

- [ ] **Step 5: Commit**

```bash
git add LICENSE .gitignore install-everywhere.sh references/.gitkeep
git commit -m "chore: repo skeleton, MIT license, installer"
```

---

### Task 2: `scaffold.sh` — CLI, preflight, and the non-scene project files

**Files:**
- Create: `scaffold.sh`
- Test (manual): scaffold into a temp dir, then `npm install && npm run build`.

**Interfaces:**
- Consumes: nothing.
- Produces: `scaffold.sh --dir PATH [--look particle|minimal|architectural|organic] [--sections N] [--force] [--dry-run]`. Writes a Vite+React project: `package.json`, `vite.config.js`, `index.html`, `src/main.jsx`, `src/styles.css`, `src/App.jsx`. `App.jsx` renders N DOM `<section>`s over a single fixed `<Canvas>` mounting `<Experience look=… sections=N />` (the scene component built in Task 3). Default `--look particle`, `--sections 3`.

- [ ] **Step 1: Write the CLI + preflight skeleton** (mirror `photoreal-image/generate.sh` arg-parsing style)

Flags parsed with the same `while/case` pattern; validate `--look` ∈ {particle,minimal,architectural,organic}; validate `--sections` is an integer 2–6; `--force` required to write into a non-empty `--dir`; `--dry-run` prints the file list and exits; warn (don't fail) if `command -v npm` missing or `node -v` < 18.

- [ ] **Step 2: Resolve and pin dependency versions**

In the script, generate `package.json` using versions captured at build time. During implementation, run:
`for p in three @react-three/fiber @react-three/drei @react-three/postprocessing lenis vite @vitejs/plugin-react react react-dom; do echo "$p $(npm view $p version)"; done`
and write those exact versions (caret-pinned) into the heredoc. Record them in a comment so future updates are traceable.

- [ ] **Step 3: Emit the non-scene files** via heredocs: `vite.config.js` (react plugin), `index.html` (root div, no external CDNs), `src/styles.css` (sections full-height, canvas `position:fixed;inset:0;z-index:-1`), `src/main.jsx` (React root), `src/App.jsx` (maps `sections` → DOM `<section>` + one `<Canvas dpr={[1,2]}>` with `<Experience>`).

- [ ] **Step 4: Verify syntax**

Run: `bash -n scaffold.sh && shellcheck --severity=error scaffold.sh`
Expected: exit 0.

- [ ] **Step 5: Verify a scaffold builds (scene stub)**

Temporarily let `<Experience>` be an empty group. Run:
`./scaffold.sh --dir /tmp/iw3d-t2 --sections 3 && (cd /tmp/iw3d-t2 && npm install && npm run build)`
Expected: Vite build succeeds, `dist/` produced.

- [ ] **Step 6: Commit**

```bash
git add scaffold.sh
git commit -m "feat: scaffold.sh CLI + Vite/React project files"
```

---

### Task 3: The scene spine + the hero shatter→reassemble transition (Particle look)

**Files (emitted by `scaffold.sh` into the target project):**
- `src/scene/Experience.jsx` — `<ScrollControls pages={sections}>`, camera path, postprocessing, mounts the pool.
- `src/scene/useStageParams.js` — hook: reads `useScroll()` offset → `{ morphProgress, explode, formationIndex, tSection, colorMix }`.
- `src/scene/PointPool.jsx` — one persistent `InstancedMesh`/points object; `useFrame` re-targets points from formation A→B with curl-noise dispersal.
- `src/scene/formations.js` — sample N target positions from parametric meshes (sphere, torusknot, box grid) → Float32 arrays.
- `src/scene/looks/particle.js` — material + postprocessing preset for the demo.

**Interfaces:**
- Consumes: `sections`, `look` from Task 2's `App.jsx`.
- Produces: `useStageParams(): {morphProgress:number, explode:number, formationIndex:number, tSection:number, colorMix:number}`; `sampleFormation(name:string, count:number): Float32Array`; `<PointPool count formations params look />`. **These exact names are what Tasks 4–5 and the references reuse.**

- [ ] **Step 1: Define the acceptance check first (browser verify)**

Acceptance = after `npm run dev`, opening the local URL and scrolling shows: formation 1 holds → on scroll it disperses into a noise cloud → reassembles into formation 2 (and 2→3), with **no canvas remount** and the camera easing along one path. Verified by screenshots at rest-1, mid-transition, rest-2.

- [ ] **Step 2: Implement `useStageParams.js`**

Map `scroll.offset` (0→1) to per-section local `t`; derive `formationIndex = floor(offset*(sections-1))`, `morphProgress = fract(...)` eased with smoothstep; `explode` peaks at mid-transition (sin bump); `colorMix` from the look. Return the object each frame via `useFrame`/`useMemo` ref.

- [ ] **Step 3: Implement `formations.js`** — `sampleFormation(name,count)` returns `count` surface points for `sphere|torusknot|grid`, padded/truncated to a fixed `count` so every formation shares point identity (required for clean morphing).

- [ ] **Step 4: Implement `PointPool.jsx`** — one buffer of `count` points; per frame lerp each point between `formations[i]` and `formations[i+1]` by `morphProgress`, add curl-noise offset scaled by `explode`; write positions to the geometry attribute; additive `PointsMaterial`/shader from the look.

- [ ] **Step 5: Implement `Experience.jsx`** — `<ScrollControls>`, a single camera dolly keyed on offset, `<PointPool>`, `<EffectComposer><Bloom/></EffectComposer>`, and the reduced-motion guard (if `matchMedia('(prefers-reduced-motion: reduce)')` → render one frame, don't animate).

- [ ] **Step 6: Verify build + browser**

Run: `./scaffold.sh --dir /tmp/iw3d-t3 --look particle --sections 3 --force && (cd /tmp/iw3d-t3 && npm install && npm run build)` → expect success.
Then `npm run dev` in that dir (background), open the URL with the browser tools, scroll, and screenshot rest-1 / mid / rest-2. Confirm the transition and that DOM section text is readable over the scene.

- [ ] **Step 7: Commit**

```bash
git add scaffold.sh
git commit -m "feat: scene spine + shatter/reassemble particle transition"
```

---

### Task 4: The other three looks presets (swappable via `--look`)

**Files (emitted):** `src/scene/looks/minimal.js`, `src/scene/looks/architectural.js`, `src/scene/looks/organic.js`, plus a `looks/index.js` selector.

**Interfaces:**
- Consumes: `look` flag; the `PointPool`/`Experience` from Task 3.
- Produces: each look exports `{ background, material(props), postprocessing(), palette }` with a uniform shape so `Experience` swaps them without branching. `minimal`/`architectural` may swap the pool's render mode (mesh instances / edges) behind the same interface.

- [ ] **Step 1: Acceptance check** — each `--look` value scaffolds a project that `npm run build` succeeds AND renders a visibly distinct look (screenshot one rest frame per look).

- [ ] **Step 2: Implement the three look modules** to the shared interface (values per DESIGN §7): minimal (glass/metal + DOF + near-mono), architectural (edges/glass + edge bloom + blueprint palette), organic (noise-displaced + chromatic aberration + gradient palette).

- [ ] **Step 3: Wire `looks/index.js`** to select by name; default `particle`.

- [ ] **Step 4: Verify all four looks build**

Run for `look` in particle minimal architectural organic:
`./scaffold.sh --dir /tmp/iw3d-$look --look $look --force && (cd /tmp/iw3d-$look && npm install && npm run build)`
Expected: all four succeed.

- [ ] **Step 5: Commit**

```bash
git add scaffold.sh
git commit -m "feat: minimal, architectural, organic looks presets"
```

---

### Task 5: `references/choreography.md` — the 4 transition recipes

**Files:** Create `references/choreography.md`. Remove `references/.gitkeep`.

**Interfaces:** Consumes the real names from Task 3 (`useStageParams`, `sampleFormation`, `PointPool`). Documents 4 recipes: (1) morph-target interpolation, (2) shatter→disperse→reassemble [the one in the scaffold — extract its code], (3) exploded-view assembly, (4) fluid/noise-displacement melt. Each: what it is · technique · when to use · minimal code sketch pulled from or consistent with the scaffold · failure mode.

- [ ] **Step 1: Write the file**, extracting recipe 2's code verbatim from the working scaffold so it can't drift; write 1/3/4 as minimal consistent sketches using the same hook/param names.
- [ ] **Step 2: Consistency check** — Run `grep -o 'useStageParams\|sampleFormation\|PointPool\|morphProgress\|explode' references/choreography.md | sort -u` and confirm every symbol matches names emitted by `scaffold.sh` (grep the same symbols in `scaffold.sh`).
- [ ] **Step 3: Commit** — `git add references/choreography.md && git rm references/.gitkeep && git commit -m "docs: choreography recipes"`

---

### Task 6: `references/looks.md` — the 4 aesthetic presets

**Files:** Create `references/looks.md`.

**Interfaces:** One table row + one prose block per preset (material, light, postprocessing, palette, best-for), matching DESIGN §7 and the values actually implemented in `src/scene/looks/*` from Tasks 3–4.

- [ ] **Step 1: Write the file** with the 4 presets; note which look the scaffold demo uses (particle) and how to switch (`--look`).
- [ ] **Step 2: Cross-check** the palette/material values against `looks/*.js` emitted by the scaffold; fix any mismatch.
- [ ] **Step 3: Commit** — `git add references/looks.md && git commit -m "docs: looks presets reference"`

---

### Task 7: `references/performance.md` + `references/critique.md`

**Files:** Create `references/performance.md`, `references/critique.md`.

**Interfaces:** `performance.md` = budgets, instancing/LOD, DPR clamp, mobile + `prefers-reduced-motion` fallbacks, defers to `modern-web-design` + `threejs-webgl` optimization checklist. `critique.md` = the run-and-screenshot rubric (Change / Continuity / Frame-rate / Legibility / Fallback) + a failure→fix table.

- [ ] **Step 1: Write `performance.md`** with the baked-in defaults from Global Constraints as concrete, copy-pasteable guidance.
- [ ] **Step 2: Write `critique.md`** as the scoring pass used in the verify loop (5 checks above, each with "failing looks like", + a one-change fix table).
- [ ] **Step 3: Commit** — `git add references/performance.md references/critique.md && git commit -m "docs: performance + critique references"`

---

### Task 8: `SKILL.md` — the method

**Files:** Create `SKILL.md`.

**Interfaces:** Frontmatter `name: immersive-web-3d` + a trigger-rich `description` (three.js scroll, webgl background, react three fiber, immersive/scrollytelling 3D, "animate the background", "3D sections"). Body: Overview (truth/merit/**time**) · the **Iron Law** + motion budget · **Scene Choreography Contract** (8 blocks, DESIGN §5) · Workflow (scaffold → extend → run+screenshot+score → fix one → report) · Quick Reference (transitions, looks, scroll libs, perf knobs) · **Handoff** (defer to `threejs-webgl` for API, `modern-web-design` for trends/a11y, `photoreal-image` for textures) · Common Mistakes table.

- [ ] **Step 1: Write frontmatter + description**; verify description names the key triggers.
- [ ] **Step 2: Write the body** to the structure above; the `scaffold.sh` command block must exactly match the flags implemented in Task 2 (`grep -- '--look\|--sections\|--force\|--dir' scaffold.sh` to confirm).
- [ ] **Step 3: Structure check** — confirm all four `references/*.md` are linked and the Choreography Contract has all 8 blocks.
- [ ] **Step 4: Commit** — `git add SKILL.md && git commit -m "docs: SKILL.md method"`

---

### Task 9: `README.md` (public repo landing page)

**Files:** Create `README.md`.

**Interfaces:** Same shape as the other two skill READMEs: tagline, badges (MIT, agent-skill, works-with-Claude-Code), why-it-exists, what's-in-the-box table, the Choreography Contract at a glance, requirements (Node/npm; browser tools for the verify loop), install-as-a-skill (clone into `~/.agents/skills/immersive-web-3d` + installer), quickstart (`scaffold.sh` usage + screenshots-to-verify), relationship to `threejs-webgl`/`modern-web-design`, related skills cross-links, license.

- [ ] **Step 1: Write `README.md`**; ensure every relative link resolves and the `scaffold.sh` example matches real flags.
- [ ] **Step 2: Commit** — `git add README.md && git commit -m "docs: README"`

---

### Task 10: End-to-end verify + one targeted fix

**Files:** none (verification); fixes land in the relevant file.

- [ ] **Step 1:** For the default look, run the full loop: `scaffold.sh` → `npm install` → `npm run dev` → browser: scroll through all sections, screenshot each rest + mid-transition frame.
- [ ] **Step 2:** Score against `references/critique.md` — measure frame-rate via browser devtools or by adding drei's `<Stats/>` (the scaffold ships none). Verify reduced-motion path: emulate `prefers-reduced-motion: reduce` (browser tool) → confirm a clean static frame, loop stopped.
- [ ] **Step 3:** Make **one** targeted fix to the single worst issue (edit the scaffold or a reference), rebuild, re-screenshot to confirm.
- [ ] **Step 4:** Confirm `bash -n` + `shellcheck --severity=error` still pass on both scripts.
- [ ] **Step 5: Commit** any fix — `git commit -am "fix: <the one thing>"`

---

### Task 11: Publish + sync canonical + install

**Files:** none (git/gh/filesystem).

- [ ] **Step 1:** Create the public repo and push:
`gh repo create immersive-web-3d-skill --public --source=<workspace> --remote=origin --push --description "<one-liner>"`
- [ ] **Step 2:** Add ~15 topics via `gh repo edit` (agent-skills, claude, claude-code, ai-agents, prompt-engineering, three-js, react-three-fiber, webgl, scrollytelling, creative-coding, generative-ui, threejs, frontend, web-design, anthropic).
- [ ] **Step 3:** Sync the shared skill files (everything except `docs/`, `README`, `LICENSE`, `.gitignore` are all wanted locally too — copy the whole skill except `docs/` and git metadata) to `~/.agents/skills/immersive-web-3d/`; then run `~/.agents/skills/immersive-web-3d/install-everywhere.sh`.
- [ ] **Step 4:** Verify: `gh repo view … --json visibility,repositoryTopics`; confirm `immersive-web-3d` on PATH resolves to `scaffold.sh`; confirm `~/.claude/skills/immersive-web-3d` symlink exists.
- [ ] **Step 5:** Update the memory pointer (`project_agent_skills_github`) to list the third skill.

---

## Self-Review

**Spec coverage:** DESIGN §1–2 (positioning/stack) → Tasks 8/9; §3 (structure) → Tasks 1–9; §4 (A-spine + techniques) → Task 3; §5 (contract) → Task 8; §6 (4 transitions) → Task 5; §7 (4 looks) → Tasks 3,4,6; §8 (perf/a11y) → Tasks 3,7; §9 (scaffold.sh) → Tasks 2–4; §10 (verify loop) → Tasks 7,10; §11 (workflow) → Task 8; §12 (publishing) → Task 11; §13 (success) → Task 10; §14 (non-goals) → honored (no npm package, no physics/glTF/XR; vanilla is a note in Task 8). No gaps.

**Placeholder scan:** No "TBD/TODO"; dependency versions are deliberately resolved-at-build (documented method, not a placeholder); visual/shader code is specified by interface + browser acceptance check because it must be tuned against the verify loop — the acceptance criteria are concrete.

**Type/name consistency:** `useStageParams`, `sampleFormation`, `PointPool`, and params `morphProgress`/`explode`/`formationIndex`/`tSection`/`colorMix` are defined in Task 3 and reused verbatim in Tasks 4–6, 8; Task 5/6/8 include grep checks against `scaffold.sh` to enforce it.
