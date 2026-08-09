#!/usr/bin/env bash
# Wire the immersive-web-3d skill into every agent on this machine.
#
# Design: ONE canonical copy at ~/.agents/skills/immersive-web-3d. Everything else
# is a symlink or a short pointer, so editing the SKILL.md updates every agent at
# once. Nothing is duplicated, so nothing can drift.
#
# Safe to re-run. Each pointer lives between HTML comment markers; a re-run
# replaces the old block instead of appending a second one.
# To uninstall: ./install-everywhere.sh --remove
set -uo pipefail

SKILL_DIR="$HOME/.agents/skills/immersive-web-3d"
BEGIN="<!-- immersive-web-3d:begin -->"
END="<!-- immersive-web-3d:end -->"
REMOVE=0
[ "${1:-}" = "--remove" ] && REMOVE=1

[ -f "$SKILL_DIR/SKILL.md" ] || { echo "ERROR: canonical skill not found at $SKILL_DIR" >&2; exit 1; }

pointer_block() {
  cat <<EOF
$BEGIN
## Skill: immersive web 3D scenes

When asked to build a **scroll-choreographed 3D website scene** — a persistent WebGL
background whose structures morph, shatter, or reassemble as the user scrolls between
sections ("immersive 3D site", "scroll-driven 3D background", "3D hero that morphs",
"React Three Fiber scene", "particles that reassemble", "Three.js scrollytelling") — read
\`$SKILL_DIR/SKILL.md\` first and follow it. Do not write the scene without it: it defines
the Scene Choreography Contract, the Iron Law of one persistent scene / one continuous
camera path, the signature transition recipes, and the scaffold command.

    $SKILL_DIR/scaffold.sh --dir ./my-site [--look particle|minimal|architectural|organic] [--sections 3]

(Also on PATH as \`immersive-web-3d\`.) For raw Three.js API reference use the
threejs-webgl skill; for broader scrollytelling/performance/a11y trends use
modern-web-design; for photorealistic texture stills use photoreal-image.
$END
EOF
}

# Strip any existing block, then drop trailing blank lines. Portable awk, no GNU deps.
strip_block() {
  awk -v b="$BEGIN" -v e="$END" '
    $0==b {skip=1} !skip {a[++n]=$0} $0==e {skip=0}
    END { last=n; while (last>0 && a[last]=="") last--; for (i=1;i<=last;i++) print a[i] }
  ' "$1"
}

wire() {  # wire <file> <label>
  file="$1"; label="$2"
  mkdir -p "$(dirname "$file")" 2>/dev/null
  # Follow symlinks so we edit the real file, not the link.
  target="$file"
  while [ -L "$target" ]; do
    link=$(readlink "$target")
    case "$link" in /*) target="$link" ;; *) target="$(dirname "$target")/$link" ;; esac
  done
  [ -f "$target" ] || : > "$target"
  if grep -qF "$BEGIN" "$target" 2>/dev/null; then
    strip_block "$target" > "$target.tmp" && mv "$target.tmp" "$target"
    action="updated"
  else
    action="added"
  fi
  if [ "$REMOVE" -eq 1 ]; then
    printf '  %-34s removed\n' "$label"
    return
  fi
  [ -s "$target" ] && printf '\n' >> "$target"
  pointer_block >> "$target"
  # Cursor rule files need frontmatter to be picked up when dropped into a project.
  case "$target" in
    *.mdc)
      if ! head -1 "$target" | grep -q '^---$'; then
        { printf -- '---\ndescription: Scroll-choreographed 3D scenes (React Three Fiber)\nalwaysApply: true\n---\n\n'; cat "$target"; } > "$target.tmp" && mv "$target.tmp" "$target"
      fi ;;
  esac
  printf '  %-34s %s\n' "$label" "$action"
}

echo "Canonical skill: $SKILL_DIR"
echo
echo "Native skill discovery (no pointer needed):"
# Relative link, matching the style of the sibling skills already in that directory.
mkdir -p "$HOME/.claude/skills"
ln -sfn "../../.agents/skills/immersive-web-3d" "$HOME/.claude/skills/immersive-web-3d" 2>/dev/null \
  && printf '  %-34s linked\n' "Claude Code (~/.claude/skills)"
printf '  %-34s auto-scans ~/.agents/ and ~/.claude/\n' "OpenCode"
mkdir -p "$HOME/.local/bin"
if [ "$REMOVE" -eq 1 ]; then
  rm -f "$HOME/.local/bin/immersive-web-3d" "$HOME/.claude/skills/immersive-web-3d"
  printf '  %-34s removed\n' "PATH shim + claude link"
else
  ln -sfn "$SKILL_DIR/scaffold.sh" "$HOME/.local/bin/immersive-web-3d"
  printf '  %-34s ~/.local/bin/immersive-web-3d\n' "Shell (any agent)"
fi

echo
echo "Pointer-based (single global instruction file):"
# ~/AGENTS.md is the cross-agent standard; on this machine CLAUDE.md and Agent.md
# are symlinks to the same file, so one edit covers all three names.
wire "$HOME/AGENTS.md"            "AGENTS.md (Codex/Cursor/Amp…)"
wire "$HOME/.codex/AGENTS.md"     "Codex global (~/.codex)"
wire "$HOME/.gemini/GEMINI.md"    "Gemini CLI (~/.gemini)"
wire "$HOME/.cursor/rules/immersive-web-3d.mdc" "Cursor user rules"

echo
if [ "$REMOVE" -eq 1 ]; then
  echo "Removed. The canonical skill at $SKILL_DIR was left in place."
else
  cat <<EOF
Done. To add another agent later, append its global instruction file to the
wire() list above and re-run. To pull everything out: $0 --remove

Not wireable from the CLI:
  - Cursor's built-in "User Rules" box (Settings > Rules) is stored in Cursor's
    own database. Paste the block from ~/.cursor/rules/immersive-web-3d.mdc there,
    or copy that file into a project's .cursor/rules/ directory as-is.
  - Web-based agents (ChatGPT, Claude.ai) have no filesystem access. Use a
    portable single-file export instead.
EOF
fi
