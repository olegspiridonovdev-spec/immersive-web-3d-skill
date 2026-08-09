# Looks — the four presets

Load this when picking a look (Contract block 5) or before touching `src/scene/looks/`.
Picking a preset decides point style, palette, and postprocessing in one move — the point
of a preset is that those three stay consistent with each other, not that any one of them
is individually pretty.

Every look is a flat object of the same shape, so `Experience.jsx` never branches on a
look's name — it reads whichever fields are present:

```js
{ name, background, pointSize, colorA, colorB, blending, bloom, depthOfField?, chromaticAberration? }
```

`depthOfField` and `chromaticAberration` are optional per-look extras; `Experience.jsx`
renders a `<DepthOfField>` or `<ChromaticAberration>` pass only when the active preset
provides that field. `bloom` always renders — every look gets a `<Bloom>` pass, tuned to
near-invisible where the look wants restraint (architectural, minimal) and pushed hard
where it wants glow (particle, organic).

**The scaffold demo ships on `particle`** (`scaffold.sh`'s default `--look`). Switch with
`--look minimal|architectural|organic` at scaffold time, or edit `LOOK` in
`src/site.config.js` afterward and restart the dev server. An unrecognized name falls back
to `particle` (`getLook()` in `src/scene/looks/index.js`).

---

## 1. Presets

| Preset | Point size | Blending | Bloom (intensity / threshold) | Extra pass | Best for |
|---|---|---|---|---|---|
| **particle** | 0.05 | Additive | 1.2 / 0.12 | — | data-morph, dark/neon backdrops — the scaffold default |
| **minimal** | 0.035 | Normal | 0.35 / 0.4 | DepthOfField (focusDistance 0.02, focalLength 0.05, bokehScale 3) | premium/brand sites, restraint over spectacle |
| **architectural** | 0.03 | Normal | 0.5 / 0.45 | — | technical/product narratives, exploded-assembly (recipe 3) |
| **organic** | 0.06 | Additive | 1.4 / 0.1 | ChromaticAberration (offset [0.0015, 0.0015]) | fluid-melt narratives (recipe 4) |

---

## particle — data-morph

`background #04050a` · `colorA #4cc9ff` (cyan) · `colorB #ff5ea8` (magenta) ·
`AdditiveBlending`

Points at 0.05 units, additively blended so overlapping points bloom into each other
rather than staying flat dots — that's what sells "field of data," not "scattered dots."
Bloom runs hot (intensity 1.2, threshold 0.12: almost everything above near-black
contributes to the glow) against the near-black `#04050a` background, so the cyan→magenta
gradient reads as light rather than paint. This is the look the scaffold demo ships on and
the one every other preset is a deliberate departure from — if a request doesn't name a
preset, this is the default to reach for.

## minimal — premium/brushed

`background #0c0d10` · `colorA #e9e7e1` (near-white silver) · `colorB #c9a961` (warm brass) ·
`NormalBlending`

The only preset on `NormalBlending` alongside architectural — additive blending is what
makes particle and organic glow, and glow reads cheap here. Bloom is turned down to
near-nothing (0.35 / threshold 0.4) so it only catches genuine highlights, not the whole
cloud. The `depthOfField` pass (focusDistance 0.02, focalLength 0.05, bokehScale 3) is
this preset's signature: a soft macro-lens fall-off that sells "considered" the way the
particle preset sells "energetic." Smallest point size of the four (0.035) — restraint
extends to the geometry, not just the post stack.

## architectural — wireframe/blueprint

`background #0a1622` · `colorA #4c86c2` (blueprint blue) · `colorB #9aa7b0`
(concrete/steel) · `NormalBlending`

Smallest point size (0.03) and the tightest bloom (0.5 / threshold 0.45 — high enough that
only the brightest points catch it) on purpose: this preset wants to read as drawn lines
on a dark technical background, not a glowing gas. Pairs naturally with recipe 3
(exploded-view assembly) — a blueprint palette on parts flying together reads as a
diagram resolving, not an explosion.

## organic — fluid/iridescent

`background #0c0716` · `colorA #ff9ecb` (pastel pink) · `colorB #7cf7d0` (neon mint) ·
`AdditiveBlending`

Largest point size (0.06) and the hottest bloom of the four (1.4 / threshold 0.1) so
pastel tones glow into each other into soft iridescent fields instead of reading as flat
dots. The `chromaticAberration` pass (offset `[0.0015, 0.0015]`) is unique to this preset
— a small RGB-channel split that sells a fluid-lens, slightly-underwater feel. Pair with
recipe 4 (fluid/noise-displacement melt); the palette wants sustained motion, not a hard
shatter.

---

For texture/image assets inside a scene (skyboxes, decals, environment maps), see
`photoreal-image`. For the transitions each preset is meant to be seen through, see
[`choreography.md`](choreography.md). For scoring legibility of DOM text against a given
look's bloom, see [`critique.md`](critique.md).
